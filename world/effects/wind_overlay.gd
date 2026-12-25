extends Node2D
## Wind and foliage move across a room-sized world plane, projected onto the screen.

const WRAP_MARGIN := 100.0
const LEAF_PROFILE := [
	Vector2(-1.0, 0.0),
	Vector2(-0.45, -0.8),
	Vector2(0.15, -1.0),
	Vector2(0.7, -0.55),
	Vector2(1.0, 0.0),
	Vector2(0.45, 0.8),
	Vector2(-0.15, 1.0),
	Vector2(-0.7, 0.55),
]
## A trail has three corners per step: one clear edge, the lit middle and the other edge.
const TRAIL_CORNERS_PER_STEP := 3
const TRIANGLE_CORNERS := 3
const ROOM_RENDER_SWEEP := preload("res://world/biomes/base/room_render_sweep.gd")

@export_group("Motion")
@export var reference_size := Vector2(1920, 1080)
## Used when the room has no CameraBounds markers.
@export var fallback_field_size := Vector2(60.0, 60.0)
@export var field_height: float = 1.0
@export var wind_velocity := Vector2(85, 24)
@export_range(0.0, 100.0, 1.0) var sway: float = 22.0
@export_range(0.1, 4.0, 0.05) var sway_speed: float = 0.8

@export_group("Leaves")
@export_range(0, 40) var leaf_count: int = 12
@export var leaf_color := Color(0.48, 0.38, 0.19, 0.55)
@export_range(2.0, 40.0, 1.0) var leaf_size: float = 15.0
@export_range(0.1, 1.0, 0.05) var leaf_min_scale: float = 0.7
@export_range(0.1, 1.0, 0.05) var leaf_width_ratio: float = 0.45
@export_range(0.0, 3.0, 0.05) var leaf_rotation_speed: float = 0.8
@export_range(0.05, 1.0, 0.05) var leaf_flutter_min: float = 0.35

@export_group("Wind Trails")
@export_range(0, 12) var trail_count: int = 4
@export var trail_color := Color(0.77, 0.82, 0.71, 0.12)
@export_range(30.0, 500.0, 5.0) var trail_length: float = 200.0
@export_range(1.0, 30.0, 0.5) var trail_width: float = 5.0
@export_range(0.0, 100.0, 1.0) var trail_wave_height: float = 18.0
@export_range(0.1, 4.0, 0.1) var trail_wave_cycles: float = 1.2
@export_range(0.1, 4.0, 0.05) var trail_wave_speed: float = 0.65
@export_range(0.5, 20.0, 0.5) var gust_period: float = 7.0
@export_range(0.1, 1.0, 0.05) var gust_duration: float = 0.55
@export_range(8, 64, 1) var trail_segments: int = 32

var _elapsed := 0.0
var _seeds: Array[Vector2] = []
## Triangles of all leaves and of all trails, as corner numbers; a frame uses as many as it shows.
var _leaf_triangles := PackedInt32Array()
var _trail_triangles := PackedInt32Array()
## Corners on screen in this frame. Each kind is drawn with one command: a command for every leaf
## and every piece of a trail made hundreds of them, in every frame.
var _leaf_points := PackedVector2Array()
var _trail_points := PackedVector2Array()
var _trail_colors := PackedColorArray()
var _field_center := Vector3.ZERO
var _field_size := Vector2.ZERO
var _reference_camera_size := 0.0
var _reference_camera_fov := 0.0
var _reference_depth := 0.0


func _ready() -> void:
	# Run after the follow camera updates, avoiding a one-frame screen-space lag.
	process_priority = 110
	_configure_field()
	var random := RandomNumberGenerator.new()
	random.randomize()
	for index in range(leaf_count + trail_count):
		_seeds.append(Vector2(random.randf(), random.randf()))
	_list_triangles()


func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()


func _draw() -> void:
	if reference_size.x <= 0.0 or reference_size.y <= 0.0:
		return
	var camera := get_viewport().get_camera_3d()
	# The loading screen draws the room from far away; sizes measured there would stay too large.
	if not is_instance_valid(camera) or camera.is_in_group(ROOM_RENDER_SWEEP.VIEW_GROUP):
		return
	var visible_area := get_viewport_rect()
	var ratio := visible_area.size / reference_size
	if ratio.x <= 0.0 or ratio.y <= 0.0:
		return
	if _reference_camera_size <= 0.0:
		_reference_camera_size = camera.size
		_reference_camera_fov = camera.fov
		_reference_depth = maxf(
			camera.to_local(_field_center + Vector3.UP * field_height).z * -1.0, camera.near
		)
	_leaf_points.clear()
	_trail_points.clear()
	_trail_colors.clear()
	for index in range(_seeds.size()):
		var seed := _seeds[index]
		var phase := seed.x * TAU
		var field_point := _position_for(seed, phase)
		var world_point := _world_position(field_point)
		if camera.is_position_behind(world_point):
			continue
		var zoom_scale := _projection_scale(camera, world_point)
		var screen_point := camera.unproject_position(world_point)
		# The field covers the whole room, so most items are off screen in a large room.
		# Skip them: each trail is dozens of polygons, and drawing them all dominated the frame.
		var reach := leaf_size if index < leaf_count else trail_length + trail_wave_height
		var reach_pixels := reach * maxf(ratio.x, ratio.y) * zoom_scale
		if not visible_area.grow(reach_pixels).has_point(screen_point):
			continue
		# Draw shapes around the projected world point; camera zoom scales them too.
		var point := screen_point / (ratio * zoom_scale)
		if index < leaf_count:
			_add_leaf(point, ratio * zoom_scale, seed, phase)
		else:
			_add_trail(point, ratio * zoom_scale, seed, phase)
	var most_leaf_points := leaf_count * LEAF_PROFILE.size()
	_draw_shapes(
		_leaf_triangles, most_leaf_points, _leaf_points, PackedColorArray([leaf_color])
	)
	var most_trail_points := trail_count * (trail_segments + 1) * TRAIL_CORNERS_PER_STEP
	_draw_shapes(_trail_triangles, most_trail_points, _trail_points, _trail_colors)


func _projection_scale(camera: Camera3D, world_point: Vector3) -> float:
	if camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		return _reference_camera_size / maxf(camera.size, 0.01)
	var depth := maxf(-camera.to_local(world_point).z, camera.near)
	var fov_scale := (
		tan(deg_to_rad(_reference_camera_fov) * 0.5) / tan(deg_to_rad(camera.fov) * 0.5)
	)
	return _reference_depth / depth * fov_scale


func _world_position(field_point: Vector2) -> Vector3:
	return (
		_field_center
		+ Vector3(
			(field_point.x / reference_size.x - 0.5) * _field_size.x,
			field_height,
			(field_point.y / reference_size.y - 0.5) * _field_size.y
		)
	)


func _configure_field() -> void:
	_field_size = fallback_field_size.abs()
	var room := get_parent().get_parent().get_parent() as Node3D
	if room == null:
		return
	_field_center = room.global_position
	var corner_a := room.get_node_or_null("CameraBounds/CornerA") as Node3D
	var corner_b := room.get_node_or_null("CameraBounds/CornerB") as Node3D
	if corner_a == null or corner_b == null:
		return
	_field_center = (corner_a.global_position + corner_b.global_position) * 0.5
	_field_center.y = room.global_position.y
	var extent := corner_b.global_position - corner_a.global_position
	if not is_zero_approx(extent.x) and not is_zero_approx(extent.z):
		_field_size = Vector2(absf(extent.x), absf(extent.z))


func _position_for(seed: Vector2, phase: float) -> Vector2:
	var point := seed * reference_size + wind_velocity * _elapsed
	point.y += sin(_elapsed * sway_speed + phase) * sway
	# Keep the entire trail outside the viewport before wrapping its head.
	var margin := maxf(WRAP_MARGIN, trail_length + trail_wave_height)
	point.x = fposmod(point.x + margin, reference_size.x + margin * 2.0) - margin
	point.y = fposmod(point.y + margin, reference_size.y + margin * 2.0) - margin
	return point


## Lists the triangles once: a leaf is a fan, a trail a strip of quads. Its first and last quads
## shrink to a point and are left out. Fixed triangles also draw shapes thinner than a pixel, which
## triangulating a polygon can refuse to do.
func _list_triangles() -> void:
	var leaf := PackedInt32Array()
	for corner in range(1, LEAF_PROFILE.size() - 1):
		leaf.append_array([0, corner, corner + 1])
	_leaf_triangles = _repeat_triangles(leaf, LEAF_PROFILE.size(), leaf_count)
	var trail := PackedInt32Array()
	for step in range(1, trail_segments - 1):
		for side in range(2):
			var here := step * TRAIL_CORNERS_PER_STEP + side
			var next := here + TRAIL_CORNERS_PER_STEP
			trail.append_array([here, here + 1, next + 1, here, next + 1, next])
	var trail_corners := (trail_segments + 1) * TRAIL_CORNERS_PER_STEP
	_trail_triangles = _repeat_triangles(trail, trail_corners, trail_count)


func _repeat_triangles(shape: PackedInt32Array, corners: int, count: int) -> PackedInt32Array:
	var triangles := PackedInt32Array()
	for index in range(count):
		for corner in shape:
			triangles.append(corner + index * corners)
	return triangles


## Draws the shapes that `points` holds. With every shape on screen there would be `most_points`,
## which is what `triangles` is made for.
func _draw_shapes(
	triangles: PackedInt32Array,
	most_points: int,
	points: PackedVector2Array,
	colors: PackedColorArray
) -> void:
	if points.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(
		get_canvas_item(),
		triangles,
		points,
		colors,
		PackedVector2Array(),
		PackedInt32Array(),
		PackedFloat32Array(),
		RID(),
		triangles.size() / TRIANGLE_CORNERS * points.size() / most_points
	)


func _add_leaf(point: Vector2, ratio: Vector2, seed: Vector2, phase: float) -> void:
	var angle := _elapsed * leaf_rotation_speed + phase
	var flutter := lerpf(leaf_flutter_min, 1.0, absf(sin(angle)))
	var size := leaf_size * lerpf(leaf_min_scale, 1.0, seed.y)
	for vertex: Vector2 in LEAF_PROFILE:
		var shape := Vector2(vertex.x, vertex.y * leaf_width_ratio * flutter)
		_leaf_points.append((point + shape.rotated(angle) * size) * ratio)


func _add_trail(point: Vector2, ratio: Vector2, seed: Vector2, phase: float) -> void:
	var cycle := fposmod(_elapsed / maxf(gust_period, 0.01) + seed.y, 1.0)
	if cycle >= gust_duration:
		return
	var gust := sin(PI * cycle / gust_duration)
	var direction := (
		wind_velocity.normalized() if not wind_velocity.is_zero_approx() else Vector2.RIGHT
	)
	var normal := Vector2(-direction.y, direction.x)
	var edge_color := Color(trail_color, 0.0)
	for step in range(trail_segments + 1):
		var progress := float(step) / float(trail_segments)
		var envelope := sin(PI * progress)
		var wave := sin(progress * TAU * trail_wave_cycles - _elapsed * trail_wave_speed + phase)
		var center := (
			point
			- direction * trail_length * progress
			+ normal * wave * trail_wave_height * envelope
		)
		var half_width := trail_width * envelope * 0.5
		_trail_points.append((center - normal * half_width) * ratio)
		_trail_points.append(center * ratio)
		_trail_points.append((center + normal * half_width) * ratio)
		_trail_colors.append(edge_color)
		_trail_colors.append(Color(trail_color, trail_color.a * envelope * gust))
		_trail_colors.append(edge_color)
