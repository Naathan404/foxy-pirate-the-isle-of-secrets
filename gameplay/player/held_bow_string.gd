extends MeshInstance3D
## String and nocked arrow of the bow Foxy holds, drawn in Spine node space.

const HELD_WEAPON_DEPTH := preload("res://gameplay/player/held_weapon_depth.gdshader")
const RELEASE_PROGRESS := 0.5
## Normalized points of the bow art where the string is tied.
const TOP_KNOT := Vector2(0.82, 0.04)
const BOTTOM_KNOT := Vector2(0.08, 0.94)
const GRIP_POINT := Vector2(0.53, 0.55)
const STRING_COLOR := Color(0.97, 0.92, 0.74)
const STORM_COLOR := Color(0.55, 0.93, 1.0)
const INK_COLOR := Color(0.13, 0.07, 0.09)
const SHAFT_COLOR := Color(0.62, 0.4, 0.22)
const HEAD_COLOR := Color(0.8, 0.9, 0.93)
const FEATHER_COLOR := Color(0.8, 0.2, 0.2)
## Sizes in Spine units.
const STRING_WIDTH := 9.0
const ARROW_LENGTH := 265.0
const SHAFT_WIDTH := 11.0
const HEAD_LENGTH := 42.0
const HEAD_WIDTH := 34.0
const FEATHER_LENGTH := 46.0
const FEATHER_WIDTH := 32.0
const OUTLINE := 9.0
const TWANG_UNITS := 34.0
const TWANG_RADIANS_PER_SECOND := 95.0
const TWANG_DECAY_PER_SECOND := 13.0
## Over both arms, still behind the head.
const ARROW_DEPTH := 0.135
## The next arrow is nocked as the drawing hand comes back to the string.
const NOCK_PROGRESS := 0.12

var _geometry := ImmediateMesh.new()
var _material := ShaderMaterial.new()
var _since_release: float = INF


func _init() -> void:
	name = "BowString"
	mesh = _geometry
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_material.shader = HELD_WEAPON_DEPTH
	material_override = _material
	hide()


func set_ground_height(height: float) -> void:
	_material.set_shader_parameter("ground_height", height)


func tick(delta: float, released: bool) -> void:
	if not released:
		_since_release = INF
	elif is_inf(_since_release):
		_since_release = 0.0
	else:
		_since_release += delta


func draw(
	bow: Sprite3D, image_point: Callable, hand: Vector3, progress: float, storm: bool, unit: float
) -> void:
	var top: Vector3 = image_point.call(TOP_KNOT)
	var bottom: Vector3 = image_point.call(BOTTOM_KNOT)
	var rest := (top + bottom) * 0.5
	var grip: Vector3 = image_point.call(GRIP_POINT)
	var along := (top - bottom).normalized()
	var forward := along.cross(Vector3.BACK).normalized()
	if forward.dot(grip - rest) < 0.0:
		forward = -forward
	var drawn := progress < RELEASE_PROGRESS
	var nock := rest
	if drawn:
		nock = hand
	elif not is_inf(_since_release):
		var ring := exp(-_since_release * TWANG_DECAY_PER_SECOND)
		nock += forward * cos(_since_release * TWANG_RADIANS_PER_SECOND) * TWANG_UNITS * unit * ring
	top.z = ARROW_DEPTH
	bottom.z = ARROW_DEPTH
	nock.z = ARROW_DEPTH
	grip.z = ARROW_DEPTH
	_geometry.clear_surfaces()
	_geometry.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var alpha := bow.modulate.a
	var string_color := Color(STORM_COLOR if storm else STRING_COLOR, alpha)
	_line(top, nock, STRING_WIDTH * unit, string_color)
	_line(nock, bottom, STRING_WIDTH * unit, string_color)
	if drawn and progress > 0.0:
		var shown := smoothstep(0.0, NOCK_PROGRESS, progress) * alpha
		_arrow(nock, (grip - nock).normalized(), unit, shown, storm)
	_geometry.surface_end()


func _arrow(nock: Vector3, forward: Vector3, unit: float, alpha: float, storm: bool) -> void:
	var lift := Vector3.BACK * unit
	var ink := Color(INK_COLOR, alpha)
	var tip := nock + forward * ARROW_LENGTH * unit
	var neck := tip - forward * HEAD_LENGTH * unit
	var feather_end := nock + forward * FEATHER_LENGTH * unit
	var edge := forward * OUTLINE * unit
	_line(nock, neck, (SHAFT_WIDTH + OUTLINE) * unit, ink)
	_point(neck - edge, tip + edge * 2.0, (HEAD_WIDTH + OUTLINE * 2.0) * unit, ink)
	_line(nock - edge * 0.5, feather_end + edge * 0.5, (FEATHER_WIDTH + OUTLINE) * unit, ink)
	var feather := Color(STORM_COLOR if storm else FEATHER_COLOR, alpha)
	_line(nock + lift, feather_end + lift, FEATHER_WIDTH * unit, feather)
	_line(nock + lift * 2.0, neck + lift * 2.0, SHAFT_WIDTH * unit, Color(SHAFT_COLOR, alpha))
	var head := Color(STORM_COLOR if storm else HEAD_COLOR, alpha)
	_point(neck + lift * 2.0, tip + lift * 2.0, HEAD_WIDTH * unit, head)


func _line(from: Vector3, to: Vector3, width: float, color: Color) -> void:
	var side := (to - from).cross(Vector3.BACK).normalized() * width * 0.5
	_triangle(from - side, from + side, to + side, color)
	_triangle(from - side, to + side, to - side, color)


func _point(from: Vector3, to: Vector3, width: float, color: Color) -> void:
	var side := (to - from).cross(Vector3.BACK).normalized() * width * 0.5
	_triangle(from - side, from + side, to, color)


func _triangle(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	for vertex: Vector3 in [a, b, c]:
		_geometry.surface_set_color(color.srgb_to_linear())
		_geometry.surface_add_vertex(vertex)
