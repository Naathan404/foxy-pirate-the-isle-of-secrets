class_name BeachGull
extends Node3D
## One seagull feeding on the sand: it idles, pecks, turns and hops until something startles it,
## then flies off and frees itself. Purely decorative: no collision, no gameplay groups.

enum State { IDLE, EATING, STARTLED, FLEEING }

const IDLE_CLIP := "idle"
const EAT_START_CLIP := "eat_start"
const EAT_CLIP := "eat"
const FLEE_CLIP := "fly_away"
## `fly_away` leaves the ground at its `takeoff` event and is over at its `gone` event.
const TAKEOFF_SECONDS := 0.56
const GONE_SECONDS := 3.1
const FADE_START_SECONDS := 2.35
const MIX_SECONDS := 0.18
const IDLE_SECONDS := Vector2(1.2, 4.0)
const EAT_LOOPS := Vector2i(1, 3)
const EAT_LOOP_SECONDS := 1.8
const EAT_CHANCE := 0.55
const HOP_CHANCE := 0.25
const HOP_SECONDS := 0.26
const HOP_DISTANCE_METERS := 0.45
const HOP_HEIGHT_METERS := 0.14
const FLEE_SPEED_METERS := 8.5
const FLEE_CLIMB_METERS := 4.5
const FLEE_ACCELERATION := 1.6
## How much of the escape goes towards or away from the camera; the art is a side view.
const FLEE_DEPTH_SHARE := 0.55
const TIME_SCALE := Vector2(0.9, 1.15)

var _spine: Node3D
var _size := 1.0
var _facing := 1.0
var _state := State.IDLE
var _seconds_left := 0.0
var _time_scale := 1.0
var _flee_elapsed := 0.0
var _flee_direction := Vector3.RIGHT
var _threat := Vector3.ZERO
var _hop_from := Vector3.ZERO
var _hop_to := Vector3.ZERO
var _hop_elapsed := HOP_SECONDS
## Returns the sand point below a position, or null where a gull cannot stand.
var _ground_at: Callable


func setup(skeleton_data: Resource, pixel_size: float, size: float, ground_at: Callable) -> void:
	_size = size
	_ground_at = ground_at
	_facing = 1.0 if randf() < 0.5 else -1.0
	_time_scale = randf_range(TIME_SCALE.x, TIME_SCALE.y)
	_spine = ClassDB.instantiate("SpineSprite3D") as Node3D
	_spine.set("skeleton_data_res", skeleton_data)
	_spine.set("pixel_size", pixel_size)
	# Double-sided, as for the enemies, so the artwork casts its own shadow.
	_spine.set("shadow_casting", 2)
	_spine.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_spine)
	SpineGroundDepth.apply_to(_spine)
	var entry: Variant = _play(IDLE_CLIP, true)
	# A flock must not breathe in step.
	entry.set_track_time(randf() * 2.0)
	_seconds_left = randf_range(0.2, IDLE_SECONDS.y)


func is_fleeing() -> bool:
	return _state == State.STARTLED or _state == State.FLEEING


## Takes off away from `threat` after `delay_seconds`, so a flock leaves as a wave.
func startle(threat: Vector3, delay_seconds: float) -> void:
	if is_fleeing():
		return
	_state = State.STARTLED
	_threat = threat
	_seconds_left = delay_seconds


func _process(delta: float) -> void:
	_seconds_left -= delta
	match _state:
		State.IDLE, State.EATING:
			_update_hop(delta)
			if _seconds_left <= 0.0:
				_choose_next_action()
		State.STARTLED:
			if _seconds_left <= 0.0:
				_take_off()
		State.FLEEING:
			_update_flight(delta)
	_face_camera()


func _choose_next_action() -> void:
	if _state == State.EATING:
		_rest()
		return
	var roll := randf()
	if roll < EAT_CHANCE:
		_state = State.EATING
		_play(EAT_START_CLIP, false)
		_spine.get_animation_state().add_animation(EAT_CLIP, 0.0, true, 0)
		_seconds_left = randi_range(EAT_LOOPS.x, EAT_LOOPS.y) * EAT_LOOP_SECONDS / _time_scale
		return
	if roll < EAT_CHANCE + HOP_CHANCE:
		_start_hop()
	else:
		_facing = -_facing
	_seconds_left = randf_range(IDLE_SECONDS.x, IDLE_SECONDS.y)


func _rest() -> void:
	_state = State.IDLE
	_play(IDLE_CLIP, true)
	_seconds_left = randf_range(IDLE_SECONDS.x, IDLE_SECONDS.y)


func _start_hop() -> void:
	var step := _screen_right() * _facing * HOP_DISTANCE_METERS
	var landing: Variant = _ground_at.call(global_position + step)
	if landing == null:
		_facing = -_facing
		return
	_hop_from = global_position
	_hop_to = landing
	_hop_elapsed = 0.0


func _update_hop(delta: float) -> void:
	if _hop_elapsed >= HOP_SECONDS:
		return
	_hop_elapsed = minf(HOP_SECONDS, _hop_elapsed + delta)
	var progress := _hop_elapsed / HOP_SECONDS
	var lift := Vector3.UP * sin(progress * PI) * HOP_HEIGHT_METERS
	global_position = _hop_from.lerp(_hop_to, progress) + lift


func _take_off() -> void:
	_state = State.FLEEING
	_flee_elapsed = 0.0
	var away := global_position - _threat
	away.y = 0.0
	away = away.normalized() if not away.is_zero_approx() else Vector3.RIGHT
	var side := away.dot(_screen_right())
	_facing = 1.0 if side >= 0.0 else -1.0
	var depth := away - _screen_right() * side
	_flee_direction = (_screen_right() * _facing + depth * FLEE_DEPTH_SHARE).normalized()
	_play(FLEE_CLIP, false)


func _update_flight(delta: float) -> void:
	_flee_elapsed += delta * _time_scale
	var airborne := _flee_elapsed - TAKEOFF_SECONDS
	if airborne > 0.0:
		var thrust := minf(1.0, airborne * FLEE_ACCELERATION)
		var velocity := _flee_direction * FLEE_SPEED_METERS + Vector3.UP * FLEE_CLIMB_METERS
		global_position += velocity * thrust * thrust * delta
	if _flee_elapsed > FADE_START_SECONDS:
		var alpha := 1.0 - inverse_lerp(FADE_START_SECONDS, GONE_SECONDS, _flee_elapsed)
		_spine.get_skeleton().set_color(Color(1, 1, 1, clampf(alpha, 0.0, 1.0)))
	if _flee_elapsed >= GONE_SECONDS:
		queue_free()


func _play(clip: String, loop: bool) -> Variant:
	var entry: Variant = _spine.get_animation_state().set_animation(clip, loop, 0)
	entry.set_mix_duration(MIX_SECONDS)
	entry.set_time_scale(_time_scale)
	return entry


## The artwork faces right; it turns to the camera like a billboard and mirrors to face left.
func _face_camera() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var facing := camera.global_basis.orthonormalized()
	_spine.global_basis = facing * Basis.from_scale(Vector3(_facing * _size, _size, _size))


func _screen_right() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	return camera.global_basis.x.normalized() if camera != null else Vector3.RIGHT
