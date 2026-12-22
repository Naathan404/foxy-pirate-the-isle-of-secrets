class_name SeraphinaTailMesh
extends RefCounted
## Builds the continuous tube from the tail's animated world-space joints.

const BODY_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_body_scale.gdshader")
const OUTLINE_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_tail_outline.gdshader")
const RADIAL_SEGMENTS := 10
const EPSILON_SQUARED := 0.000001
const CROSSING_SHADER_SEGMENTS := 24
const BELLY_SETTLE_PER_JOINT := 0.15
const WAIST_BLEND_METERS := 1.65
const WAIST_RADIUS_RATIO := 0.48
# Fills the opening at the bottom of the tunic.
const HEM_RADIUS_RATIO := 0.52
const NO_HEM := -100.0

# The triangles of a tube only depend on how many rings it has, so they are built once per size.
static var _tube_indices: Dictionary[int, PackedInt32Array] = {}
static var _side_directions := PackedVector2Array()


static func create_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = BODY_SHADER
	var outline := ShaderMaterial.new()
	outline.shader = OUTLINE_SHADER
	material.next_pass = outline
	return material


static func update(
	mesh: ArrayMesh,
	points: PackedVector3Array,
	radii: PackedFloat32Array,
	visible_ceiling: float,
	hidden: bool,
	material: ShaderMaterial = null,
	waist_taper: float = 0.0,
	waist: PackedVector3Array = PackedVector3Array(),
) -> void:
	## `waist` runs from the hem of the tunic to just before the first joint.
	mesh.clear_surfaces()
	if hidden or points.size() < 2 or points.size() != radii.size():
		if is_instance_valid(material):
			material.set_shader_parameter(&"crossing_segment_count", 0)
		return
	if is_instance_valid(material):
		_update_crossing_segments(material, points, radii)
	var line := waist + points
	var first := waist.size()
	var frames := _frames(line, first)
	var backs := _back_directions(line)
	var distances := PackedFloat32Array()
	distances.resize(line.size())
	for i: int in range(first + 1, line.size()):
		distances[i] = distances[i - 1] + line[i].distance_to(line[i - 1])
	for i: int in range(first - 1, -1, -1):
		distances[i] = distances[i + 1] - line[i].distance_to(line[i + 1])
	if is_instance_valid(material):
		material.set_shader_parameter(&"hem_distance", distances[0] if first > 0 else NO_HEM)
	var ring_size := RADIAL_SEGMENTS + 1
	var vertices := PackedVector3Array()
	vertices.resize(line.size() * ring_size)
	var normals := PackedVector3Array()
	normals.resize(vertices.size())
	var uvs := PackedVector2Array()
	uvs.resize(vertices.size())
	var progress_uvs := PackedVector2Array()
	progress_uvs.resize(vertices.size())
	var sides := _sides()
	var vertex := 0
	var cut := false
	for i: int in range(line.size()):
		var joint := maxi(i - first, 0)
		var waist_blend := 1.0 - smoothstep(0.0, WAIST_BLEND_METERS, maxf(0.0, distances[i]))
		var ratio := lerpf(1.0, WAIST_RADIUS_RATIO, waist_taper * waist_blend)
		if i < first:
			ratio = lerpf(HEM_RADIUS_RATIO, ratio, smoothstep(0.0, float(first), float(i)))
		var normal := frames[i * 2]
		var binormal := frames[i * 2 + 1]
		var progress := float(joint) / float(points.size() - 1)
		var center := line[i]
		var radius := radii[joint] * ratio
		var back := backs[i]
		var distance := distances[i]
		cut = cut or center.y > visible_ceiling
		for side: int in range(ring_size):
			var direction := sides[side]
			var radial := normal * direction.x + binormal * direction.y
			vertices[vertex] = center + radial * radius
			normals[vertex] = radial
			uvs[vertex] = Vector2(float(side) / float(RADIAL_SEGMENTS), distance)
			progress_uvs[vertex] = Vector2(progress, radial.dot(back))
			vertex += 1
	var indices := (
		_build_indices(line, first > 0, visible_ceiling) if cut else _whole_tube(line, first > 0)
	)
	if indices.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = progress_uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


static func _sides() -> PackedVector2Array:
	if _side_directions.is_empty():
		for side: int in range(RADIAL_SEGMENTS + 1):
			_side_directions.append(Vector2.from_angle(TAU * float(side) / float(RADIAL_SEGMENTS)))
	return _side_directions


static func _whole_tube(line: PackedVector3Array, closed: bool) -> PackedInt32Array:
	var key := line.size() * (1 if closed else -1)
	if not _tube_indices.has(key):
		_tube_indices[key] = _build_indices(line, closed, INF)
	return _tube_indices[key]


static func _build_indices(
	line: PackedVector3Array, closed: bool, visible_ceiling: float
) -> PackedInt32Array:
	var indices := PackedInt32Array()
	var ring_size := RADIAL_SEGMENTS + 1
	for i: int in range(1, line.size()):
		if line[i].y > visible_ceiling or line[i - 1].y > visible_ceiling:
			continue
		for side: int in range(RADIAL_SEGMENTS):
			var a := (i - 1) * ring_size + side
			var b := i * ring_size + side
			indices.append_array([a, b, a + 1, a + 1, b, b + 1])
	if closed and line[0].y <= visible_ceiling:
		# Closes the tube inside the tunic, so nobody looks into a hollow snake.
		for side: int in range(1, RADIAL_SEGMENTS - 1):
			indices.append_array([0, side, side + 1])
	return indices


static func _frames(line: PackedVector3Array, first: int) -> PackedVector3Array:
	## Two directions across the body per ring. They are carried on from the first joint to both
	## ends, so the scales never turn about the body when the waist bends.
	var frames := PackedVector3Array()
	frames.resize(line.size() * 2)
	var start_normal := Vector3.ZERO
	for order: Array in [range(first, line.size()), range(first - 1, -1, -1)]:
		var previous := start_normal
		for i: int in order:
			var tangent := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
			if tangent.length_squared() < EPSILON_SQUARED:
				tangent = Vector3.FORWARD
			var normal := previous - tangent * previous.dot(tangent)
			if normal.length_squared() < EPSILON_SQUARED:
				var reference := Vector3.UP if absf(tangent.y) < 0.9 else Vector3.RIGHT
				normal = reference - tangent * reference.dot(tangent)
			previous = normal.normalized()
			if i == first:
				start_normal = previous
			frames[i * 2] = previous
			frames[i * 2 + 1] = tangent.cross(previous).normalized()
	return frames


static func _back_directions(points: PackedVector3Array) -> PackedVector3Array:
	## Which way the back of the snake points at each joint. It is carried from the tail to the
	## head, so a raised neck shows its belly to the front instead of turning about itself.
	var backs := PackedVector3Array()
	backs.resize(points.size())
	var back := Vector3.UP
	for i: int in range(points.size() - 1, -1, -1):
		var tangent := (points[maxi(i - 1, 0)] - points[mini(i + 1, points.size() - 1)]).normalized()
		# A lying part rests on its belly. It rolls there over several joints, never at one.
		back = back.lerp(Vector3.UP, BELLY_SETTLE_PER_JOINT * (1.0 - absf(tangent.y)))
		back = (back - tangent * back.dot(tangent)).normalized()
		if back.is_zero_approx():
			back = Vector3.UP
		backs[i] = back
	return backs


static func _update_crossing_segments(
	material: ShaderMaterial, points: PackedVector3Array, radii: PackedFloat32Array
) -> void:
	var starts := PackedVector4Array()
	var ends := PackedVector4Array()
	var count := mini(CROSSING_SHADER_SEGMENTS, points.size() - 1)
	for i: int in range(count):
		var start_idx := int(float(i) * float(points.size() - 1) / float(count))
		var end_idx := int(float(i + 1) * float(points.size() - 1) / float(count))
		var start := points[start_idx]
		var end := points[end_idx]
		starts.append(Vector4(start.x, start.y, start.z, radii[start_idx]))
		ends.append(Vector4(end.x, end.y, end.z, radii[end_idx]))
	material.set_shader_parameter(&"crossing_start", starts)
	material.set_shader_parameter(&"crossing_end", ends)
	material.set_shader_parameter(&"crossing_segment_count", count)
