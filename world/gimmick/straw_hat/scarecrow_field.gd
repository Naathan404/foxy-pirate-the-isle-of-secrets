class_name ScarecrowField
extends Node3D
## Misty room 31: the empty post the lost scarecrow belongs to. Walking in from room 15 with its
## hat shuts the exits with boulders until no monster is left: the ones still living here, or a
## fresh wave when the room was already cleared. Then Foxy can hang the hat; the scarecrow takes
## its place and monsters never return to this room. The won fight drops a chest, and the
## boulders wait for Foxy to open it.

enum Phase { NO_HAT, CARRYING, FIGHTING, CLEARED, HUNG }

const ROOM_BANNER := preload("res://ui/room_banner/room_banner.gd")
const UI_SOUNDS := preload("res://ui/shared/ui_sounds.gd")
const SOUND_VOLUME_DB := -8.0
const LOCK_ACCENT := Color(0.93, 0.78, 0.4)
const CHECK_SECONDS := 0.25
## Arriving puts Foxy at the room's origin for a moment before she is moved to her door.
const DWELL_SECONDS := 0.25
const FLING_SECONDS := 0.6
const FLING_RISE_METERS := 1.6
const FADE_SECONDS := 0.4

@export var room: BaseRoom
@export var gates: Array[RaidBoulderGate] = []
## Marker with a MistyRoomReward for StrawHatErrand.FIELD_FLAG.
@export var fight_reward: MistyRoomReward
@export var activation_area: Area3D
@export var spawner: RaidGroundSpawner
## Rises when the room has no monster left as Foxy brings the hat in.
@export var wave: RaidWave
## Where the scarecrow turns up, just inside the gate Foxy came through.
@export var entrance: Marker3D
@export_range(0.0, 10.0, 0.1, "suffix:s") var follow_seconds: float = 2.5
@export_range(0.0, 5.0, 0.1, "suffix:s") var wake_seconds: float = 1.0

var _phase := Phase.NO_HAT
var _is_spawning := false
var _dwell_seconds := 0.0
var _check_left := 0.0

@onready var _session: Node = get_node("/root/GameManager")
@onready var _post := $Post as Sprite3D
@onready var _guard := $Guard as Sprite3D
@onready var _interaction := $InteractionArea as NpcInteractionArea
@onready var _cue := $Cue as GimmickCue
@onready var _scarecrow := $Scarecrow as HatScarecrow
@onready var _worn_hat := $WornHat as WornStrawHat


func _ready() -> void:
	_guard.hide()
	_show_scarecrow(false)
	_interaction.set_interaction_enabled(false)
	set_physics_process(false)
	if _session.has_story_flag(StrawHatErrand.HUNG_FLAG):
		_phase = Phase.HUNG
		_post.hide()
		_guard.show()
		_cue.finish()
		_remove_monsters()
		return
	_interaction.interaction_requested.connect(_on_interaction_requested)
	spawner.wave_spawn_finished.connect(_on_wave_spawn_finished)
	# GameManager records the arrival door only after the room has run _ready().
	await get_tree().process_frame
	# Any other door means Foxy strayed on the way, and the hat went back to room 15.
	if StrawHatErrand.is_carried and _session.arrival_trigger_id == room.left_trigger_id:
		_phase = Phase.CARRYING
		_worn_hat.put_on()
		set_physics_process(true)
	StrawHatErrand.is_carried = false


func _physics_process(delta: float) -> void:
	if _phase == Phase.CARRYING:
		_wait_for_foxy(delta)
		return
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_SECONDS
	if not _is_spawning and not MistyMonsters.are_left(get_tree()):
		_finish_fight()


func _wait_for_foxy(delta: float) -> void:
	var foxy := _session.player as Player
	if not is_instance_valid(foxy) or foxy.dead or not activation_area.overlaps_body(foxy):
		_dwell_seconds = 0.0
		return
	_dwell_seconds += delta
	if _dwell_seconds >= DWELL_SECONDS:
		_start_fight()


func _start_fight() -> void:
	_phase = Phase.FIGHTING
	room.set_exits_locked(true)
	for gate: RaidBoulderGate in gates:
		gate.raise()
	_cue.block("MISTY_HAT_FIELD_BUSY")
	ROOM_BANNER.announce(room, "MISTY_HAT_LOCK_TITLE", "MISTY_HAT_LOCK_HINT", LOCK_ACCENT)
	if not MistyMonsters.are_left(get_tree()):
		_is_spawning = spawner.spawn_wave(wave)
	await create_tween().tween_interval(follow_seconds).finished
	if _phase != Phase.HUNG:
		_bring_scarecrow_in()
		_scarecrow.wake(wake_seconds)


func _bring_scarecrow_in() -> void:
	_scarecrow.global_position = entrance.global_position
	_scarecrow.reset_physics_interpolation()
	_show_scarecrow(true)


func _on_wave_spawn_finished() -> void:
	_is_spawning = false


func _finish_fight() -> void:
	_phase = Phase.CLEARED
	set_physics_process(false)
	_cue.finish()
	_cue.announce("MISTY_HAT_FIELD_QUIET")
	_interaction.set_interaction_enabled(true)
	fight_reward.chest_dropped.connect(_on_chest_dropped, CONNECT_ONE_SHOT)
	_session.set_story_flag(StrawHatErrand.FIELD_FLAG)
	if fight_reward.has_dropped():
		_open_room()


func _on_chest_dropped(chest: TreasureChest) -> void:
	chest.destroyed.connect(_open_room, CONNECT_ONE_SHOT)


func _open_room() -> void:
	room.set_exits_locked(false)
	for gate: RaidBoulderGate in gates:
		gate.lower()


func _on_interaction_requested(_player: Player) -> void:
	_interaction.set_interaction_enabled(false)
	_phase = Phase.HUNG
	# Set at once: Foxy may walk out before the scarecrow reaches its post.
	_session.set_story_flag(StrawHatErrand.HUNG_FLAG)
	get_node("/root/AudioManager").play_ui(UI_SOUNDS.CHARM_REVEAL, SOUND_VOLUME_DB)
	_fling_hat()
	_scarecrow.arrived_home.connect(_take_post, CONNECT_ONE_SHOT)
	if not _scarecrow.visible:
		_bring_scarecrow_in()
	_scarecrow.go_home(global_position)


## The hat leaves Foxy's head in an arc and lands on the post.
func _fling_hat() -> void:
	_worn_hat.set_process(false)
	var from := _worn_hat.global_position
	var top := ($HatRest as Node3D).global_position
	var fling := create_tween()
	fling.tween_method(
		func(share: float) -> void:
			var lift := sin(share * PI) * FLING_RISE_METERS
			_worn_hat.global_position = from.lerp(top, share) + Vector3.UP * lift,
		0.0,
		1.0,
		FLING_SECONDS
	)


func _take_post() -> void:
	_show_scarecrow(false)
	_worn_hat.hide()
	_guard.modulate.a = 0.0
	_guard.show()
	var swap := create_tween().set_parallel()
	swap.tween_property(_guard, "modulate:a", 1.0, FADE_SECONDS)
	swap.tween_property(_post, "modulate:a", 0.0, FADE_SECONDS)
	get_node("/root/AudioManager").play_ui(UI_SOUNDS.CHARM_AWAKEN, SOUND_VOLUME_DB)
	_cue.announce("MISTY_HAT_HUNG")


func _show_scarecrow(is_here: bool) -> void:
	_scarecrow.visible = is_here
	_scarecrow.process_mode = PROCESS_MODE_INHERIT if is_here else PROCESS_MODE_DISABLED


func _remove_monsters() -> void:
	for enemy: EnemyBase in MistyMonsters.find_living(get_tree()):
		if room.is_ancestor_of(enemy):
			enemy.process_mode = PROCESS_MODE_DISABLED
			enemy.hide()
			enemy.queue_free()
