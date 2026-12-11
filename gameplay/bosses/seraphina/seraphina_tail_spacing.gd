class_name SeraphinaTailSpacing
extends RefCounted
## Gently separates distant joints without forbidding intentional tail crossings.

const MIN_DISTANCE_SQUARED := 0.000001
const STRAIGHTEN_GROUND_CLEARANCE_METERS := 0.08
const FRONT_LIFT_JOINTS := 24
const FRONT_LIFT_METERS := 0.35
const FRONT_STRAIGHT_JOINTS := 4
const FRONT_STRAIGHT_STEP_METERS := 0.12
const FRONT_STRAIGHT_BLEND_JOINTS := 24
const FRONT_ANCHOR_FOLLOW_RATIO := 0.55
const FRONT_LANDING_LEAN := 0.35
const FRONT_EXTRA_HEIGHT_METERS := 0.65
const FRONT_CURVE_HANDLE_METERS := 0.8
const FRONT_TANGENT_SAMPLE_JOINTS := 6
const CROSSING_NEIGHBOR_EXCLUSION := 24
const CROSSING_SAMPLE_STEP := 4
const CROSSING_LIFT_MAX_METERS := 0.85
const CROSSING_HEIGHT_TIE_METERS := 0.15
const CROSSING_BLEND_JOINTS := 20


static func separate_crossing_heights(
	points: PackedVector3Array, radii: PackedFloat32Array, ground_y: float
) -> PackedVector3Array:
	if points.size() < CROSSING_NEIGHBOR_EXCLUSION + 2 or points.size() != radii.size():
		return points
	var lifts := PackedFloat32Array()
	lifts.resize(points.size())
	for i: int in range(1, points.size() - CROSSING_NEIGHBOR_EXCLUSION, CROSSING_SAMPLE_STEP):
		for j: int in range(i + CROSSING_NEIGHBOR_EXCLUSION, points.size(), CROSSING_SAMPLE_STEP):
			var delta := points[i] - points[j]
			var horizontal_squared := delta.x * delta.x + delta.z * delta.z
			var clearance := radii[i] + radii[j]
			if horizontal_squared >= clearance * clearance:
				continue
			var vertical_clearance := sqrt(clearance * clearance - horizontal_squared)
			if absf(delta.y) >= vertical_clearance:
				continue
			var upper := j if delta.y < -CROSSING_HEIGHT_TIE_METERS else i
			var lower := i if upper == j else j
			var lift := points[lower].y + vertical_clearance - points[upper].y
			var max_lift := maxf(
				0.0, ground_y + radii[upper] + CROSSING_LIFT_MAX_METERS - points[upper].y
			)
			lifts[upper] = maxf(lifts[upper], minf(lift, max_lift))
	var adjusted := points.duplicate()
	for i: int in range(1, points.size()):
		var lift := 0.0
		for j: int in range(maxi(1, i - CROSSING_BLEND_JOINTS),
				mini(points.size(), i + CROSSING_BLEND_JOINTS + 1)):
			var weight := 1.0 - smoothstep(
				0.0, float(CROSSING_BLEND_JOINTS + 1), float(absi(i - j))
			)
			lift = maxf(lift, lifts[j] * weight)
		var max_lift := maxf(0.0, ground_y + radii[i] + CROSSING_LIFT_MAX_METERS - points[i].y)
		adjusted[i].y += minf(lift, max_lift)
	return adjusted


static func lift_tail_front(
	points: PackedVector3Array, radii: PackedFloat32Array, ground_y: float
) -> PackedVector3Array:
	if points.size() != radii.size():
		return points
	var adjusted := points.duplicate()
	for i: int in range(mini(points.size(), FRONT_LIFT_JOINTS)):
		var progress := float(i) / float(FRONT_LIFT_JOINTS)
		var lift := FRONT_LIFT_METERS * (1.0 - smoothstep(0.0, 1.0, progress))
		var min_y := ground_y + radii[i] * 0.88 + STRAIGHTEN_GROUND_CLEARANCE_METERS + lift
		adjusted[i].y = maxf(points[i].y, min_y)
	return adjusted


static func align_tail_front(
	points: PackedVector3Array, radii: PackedFloat32Array, ground_y: float,
	facing: Vector3, landing_progress: float, preserve_body_motion: bool = false,
) -> PackedVector3Array:
	if points.size() <= FRONT_STRAIGHT_JOINTS or points.size() != radii.size():
		return points
	var adjusted := points.duplicate()
	var dir := Vector3(facing.x, 0.0, facing.z).normalized()
	var lean := sin(clampf(landing_progress, 0.0, 1.0) * PI) * FRONT_LANDING_LEAN
	var axis := (Vector3.UP + dir * lean).normalized()
	var min_y := (
		ground_y + radii[FRONT_STRAIGHT_JOINTS] * 0.88 + STRAIGHTEN_GROUND_CLEARANCE_METERS
		+ FRONT_STRAIGHT_JOINTS * FRONT_STRAIGHT_STEP_METERS * axis.y
		+ FRONT_EXTRA_HEIGHT_METERS
	)
	var head := points[0]
	head.y = maxf(head.y, min_y)
	for i: int in range(FRONT_STRAIGHT_JOINTS + 1):
		adjusted[i] = head - axis * (float(i) * FRONT_STRAIGHT_STEP_METERS)
	if preserve_body_motion:
		var shift := adjusted[FRONT_STRAIGHT_JOINTS] - points[FRONT_STRAIGHT_JOINTS]
		var blend_end := mini(points.size(), FRONT_STRAIGHT_JOINTS + FRONT_STRAIGHT_BLEND_JOINTS + 1)
		for i: int in range(FRONT_STRAIGHT_JOINTS + 1, blend_end):
			var progress := float(i - FRONT_STRAIGHT_JOINTS) / float(FRONT_STRAIGHT_BLEND_JOINTS)
			var weight := 1.0 - smoothstep(0.0, 1.0, progress)
			adjusted[i] += shift * weight * FRONT_ANCHOR_FOLLOW_RATIO
		return adjusted
	var end := mini(points.size() - 1, FRONT_STRAIGHT_JOINTS + FRONT_STRAIGHT_BLEND_JOINTS)
	var start := adjusted[FRONT_STRAIGHT_JOINTS]
	var base := points[end]
	var tangent_idx := mini(points.size() - 1, end + FRONT_TANGENT_SAMPLE_JOINTS)
	var tail_dir := points[tangent_idx] - base
	if tail_dir.length_squared() < MIN_DISTANCE_SQUARED:
		tail_dir = -dir if not dir.is_zero_approx() else Vector3.BACK
	tail_dir = tail_dir.normalized()
	var start_handle := start - axis * FRONT_CURVE_HANDLE_METERS
	var base_handle := base - tail_dir * FRONT_CURVE_HANDLE_METERS
	start_handle.y = maxf(start_handle.y, ground_y + STRAIGHTEN_GROUND_CLEARANCE_METERS)
	base_handle.y = maxf(base_handle.y, ground_y + STRAIGHTEN_GROUND_CLEARANCE_METERS)
	for i: int in range(FRONT_STRAIGHT_JOINTS + 1, end):
		var t := float(i - FRONT_STRAIGHT_JOINTS) / float(end - FRONT_STRAIGHT_JOINTS)
		var inverse := 1.0 - t
		adjusted[i] = (
			start * (inverse * inverse * inverse)
			+ start_handle * (3.0 * inverse * inverse * t)
			+ base_handle * (3.0 * inverse * t * t)
			+ base * (t * t * t)
		)
	return adjusted


