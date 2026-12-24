class_name MistyRestBench
extends Node3D
## A park bench (Misty room 01). Interact to sit: Foxy sits still and the camera pulls back over
## `view_point` so the whole park shows. Sitting `rest_seconds` grants a rest once per visit:
## `rest_multiplier` times faster for `rest_duration_seconds`. Any move, dash, attack or
## interact gets her up.

const STAND_ACTIONS: Array[StringName] = [
	&"up", &"down", &"left", &"right", &"dash", &"normal_attack", &"interact",
]
const SEAT_OFFSET := Vector3(0.0, 0.0, 0.35)
const VIEW_DISTANCE_SCALE := 1.7
const CAMERA_BLEND_SECONDS := 1.2
const NOTE_SECONDS := 3.0
const NOTE_HEIGHT_METERS := 2.6
const NOTE_FONT_SIZE := 44
const NOTE_PIXEL_SIZE := 0.012
## Input pressed on the frame she sits must not stand her straight back up.
const SIT_GRACE_SECONDS := 0.3

@export var view_point := Vector3.ZERO
@export_range(0.5, 10.0, 0.5, "suffix:s") var rest_seconds: float = 3.0
@export_range(5.0, 300.0, 5.0, "suffix:s") var rest_duration_seconds: float = 60.0
@export_range(1.0, 1.5, 0.01) var rest_multiplier: float = 1.1

var _player: Player
var _seated := 0.0
var _rested := false
var _rest_hint: Label3D

@onready var _area: Node = $InteractionArea


func _ready() -> void:
	_area.interaction_requested.connect(_sit)
	_rest_hint = Label3D.new()
	_rest_hint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rest_hint.no_depth_test = true
	_rest_hint.font_size = NOTE_FONT_SIZE
	_rest_hint.pixel_size = NOTE_PIXEL_SIZE
	_rest_hint.outline_size = 10
	_rest_hint.position.y = NOTE_HEIGHT_METERS
	_rest_hint.hide()
	add_child(_rest_hint)
	set_process(false)


func is_seated() -> bool:
	return _player != null


func has_rested() -> bool:
	return _rested


func _sit(player: Player) -> void:
	if _player != null or player.dead:
		return
	_player = player
	_seated = 0.0
	_rest_hint.visible = not _rested
	_area.call("set_interaction_enabled", false)
	_area.call("hide_prompt_immediately")
	player.blocked = true
	player.global_position = global_position + global_basis * SEAT_OFFSET
	var camera := player.camera as BoundedFollowCamera3D
	if camera != null:
		camera.begin_area_framing(self, view_point, VIEW_DISTANCE_SCALE, CAMERA_BLEND_SECONDS)
	set_process(true)


func _process(delta: float) -> void:
	if not is_instance_valid(_player) or _player.dead:
		_stand()
		return
	_seated += delta
	if not _rested:
		_rest_hint.text = tr(&"MISTY_01_RESTING") % ceili(maxf(0.0, rest_seconds - _seated))
	if not _rested and _seated >= rest_seconds:
		_rested = true
		_rest_hint.hide()
		_player.apply_rest(rest_duration_seconds, rest_multiplier)
		_show_note()
	if _seated < SIT_GRACE_SECONDS:
		return
	for action: StringName in STAND_ACTIONS:
		if Input.is_action_just_pressed(action):
			_stand()
			return


func _stand() -> void:
	_rest_hint.hide()
	set_process(false)
	if is_instance_valid(_player):
		_player.blocked = false
		var camera := _player.camera as BoundedFollowCamera3D
		if camera != null:
			camera.end_area_framing(self, CAMERA_BLEND_SECONDS)
	_player = null
	_area.call("set_interaction_enabled", true)


func _show_note() -> void:
	var note := Label3D.new()
	var percent := roundi((rest_multiplier - 1.0) * 100.0)
	note.text = tr("Rested: %d%% faster for %d seconds") % [percent, roundi(rest_duration_seconds)]
	note.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	note.no_depth_test = true
	note.modulate = Color(0.65, 1, 0.77)
	note.font_size = NOTE_FONT_SIZE
	note.pixel_size = NOTE_PIXEL_SIZE
	note.outline_size = 10
	note.position = Vector3(0.0, NOTE_HEIGHT_METERS, 0.0)
	add_child(note)
	var fade := create_tween()
	fade.tween_interval(NOTE_SECONDS)
	fade.tween_property(note, "modulate:a", 0.0, 0.5)
	fade.tween_callback(note.queue_free)
