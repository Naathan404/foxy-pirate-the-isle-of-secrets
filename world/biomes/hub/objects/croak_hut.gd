extends Node3D
## An examinable ruin reserving Croak's home; restoration gameplay is not available yet.

const TEXT := preload("res://ui/localization/game_text.gd")
const TIMELINE := "res://dialog/world/croak_hut/croak_hut_ruins.dtl"
const PROMPT_KEY := "HUB_EXAMINE_RUINS"
const RELEASE_CAMERA_SECONDS := 0.4
const RUINED_PROMPT_HEIGHT_METERS := 3.1
const RESTORED_PROMPT_HEIGHT_METERS := 6.1

## Art review only. No repair action, cost, quest or saved unlock is attached to this switch.
@export var show_restored_art := false

var _busy := false

@onready var _art: Sprite3D = $Art
@onready var _shadow: MeshInstance3D = $GroundShadow
@onready var _interaction: NpcInteractionArea = $InteractionArea
@onready var _stage: BossCutsceneStage = $CutsceneStage
@onready var _session: Node = get_node("/root/GameManager")
@onready var _dialogic: Node = get_node("/root/Dialogic")


func _ready() -> void:
	_art.frame = 1 if show_restored_art else 0
	var shadow_material := _shadow.material_override as ShaderMaterial
	shadow_material.set_shader_parameter(
		"frame_uv", Vector4(float(_art.frame) / _art.hframes, 0.0, 1.0 / _art.hframes, 1.0)
	)
	_interaction.prompt_height = (
		RESTORED_PROMPT_HEIGHT_METERS if show_restored_art else RUINED_PROMPT_HEIGHT_METERS
	)
	_refresh_prompt()
	_interaction.interaction_requested.connect(_examine)
	_stage.dialogue_finished.connect(_on_dialogue_finished)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_prompt()


func _refresh_prompt() -> void:
	_interaction.set_prompt_text(TEXT.text(PROMPT_KEY))


func _examine(player: Player) -> void:
	if (
		_busy
		or player.dead
		or player.is_gameplay_input_blocked()
		or player.is_charm_casting()
		or player.tutorial_active
		or player.dialogue_restricted
		or _session.state != _session.State.PLAYING
		or _dialogic.get("current_timeline") != null
	):
		return
	_busy = true
	_interaction.hide_prompt_immediately()
	_stage.begin(player)
	if not _stage.play_dialogue(TIMELINE):
		_on_dialogue_finished()


func _on_dialogue_finished() -> void:
	_stage.finish(RELEASE_CAMERA_SECONDS)
	_busy = false
	_interaction.set_interaction_enabled(true)
