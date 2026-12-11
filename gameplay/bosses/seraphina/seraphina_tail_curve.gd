class_name SeraphinaTailCurve
extends RefCounted
## Samples the spine along a path without expanding the distance between joints.

const EPSILON_METERS := 0.00001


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
