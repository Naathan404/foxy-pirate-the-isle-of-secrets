class_name SeraphinaTailBend
extends RefCounted
## Relaxes the simulated joints together, spreading sharp bends along the chain.

const FIRST_FREE_JOINT := 5
const JOINTS_PER_RIGHT_ANGLE := 64
const MAX_CHANGE_METERS_PER_SECOND := 1.8
const MAX_STEP_SECONDS := 0.05
const GROUND_CLEARANCE_METERS := 0.08
const EPSILON_SQUARED := 0.000001


static func relax(
	points: PackedVector3Array, radii: PackedFloat32Array, ground_y: float, delta: float
) -> PackedVector3Array:
	if points.size() != radii.size() or points.size() <= FIRST_FREE_JOINT + 1:
		return points
	var step := clampf(delta, 0.0, MAX_STEP_SECONDS)
	var max_angle := PI * 0.5 / float(JOINTS_PER_RIGHT_ANGLE)
	var min_dot := cos(max_angle)
	var corrections := PackedVector3Array()
	corrections.resize(points.size())
	for i: int in range(FIRST_FREE_JOINT, points.size() - 1):
		var incoming := points[i] - points[i - 1]
		var outgoing := points[i + 1] - points[i]
		if incoming.length_squared() < EPSILON_SQUARED or outgoing.length_squared() < EPSILON_SQUARED:
			continue
		var direction_dot := clampf(incoming.normalized().dot(outgoing.normalized()), -1.0, 1.0)
		if direction_dot >= min_dot:
			continue
		var angle := acos(direction_dot)
		var strength := (angle - max_angle) / angle
		var correction := ((points[i - 1] + points[i + 1]) * 0.5 - points[i]) * strength
		corrections[i] += correction
		if i > FIRST_FREE_JOINT:
			corrections[i - 1] -= correction * 0.5
		corrections[i + 1] -= correction * 0.5
	var result := points.duplicate()
	for i: int in range(FIRST_FREE_JOINT, points.size()):
		result[i] += corrections[i].limit_length(MAX_CHANGE_METERS_PER_SECOND * step)
		result[i].y = maxf(result[i].y, ground_y + radii[i] * 0.88 + GROUND_CLEARANCE_METERS)
	return result
