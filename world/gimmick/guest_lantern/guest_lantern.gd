class_name GuestLantern
extends Node3D
## A dark lantern that brings back one evening of the family who hung it (see GuestLanterns).
## Foxy lights it once the room is safe, the figures standing under `Figures` appear, say
## `memory_lines` and fade, and the lantern stays lit for good.

const UI_SOUNDS := preload("res://ui/shared/ui_sounds.gd")
const DIALOGUE_UI := preload("res://gameplay/npcs/pico/pico_tutorial_ui.gd")
const SOUND_VOLUME_DB := -8.0
const CHECK_SECONDS := 0.3
const FRAME_SECONDS := 1.0
const FRAME_FOV_SCALE := 0.9
const RELEASE_CAMERA_SECONDS := 0.7
## Long enough for Foxy's reach before she steps back.
const KINDLE_SECONDS := 0.8
const WALK_TIMEOUT_SECONDS := 2.5
const FADE_SECONDS := 1.1
## Between the last figure fading and a voice out of the mist.
const SILENCE_SECONDS := 1.6

## Set once the memory has been seen.
@export var lit_flag: StringName
## Optional. Lines of other lanterns still missing; empty means this one lights at any time.
@export var not_yet_lines: PackedStringArray
@export var memory_lines: PackedStringArray
## Optional. Said after everyone has faded, by someone who never shows.
@export var parting_lines: PackedStringArray
## Same frame as the dark art on `Visual`.
@export var lit_texture: Texture2D

var _check_left := 0.0
var _is_ready_to_light := false
var _player: Player
## The dialogue box of the scene being played. Every step of the scene stops once it is gone.
var _ui: CanvasLayer
var _rest_alphas: Dictionary[Sprite3D, float] = {}

@onready var _session: Node = get_node("/root/GameManager")
@onready var _visual := $Visual as Sprite3D
@onready var _glow := $Glow as Sprite3D
@onready var _figures := $Figures as Node3D
@onready var _foxy_mark := $FoxyMark as Marker3D
@onready var _focus := $CameraFocus as Marker3D
@onready var _interaction := $InteractionArea as NpcInteractionArea
@onready var _cue := $Cue as GimmickCue
@onready var _stage := $CutsceneStage as BossCutsceneStage


func _ready() -> void:
	for figure: Sprite3D in _figures.get_children():
		_rest_alphas[figure] = figure.modulate.a
		figure.modulate.a = 0.0
	_figures.hide()
	_glow.hide()
	_interaction.set_interaction_enabled(false)
	if _session.has_story_flag(lit_flag):
		_show_lit()
		_cue.finish()
		set_physics_process(false)
		return
	_interaction.interaction_requested.connect(_on_interaction_requested)


func _physics_process(delta: float) -> void:
	if is_instance_valid(_ui):
		if not is_instance_valid(_player) or _player.dead:
			_abandon()
		return
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_SECONDS
	_refresh_readiness()


func _refresh_readiness() -> void:
	var is_safe := MistyMonsters.is_room_quiet(get_tree())
	var ring := GimmickCue.Ring.STEP if is_safe else GimmickCue.Ring.BLOCKED
	if is_safe == _is_ready_to_light and _cue.ring == ring:
		return
	_is_ready_to_light = is_safe
	_interaction.set_interaction_enabled(is_safe)
	if is_safe:
		_cue.reset()
	else:
		_cue.block("MISTY_GUEST_LIGHT_UNSAFE")


func _on_interaction_requested(player: Player) -> void:
	if is_instance_valid(_ui) or not MistyMonsters.is_room_quiet(get_tree()):
		return
	_interaction.hide_prompt_immediately()
	_player = player
	_ui = DIALOGUE_UI.new()
	_ui.starts_with_closed_eyes = false
	add_child(_ui)
	_stage.begin(player)
	if not not_yet_lines.is_empty() and not GuestLanterns.are_all_lit(_session):
		await _speak(not_yet_lines)
		_end_scene()
		return
	_cue.finish()
	_remember()


func _remember() -> void:
	_stage.frame_camera(_focus.global_position, FRAME_FOV_SCALE, FRAME_SECONDS)
	_show_lit()
	get_node("/root/AudioManager").play_ui(UI_SOUNDS.CHARM_REVEAL, SOUND_VOLUME_DB)
	await _wait(KINDLE_SECONDS)
	if not is_instance_valid(_ui):
		return
	_stage.walk_player_to(_foxy_mark.global_position, WALK_TIMEOUT_SECONDS)
	await _stage.walk_finished
	if not is_instance_valid(_ui):
		return
	_turn_foxy()
	await _fade_figures(true)
	if not is_instance_valid(_ui):
		return
	await _speak(memory_lines)
	await _fade_figures(false)
	if not is_instance_valid(_ui):
		return
	if not parting_lines.is_empty():
		await _wait(SILENCE_SECONDS)
		if not is_instance_valid(_ui):
			return
		await _speak(parting_lines)
	_session.set_story_flag(lit_flag)
	_session.story_quests.refresh()
	_end_scene()
	set_physics_process(false)
	# Before Pico has come down there is no errand to count for.
	if lit_flag in GuestLanterns.LIT_FLAGS and _session.has_story_flag(GuestLanterns.HEARD_FLAG):
		var lit := GuestLanterns.count_lit(_session)
		_cue.announce("MISTY_GUEST_LIGHT_PROGRESS", [lit, GuestLanterns.LIT_FLAGS.size()])


func _speak(lines: PackedStringArray) -> void:
	_ui.say(lines)
	await _ui.dialogue_finished


func _fade_figures(appear: bool) -> void:
	_figures.show()
	var fade := create_tween().set_parallel()
	fade.tween_interval(FADE_SECONDS)
	for figure: Sprite3D in _rest_alphas:
		var alpha := _rest_alphas[figure] if appear else 0.0
		fade.tween_property(figure, "modulate:a", alpha, FADE_SECONDS)
	await fade.finished
	_figures.visible = appear


func _turn_foxy() -> void:
	var direction := _figures.global_position - _player.global_position
	direction.y = 0.0
	_player.last_facing_direction = direction.normalized()
	_player.play_directional_animation("idle")


func _end_scene() -> void:
	_ui.queue_free()
	_ui = null
	_stage.finish(RELEASE_CAMERA_SECONDS)
	_is_ready_to_light = false


## Foxy fell in the middle of it: the lantern is dark again and the memory still to be seen.
func _abandon() -> void:
	_end_scene()
	_figures.hide()
	_glow.hide()
	set_physics_process(false)


func _show_lit() -> void:
	_visual.texture = lit_texture
	_glow.show()


func _wait(seconds: float) -> Signal:
	return get_tree().create_timer(seconds, false).timeout
