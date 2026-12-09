class_name SeraphinaTelegraph
extends Node3D
## Ground warning meshes for Seraphina's S-curve lunge, whip arc, and submerge surge.

const LOCOMOTION := preload("res://gameplay/bosses/seraphina/seraphina_locomotion.gd")
const TELEGRAPH_RENDER_PRIORITY := 124
const GROUND_OFFSET_METERS := 0.055
const LUNGE_RIBBON_HALF_WIDTH_METERS := 0.72
const BOLT_LINE_HALF_WIDTH_METERS := 0.24
const SLOT_DISC_RADIUS_METERS := 0.82
const LUNGE_SAMPLES := 16
const ARC_SEGMENTS := 28
const RING_INNER_RATIO := 0.88
const RING_SEGMENTS := 36
const SLOT_SEGMENTS := 16

var _active_meshes: Array[MeshInstance3D] = []


func show_lunge_curve(
	start_pos: Vector3,
	forward_dir: Vector3,
	lateral_sign: float,
	length_meters: float,
	amplitude_meters: float,
	color: Color,
) -> void:
	clear_all()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points: Array[Vector3] = []
	for idx in range(LUNGE_SAMPLES + 1):
		var t := float(idx) / float(LUNGE_SAMPLES)
		var pt := LOCOMOTION.sample_s_curve_lunge(
			start_pos, forward_dir, lateral_sign, t, length_meters, amplitude_meters
		)
		pt.y = start_pos.y + GROUND_OFFSET_METERS
		points.append(pt)

	for idx in range(points.size() - 1):
		var a := points[idx]
		var b := points[idx + 1]
		var seg := b - a
		seg.y = 0.0
		var dir := seg.normalized() if not seg.is_zero_approx() else forward_dir
		var side := Vector3(-dir.z, 0.0, dir.x) * LUNGE_RIBBON_HALF_WIDTH_METERS
		var a_l := a - side
		var a_r := a + side
		var b_l := b - side
		var b_r := b + side
		_add_quad(st, a_l, a_r, b_r, b_l)

	_add_mesh_instance(st.commit(), color)


func show_whip_arc(
	center_pos: Vector3,
	forward_dir: Vector3,
	arc_degrees: float,
	radius_meters: float,
	color: Color,
) -> void:
	clear_all()
	var dir := Vector3(forward_dir.x, 0.0, forward_dir.z)
	if dir.is_zero_approx():
		dir = Vector3.BACK
	dir = dir.normalized()
	var base_angle := atan2(dir.x, dir.z)
	var half_arc := deg_to_rad(arc_degrees) * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var origin := Vector3(center_pos.x, center_pos.y + GROUND_OFFSET_METERS, center_pos.z)
	for idx in range(ARC_SEGMENTS):
		var t0 := float(idx) / float(ARC_SEGMENTS)
		var t1 := float(idx + 1) / float(ARC_SEGMENTS)
		var ang0 := lerpf(base_angle - half_arc, base_angle + half_arc, t0)
		var ang1 := lerpf(base_angle - half_arc, base_angle + half_arc, t1)
		var p0 := origin + Vector3(sin(ang0), 0.0, cos(ang0)) * radius_meters
		var p1 := origin + Vector3(sin(ang1), 0.0, cos(ang1)) * radius_meters
		st.set_normal(Vector3.UP)
		st.add_vertex(origin)
		st.set_normal(Vector3.UP)
		st.add_vertex(p0)
		st.set_normal(Vector3.UP)
		st.add_vertex(p1)

	_add_mesh_instance(st.commit(), color)


func show_surge_ring(
	center_pos: Vector3,
	radius_meters: float,
	progress: float,
	color: Color,
) -> void:
	clear_all()
	var clamped_progress := clampf(progress, 0.0, 1.0)
	var fill_color := Color(color.r, color.g, color.b, color.a * 0.45)
	var fill_radius := maxf(0.25, radius_meters * clamped_progress)
	_add_mesh_instance(_build_disc_mesh(fill_radius, RING_SEGMENTS), fill_color, center_pos)

	var ring_mesh := _build_ring_mesh(
		radius_meters * RING_INNER_RATIO, radius_meters, RING_SEGMENTS
	)
	var rim_color := Color(color.r, color.g, color.b, minf(0.95, color.a * 1.6))
	_add_mesh_instance(ring_mesh, rim_color, center_pos)


func show_ring_slots(
	center_pos: Vector3,
	radius_meters: float,
	slot_angles: PackedFloat32Array,
	color: Color,
	clear_existing: bool = true,
) -> void:
	if clear_existing:
		clear_all()
	var disc_mesh := _build_disc_mesh(SLOT_DISC_RADIUS_METERS, SLOT_SEGMENTS)
	for ang: float in slot_angles:
		var pos := Vector3(
			center_pos.x + cos(ang) * radius_meters,
			center_pos.y,
			center_pos.z + sin(ang) * radius_meters,
		)
		_add_mesh_instance(disc_mesh, color, pos)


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


func clear_all() -> void:
	for mesh_node: MeshInstance3D in _active_meshes:
		if is_instance_valid(mesh_node):
			mesh_node.queue_free()
	_active_meshes.clear()


func _add_mesh_instance(
	mesh: Mesh,
	color: Color,
	world_pos: Variant = null,
) -> void:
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
