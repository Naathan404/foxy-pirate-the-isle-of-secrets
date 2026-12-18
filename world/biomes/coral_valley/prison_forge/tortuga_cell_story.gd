extends Node
## The story of the prison forge (`room_33`). On the first visit Foxy is walked up to the bars
## and Master Tortuga asks for the key. With the key the cell opens, which starts the escape
## raid (its stage waits for `OPENED_FLAG`). Once it is won he thanks Foxy and starts serving.
## Everything is read back from story flags, so a death or a loaded game resumes in place.

enum Scene { NONE, MEETING, LOCKED, THANKS }

const MET_FLAG := &"tortuga_cell_met"
const OPENED_FLAG := &"tortuga_cell_opened"
const FREED_FLAG := &"tortuga_cell_freed"
const THANKED_FLAG := &"tortuga_thanked"
const RECRUITED_FLAG := &"master_tortuga_recruited"
const KEY_FLAG := &"coral_valley_room_34_siege_cleared"
## Set when Pico has had his say about the caged smith.
const PICO_TALK_FLAG := &"pico_p08a_heard"
const DIALOGUE_DIR := "res://dialog/npcs/master_tortuga/"
const ROOM_BANNER := preload("res://ui/room_banner/room_banner.gd")
const WALK_TIMEOUT_SECONDS := 6.0
const FRAME_SECONDS := 0.9
const FRAME_FOV_SCALE := 0.86
## Where the shot centres, from Foxy (0) to Tortuga (1).
const FRAME_BIAS := 0.55
const RELEASE_CAMERA_SECONDS := 0.7
## Lets the victory card pass before Tortuga speaks.
const THANKS_DELAY_SECONDS := 3.6
const DOOR_OPEN_SECONDS := 0.9
const DOOR_SINK_METERS := 3.0
const DOOR_SHAKE_PIXELS := 5.0
const REFUSE_SHAKE_PIXELS := 2.0
const REFUSE_SHAKE_SECONDS := 0.15
const BANNER_ACCENT := Color(1.0, 0.6, 0.28)

@export var tortuga: MasterTortugaNpc
@export var door: Node3D
@export var lock: NpcInteractionArea
@export var stage: BossCutsceneStage
## Where Foxy stands to talk through the bars.
@export var talk_mark: Marker3D
@export var raid: RaidLockdown
## The first meeting starts once Foxy comes this close to the talking spot.
@export_range(3.0, 20.0, 0.5, "suffix:m") var meeting_radius_meters: float = 10.0

var _scene := Scene.NONE
var _thanks_wait_seconds := 0.0

@onready var _session: Node = get_node("/root/GameManager")


func _ready() -> void:
	if (
		door == null
		or lock == null
		or stage == null
		or talk_mark == null
		or raid == null
		or tortuga == null
	):
		push_error("TortugaCellStory: assign Tortuga, the door, lock, stage, mark and raid.")
		set_physics_process(false)
		return
	lock.interaction_requested.connect(_on_lock_used)
	lock.body_entered.connect(_refresh_prompt.unbind(1))
	stage.walk_finished.connect(_on_walk_finished)
	stage.dialogue_finished.connect(_on_dialogue_finished)
	raid.raid_cleared.connect(_on_raid_cleared)
	if _session.has_story_flag(RECRUITED_FLAG) or _session.has_story_flag(OPENED_FLAG):
		_open_door(false)
	else:
		lock.set_interaction_enabled(_session.has_story_flag(MET_FLAG))
	_refresh_prompt()


func _physics_process(delta: float) -> void:
	if _scene != Scene.NONE or _session.has_story_flag(RECRUITED_FLAG):
		return
	var player := _ready_player()
	if player == null:
		return
	if not _session.has_story_flag(MET_FLAG):
		var offset := player.global_position - talk_mark.global_position
		offset.y = 0.0
		if offset.length() <= meeting_radius_meters:
			_begin_meeting(player)
		return
	if _session.has_story_flag(FREED_FLAG) and not _session.has_story_flag(THANKED_FLAG):
		_thanks_wait_seconds -= delta
		if _thanks_wait_seconds <= 0.0:
			_begin_thanks(player)


func _ready_player() -> Player:
	if _session.state != _session.State.PLAYING:
		return null
	var player := _session.player as Player
	if not is_instance_valid(player) or player.dead or player.is_gameplay_input_blocked():
		return null
	return player


func _begin_meeting(player: Player) -> void:
	_scene = Scene.MEETING
	stage.begin(player)
	var mark := talk_mark.global_position
	mark.y = player.global_position.y
	var shot := mark.lerp(tortuga.global_position, FRAME_BIAS)
	shot.y = mark.y
	stage.frame_camera(shot, FRAME_FOV_SCALE, FRAME_SECONDS)
	stage.walk_player_to(mark, WALK_TIMEOUT_SECONDS)


func _on_walk_finished() -> void:
	if _scene != Scene.MEETING:
		return
	var has_key: bool = _session.has_story_flag(KEY_FLAG)
	_say("cell_meeting_with_key.dtl" if has_key else "cell_meeting.dtl")


func _begin_thanks(player: Player) -> void:
	_scene = Scene.THANKS
	stage.begin(player)
	var shot := player.global_position.lerp(tortuga.global_position, FRAME_BIAS)
	shot.y = player.global_position.y
	stage.frame_camera(shot, FRAME_FOV_SCALE, FRAME_SECONDS)
	var waiting := QuestCondition.new()
	waiting.kind = QuestCondition.Kind.BLUEPRINT_WAITING
	var has_blueprint := waiting.is_met(_session, null)
	_say("cell_thanks_with_blueprint.dtl" if has_blueprint else "cell_thanks.dtl")


## Without a dialogue (missing file, another one running) the story still moves on.
func _say(timeline: String) -> void:
	if not stage.play_dialogue(DIALOGUE_DIR + timeline):
		_on_dialogue_finished()


func _on_dialogue_finished() -> void:
	var finished := _scene
	_scene = Scene.NONE
	stage.finish(RELEASE_CAMERA_SECONDS)
	match finished:
		Scene.MEETING:
			_session.set_story_flag(MET_FLAG)
			_enable_lock_after_pico()
		Scene.LOCKED:
			lock.set_interaction_enabled(true)
		Scene.THANKS:
			_session.set_story_flag(THANKED_FLAG)
			tortuga.allow_service()
	_refresh_prompt()


## Opening the cell starts the raid, so the lock waits until Pico, whom the meeting calls in,
## has finished talking; otherwise the jailers attack while Foxy is held still for him.
func _enable_lock_after_pico() -> void:
	if _session.pico_coral_encounter.is_talk_queued(PICO_TALK_FLAG):
		_session.story_flag_set.connect(_on_story_flag_set)
		return
	lock.set_interaction_enabled(true)


func _on_story_flag_set(flag: StringName) -> void:
	if flag != PICO_TALK_FLAG:
		return
	_session.story_flag_set.disconnect(_on_story_flag_set)
	lock.set_interaction_enabled(true)


func _on_lock_used(player: Player) -> void:
	if _scene != Scene.NONE or _session.has_story_flag(OPENED_FLAG):
		return
	if not _session.has_story_flag(KEY_FLAG):
		get_node("/root/ScreenShakeController").request(REFUSE_SHAKE_PIXELS, REFUSE_SHAKE_SECONDS)
		_scene = Scene.LOCKED
		lock.set_interaction_enabled(false)
		stage.begin(player)
		_say("cell_locked.dtl")
		return
	_session.set_story_flag(OPENED_FLAG)
	_open_door(true)
	ROOM_BANNER.announce(get_parent(), "THE CELL IS OPEN", "The jailers heard it.", BANNER_ACCENT)


func _on_raid_cleared() -> void:
	_thanks_wait_seconds = THANKS_DELAY_SECONDS


func _refresh_prompt() -> void:
	lock.set_prompt_text("Unlock" if _session.has_story_flag(KEY_FLAG) else "Locked")


func _open_door(animated: bool) -> void:
	lock.set_interaction_enabled(false)
	# Disabled bodies leave the physics space, so the sunken bars stop blocking at once.
	door.process_mode = Node.PROCESS_MODE_DISABLED
	if not animated:
		door.hide()
		return
	get_node("/root/ScreenShakeController").request(DOOR_SHAKE_PIXELS, DOOR_OPEN_SECONDS)
	var sink := create_tween()
	(
		sink
		. tween_property(door, "position:y", door.position.y - DOOR_SINK_METERS, DOOR_OPEN_SECONDS)
		. set_trans(Tween.TRANS_QUAD)
		. set_ease(Tween.EASE_IN)
	)
	sink.tween_callback(door.hide)
