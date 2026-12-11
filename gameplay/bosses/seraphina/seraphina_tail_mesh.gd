class_name SeraphinaTailMesh
extends RefCounted
## Builds the continuous tube from the tail's animated world-space joints.

const BODY_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_body_scale.gdshader")
const OUTLINE_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_tail_outline.gdshader")
const RADIAL_SEGMENTS := 10
const EPSILON_SQUARED := 0.000001
const CURVE_MAX_OFFSET_RADIUS_RATIO := 0.2
const CROSSING_SHADER_SEGMENTS := 24


static func create_material(strength: float, color: Color, pulse_speed: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = BODY_SHADER
	var outline := ShaderMaterial.new()
	outline.shader = OUTLINE_SHADER
	material.next_pass = outline
	material.set_shader_parameter(&"phase_glow_strength", strength)
	material.set_shader_parameter(&"vein_color", color)
	material.set_shader_parameter(&"pulse_speed", pulse_speed)
	return material


static func update(
	mesh: ArrayMesh,
	points: PackedVector3Array,
	radii: PackedFloat32Array,
	visible_ceiling: float,
	hidden: bool,
	material: ShaderMaterial = null,
) -> void:
	mesh.clear_surfaces()
	if hidden or points.size() < 2 or points.size() != radii.size():
		if is_instance_valid(material):
			material.set_shader_parameter(&"crossing_segment_count", 0)
		return
	var curve := _interpolate_curve(points, radii)
	points = curve[0]
	radii = curve[1]
	if is_instance_valid(material):
		_update_crossing_segments(material, points, radii)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var progress_uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var ring_size := RADIAL_SEGMENTS + 1
	var previous_normal := Vector3.ZERO
	var distance := 0.0
	for i: int in range(points.size()):
		var before := points[maxi(i - 1, 0)]
		var after := points[mini(i + 1, points.size() - 1)]
		var tangent := (after - before).normalized()
		if tangent.length_squared() < EPSILON_SQUARED:
			tangent = Vector3.FORWARD
		var normal := previous_normal - tangent * previous_normal.dot(tangent)
		if normal.length_squared() < EPSILON_SQUARED:
			var reference := Vector3.UP if absf(tangent.y) < 0.9 else Vector3.RIGHT
			normal = reference - tangent * reference.dot(tangent)
		normal = normal.normalized()
		var binormal := tangent.cross(normal).normalized()
		previous_normal = normal
		if i > 0:
			distance += points[i].distance_to(points[i - 1])
		for side: int in range(ring_size):
			var angle := TAU * float(side) / float(RADIAL_SEGMENTS)
			var radial := normal * cos(angle) + binormal * sin(angle)
			vertices.append(points[i] + radial * radii[i])
			normals.append(radial)
			uvs.append(Vector2(float(side) / float(RADIAL_SEGMENTS), distance))
			progress_uvs.append(Vector2(float(i) / float(points.size() - 1), 0.0))
		if i == 0 or points[i].y > visible_ceiling or points[i - 1].y > visible_ceiling:
			continue
		for side: int in range(RADIAL_SEGMENTS):
			var a := (i - 1) * ring_size + side
			var b := i * ring_size + side
			indices.append(a)
			indices.append(b)
			indices.append(a + 1)
			indices.append(a + 1)
			indices.append(b)
			indices.append(b + 1)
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


static func _interpolate_curve(
	points: PackedVector3Array, radii: PackedFloat32Array
) -> Array:
	var curved_points := PackedVector3Array()
	var curved_radii := PackedFloat32Array()
	for i: int in range(points.size() - 1):
		var start := points[i]
		var end := points[i + 1]
		var previous := points[maxi(i - 1, 0)]
		var following := points[mini(i + 2, points.size() - 1)]
		var midpoint := start.lerp(end, 0.5)
		var curve_midpoint := start.cubic_interpolate(end, previous, following, 0.5)
		var max_offset := minf(radii[i], radii[i + 1]) * CURVE_MAX_OFFSET_RADIUS_RATIO
		curve_midpoint = midpoint + (curve_midpoint - midpoint).limit_length(max_offset)
		curve_midpoint.y = clampf(curve_midpoint.y, minf(start.y, end.y), maxf(start.y, end.y))
		curved_points.append(start)
		curved_points.append(curve_midpoint)
		curved_radii.append(radii[i])
		curved_radii.append(lerpf(radii[i], radii[i + 1], 0.5))
	curved_points.append(points[points.size() - 1])
	curved_radii.append(radii[radii.size() - 1])
	return [curved_points, curved_radii]


