extends Area3D
## Foxy notices the northern practice yard once per saved playthrough.

const SEEN_FLAG := &"cove_training_yard_seen"
const TIMELINE := "res://dialog/world/training_yard/training_yard_intro.dtl"
const RELEASE_CAMERA_SECONDS := 0.4

@onready var _stage: BossCutsceneStage = $CutsceneStage
@onready var _session: Node = get_node("/root/GameManager")
@onready var _dialogic: Node = get_node("/root/Dialogic")


func _ready() -> void:
	_stage.dialogue_finished.connect(_on_dialogue_finished)
	set_physics_process(not _session.has_story_flag(SEEN_FLAG))


func _physics_process(_delta: float) -> void:
	if _session.has_story_flag(SEEN_FLAG):
		set_physics_process(false)
		return
	if _session.state != _session.State.PLAYING or _dialogic.get("current_timeline") != null:
		return
	for body: Node3D in get_overlapping_bodies():
		var player := body as Player
		if (
			player == null
			or player.dead
			or player.is_gameplay_input_blocked()
			or player.tutorial_active
			or player.dialogue_restricted
		):
			continue
		set_physics_process(false)
		_stage.begin(player)
		if _stage.play_dialogue(TIMELINE):
			_session.set_story_flag(SEEN_FLAG)
		else:
			_on_dialogue_finished()
		return


func _on_dialogue_finished() -> void:
	_stage.finish(RELEASE_CAMERA_SECONDS)
