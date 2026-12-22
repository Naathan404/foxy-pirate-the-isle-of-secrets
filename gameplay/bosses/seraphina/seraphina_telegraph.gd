class_name SeraphinaTelegraph
extends Node3D
## Ground warning meshes for Seraphina's strikes and area attacks.

const TELEGRAPH_RENDER_PRIORITY := 124
const GROUND_OFFSET_METERS := 0.055
const BOLT_LINE_HALF_WIDTH_METERS := 0.24
const ARC_SEGMENTS := 28
const RING_SEGMENTS := 36
const WAVE_EDGE_METERS := 0.28
const WAVE_REACH_ALPHA := 0.16
const AREA_RIM_METERS := 0.13
const OUTLINE_SMOOTH_METERS := 1.2
const AREA_RIM_ALPHA := 0.85
const SLOT_SEGMENTS := 6
const WALL_FILL_ALPHA := 0.30
const SPOT_RING_INNER_METERS := 1.15
const SPOT_RING_OUTER_METERS := 1.55
const COBRA_RIM_OUTER_RATIO := 0.96
const COBRA_RIM_INNER_RATIO := 0.89
const COBRA_BORDER_INNER_RATIO := 0.84
const COBRA_BORDER_COLOR := Color(0.11, 0.08, 0.05, 0.88)
const COBRA_RIM_COLOR := Color(1.0, 0.82, 0.40, 0.86)

var _active_meshes: Array[MeshInstance3D] = []
var _cobra_fill: StandardMaterial3D
var _cobra_rim: StandardMaterial3D
var _sweep_fill: StandardMaterial3D


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY


func show_surge_ring(
	center_pos: Vector3,
	radius_meters: float,
	progress: float,
	color: Color,
) -> void:
	clear_all()
	var clamped_progress := clampf(progress, 0.0, 1.0)
	var shadow_radius := lerpf(radius_meters * 0.28, radius_meters * 0.88, clamped_progress)
	var shadow_color := Color(0.03, 0.05, 0.04, lerpf(0.16, 0.58, clamped_progress))
	_add_ground_fill(
		_build_disc_mesh(shadow_radius, RING_SEGMENTS),
		shadow_color,
		center_pos - Vector3(0.0, 0.01, 0.0),
	)
	var fill_color := Color(color.r, color.g, color.b, color.a * 0.45)
	var fill_radius := maxf(0.25, radius_meters * clamped_progress)
	_add_ground_fill(_build_disc_mesh(fill_radius, RING_SEGMENTS), fill_color, center_pos)

	var ring_mesh := _build_ring_mesh(
		radius_meters - WAVE_EDGE_METERS, radius_meters, RING_SEGMENTS
	)
	var rim_color := Color(color.r, color.g, color.b, minf(0.95, color.a * 1.6))
	_add_mesh_instance(ring_mesh, rim_color, center_pos)


func show_wall_slots(
	center: Vector3, radius: float, depth: float, slot_radians: float,
	angles: PackedFloat32Array, color: Color
) -> void:
	## Marks every piece of a round wall that is still about to rise.
	clear_all()
	if angles.is_empty():
		return
	var pieces: Array[PackedVector2Array] = []
	for angle: float in angles:
		var piece := PackedVector2Array()
		for step: int in range(SLOT_SEGMENTS + 1):
			var turn := angle + slot_radians * (float(step) / float(SLOT_SEGMENTS) - 0.5)
			piece.append(Vector2.from_angle(turn) * (radius + depth * 0.5))
		for step: int in range(SLOT_SEGMENTS, -1, -1):
			var turn := angle + slot_radians * (float(step) / float(SLOT_SEGMENTS) - 0.5)
			piece.append(Vector2.from_angle(turn) * (radius - depth * 0.5))
		pieces.append(piece)
	_show_area(pieces, center, color, WALL_FILL_ALPHA)


func show_bolt_lines(
	origin: Vector3,
	directions: Array[Vector3],
	length_meters: float,
	color: Color,
	clear_existing: bool = true,
) -> void:
	if clear_existing:
		clear_all()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := Vector3(origin.x, origin.y + GROUND_OFFSET_METERS, origin.z)
	for raw_dir: Vector3 in directions:
		var dir := Vector3(raw_dir.x, 0.0, raw_dir.z)
		if dir.is_zero_approx():
			continue
		dir = dir.normalized()
		var side := Vector3(-dir.z, 0.0, dir.x) * BOLT_LINE_HALF_WIDTH_METERS
		var tip := base + dir * length_meters
		_add_quad(st, base - side, base + side, tip + side, tip - side)
	_add_mesh_instance(st.commit(), color)


func show_cobra_impact(
	center: Vector3, radius: float, color: Color, wave_radius: float = 0.0
) -> void:
	clear_all()
	if wave_radius > radius:
		# The last slam also throws out a wave that hurts up to this edge.
		var reach := Color(color, WAVE_REACH_ALPHA)
		_add_ground_fill(_build_ring_mesh(radius, wave_radius, RING_SEGMENTS), reach, center)
		var edge := _build_ring_mesh(wave_radius - WAVE_EDGE_METERS, wave_radius, RING_SEGMENTS)
		_add_mesh_instance(edge, Color(color, AREA_RIM_ALPHA), center)
	_cobra_fill = _add_ground_fill(_build_disc_mesh(radius, RING_SEGMENTS), color, center)
	var border := _build_ring_mesh(radius * COBRA_BORDER_INNER_RATIO, radius, RING_SEGMENTS)
	var border_material := _add_mesh_instance(border, COBRA_BORDER_COLOR, center)
	var rim := _build_ring_mesh(
		radius * COBRA_RIM_INNER_RATIO, radius * COBRA_RIM_OUTER_RATIO, RING_SEGMENTS
	)
	_cobra_rim = _add_mesh_instance(rim, COBRA_RIM_COLOR, center)
	border_material.no_depth_test = false
	# Keep the thin danger edge readable when the descending body covers the disc.
	border_material.render_priority = TELEGRAPH_RENDER_PRIORITY + 1
	_cobra_rim.render_priority = TELEGRAPH_RENDER_PRIORITY + 2
	set_cobra_impact_progress(0.0)


func set_cobra_impact_progress(progress: float) -> void:
	if _cobra_fill == null:
		return
	var glow := smoothstep(0.0, 1.0, progress)
	var tint := _cobra_fill.albedo_color
	tint.a = lerpf(0.20, 0.42, glow)
	_cobra_fill.albedo_color = tint
	_cobra_rim.albedo_color = COBRA_RIM_COLOR.lerp(Color(1.0, 0.96, 0.75), glow)


func show_sweep(
	lines: Array[PackedVector2Array], half_width: float, color: Color, ground_y: float
) -> void:
	## Marks the area the body will cross. Merging the steps keeps the tint even.
	clear_all()
	var area: Array[PackedVector2Array] = []
	for line: PackedVector2Array in lines:
		var bands := Geometry2D.offset_polyline(
			line, half_width, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND
		)
		for band: PackedVector2Array in bands:
			if not Geometry2D.is_polygon_clockwise(band):
				_merge_area(area, band)
	area = _smooth_outline(area)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var has_surface := false
	for polygon: PackedVector2Array in area:
		for index: int in Geometry2D.triangulate_polygon(polygon):
			var point := polygon[index]
			st.add_vertex(Vector3(point.x, ground_y + GROUND_OFFSET_METERS, point.y))
			has_surface = true
	if not has_surface:
		return
	_sweep_fill = _add_ground_fill(st.commit(), color)
	_add_mesh_instance(_build_rim_mesh(area, ground_y), Color(color, AREA_RIM_ALPHA))
	set_sweep_progress(0.0)


func set_sweep_progress(progress: float) -> void:
	if _sweep_fill != null:
		_sweep_fill.albedo_color.a = lerpf(0.20, 0.52, smoothstep(0.0, 1.0, progress))


func show_spot_rings(positions: PackedVector3Array, color: Color) -> void:
	clear_all()
	if positions.is_empty():
		return
	var ring_mesh := _build_ring_mesh(
		SPOT_RING_INNER_METERS, SPOT_RING_OUTER_METERS, RING_SEGMENTS
	)
	for pos: Vector3 in positions:
		_add_mesh_instance(ring_mesh, color, pos)


func show_gaze_cone(
	origin: Vector3,
	forward_dir: Vector3,
	cone_degrees: float,
	range_meters: float,
	progress: float,
	color: Color,
) -> void:
	clear_all()
	var dir := Vector3(forward_dir.x, 0.0, forward_dir.z)
	if dir.is_zero_approx():
		dir = Vector3.BACK
	dir = dir.normalized()
	var half := deg_to_rad(cone_degrees) * 0.5
	var facing := Vector2(dir.x, dir.z).angle()
	var cone := PackedVector2Array([Vector2.ZERO])
	for step: int in range(ARC_SEGMENTS + 1):
		var turn := facing + lerpf(-half, half, float(step) / float(ARC_SEGMENTS))
		cone.append(Vector2.from_angle(turn) * range_meters)
	# The outline is the whole reach from the start. Only the tint grows until the gaze strikes.
	_show_area([cone], origin, color, lerpf(0.12, color.a, clampf(progress, 0.0, 1.0)))


func _show_area(
	area: Array[PackedVector2Array], center: Vector3, color: Color, fill_alpha: float
) -> void:
	## Every outline is counterclockwise and relative to the center.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for polygon: PackedVector2Array in area:
		for index: int in Geometry2D.triangulate_polygon(polygon):
			st.add_vertex(Vector3(polygon[index].x, 0.0, polygon[index].y))
	_add_ground_fill(st.commit(), Color(color, fill_alpha), center)
	_add_mesh_instance(
		_build_rim_mesh(area, -GROUND_OFFSET_METERS), Color(color, AREA_RIM_ALPHA), center
	)


func show_concentric_ring(
	center_pos: Vector3,
	radius_meters: float,
	band_width_meters: float,
	progress: float,
	color: Color,
	clear_existing: bool = true,
) -> void:
	if clear_existing:
		clear_all()
	var clamped := clampf(progress, 0.0, 1.0)
	var inner_r := maxf(0.15, radius_meters - band_width_meters * 0.5)
	var outer_r := maxf(inner_r + 0.25, radius_meters + band_width_meters * 0.5)
	var band_color := Color(color.r, color.g, color.b, lerpf(0.18, 0.62, clamped))
	_add_ground_fill(_build_ring_mesh(inner_r, outer_r, RING_SEGMENTS), band_color, center_pos)
	# Both edges stand exactly where the wave starts and stops hurting.
	var rim_color := Color(color, lerpf(0.55, 0.96, clamped))
	for edge: float in [inner_r, outer_r - AREA_RIM_METERS]:
		_add_mesh_instance(
			_build_ring_mesh(edge, edge + AREA_RIM_METERS, RING_SEGMENTS), rim_color, center_pos
		)


func clear_all() -> void:
	for mesh_node: MeshInstance3D in _active_meshes:
		if is_instance_valid(mesh_node):
			mesh_node.hide()
			mesh_node.queue_free()
	_active_meshes.clear()
	_cobra_fill = null
	_cobra_rim = null
	_sweep_fill = null


func _smooth_outline(area: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	## Fills the notches between two steps of a fast swing without moving the outer edge.
	var smooth: Array[PackedVector2Array] = []
	for polygon: PackedVector2Array in area:
		for wide: PackedVector2Array in Geometry2D.offset_polygon(
			polygon, OUTLINE_SMOOTH_METERS, Geometry2D.JOIN_ROUND
		):
			if Geometry2D.is_polygon_clockwise(wide):
				continue
			for closed: PackedVector2Array in Geometry2D.offset_polygon(
				wide, -OUTLINE_SMOOTH_METERS, Geometry2D.JOIN_ROUND
			):
				if not Geometry2D.is_polygon_clockwise(closed):
					smooth.append(closed)
	return smooth


func _merge_area(area: Array[PackedVector2Array], band: PackedVector2Array) -> void:
	var merged := band
	var index := 0
	while index < area.size():
		var joined := Geometry2D.merge_polygons(area[index], merged)
		var outer := joined.filter(
			func(polygon: PackedVector2Array) -> bool:
				return not Geometry2D.is_polygon_clockwise(polygon)
		)
		if outer.size() == 1:
			merged = outer[0]
			area.remove_at(index)
			index = 0
		else:
			index += 1
	area.append(merged)


func _build_rim_mesh(area: Array[PackedVector2Array], ground_y: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lift := ground_y + GROUND_OFFSET_METERS
	for polygon: PackedVector2Array in area:
		for index: int in range(polygon.size()):
			var from := polygon[index]
			var to := polygon[(index + 1) % polygon.size()]
			# Outlines run counterclockwise, so the inside lies on this side of every edge.
			var inward := (to - from).normalized().orthogonal() * -AREA_RIM_METERS
			_add_quad(
				st, Vector3(from.x, lift, from.y), Vector3(to.x, lift, to.y),
				Vector3(to.x + inward.x, lift, to.y + inward.y),
				Vector3(from.x + inward.x, lift, from.y + inward.y)
			)
	return st.commit()


func _add_ground_fill(
	mesh: Mesh, color: Color, world_pos: Variant = null
) -> StandardMaterial3D:
	## Lies on the ground, so the paint never hides Foxy or the body. Thin rims stay on top.
	var material := _add_mesh_instance(mesh, color, world_pos)
	material.no_depth_test = false
	return material


func _add_mesh_instance(
	mesh: Mesh,
	color: Color,
	world_pos: Variant = null,
) -> StandardMaterial3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = true
	mat.render_priority = TELEGRAPH_RENDER_PRIORITY
	mat.albedo_color = color
	instance.material_override = mat
	add_child(instance)
	if world_pos is Vector3:
		var pos := world_pos as Vector3
		instance.global_position = Vector3(pos.x, pos.y + GROUND_OFFSET_METERS, pos.z)
	else:
		instance.global_position = Vector3.ZERO
	_active_meshes.append(instance)
	return mat


func _add_quad(
	st: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	d: Vector3,
) -> void:
	st.set_normal(Vector3.UP)
	st.add_vertex(a)
	st.set_normal(Vector3.UP)
	st.add_vertex(b)
	st.set_normal(Vector3.UP)
	st.add_vertex(c)
	st.set_normal(Vector3.UP)
	st.add_vertex(a)
	st.set_normal(Vector3.UP)
	st.add_vertex(c)
	st.set_normal(Vector3.UP)
	st.add_vertex(d)


func _build_disc_mesh(radius_meters: float, segments: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for idx in range(segments):
		var a0 := TAU * float(idx) / float(segments)
		var a1 := TAU * float(idx + 1) / float(segments)
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3.ZERO)
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(cos(a0), 0.0, sin(a0)) * radius_meters)
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(cos(a1), 0.0, sin(a1)) * radius_meters)
	return st.commit()


func _build_ring_mesh(inner_radius: float, outer_radius: float, segments: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for idx in range(segments):
		var a0 := TAU * float(idx) / float(segments)
		var a1 := TAU * float(idx + 1) / float(segments)
		var i0 := Vector3(cos(a0), 0.0, sin(a0)) * inner_radius
		var i1 := Vector3(cos(a1), 0.0, sin(a1)) * inner_radius
		var o0 := Vector3(cos(a0), 0.0, sin(a0)) * outer_radius
		var o1 := Vector3(cos(a1), 0.0, sin(a1)) * outer_radius
		_add_quad(st, i0, o0, o1, i1)
	return st.commit()
