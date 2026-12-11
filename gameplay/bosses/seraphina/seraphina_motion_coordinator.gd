class_name SeraphinaMotionCoordinator
extends RefCounted
## Coordinates patrol steering and the continuous movement of neighboring tail joints.

const LOCOMOTION := preload("res://gameplay/bosses/seraphina/seraphina_locomotion.gd")
const LOOP_FLIP := preload("res://gameplay/bosses/seraphina/seraphina_tail_loop_flip.gd")
const BODY_RESPONSE_PER_SECOND := 5.0
const HEAD_RECOVERY_PER_SECOND := 2.5
const CHAIN_LENGTH_WARNING_RATIO := 1.04
const CHAIN_LENGTH_STOP_RATIO := 1.12
const FRONT_LINK_WARNING_RATIO := 1.08
const FRONT_LINK_STOP_RATIO := 1.35
const FRONT_LINK_SAMPLE_COUNT := 18
const STRAIGHT_SCAN_INTERVAL_SECONDS := 0.4
const STRAIGHT_WINDOW_STEP_JOINTS := 8
const STRAIGHT_CHORD_RATIO := 0.96
const STRAIGHT_WAVE_HOLD_SECONDS := 2.5
const STRAIGHT_WAVE_FADE_PER_SECOND := 2.0
const RECOVERY_SCAN_INTERVAL_SECONDS := 0.25
const RECOVERY_RESPONSE_PER_SECOND := 1.5
const RECOVERY_WINDOW_STEP_JOINTS := 8
const RECOVERY_FOLDED_CHORD_RATIO := 0.35
const RECOVERY_CLEAR_CHORD_RATIO := 0.7
const RECOVERY_COMPRESSED_LINK_RATIO := 0.7
const RECOVERY_ENTER_PRESSURE := 0.25
const RECOVERY_RELEASE_CHORD_RATIO := 0.78
const RECOVERY_HOLD_STRENGTH := 1.0

var _body_velocities := PackedVector3Array()
var _head_speed_ratio := 1.0
var _loop_flip := LOOP_FLIP.new()
var _straight_start := -1
var _straight_end := -1
var _straight_hold := 0.0
var _straight_strength := 0.0
var _straight_scan_wait := 0.0
var _recovery_scan_wait := 0.0
var _recovery_target := 0.0
var _recovery_strength := 0.0
var _recovering := false


func reset() -> void:
	reset_body()
	_head_speed_ratio = 1.0


func reset_body() -> void:
	_body_velocities.clear()
	_loop_flip.reset()
	_straight_start = -1
	_straight_end = -1
	_straight_hold = 0.0
	_straight_strength = 0.0
	_straight_scan_wait = 0.0
	_recovery_scan_wait = 0.0
	_recovery_target = 0.0
	_recovery_strength = 0.0
	_recovering = false


func coordinate_head(
	boss_pos: Vector3, desired_velocity: Vector3, heading: Vector3, tail_direction: Vector3,
	points: PackedVector3Array, spacing: float, delta: float
) -> Vector3:
	var desired := LOCOMOTION.steer_away_from_crowded_tail(boss_pos, desired_velocity, points)
	var speed := Vector2(desired.x, desired.z).length()
	var next_heading := LOCOMOTION.steer_patrol_heading(heading, desired, tail_direction, speed, delta)
	var wanted_ratio := LOCOMOTION.patrol_body_speed_ratio(points, next_heading, desired, spacing)
	if points.size() > 1 and spacing > 0.0:
		var length := 0.0
		for i: int in range(1, points.size()):
			length += points[i].distance_to(points[i - 1])
		var reference_length := spacing * float(points.size() - 1)
		var length_ratio := length / reference_length
		var length_speed := 1.0 - smoothstep(
			CHAIN_LENGTH_WARNING_RATIO, CHAIN_LENGTH_STOP_RATIO, length_ratio
		)
		wanted_ratio = minf(wanted_ratio, length_speed)
		for i: int in range(5, mini(points.size(), FRONT_LINK_SAMPLE_COUNT)):
			var link_ratio := points[i].distance_to(points[i - 1]) / spacing
			var link_speed := 1.0 - smoothstep(
				FRONT_LINK_WARNING_RATIO, FRONT_LINK_STOP_RATIO, link_ratio
			)
			wanted_ratio = minf(wanted_ratio, link_speed)
	if wanted_ratio < _head_speed_ratio:
		_head_speed_ratio = wanted_ratio
	else:
		var blend := 1.0 - exp(-HEAD_RECOVERY_PER_SECOND * maxf(delta, 0.0))
		_head_speed_ratio = lerpf(_head_speed_ratio, wanted_ratio, blend)
	return next_heading * speed * _head_speed_ratio


func prepare_body(count: int) -> void:
	if _body_velocities.size() != count:
		_body_velocities.resize(count)
		_body_velocities.fill(Vector3.ZERO)


func smooth_body_drive(index: int, desired_velocity: Vector3, delta: float) -> Vector3:
	var blend := 1.0 - exp(-BODY_RESPONSE_PER_SECOND * maxf(delta, 0.0))
	_body_velocities[index] = _body_velocities[index].lerp(desired_velocity, blend)
	return _body_velocities[index]


func prepare_recovery(points: PackedVector3Array, spacing: float, delta: float) -> void:
	_recovery_scan_wait -= delta
	if _recovery_scan_wait <= 0.0 and spacing > 0.0:
		_recovery_scan_wait = RECOVERY_SCAN_INTERVAL_SECONDS
		_recovery_target = 0.0
		var lowest_ratio := 1.0
		var compression := 0.0
		var distances := PackedFloat32Array()
		distances.resize(points.size())
		for i: int in range(1, points.size()):
			var link := points[i].distance_to(points[i - 1])
			distances[i] = distances[i - 1] + link
			if i > 5:
				compression = maxf(
					compression, 1.0 - smoothstep(
						0.0, RECOVERY_COMPRESSED_LINK_RATIO, link / spacing
					)
				)
		for span: int in [24, 40, 56]:
			for first: int in range(5, points.size() - span, RECOVERY_WINDOW_STEP_JOINTS):
				var last := first + span
				var length := distances[last] - distances[first]
				if length <= 0.0001:
					continue
				var ratio := points[first].distance_to(points[last]) / length
				lowest_ratio = minf(lowest_ratio, ratio)
				var pressure := 1.0 - smoothstep(
					RECOVERY_FOLDED_CHORD_RATIO, RECOVERY_CLEAR_CHORD_RATIO, ratio
				)
				_recovery_target = maxf(_recovery_target, pressure)
		_recovery_target = maxf(_recovery_target, compression)
		if _recovery_target >= RECOVERY_ENTER_PRESSURE:
			_recovering = true
		elif lowest_ratio >= RECOVERY_RELEASE_CHORD_RATIO and compression < RECOVERY_ENTER_PRESSURE:
			_recovering = false
		if _recovering:
			_recovery_target = maxf(_recovery_target, RECOVERY_HOLD_STRENGTH)
	_recovery_strength = move_toward(
		_recovery_strength, _recovery_target, RECOVERY_RESPONSE_PER_SECOND * maxf(delta, 0.0)
	)


func recovery_strength() -> float:
	return _recovery_strength


func lift_crossed_loop(points: PackedVector3Array, delta: float) -> PackedVector3Array:
	return _loop_flip.advance(points, delta)


func prepare_straight_wave(points: PackedVector3Array, delta: float) -> void:
	if _straight_hold > 0.0:
		_straight_hold = maxf(0.0, _straight_hold - delta)
		_straight_strength = move_toward(_straight_strength, 1.0, STRAIGHT_WAVE_FADE_PER_SECOND * delta)
		return
	_straight_strength = move_toward(_straight_strength, 0.0, STRAIGHT_WAVE_FADE_PER_SECOND * delta)
	if _straight_strength > 0.0:
		return
	_straight_scan_wait -= delta
	if _straight_scan_wait > 0.0 or points.size() < 6:
		return
	_straight_scan_wait = STRAIGHT_SCAN_INTERVAL_SECONDS
	var lengths := PackedFloat32Array()
	lengths.resize(points.size())
	for i: int in range(1, points.size()):
		lengths[i] = lengths[i - 1] + points[i].distance_to(points[i - 1])
	var max_span := floori(float(points.size() - 1) * 0.5)
	var min_span := ceili(float(points.size() - 1) / 3.0)
	for span: int in [max_span, min_span]:
		for first: int in range(5, points.size() - span, STRAIGHT_WINDOW_STEP_JOINTS):
			var last := first + span
			var path_length := lengths[last] - lengths[first]
			if path_length <= 0.0001:
				continue
			if points[first].distance_to(points[last]) / path_length >= STRAIGHT_CHORD_RATIO:
				_straight_start = first
				_straight_end = last
				_straight_hold = STRAIGHT_WAVE_HOLD_SECONDS
				return


func straight_motion_strength() -> float:
	return _straight_strength
