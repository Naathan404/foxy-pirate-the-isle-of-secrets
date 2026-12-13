extends Node3D
## One dagger contact: flash star, cut line and flying sparks, plus a ground ring and dust for
## heavy hits and kills. Everything is rebuilt into one mesh, so no particle shader has to compile
## in the middle of a fight. Visual only.

const LIFETIME_SECONDS := 0.42
## Spine enemies give every slot its own render priority; the burst must sort after all of them.
const DRAW_OVER_PRIORITY := 100
const FLASH_HOLD_SECONDS := 0.045
const FLASH_FADE_SECONDS := 0.1
const FLASH_RADIUS_METERS := 0.62
const FLASH_CORE_RATIO := 0.4
const FLASH_SPIKES := 4
const FLASH_SPIKE_WIDTH_RATIO := 0.09
const CUT_SECONDS := 0.16
const CUT_HALF_LENGTH_METERS := 1.15
const CUT_HALF_WIDTH_METERS := 0.07
const CUT_MIN_TILT_RADIANS := 0.45
const CUT_MAX_TILT_RADIANS := 0.8
const HEAVY_SIZE_SCALE := 1.5

const SPARK_COUNT := 11
const HEAVY_SPARK_COUNT := 22
const KILL_BONUS_SPARKS := 12
const SPARK_SECONDS := Vector2(0.18, 0.34)
const SPARK_SPEED := Vector2(4.0, 10.5)
const SPARK_HALF_WIDTH_METERS := 0.052
const SPARK_STREAK_SECONDS := 0.055
const SPARK_DRAG := 7.0
const SPARK_GRAVITY := 11.0
const SPARK_FORWARD_BIAS := 1.15

const RING_SECONDS := 0.3
const RING_RADIUS_METERS := Vector2(0.35, 2.3)
const RING_WIDTH_METERS := 0.34
const RING_SEGMENTS := 36
const DUST_COUNT := 9
const DUST_SECONDS := 0.4
const DUST_SPEED_METERS := 3.2
const DUST_RADIUS_METERS := Vector2(0.16, 0.42)
const DUST_RISE_METERS := 0.35
const DUST_COLOR := Color(0.86, 0.78, 0.63, 0.55)
const GROUND_LIFT_METERS := 0.06
const DISC_SEGMENTS := 10
const HOT_COLOR := Color(1.0, 0.97, 0.88)
const WARMUP_COLOR := Color(1.0, 0.8, 0.4)

## Shared so the first hit of a fight does not create and compile new materials.
static var _glow_material: StandardMaterial3D
static var _dust_material: StandardMaterial3D

var _color := WARMUP_COLOR
var _direction := Vector3.FORWARD
var _strength := 1.0
var _heavy := false
var _ground_offset := -1.0
var _age := 0.0
var _cut_angle := CUT_MIN_TILT_RADIANS
var _spark_velocities: Array[Vector3] = []
var _spark_seconds: PackedFloat32Array = []
var _dust_directions: Array[Vector3] = []
var _mesh := ImmediateMesh.new()
var _right := Vector3.RIGHT
var _up := Vector3.UP
var _view := Vector3.BACK


## `ground_y` is the world height of the floor under the hit; `heavy` adds the ring and dust.
func setup(
	at: Vector3,
	direction: Vector3,
	color: Color,
	heavy: bool,
	killed: bool,
	strength: float,
	ground_y: float
) -> void:
	_color = color
	_direction = direction.normalized() if not direction.is_zero_approx() else Vector3.FORWARD
	_heavy = heavy or killed
	_strength = strength
	_ground_offset = ground_y - at.y + GROUND_LIFT_METERS
	position = at
	_cut_angle = randf_range(CUT_MIN_TILT_RADIANS, CUT_MAX_TILT_RADIANS)
	if randf() < 0.5:
		_cut_angle = -_cut_angle
	var count := HEAVY_SPARK_COUNT if heavy else SPARK_COUNT
	if killed:
		count += KILL_BONUS_SPARKS
	for index in count:
		var scatter := Vector3(randf_range(-1.0, 1.0), randf_range(-0.4, 1.0), randf_range(-1, 1))
		# A kill sprays all around; a normal hit follows the blade.
		var bias := 0.0 if killed and index % 2 == 0 else SPARK_FORWARD_BIAS
		var heading := (scatter.normalized() + _direction * bias).normalized()
		_spark_velocities.append(heading * randf_range(SPARK_SPEED.x, SPARK_SPEED.y) * strength)
		_spark_seconds.append(randf_range(SPARK_SECONDS.x, SPARK_SECONDS.y))
	if _heavy:
		for index in DUST_COUNT:
			var angle := TAU * (float(index) + randf()) / DUST_COUNT
			_dust_directions.append(Vector3(cos(angle), 0.0, sin(angle)))


## One frame with every layer present, built for the loading-screen warmup.
func build_warmup_visuals() -> void:
	setup(Vector3.ZERO, Vector3.FORWARD, WARMUP_COLOR, true, true, 1.0, -1.0)
	_add_mesh()
	_age = FLASH_HOLD_SECONDS
	_redraw()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_add_mesh()
	_redraw()


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME_SECONDS:
		queue_free()
		return
	_redraw()


func _add_mesh() -> void:
	if _glow_material == null:
		_glow_material = _make_material(BaseMaterial3D.BLEND_MODE_ADD)
		# The flash must read on top of the struck sprite.
		_glow_material.no_depth_test = true
		_glow_material.render_priority = DRAW_OVER_PRIORITY
		_dust_material = _make_material(BaseMaterial3D.BLEND_MODE_MIX)
	var instance := MeshInstance3D.new()
	instance.mesh = _mesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


func _make_material(blend: BaseMaterial3D.BlendMode) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = blend
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.disable_fog = true
	return material


func _redraw() -> void:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera != null:
		_right = camera.global_basis.x.normalized()
		_up = camera.global_basis.y.normalized()
		_view = camera.global_basis.z.normalized()
	_mesh.clear_surfaces()
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	# Keeps the surface valid after every layer has faded.
	_triangle(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Color.TRANSPARENT, Color.TRANSPARENT)
	_draw_flash()
	_draw_cut()
	_draw_sparks()
	_mesh.surface_end()
	_mesh.surface_set_material(0, _glow_material)
	if not _heavy or _age >= maxf(RING_SECONDS, DUST_SECONDS):
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_triangle(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Color.TRANSPARENT, Color.TRANSPARENT)
	_draw_ring()
	_draw_dust()
	_mesh.surface_end()
	_mesh.surface_set_material(1, _dust_material)


func _draw_flash() -> void:
	var fade := 1.0 - clampf((_age - FLASH_HOLD_SECONDS) / FLASH_FADE_SECONDS, 0.0, 1.0)
	if fade <= 0.0:
		return
	var size := FLASH_RADIUS_METERS * _strength * (HEAVY_SIZE_SCALE if _heavy else 1.0)
	size *= lerpf(1.35, 1.0, fade)
	var core := Color(HOT_COLOR, fade)
	var edge := Color(_color, 0.0)
	_disc(Vector3.ZERO, size * FLASH_CORE_RATIO, _right, _up, core, edge)
	for index in FLASH_SPIKES:
		var angle := _cut_angle + TAU * float(index) / FLASH_SPIKES
		var along := _right * cos(angle) + _up * sin(angle)
		var side := _right * -sin(angle) + _up * cos(angle)
		var half_width := side * size * FLASH_SPIKE_WIDTH_RATIO
		_triangle(half_width, -half_width, along * size, core, edge)


func _draw_cut() -> void:
	var progress := _age / CUT_SECONDS
	if progress >= 1.0:
		return
	var size := _strength * (HEAVY_SIZE_SCALE if _heavy else 1.0)
	var along := _right * cos(_cut_angle) + _up * sin(_cut_angle)
	var side := _right * -sin(_cut_angle) + _up * cos(_cut_angle)
	var length := along * CUT_HALF_LENGTH_METERS * size * lerpf(0.55, 1.0, sqrt(progress))
	var width := side * CUT_HALF_WIDTH_METERS * size * (1.0 - progress)
	var core := Color(HOT_COLOR, 1.0 - progress * progress)
	var tip := Color(_color, 0.0)
	for end: Vector3 in [length, -length]:
		_triangle(width, -width, end, core, tip)


func _draw_sparks() -> void:
	var travelled := (1.0 - exp(-SPARK_DRAG * _age)) / SPARK_DRAG
	var speed_left := exp(-SPARK_DRAG * _age)
	for index in _spark_velocities.size():
		var progress := _age / _spark_seconds[index]
		if progress >= 1.0:
			continue
		var velocity := _spark_velocities[index]
		var head := velocity * travelled + Vector3.DOWN * SPARK_GRAVITY * 0.5 * _age * _age
		var motion := velocity * speed_left + Vector3.DOWN * SPARK_GRAVITY * _age
		var tail := head - motion * SPARK_STREAK_SECONDS * minf(1.0, _age / SPARK_STREAK_SECONDS)
		var side := motion.cross(_view).normalized() * SPARK_HALF_WIDTH_METERS * (1.0 - progress)
		var bright := Color(HOT_COLOR.lerp(_color, progress), 1.0 - progress * progress)
		_triangle(head + side, head - side, tail, bright, Color(_color, 0.0))
		_triangle(
			head + side, head - side, head + motion.normalized() * side.length(), bright, bright
		)


func _draw_ring() -> void:
	var progress := _age / RING_SECONDS
	if progress >= 1.0:
		return
	var eased := 1.0 - pow(1.0 - progress, 3.0)
	var outer := lerpf(RING_RADIUS_METERS.x, RING_RADIUS_METERS.y, eased) * _strength
	var inner := maxf(0.0, outer - RING_WIDTH_METERS * (1.0 - progress))
	var floor_point := Vector3(0.0, _ground_offset, 0.0)
	var bright := Color(_color.lerp(HOT_COLOR, 0.5), 0.8 * (1.0 - progress))
	var soft := Color(_color, 0.0)
	for index in RING_SEGMENTS:
		var from := TAU * float(index) / RING_SEGMENTS
		var to := TAU * float(index + 1) / RING_SEGMENTS
		var from_direction := Vector3(cos(from), 0.0, sin(from))
		var to_direction := Vector3(cos(to), 0.0, sin(to))
		var from_outer := floor_point + from_direction * outer
		var to_outer := floor_point + to_direction * outer
		var from_inner := floor_point + from_direction * inner
		var to_inner := floor_point + to_direction * inner
		_quad(from_outer, to_outer, from_inner, to_inner, bright, soft)


func _draw_dust() -> void:
	var progress := _age / DUST_SECONDS
	if progress >= 1.0:
		return
	var travelled := (1.0 - pow(1.0 - progress, 2.0)) * DUST_SPEED_METERS * DUST_SECONDS
	var radius := lerpf(DUST_RADIUS_METERS.x, DUST_RADIUS_METERS.y, progress) * _strength
	var color := Color(DUST_COLOR, DUST_COLOR.a * (1.0 - progress))
	var lift := _ground_offset + radius * 0.5 + DUST_RISE_METERS * progress
	for heading: Vector3 in _dust_directions:
		var center := heading * travelled * _strength + Vector3(0.0, lift, 0.0)
		_disc(center, radius, _right, _up, color, Color(DUST_COLOR, 0.0))


## A soft disc: `core` in the middle fading to `edge`.
func _disc(
	center: Vector3, radius: float, right: Vector3, up: Vector3, core: Color, edge: Color
) -> void:
	for index in DISC_SEGMENTS:
		var from := TAU * float(index) / DISC_SEGMENTS
		var to := TAU * float(index + 1) / DISC_SEGMENTS
		_triangle(
			center + (right * cos(from) + up * sin(from)) * radius,
			center + (right * cos(to) + up * sin(to)) * radius,
			center,
			edge,
			core
		)


## Two corners in `base`, the third in `tip`. For a disc the last corner is the bright centre.
func _triangle(a: Vector3, b: Vector3, c: Vector3, base: Color, tip: Color) -> void:
	_mesh.surface_set_color(base)
	_mesh.surface_add_vertex(a)
	_mesh.surface_set_color(base)
	_mesh.surface_add_vertex(b)
	_mesh.surface_set_color(tip)
	_mesh.surface_add_vertex(c)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, near: Color, far: Color) -> void:
	_triangle(a, b, c, near, far)
	_mesh.surface_set_color(near)
	_mesh.surface_add_vertex(b)
	_mesh.surface_set_color(far)
	_mesh.surface_add_vertex(d)
	_mesh.surface_set_color(far)
	_mesh.surface_add_vertex(c)
