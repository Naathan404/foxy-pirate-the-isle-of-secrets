class_name SeraphinaTailCurve
extends RefCounted
## Samples the spine along a path without expanding the distance between joints.

const EPSILON_METERS := 0.00001


static func segment_scale(index: int, count: int, taper_start: float, tip_scale: float) -> float:
	var fraction := float(index) / float(count - 1)
	if fraction < taper_start:
		return lerpf(1.10, 0.90, fraction / taper_start)
	return lerpf(0.90, tip_scale, (fraction - taper_start) / (1.0 - taper_start))


static func sample_path(
	path: PackedVector3Array, count: int, spacing: float
) -> PackedVector3Array:
	if path.is_empty() or count <= 0 or spacing <= 0.0:
		return PackedVector3Array()
	var result := PackedVector3Array()
	result.resize(count)
	result[0] = path[0]
	var current := path[0]
	var path_index := 0
	var last_direction := Vector3.BACK
	for i: int in range(1, count):
		var remaining := spacing
		while remaining > EPSILON_METERS and path_index + 1 < path.size():
			var offset := path[path_index + 1] - current
			var length := offset.length()
			if length <= EPSILON_METERS:
				current = path[path_index + 1]
				path_index += 1
				continue
			last_direction = offset / length
			if length <= remaining:
				current = path[path_index + 1]
				path_index += 1
				remaining -= length
			else:
				current += last_direction * remaining
				remaining = 0.0
		if remaining > EPSILON_METERS:
			current += last_direction * remaining
		result[i] = current
	return result


static func build_open_coil_points(
	center: Vector3, base_yaw: float, count: int, step_meters: float, min_r: float,
	ring_gap_meters: float, stack_lift: float, direction_sign: float, seg_offset: int,
	segment_count: int, spacing: float, ground_height: Callable
) -> PackedVector3Array:
	var sparse_count := ceili(float(count + 1) * 0.5)
	var sparse_points := PackedVector3Array()
	sparse_points.resize(sparse_count)
	var b := ring_gap_meters / TAU
	var theta := 0.0
	var denom := float(maxi(sparse_count - 1, 1))
	for k: int in range(sparse_count):
		var t := float(k) / denom
		var lift := stack_lift * (1.0 - clampf(t * 2.0, 0.0, 1.0))
		var min_y: float = ground_height.call(
			clampi(seg_offset + k * 2, 0, segment_count - 1), center.y
		)
		if seg_offset == 0 and k == 0:
			sparse_points[k] = Vector3(
				center.x + sin(base_yaw) * 0.25, min_y + lift, center.z + cos(base_yaw) * 0.25
			)
		elif seg_offset == 0 and k == 1:
			var ang1 := base_yaw + 0.68 * direction_sign
			sparse_points[k] = Vector3(
				center.x + sin(ang1) * 0.85, min_y + lift, center.z + cos(ang1) * 0.85
			)
			theta = 0.95
		else:
			var r := min_r + b * (theta - (0.95 if seg_offset == 0 else 0.0))
			var ang := base_yaw + theta * direction_sign
			sparse_points[k] = Vector3(
				center.x + sin(ang) * r, min_y + lift, center.z + cos(ang) * r
			)
			theta += step_meters / maxf(r, min_r)
	return sample_path(sparse_points, count, spacing)
