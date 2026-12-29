extends SceneChangeTrigger
## Mist swallows the road until its pillar is repaired, then rolls back and thins out.
## Local +Z points into the Cove. Foxy is stopped at `mist_front_meters`, outside the mist.

const CLOSED_TIMELINE := "res://dialog/world/pillar_gate/mist_blocked.dtl"
const PAN_SECONDS := 0.8
const CAMERA_FOV_SCALE := 0.85
## How far the shot leans from Foxy towards the mist.
const CAMERA_LEAN := 0.45
## The reveal looks at the mist, pulled this far back so Foxy stays in the shot.
const REVEAL_PULL_METERS := 3.0
const RELEASE_SECONDS := 0.75
const CLEAR_SECONDS := 3.2
const BARRIER_HALF_DEPTH_METERS := 1.0
const APPROACH_HALF_DEPTH_METERS := 1.25
## Past the approach area, so walking up again replays the warning.
const STEP_BACK_METERS := 3.4
const STEP_BACK_TIMEOUT_SECONDS := 1.2
## The middle of the mist bank, behind its front edge.
const BANK_CENTRE_METERS := 4.0

@export var pillar: BuildingDefinition
## Local Z of the line Foxy cannot pass while the road is hidden.
@export var mist_front_meters := 6.0

var _open := false
var _busy := false
var _opening_pending := false

@onready var _session: Node = get_node("/root/GameManager")
@onready var _wall: CollisionShape3D = $Barrier/Shape
@onready var _mist: MistBank = $Mist
@onready var _stage: BossCutsceneStage = $CutsceneStage
@onready var _approach: Area3D = $Approach


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	set_process(false)
	if pillar.is_restored(_session):
		_open_road()
		return
	enabled = false
	_wall.position.z = mist_front_meters - BARRIER_HALF_DEPTH_METERS
	($Approach/Shape as Node3D).position.z = mist_front_meters + APPROACH_HALF_DEPTH_METERS
	_mist.build(mist_front_meters, hash(String(name)))
	_session.story_flag_set.connect(_flag_set)
	_approach.body_entered.connect(_on_mist_approached)
	_stage.dialogue_finished.connect(_on_dialogue_finished)


func _process(_delta: float) -> void:
	# The repair menu and its effect own the screen until play resumes.
	if get_tree().paused or _session.state != _session.State.PLAYING:
		return
	_opening_pending = false
	set_process(false)
	_reveal_road(_session.player as Player)


func _flag_set(flag: StringName) -> void:
	if flag == pillar.flag and not _open:
		_opening_pending = true
		set_process(true)


func _can_stage(player: Player) -> bool:
	var dialogic := get_node_or_null("/root/Dialogic")
	return (
		not _busy
		and not get_tree().paused
		and _session.state == _session.State.PLAYING
		and is_instance_valid(player)
		and not player.dead
		and not player.tutorial_active
		and not player.is_gameplay_input_blocked()
		and (dialogic == null or dialogic.get("current_timeline") == null)
	)


func _on_mist_approached(body: Node3D) -> void:
	var player := body as Player
	if _open or _opening_pending or not _can_stage(player):
		return
	_busy = true
	_stage.begin(player)
	_stage.frame_camera(
		player.global_position.lerp(_bank_centre(), CAMERA_LEAN), CAMERA_FOV_SCALE, PAN_SECONDS
	)
	await get_tree().create_timer(PAN_SECONDS).timeout
	if not _stage.play_dialogue(CLOSED_TIMELINE):
		_on_dialogue_finished()


func _on_dialogue_finished() -> void:
	var player := _session.player as Player
	if is_instance_valid(player):
		var safe := to_local(player.global_position)
		safe.z = maxf(safe.z, mist_front_meters + STEP_BACK_METERS)
		_stage.walk_player_to(to_global(safe), STEP_BACK_TIMEOUT_SECONDS)
		await _stage.walk_finished
	_stage.finish(RELEASE_SECONDS)
	_busy = false


## Takes the camera to the road when nothing else is using it. Otherwise, as during Pico's
## tour after the Tide Pillar, the mist clears in place while that scene carries on.
func _reveal_road(player: Player) -> void:
	var staged := _can_stage(player)
	if staged:
		_busy = true
		_stage.begin(player)
		var shot := _bank_centre().move_toward(player.global_position, REVEAL_PULL_METERS)
		_stage.frame_camera(shot, CAMERA_FOV_SCALE, PAN_SECONDS)
		await get_tree().create_timer(PAN_SECONDS).timeout
	await _mist.clear_over(CLEAR_SECONDS).finished
	_open_road()
	if staged:
		_stage.finish(RELEASE_SECONDS)
		_busy = false


func _open_road() -> void:
	_open = true
	enabled = true
	_wall.set_deferred("disabled", true)
	_approach.set_deferred("monitoring", false)
	_mist.hide()


func _bank_centre() -> Vector3:
	return to_global(Vector3(0.0, 0.0, mist_front_meters - BANK_CENTRE_METERS))
