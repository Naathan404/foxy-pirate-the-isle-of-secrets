extends MeshInstance3D
## Burning smear behind the head of a swung staff, drawn in Spine node space.

const SMEAR_SHADER: Shader = preload("res://gameplay/weapons/weapon_smear.gdshader")
const CORE_COLOR := Color(1.0, 0.93, 0.5)
const TINT := Color(1.0, 0.5, 0.08)
const EDGE_COLOR := Color(0.75, 0.13, 0.02)
const LIFE_SECONDS := 0.16
const MAX_POINTS := 24
## Share of the staff, from its head toward the grip, that the smear covers.
const REACH_SHARE := 0.55
const OUTER_SHARE := 1.22
## Fast swings cover a wide angle per frame; the arc between two samples is filled in.
const MAX_STEP_RADIANS := 0.12
const MIN_STEP_RADIANS := 0.01

var _geometry := ImmediateMesh.new()
var _points: Array[Dictionary] = []


func _init() -> void:
	name = "SwingTrail"
	mesh = _geometry
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var material := ShaderMaterial.new()
	material.shader = SMEAR_SHADER
	material.set_shader_parameter("core_color", CORE_COLOR)
	material.set_shader_parameter("tint", TINT)
	material.set_shader_parameter("edge_color", EDGE_COLOR)
	material_override = material


func clear() -> void:
	_points.clear()
	_geometry.clear_surfaces()


func _process(delta: float) -> void:
	if _points.is_empty():
		return
	for point in _points:
		point.age += delta
	while not _points.is_empty() and float(_points[0].age) > LIFE_SECONDS:
		_points.pop_front()
	_rebuild()


func follow(tip: Vector3, grip: Vector3, swinging: bool) -> void:
	if not swinging:
		return
	var arm := tip - grip
	if not _points.is_empty():
		var last: Dictionary = _points.back()
		var from: Vector3 = last.tip - last.grip
		var turn := from.angle_to(arm)
		if turn < MIN_STEP_RADIANS:
			return
		var steps := ceili(turn / MAX_STEP_RADIANS)
		for step in range(1, steps):
			var share := float(step) / steps
			var at: Vector3 = (last.grip as Vector3).lerp(grip, share)
			var age := float(last.age) * (1.0 - share)
			_add(at + from.slerp(arm, share), at, age)
	_add(tip, grip, 0.0)
	while _points.size() > MAX_POINTS:
		_points.pop_front()


func _add(tip: Vector3, grip: Vector3, age: float) -> void:
	_points.append({"tip": tip, "grip": grip, "age": age})


func _rebuild() -> void:
	_geometry.clear_surfaces()
	if _points.size() < 2:
		return
	_geometry.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for index in _points.size():
		var point := _points[index]
		var along := float(index) / (_points.size() - 1)
		var fresh := 1.0 - float(point.age) / LIFE_SECONDS
		var arm: Vector3 = point.tip - point.grip
		var outer: Vector3 = point.grip + arm * OUTER_SHARE
		var inner: Vector3 = outer - arm * REACH_SHARE * lerpf(0.25, 1.0, along)
		for edge in 2:
			_geometry.surface_set_color(Color(1.0, 1.0, 1.0, fresh))
			_geometry.surface_set_uv(Vector2(along, float(edge)))
			_geometry.surface_add_vertex(outer if edge == 0 else inner)
	_geometry.surface_end()
