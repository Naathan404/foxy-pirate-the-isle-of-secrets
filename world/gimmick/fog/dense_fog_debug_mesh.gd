extends RefCounted
## Builds editor and in-game debug wireframes for DenseFogZone bounds and reveal range.

const REVEAL_RING_SEGMENTS := 32


static func build(
	size: Vector2,
	fog_height: float,
	bounds_color: Color,
	reveal_color: Color,
	show_reveal_ring: bool,
	reveal_local_center: Vector3,
	reveal_radius: float
) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var half := size * 0.5
	var top_y := maxf(0.1, fog_height)

	var bounds_vertices := PackedVector3Array()
	var b0 := Vector3(-half.x, 0.05, -half.y)
	var b1 := Vector3(half.x, 0.05, -half.y)
	var b2 := Vector3(half.x, 0.05, half.y)
	var b3 := Vector3(-half.x, 0.05, half.y)
	var t0 := Vector3(-half.x, top_y, -half.y)
	var t1 := Vector3(half.x, top_y, -half.y)
	var t2 := Vector3(half.x, top_y, half.y)
	var t3 := Vector3(-half.x, top_y, half.y)

	for pair: Array in [
		[b0, b1],
		[b1, b2],
		[b2, b3],
		[b3, b0],
		[t0, t1],
		[t1, t2],
		[t2, t3],
		[t3, t0],
		[b0, t0],
		[b1, t1],
		[b2, t2],
		[b3, t3],
	]:
		bounds_vertices.append(pair[0])
		bounds_vertices.append(pair[1])

	_add_line_surface(mesh, bounds_vertices, bounds_color)

	if show_reveal_ring and reveal_radius > 0.05:
		var ring_vertices := PackedVector3Array()
		var y := clampf(reveal_local_center.y, 0.08, top_y)
		for index in range(REVEAL_RING_SEGMENTS):
			var a0 := TAU * float(index) / float(REVEAL_RING_SEGMENTS)
			var a1 := TAU * float(index + 1) / float(REVEAL_RING_SEGMENTS)
			ring_vertices.append(
				Vector3(
					reveal_local_center.x + cos(a0) * reveal_radius,
					y,
					reveal_local_center.z + sin(a0) * reveal_radius
				)
			)
			ring_vertices.append(
				Vector3(
					reveal_local_center.x + cos(a1) * reveal_radius,
					y,
					reveal_local_center.z + sin(a1) * reveal_radius
				)
			)
		_add_line_surface(mesh, ring_vertices, reveal_color)

	return mesh


static func _add_line_surface(mesh: ArrayMesh, vertices: PackedVector3Array, color: Color) -> void:
	if vertices.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.no_depth_test = true
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
	mesh.surface_set_material(mesh.get_surface_count() - 1, material)
