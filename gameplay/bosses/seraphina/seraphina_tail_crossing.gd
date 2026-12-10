class_name SeraphinaTailCrossing
extends RefCounted
## Separates overlapping surfaces without changing the simulated joints.

const TAIL_SPACING := preload("res://gameplay/bosses/seraphina/seraphina_tail_spacing.gd")
const LIFT_SPEED_METERS_PER_SECOND := 1.5

var _lifts := PackedFloat32Array()


func reset() -> void:
	_lifts.clear()


func apply(
	points: PackedVector3Array, radii: PackedFloat32Array, ground_y: float,
	delta: float, separate: bool
) -> PackedVector3Array:
	if points.size() != radii.size():
		return points
	if _lifts.size() != points.size():
		_lifts.resize(points.size())
		_lifts.fill(0.0)
	var targets := points
	if separate:
		targets = TAIL_SPACING.separate_crossing_heights(points, radii, ground_y)
	var result := points.duplicate()
	for i: int in range(TAIL_SPACING.FRONT_STRAIGHT_JOINTS + 1, points.size()):
		var target_lift := maxf(0.0, targets[i].y - points[i].y)
		_lifts[i] = move_toward(
			_lifts[i], target_lift, LIFT_SPEED_METERS_PER_SECOND * maxf(delta, 0.0)
		)
		result[i].y += _lifts[i]
	return result
