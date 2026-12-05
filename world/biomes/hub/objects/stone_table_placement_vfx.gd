extends Control
## Carries a key icon from Foxy to its socket, then gives the table a small light burst.

signal impact_reached
signal finished

const UI_SOUNDS := preload("res://ui/shared/ui_sounds.gd")
const EDGE_SHADER := preload("res://world/gimmick/flat_tide/flat_tide_warning_overlay.gdshader")
const PLAYER_KEY_OFFSET := Vector3(0.0, 1.15, 0.0)
const MIN_TIME_SCALE := 0.01
const ICON_SIZE_PIXELS := 86.0
const RISE_PIXELS := 115.0
const APPROACH_HEIGHT_PIXELS := 70.0
const TRAIL_LENGTH := 18
const FLASH_RAYS := 8
const FLASH_SPARKS := 12
const SHOCKWAVE_SECONDS := 0.5
const SHOCKWAVE_STRENGTH := 0.009
const SHOCKWAVE_RADIUS_PIXELS := 100.0
const IMPACT_SHAKE_PIXELS := 1.5
const IMPACT_SHAKE_SECONDS := 0.14
const CAMERA_TARGET_BIAS := 0.7
const EDGE_WIDTH := 0.38
const EDGE_STRENGTH := 0.3
const EDGE_BAND_STRENGTH := 0.14
const EDGE_FLOW_RADIANS_PER_SECOND := 2.2
const EDGE_PULSE_RADIANS_PER_SECOND := 2.8

@export_range(0.1, 1.0, 0.05, "suffix:s") var rise_seconds := 0.45
@export_range(0.1, 1.5, 0.05, "suffix:s") var travel_seconds := 0.65
@export_range(0.1, 1.0, 0.05, "suffix:s") var dive_seconds := 0.32
@export_range(0.1, 1.0, 0.05, "suffix:s") var flash_seconds := 0.55
@export_range(0.1, 1.0, 0.05, "suffix:s") var focus_seconds := 0.4
@export_range(0.1, 1.0, 0.05, "suffix:s") var release_seconds := 0.55
@export_range(0.5, 1.0, 0.01) var zoom_ratio := 0.72

var _elapsed_seconds := 0.0
var _origin := Vector2.ZERO
var _target := Vector2.ZERO
var _origin_world := Vector3.ZERO
var _target_world := Vector3.ZERO
var _accent := Color.WHITE
var _trail: Array[Vector2] = []
var _started := false
var _impacted := false
var _restored := false
var _player: Player
var _previous_blocked := false
var _camera: Camera3D
var _base_camera_position := Vector3.ZERO
var _focus_camera_position := Vector3.ZERO
var _base_zoom := 0.0
var _veil: ColorRect
var _icon: TextureRect


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var light_blend := CanvasItemMaterial.new()
	light_blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = light_blend
	_veil = ColorRect.new()
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var veil_material := ShaderMaterial.new()
	veil_material.shader = EDGE_SHADER
	veil_material.set_shader_parameter(
		"directions", PackedVector2Array([Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT])
	)
	veil_material.set_shader_parameter("edge_width", EDGE_WIDTH)
	veil_material.set_shader_parameter("band_strength", EDGE_BAND_STRENGTH)
	veil_material.set_shader_parameter("strengths", PackedFloat32Array([0.0, 0.0, 0.0, 0.0]))
	_veil.material = veil_material
	add_child(_veil)
	_icon = TextureRect.new()
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.size = Vector2.ONE * ICON_SIZE_PIXELS
	_icon.pivot_offset = _icon.size * 0.5
	add_child(_icon)
	set_process(false)


func _process(delta: float) -> void:
	_elapsed_seconds += delta / maxf(Engine.time_scale, MIN_TIME_SCALE)
	_update_camera()
	var arrival := rise_seconds + travel_seconds + dive_seconds
	if not _impacted and _elapsed_seconds >= arrival:
		_impacted = true
		_icon.hide()
		impact_reached.emit()
		AudioManager.play_ui(UI_SOUNDS.CHARM_REVEAL, -14.0)
		get_node("/root/ShockwaveController").request_screen(
			_target, SHOCKWAVE_SECONDS, SHOCKWAVE_STRENGTH, _accent, SHOCKWAVE_RADIUS_PIXELS
		)
		get_node("/root/ScreenShakeController").request(IMPACT_SHAKE_PIXELS, IMPACT_SHAKE_SECONDS)
	if _elapsed_seconds >= arrival + flash_seconds + release_seconds:
		_restore()
		finished.emit()
		get_parent().queue_free()
		return
	if not _impacted:
		var point := _flight_point(_elapsed_seconds)
		_trail.append(point)
		if _trail.size() > TRAIL_LENGTH:
			_trail.pop_front()
		_icon.position = point - _icon.pivot_offset
		var dive := smoothstep(rise_seconds + travel_seconds, arrival, _elapsed_seconds)
		_icon.scale = Vector2.ONE * lerpf(1.0, 0.62, dive)
		_icon.modulate.a = smoothstep(0.0, rise_seconds * 0.4, _elapsed_seconds)
	queue_redraw()


func _draw() -> void:
	if _impacted:
		_draw_impact()
	else:
		_draw_flight()


func _exit_tree() -> void:
	_restore()


func begin(player: Player, target_world: Vector3, icon: Texture2D, accent: Color) -> bool:
	var camera := (
		player.camera if is_instance_valid(player.camera) else get_viewport().get_camera_3d()
	)
	var origin_world := player.global_position + PLAYER_KEY_OFFSET
	if camera == null or icon == null:
		return false
	if camera.is_position_behind(origin_world) or camera.is_position_behind(target_world):
		return false
	_player = player
	_previous_blocked = player.blocked
	_camera = camera
	_origin_world = origin_world
	_target_world = target_world
	_base_camera_position = camera.global_position
	_base_zoom = camera.size if camera.projection == Camera3D.PROJECTION_ORTHOGONAL else camera.fov
	var focus_world := origin_world.lerp(target_world, CAMERA_TARGET_BIAS)
	var local_focus := camera.to_local(focus_world)
	_focus_camera_position = (
		_base_camera_position
		+ camera.global_basis.x * local_focus.x
		+ camera.global_basis.y * local_focus.y
	)
	_origin = camera.unproject_position(origin_world)
	_target = camera.unproject_position(target_world)
	_accent = accent
	(_veil.material as ShaderMaterial).set_shader_parameter("warning_color", accent)
	_icon.texture = icon
	_icon.position = _origin - _icon.pivot_offset
	_started = true
	player.blocked = true
	player.hold_for_dialogue()
	if _camera is BoundedFollowCamera3D:
		(_camera as BoundedFollowCamera3D).begin_dialogue_override()
	AudioManager.play_ui(UI_SOUNDS.CHARM_AWAKEN, -17.0)
	set_process(true)
	queue_redraw()
	return true


func _update_camera() -> void:
	if not is_instance_valid(_camera):
		return
	var release_start := rise_seconds + travel_seconds + dive_seconds + flash_seconds
	var finish_time := release_start + release_seconds
	var weight := smoothstep(0.0, focus_seconds, _elapsed_seconds)
	weight *= 1.0 - smoothstep(release_start, finish_time, _elapsed_seconds)
	var camera_position := _base_camera_position.lerp(_focus_camera_position, weight)
	if _camera is BoundedFollowCamera3D:
		(_camera as BoundedFollowCamera3D).set_bounded_global_position(camera_position)
	else:
		_camera.global_position = camera_position
	var zoom := lerpf(_base_zoom, _base_zoom * zoom_ratio, weight)
	if _camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		_camera.size = zoom
	else:
		_camera.fov = zoom
	_origin = _camera.unproject_position(_origin_world)
	_target = _camera.unproject_position(_target_world)
	var edge_strength := weight * EDGE_STRENGTH
	var edge_material := _veil.material as ShaderMaterial
	edge_material.set_shader_parameter(
		"strengths",
		PackedFloat32Array([edge_strength, edge_strength, edge_strength, edge_strength])
	)
	edge_material.set_shader_parameter(
		"pulse", 0.8 + 0.2 * sin(_elapsed_seconds * EDGE_PULSE_RADIANS_PER_SECOND)
	)
	edge_material.set_shader_parameter(
		"flow_phase", _elapsed_seconds * EDGE_FLOW_RADIANS_PER_SECOND
	)


func _restore() -> void:
	if not _started or _restored:
		return
	_restored = true
	if is_instance_valid(_camera):
		if _camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
			_camera.size = _base_zoom
		else:
			_camera.fov = _base_zoom
		if _camera is BoundedFollowCamera3D:
			(_camera as BoundedFollowCamera3D).end_dialogue_override()
		else:
			_camera.global_position = _base_camera_position
	if is_instance_valid(_player):
		_player.blocked = _previous_blocked
		_player.clear_gameplay_input()


func _flight_point(time: float) -> Vector2:
	var apex := _origin + Vector2.UP * RISE_PIXELS
	if time < rise_seconds:
		return _origin.lerp(apex, smoothstep(0.0, rise_seconds, time))
	var approach := _target + Vector2.UP * APPROACH_HEIGHT_PIXELS
	if time < rise_seconds + travel_seconds:
		var travel := smoothstep(rise_seconds, rise_seconds + travel_seconds, time)
		var bend := Vector2.UP * sin(travel * PI) * APPROACH_HEIGHT_PIXELS * 0.45
		return apex.lerp(approach, travel) + bend
	var dive := smoothstep(
		rise_seconds + travel_seconds, rise_seconds + travel_seconds + dive_seconds, time
	)
	return approach.lerp(_target, dive)


func _draw_flight() -> void:
	for index in range(1, _trail.size()):
		var weight := float(index) / float(TRAIL_LENGTH)
		draw_line(
			_trail[index - 1],
			_trail[index],
			Color(_accent, weight * 0.32),
			lerpf(1.0, 8.0, weight),
			true
		)
	var point := _flight_point(_elapsed_seconds)
	for layer in range(4, 0, -1):
		draw_circle(point, 9.0 + layer * 8.0, Color(_accent, 0.025))
	draw_arc(point, 27.0, 0.0, TAU, 48, Color(_accent, 0.35), 1.5, true)


func _draw_impact() -> void:
	var arrival := rise_seconds + travel_seconds + dive_seconds
	var progress := clampf((_elapsed_seconds - arrival) / flash_seconds, 0.0, 1.0)
	var fade := 1.0 - progress
	for layer in range(5, 0, -1):
		draw_circle(_target, 10.0 + layer * 11.0 * (1.0 + progress), Color(_accent, fade * 0.025))
	draw_circle(_target, 22.0 * fade + 4.0, Color(1.0, 1.0, 1.0, fade * 0.65))
	draw_arc(_target, 14.0 + progress * 72.0, 0.0, TAU, 64, Color(_accent, fade * 0.65), 2.0, true)
	for index in FLASH_RAYS:
		var direction := Vector2.from_angle(TAU * float(index) / FLASH_RAYS)
		var inner := _target + direction * (12.0 + 34.0 * progress)
		var outer := inner + direction * 23.0 * fade
		draw_line(inner, outer, Color(Color.WHITE, fade * 0.7), 2.0, true)
	for index in FLASH_SPARKS:
		var angle := TAU * (float(index) + 0.35) / FLASH_SPARKS
		var direction := Vector2.from_angle(angle)
		var spark := _target + direction * (18.0 + progress * 58.0)
		draw_circle(spark, 1.5 + fade * 1.5, Color(_accent, fade * 0.8))
