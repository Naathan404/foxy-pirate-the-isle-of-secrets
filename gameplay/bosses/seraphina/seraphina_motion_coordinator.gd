class_name SeraphinaMotionCoordinator
extends RefCounted
## Coordinates patrol steering and the continuous movement of neighboring tail joints.

const LOCOMOTION := preload("res://gameplay/bosses/seraphina/seraphina_locomotion.gd")
const LINK_SAMPLE_RADIUS := 6
const NEIGHBOR_LINK_WEIGHT := 0.75
const BODY_RESPONSE_PER_SECOND := 5.0
const HEAD_RECOVERY_PER_SECOND := 2.5
const CHAIN_LENGTH_WARNING_RATIO := 1.04
const CHAIN_LENGTH_STOP_RATIO := 1.12

var _body_velocities := PackedVector3Array()
var _head_speed_ratio := 1.0


func reset() -> void:
	reset_body()
	_head_speed_ratio = 1.0


func reset_body() -> void:
	_body_velocities.clear()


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


func neighbor_link_ratio(points: PackedVector3Array, index: int, spacing: float) -> float:
	var local := points[index].distance_to(points[index - 1]) / maxf(spacing, 0.001)
	var weighted_sum := 0.0
	var total_weight := 0.0
	for i: int in range(maxi(1, index - LINK_SAMPLE_RADIUS),
			mini(points.size(), index + LINK_SAMPLE_RADIUS + 1)):
		var weight := float(LINK_SAMPLE_RADIUS + 1 - absi(i - index))
		weighted_sum += points[i].distance_to(points[i - 1]) / maxf(spacing, 0.001) * weight
		total_weight += weight
	return lerpf(local, weighted_sum / total_weight, NEIGHBOR_LINK_WEIGHT)


func smooth_body_drive(index: int, desired_velocity: Vector3, delta: float) -> Vector3:
	var blend := 1.0 - exp(-BODY_RESPONSE_PER_SECOND * maxf(delta, 0.0))
	_body_velocities[index] = _body_velocities[index].lerp(desired_velocity, blend)
	return _body_velocities[index]
