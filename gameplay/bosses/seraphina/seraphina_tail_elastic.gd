class_name SeraphinaTailElastic
extends RefCounted
## Adds damped motion to the transition without moving its anchored ends.

const FIRST_JOINT := 5
const LAST_JOINT := 27
const SPRING_STIFFNESS := 36.0
const SPRING_DAMPING := 10.0
const MAX_STEP_SECONDS := 0.033
const MAX_OFFSET_METERS := 0.35
const MAX_ELASTIC_WEIGHT := 0.65
const GROUND_CLEARANCE_METERS := 0.08

var _positions := PackedVector3Array()
var _velocities := PackedVector3Array()


func reset() -> void:
	_positions.clear()
	_velocities.clear()


func apply(
	points: PackedVector3Array, radii: PackedFloat32Array, ground_y: float, delta: float
) -> PackedVector3Array:
	if points.size() <= LAST_JOINT or points.size() != radii.size():
		reset()
		return points
	var head := points[0]
	if _positions.size() != points.size():
		_positions.resize(points.size())
		_velocities.resize(points.size())
		for i: int in range(FIRST_JOINT, LAST_JOINT + 1):
			_positions[i] = points[i] - head
	var adjusted := points.duplicate()
	var step := clampf(delta, 0.0, MAX_STEP_SECONDS)
	for i: int in range(FIRST_JOINT, LAST_JOINT + 1):
		var target := points[i] - head
		var velocity := _velocities[i]
		velocity += ((target - _positions[i]) * SPRING_STIFFNESS - velocity * SPRING_DAMPING) * step
		var position := _positions[i] + velocity * step
		position = target + (position - target).limit_length(MAX_OFFSET_METERS)
		_positions[i] = position
		_velocities[i] = velocity
		var t := float(i - FIRST_JOINT + 1) / float(LAST_JOINT - FIRST_JOINT + 2)
		var weight := sin(PI * t) * MAX_ELASTIC_WEIGHT
		adjusted[i] = head + target.lerp(position, weight)
		var min_y := ground_y + radii[i] * 0.88 + GROUND_CLEARANCE_METERS
		adjusted[i].y = maxf(adjusted[i].y, min_y)
	return adjusted
