class_name BlubberbeardWhirlwindVisual
extends RefCounted
## Solid anchor and linked chain, with a tapered ribbon following the actual sweep.

const MAX_CHAIN_LINKS := 64
const LINK_PITCH_METERS := 0.24
const LINK_OUTER_RADIUS := 0.16
const LINK_INNER_RADIUS := 0.115
const METAL_COLOR := Color(0.22, 0.28, 0.34)
const EDGE_COLOR := Color(0.52, 0.65, 0.72)
const TRAIL_COLOR := Color(0.58, 0.76, 1.0, 0.65)
const TRAIL_ANGLE_RADIANS := 1.65
const TRAIL_SEGMENTS := 32
const TRAIL_WIDTH_METERS := 0.7
const ANCHOR_RING_OFFSET := Vector3(-1.15, 0.0, 0.0)


static func create_chain() -> MultiMeshInstance3D:
	var link := TorusMesh.new()
	link.inner_radius = LINK_INNER_RADIUS
	link.outer_radius = LINK_OUTER_RADIUS
	link.rings = 12
	link.ring_segments = 6
	link.material = _metal(EDGE_COLOR)
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = link
	instances.instance_count = MAX_CHAIN_LINKS
	instances.visible_instance_count = 1
	instances.set_instance_transform(0, Transform3D.IDENTITY)
	var chain := MultiMeshInstance3D.new()
	chain.multimesh = instances
	chain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return chain


static func attach_chain(chain: MultiMeshInstance3D, hand: Vector3, ring: Vector3) -> void:
	var span := ring - hand
	if span.is_zero_approx():
		chain.multimesh.visible_instance_count = 0
		return
	var along := span.normalized()
	var across := along.cross(Vector3.UP).normalized()
	if across.is_zero_approx():
		across = Vector3.RIGHT
	var frame := Basis(along, across.cross(along), across)
	var links := clampi(int(ceil(span.length() / LINK_PITCH_METERS)), 2, MAX_CHAIN_LINKS)
	chain.global_transform = Transform3D(Basis.IDENTITY, hand)
	chain.multimesh.visible_instance_count = links
	for index in links:
		var t := float(index) / float(links - 1)
		var basis := frame.rotated(along, PI * 0.5 * float(index % 2))
		basis = basis.scaled_local(Vector3(1.3, 1.0, 1.0))
		chain.multimesh.set_instance_transform(index, Transform3D(basis, span * t))


static func create_anchor() -> Node3D:
	var anchor := Node3D.new()
	anchor.name = "SpinningAnchorHead"
	var metal := _metal(METAL_COLOR)
	var edge := _metal(EDGE_COLOR)
	_bar(anchor, Vector3(-0.95, 0, 0), Vector3(0.8, 0, 0), 0.16, metal)
	_bar(anchor, Vector3(-0.55, 0, -0.55), Vector3(-0.55, 0, 0.55), 0.12, edge)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.18
	torus.outer_radius = 0.3
	torus.rings = 16
	torus.ring_segments = 6
	ring.mesh = torus
	ring.material_override = edge
	ring.position = ANCHOR_RING_OFFSET
	anchor.add_child(ring)
	for side in [-1.0, 1.0]:
		var points: Array[Vector3] = [
			Vector3(0.8, 0, 0),
			Vector3(0.7, 0, 0.5 * side),
			Vector3(0.4, 0, 0.85 * side),
			Vector3(0, 0, side),
			Vector3(-0.35, 0, 0.8 * side),
		]
		for index in range(points.size() - 1):
			_bar(anchor, points[index], points[index + 1], 0.15, metal, index == points.size() - 2)
	return anchor


static func create_trail(reach: float) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for segment in TRAIL_SEGMENTS:
		for corner in [0, 1, 2, 2, 1, 3]:
			var t := float(segment + (corner >> 1)) / float(TRAIL_SEGMENTS)
			var angle := t * TRAIL_ANGLE_RADIANS
			var edge := float(corner % 2)
			var radius := reach - TRAIL_WIDTH_METERS * edge
			var color := TRAIL_COLOR
			color.a *= pow(1.0 - t, 1.6) * (1.0 - edge * 0.7)
			surface.set_color(color)
			surface.set_normal(Vector3.UP)
			surface.add_vertex(Vector3(cos(angle) * radius, 0.0, sin(angle) * radius))
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.no_depth_test = false
	var trail := MeshInstance3D.new()
	trail.name = "WhirlwindSweepTrail"
	trail.mesh = surface.commit()
	trail.material_override = material
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return trail


static func _metal(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.6
	material.roughness = 0.35
	return material


static func _bar(
	parent: Node3D,
	from: Vector3,
	to: Vector3,
	radius: float,
	material: Material,
	pointed: bool = false
) -> void:
	var segment := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0 if pointed else radius
	mesh.bottom_radius = radius
	mesh.height = from.distance_to(to)
	mesh.radial_segments = 8
	segment.mesh = mesh
	segment.material_override = material
	var up := (to - from).normalized()
	var right := Vector3.UP.cross(up).normalized()
	segment.transform = Transform3D(Basis(right, up, right.cross(up)), (from + to) * 0.5)
	parent.add_child(segment)
