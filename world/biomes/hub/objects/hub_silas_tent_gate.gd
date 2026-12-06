class_name HubSilasTentGate
extends Node
## Keeps Silas's tent shut while he is away trading in Coral Valley. Until Foxy has met Silas at
## his black market (`room_35`), Pico's tutorial included, the tent entrance is closed and
## touching it plays a short note. The first time she is back in the Hub after meeting
## him, the camera pans to the entrance and Foxy remarks that someone has returned. Both states
## come from existing progress (Silas's progress and one story flag), so a
## save or a death resumes in place.

const RETURN_SEEN_FLAG := &"silas_tent_return_seen"
const DIALOGUE_DIR := "res://dialog/world/silas_tent/"
const CLOSED_TIMELINE := DIALOGUE_DIR + "silas_tent_closed.dtl"
const RETURNED_TIMELINE := DIALOGUE_DIR + "silas_tent_returned.dtl"
const PAN_SECONDS := 1.3
const FRAME_FOV_SCALE := 0.8
const RELEASE_CAMERA_SECONDS := 0.9
## Keeps the pan on screen for a moment before Foxy speaks.
const SETTLE_SECONDS := 0.8

@export var entrance: SceneChangeTrigger
@export var stage: BossCutsceneStage

var _busy := false

@onready var _session: Node = get_node("/root/GameManager")


func _ready() -> void:
	if entrance == null or stage == null:
		push_error("HubSilasTentGate: assign the tent entrance and the cutscene stage.")
		set_physics_process(false)
		return
	entrance.enabled = not _is_closed()
	entrance.body_entered.connect(_on_entrance_touched)
	stage.dialogue_finished.connect(_on_dialogue_finished)
	set_physics_process(_is_return_pending())


func _physics_process(_delta: float) -> void:
	var player := _session.player as Player
	if (
		_busy
		or _session.state != _session.State.PLAYING
		or not is_instance_valid(player)
		or player.dead
		or player.is_gameplay_input_blocked()
		or player.tutorial_active
		or not _is_dialogue_idle()
	):
		return
	set_physics_process(false)
	_play_return(player)


func _is_closed() -> bool:
	return not _has_met_silas()


func _is_return_pending() -> bool:
	return _has_met_silas() and not _session.has_story_flag(RETURN_SEEN_FLAG)


func _has_met_silas() -> bool:
	var progress := get_node_or_null("/root/SilasProgress") as SilasProgressStore
	return progress != null and progress.has_met_silas()


func _is_dialogue_idle() -> bool:
	var dialogic := get_node_or_null("/root/Dialogic")
	return dialogic == null or dialogic.get("current_timeline") == null


func _on_entrance_touched(body: Node3D) -> void:
	var player := body as Player
	if _busy or player == null or player.dead or entrance.enabled or not _is_dialogue_idle():
		return
	_busy = true
	stage.begin(player)
	if not stage.play_dialogue(CLOSED_TIMELINE):
		_on_dialogue_finished()


func _play_return(player: Player) -> void:
	_busy = true
	stage.begin(player)
	var shot := entrance.global_position
	shot.y = player.global_position.y
	stage.frame_camera(shot, FRAME_FOV_SCALE, PAN_SECONDS)
	await get_tree().create_timer(PAN_SECONDS + SETTLE_SECONDS).timeout
	if not is_instance_valid(stage) or not stage.is_active():
		_busy = false
		return
	_session.set_story_flag(RETURN_SEEN_FLAG)
	if not stage.play_dialogue(RETURNED_TIMELINE):
		_on_dialogue_finished()


func _on_dialogue_finished() -> void:
	stage.finish(RELEASE_CAMERA_SECONDS)
	_busy = false
