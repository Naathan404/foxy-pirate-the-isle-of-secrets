class_name MistyRestBench
extends Node3D
## A park bench (Misty room 01). Interact to sit: Foxy sits cross-legged on it, as by a campfire,
## and the camera pulls back over `view_point` so the whole park shows. Sitting `rest_seconds`
## grants a rest once per visit: `rest_multiplier` times faster for `rest_duration_seconds`.
## Any move, dash, attack or interact gets her up.

const STAND_ACTIONS: Array[StringName] = [
	&"up",
	&"down",
	&"left",
	&"right",
	&"dash",
	&"normal_attack",
	&"interact",
]
const VIEW_DISTANCE_SCALE := 1.7
const CAMERA_BLEND_SECONDS := 1.2
const REST_COLOR := Color(0.65, 1.0, 0.77)
const RESTED_TEXT := "Rested: %d%% faster for %d seconds"
## Input pressed on the frame she sits must not stand her straight back up.
const SIT_GRACE_SECONDS := 0.3

@export var view_point := Vector3.ZERO
@export_range(0.5, 10.0, 0.5, "suffix:s") var rest_seconds: float = 3.0
@export_range(5.0, 300.0, 5.0, "suffix:s") var rest_duration_seconds: float = 60.0
@export_range(1.0, 1.5, 0.01) var rest_multiplier: float = 1.1

var _player: Player
var _seated := 0.0
var _rested := false

@onready var _area: Node = $InteractionArea
@onready var _cue := $Cue as GimmickCue
## What Foxy sits on. Solid only meanwhile, and well in front of the stone: her art leans back
## with the camera, so any closer the backrest would cut through her head.
@onready var _seat := $Seat as StaticBody3D
@onready var _seat_shape := $Seat/CollisionShape3D as CollisionShape3D


func _ready() -> void:
	_area.interaction_requested.connect(_sit)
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
	_cue.finish()
	_area.call("set_interaction_enabled", false)
	_area.call("hide_prompt_immediately")
	player.blocked = true
	_seat_shape.disabled = false
	var standing_height := player.global_position.y - global_position.y
	player.global_position = _seat.global_position + Vector3.UP * standing_height
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	player.last_facing_direction = Vector3.BACK
	player.performance.sit_down(false)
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
		_cue.dial(_seated / rest_seconds, REST_COLOR)
	if not _rested and _seated >= rest_seconds:
		_rested = true
		_cue.finish()
		_player.apply_rest(rest_duration_seconds, rest_multiplier)
		var percent := roundi((rest_multiplier - 1.0) * 100.0)
		_cue.announce(RESTED_TEXT, [percent, roundi(rest_duration_seconds)])
	if _seated < SIT_GRACE_SECONDS:
		return
	for action: StringName in STAND_ACTIONS:
		if Input.is_action_just_pressed(action):
			_stand()
			return


func _stand() -> void:
	if _rested:
		_cue.finish()
	else:
		_cue.reset()
	set_process(false)
	# She drops the short way to the ground in front.
	_seat_shape.disabled = true
	if is_instance_valid(_player):
		_player.blocked = false
		if not _player.dead:
			_player.performance.stand_up()
		var camera := _player.camera as BoundedFollowCamera3D
		if camera != null:
			camera.end_area_framing(self, CAMERA_BLEND_SECONDS)
	_player = null
	_area.call("set_interaction_enabled", true)
