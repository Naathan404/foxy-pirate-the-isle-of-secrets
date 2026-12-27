class_name LostSpirit
extends Node3D
## Base of the lost figures of mist (LostSailor). One shows up, roams the room and,
## once Foxy has shown it the way, thins out and drifts off. The place it belongs to shows it from
## then on. Subclasses say which story flags stand for it.

const UI_SOUNDS := preload("res://ui/shared/ui_sounds.gd")
const SOUND_VOLUME_DB := -8.0
## Instead of offering to show the way to a place Foxy has never seen.
const ASK_PROMPT := "MISTY_SPIRIT_ASK"
const FADE_SECONDS := 0.9
const DRIFT_METERS := 1.6
const TRAIL_METERS := 9.0
const TRAIL_LIFT_METERS := 1.2
const TRAIL_SECONDS := 1.3
const TRAIL_STREAM_SECONDS := 1.0
const MIST_COLOR := Color(0.78, 0.97, 1.0)

## Optional. The figure stays away until this story flag is set.
@export var appear_flag: StringName
## Optional. In a raid room the figure also waits for the exits to open.
@export var raid: RaidLockdown
## Ground direction towards the place it belongs to.
@export var way_home := Vector3.RIGHT

var _figure_alpha := 1.0

@onready var _session: Node = get_node("/root/GameManager")
@onready var _figure := $Figure as Sprite3D
@onready var _interaction := $InteractionArea as NpcInteractionArea
@onready var _cue := $Cue as GimmickCue
@onready var _wander := $Wander as MistWander


func _ready() -> void:
	_figure_alpha = _figure.modulate.a
	_figure.hide()
	_interaction.set_interaction_enabled(false)
	if _is_found():
		return
	_interaction.interaction_requested.connect(_on_interaction_requested)
	if appear_flag.is_empty() or _session.has_story_flag(appear_flag):
		_appear()
	elif raid != null:
		raid.exits_opened.connect(_appear, CONNECT_ONE_SHOT)
	else:
		_session.story_flag_set.connect(_on_story_flag_set)


func _is_found() -> bool:
	return false


## Whether Foxy knows the place this figure belongs to.
func _is_place_known() -> bool:
	return true


func _get_found_flag() -> StringName:
	return &""


## Tells the player how many are back.
func _announce_found() -> void:
	pass


func _on_story_flag_set(flag: StringName) -> void:
	if flag == appear_flag:
		_session.story_flag_set.disconnect(_on_story_flag_set)
		_appear()


func _appear() -> void:
	if not _is_place_known():
		_interaction.set_prompt_text(ASK_PROMPT)
	_figure.modulate.a = 0.0
	_figure.show()
	create_tween().tween_property(_figure, "modulate:a", _figure_alpha, FADE_SECONDS)
	_interaction.set_interaction_enabled(true)
	_wander.start()


func _on_interaction_requested(_player: Player) -> void:
	_interaction.set_interaction_enabled(false)
	_wander.stop()
	_session.set_story_flag(_get_found_flag())
	_session.story_quests.refresh()
	get_node("/root/AudioManager").play_ui(UI_SOUNDS.CHARM_REVEAL, SOUND_VOLUME_DB)
	var home := way_home.normalized()
	var chest := _figure.global_position + Vector3.UP * TRAIL_LIFT_METERS
	GimmickSignal.send(
		get_parent(),
		chest,
		chest + home * TRAIL_METERS,
		MIST_COLOR,
		TRAIL_SECONDS,
		TRAIL_STREAM_SECONDS
	)
	var leave := create_tween().set_parallel()
	leave.tween_property(_figure, "modulate:a", 0.0, FADE_SECONDS)
	leave.tween_property(_figure, "position", home * DRIFT_METERS, FADE_SECONDS)
	leave.chain().tween_callback(_figure.hide)
	_announce_found()
