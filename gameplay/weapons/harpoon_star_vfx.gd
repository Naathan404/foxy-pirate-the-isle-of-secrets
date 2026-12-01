class_name HarpoonStarVfx
extends Node3D
## Presentation of the Harpoon's star skill. It lives in the world, so the finale can fade out
## after the attack itself is gone. The attack drives it and owns all damage.

const GROUND_SHADER: Shader = preload("res://gameplay/weapons/harpoon_star_ground.gdshader")
const BOLT_SHADER: Shader = preload("res://gameplay/weapons/harpoon_star_bolt.gdshader")
const FLASH_VFX: PackedScene = preload("res://gameplay/weapons/bow_impact_vfx.tscn")
const SPARK_TEXTURE: Texture2D = preload("res://assets/sprites/effects/Dust Particle.png")
const SPEED_SHADER: Shader = preload("res://gameplay/weapons/harpoon_speed_lines.gdshader")
const TRAIL: PackedScene = preload("res://gameplay/weapons/bow_energy_trail.tscn")
const BLADE_SHADER: Shader = preload("res://gameplay/weapons/harpoon_star_blade.gdshader")
const DOME_SHADER: Shader = preload("res://gameplay/weapons/harpoon_star_dome.gdshader")
const COMBO_FONT: Font = preload("res://assets/fonts/ShadowsIntoLight-Regular.ttf")
const GOLD := Color(1.0, 0.62, 0.07)
const PALE := Color(1.0, 0.95, 0.68)
const GROUND_MARGIN := 1.35
const GROUND_LIFT_METERS := 0.07
const LINE_LIFT_METERS := 0.12
const BLADE_HEIGHT_METERS := 0.85
const PREVIEW_WIDTH_METERS := 0.28
const PREVIEW_INTENSITY := 0.38
const TRACE_WIDTH_METERS := 0.85
const BLADE_WIDTH_METERS := 1.1
const BLADE_FADE_SECONDS := 0.24
const FINALE_WIDTH_METERS := 1.2
const PILLAR_HEIGHT_METERS := 3.6
const PILLAR_WIDTH_METERS := 1.1
const PILLAR_FADE_SECONDS := 0.32
const BURST_SECONDS := 0.55
const FADE_SECONDS := 0.4
const BURST_SPARKS := 130
const SPARK_SECONDS := 0.6
const VERTEX_FLASH_SCALE := 0.34
## How long the burnt-in star glows on the ground after the burst.
const SCAR_SECONDS := 1.6
## Walls of light left standing along the edges.
const WALL_HEIGHT_METERS := 2.9
const WALL_INTENSITY := 1.15
const WALL_REST_INTENSITY := 0.38
const WALL_SETTLE_SECONDS := 0.4
## The stamp of each turn at a corner.
const STAMP_RADIUS_METERS := 1.5
const STAMP_SECONDS := 0.3
const STAMP_PILLAR_SCALE := 0.5
const STAMP_DUST := 14
## Motes hanging in the slowed air.
const MOTE_COUNT := 90
const MOTE_SECONDS := 2.2
## The held breath: spokes and a ring rush into the centre.
const IMPLODE_SPOKES := 14
const IMPLODE_REACH := 1.25
## The burst.
const DOME_SECONDS := 0.42
const DOME_HEIGHT_SHARE := 0.62
const CORE_PILLAR_HEIGHT := 2.4
const CORE_PILLAR_WIDTH := 3.2
const GROUND_FORKS := 16
const FORK_REACH := 1.3
## Arcs that keep crawling over the scar.
const ARC_COUNT := 22
const ARC_INTERVAL_SECONDS := 0.045
const ARC_LENGTH_METERS := 1.7
const ARC_SECONDS := 0.14
const SCAR_INTENSITY := 0.55
const ECHO_DELAY_SECONDS := 0.12
const ECHO_MARGIN := 1.75
const SPEED_LINES_STRENGTH := 0.5
const SPEED_LINES_SECONDS := 0.1
## Above the world, below the HUD.
const SPEED_LINES_LAYER := 0
const CAMERA_HOLD_BLEND := 11.0
const CAMERA_RELEASE_BLEND := 9.0
const SLASH_LENGTH_METERS := 2.5
const SLASH_WIDTH_METERS := 0.75
const SLASH_SECONDS := 0.2
const SLASH_CROSS_RADIANS := 0.75
const SLASH_SPARKS := 10
const COMBO_FONT_SIZE := 128
const COMBO_FINAL_SCALE := 1.6
const COMBO_HEIGHT_METERS := 4.4
const COMBO_FORMAT := "%d HITS"

var _radius := 4.0
## World offsets from this node, in cutting order; consecutive points form the edges.
var _path: Array[Vector3] = []
## Corners of one star; the burst's lightning strikes those of the first.
var _star_corners := 5
var _trail: Node3D
var _speed_material: ShaderMaterial
var _combo_label: Label3D
var _combo_tween: Tween
var _player: Player
var _camera_anchor := Vector3.ZERO
## The point on the ground the camera is framing, in place of Foxy, while it is held.
var _framed := Vector3.ZERO
var _holding_camera := false
var _holding_breath := false
var _ground_material: ShaderMaterial
var _preview: Array[MeshInstance3D] = []
var _traces: Array[MeshInstance3D] = []
var _walls: Array[MeshInstance3D] = []
var _motes: CPUParticles3D
var _implosion: Array[Node3D] = []
var _leaving := false


static func spawn(
	parent: Node3D, center: Vector3, radius: float, path: Array[Vector3], star_corners: int
) -> HarpoonStarVfx:
	var vfx := HarpoonStarVfx.new()
	parent.add_child(vfx)
	vfx.global_position = center
	vfx._radius = radius
	vfx._star_corners = star_corners
	for point in path:
		vfx._path.append(point - center)
	vfx._build()
	return vfx


## The camera consumes this world-space anchor after VFX updates, independently of Foxy's dash.
func _process(delta: float) -> void:
	if not is_instance_valid(_player):
		return
	var camera := _player.camera as BoundedFollowCamera3D
	if camera == null:
		return
	var drawn := _player.get_global_transform_interpolated().origin
	var return_point := drawn + camera.combat_focus_offset
	var speed := CAMERA_HOLD_BLEND if _holding_camera else CAMERA_RELEASE_BLEND
	var blend := 1.0 - exp(-speed * delta / maxf(0.05, Engine.time_scale))
	if _holding_camera:
		# The framed point is its own state, so Foxy's jumps cancel out of it completely.
		_framed = _framed.lerp(_camera_anchor, blend)
	else:
		_framed = _framed.lerp(return_point, blend)
	if not camera.update_skill_framing(self, _framed):
		# A newer cast owns the shot; this fading VFX must not retake or clear it.
		_player = null
		return
	if not _holding_camera and _framed.distance_to(return_point) < 0.02:
		camera.end_skill_framing(self)
		_player = null


func _exit_tree() -> void:
	if is_instance_valid(_player) and _player.camera is BoundedFollowCamera3D:
		(_player.camera as BoundedFollowCamera3D).end_skill_framing(self)


## The wind-up: the circle fills and the star sketches itself edge by edge.
func set_charge(progress: float) -> void:
	_ground_material.set_shader_parameter("charge", progress)
	for index in _preview.size():
		var share := clampf(progress * _preview.size() - index, 0.0, 1.0)
		_set_parameter(_preview[index], "reveal", share)


## The flurry starts: speed lines, the comet at the blade tip and a camera that stays on the
## circle instead of whipping after Foxy.
func begin_dash(player: Player, center: Vector3) -> void:
	_player = player
	_camera_anchor = center
	_holding_camera = player != null
	if _holding_camera:
		var camera := player.camera as BoundedFollowCamera3D
		if camera != null:
			_framed = camera.begin_skill_framing(self)
	_build_speed_lines()
	_build_motes()
	_trail = TRAIL.instantiate() as Node3D
	_trail.set("strength", 1.0)
	_trail.set("head_color", Color(1.0, 0.9, 0.4, 1.0))
	_trail.set("tail_color", Color(1.0, 0.42, 0.02, 0.0))
	_trail.set("core_color", Color(1.0, 1.0, 0.9, 1.0))
	_trail.set("base_width", 0.1)
	_trail.set("charge_width_bonus", 0.28)
	_trail.set("max_points", 64)
	_trail.set("sample_spacing", 0.16)
	_trail.set("smoothing_segments", 1)
	_trail.set("fade_seconds", 0.3)
	add_child(_trail)


func move_blade(point: Vector3) -> void:
	if is_instance_valid(_trail):
		_trail.call("push_point", point + Vector3.UP * BLADE_HEIGHT_METERS)


## Foxy is cutting along `edge`; its trace stays lit and a blade flashes at body height.
func cut_edge(edge: int, progress: float) -> void:
	while edge >= _traces.size():
		_add_cut(_traces.size())
	_set_parameter(_traces[edge], "reveal", progress)
	_set_parameter(_walls[edge], "reveal", progress)


## The held breath before the burst: the weave and its walls blaze, a ring and spokes of
## light rush inward and a beam gathers at the centre, all in `seconds`.
func hold_breath(seconds: float) -> void:
	var time := maxf(0.05, seconds)
	for trace in _traces:
		_resize_ribbon(trace, FINALE_WIDTH_METERS * 0.8)
		_fade_parameter(trace, "intensity", 2.0, time)
	for wall in _walls:
		_fade_parameter(wall, "intensity", WALL_INTENSITY, time)
	for index in IMPLODE_SPOKES:
		var heading := Vector3.RIGHT.rotated(
			Vector3.UP, TAU * (index + randf() * 0.6) / IMPLODE_SPOKES
		)
		var lift := Vector3.UP * (LINE_LIFT_METERS + 0.05)
		var spoke := _bolt(
			heading * _radius * IMPLODE_REACH + lift, lift, 0.5, Vector3.UP, 1.6, 0.18
		)
		_set_parameter(spoke, "reveal", 0.0)
		_fade_parameter(spoke, "reveal", 1.0, time).set_ease(Tween.EASE_IN)
		_implosion.append(spoke)
	var ring := _ground_ring(Vector3.ZERO, _radius * IMPLODE_REACH)
	_set_parameter(ring, "charge", 0.0)
	var squeeze := ring.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	squeeze.tween_property(ring, "scale", Vector3.ONE * 0.06, time)
	_implosion.append(ring)
	var beam := _upright(Vector3.ZERO, CORE_PILLAR_HEIGHT, 0.35, 0.0, 0.12)
	_fade_parameter(beam, "intensity", 2.2, time).set_ease(Tween.EASE_IN)
	_implosion.append(beam)


## The stamp of a turn at the end of leg `leg`: a flash, a ring on the ground, a short
## strike from above and dust of light.
func corner_impact(leg: int) -> void:
	var at := _path[mini(leg, _path.size() - 1)]
	_flash(at + Vector3.UP * BLADE_HEIGHT_METERS, VERTEX_FLASH_SCALE)
	var ring := _ground_ring(at, STAMP_RADIUS_METERS)
	var wave := ring.create_tween().set_ignore_time_scale(true)
	wave.tween_property(ring.material_override, "shader_parameter/burst", 1.0, STAMP_SECONDS)
	wave.parallel().tween_property(
		ring.material_override, "shader_parameter/opacity", 0.0, STAMP_SECONDS
	)
	wave.tween_callback(ring.queue_free)
	_pillar(at, STAMP_PILLAR_SCALE)
	var dust := _spark_particles(STAMP_DUST, 0.35, 0.2)
	dust.direction = Vector3.UP
	dust.spread = 65.0
	dust.initial_velocity_min = 2.5
	dust.initial_velocity_max = 6.5
	_emit_once(dust, at + Vector3.UP * 0.2, 0.6)


## Two crossed blades of light and a spray of sparks where a slash lands at world point `at`.
func slash_mark(at: Vector3, direction: Vector3, power: float = 1.0) -> void:
	var camera := get_viewport().get_camera_3d()
	var view := camera.global_basis.z if camera != null else Vector3.BACK
	var along := direction - view * direction.dot(view)
	along = Vector3.RIGHT if along.is_zero_approx() else along.normalized()
	var local := at - global_position + view * 0.35
	var length := SLASH_LENGTH_METERS * lerpf(0.8, 1.3, clampf(power, 0.0, 1.5) / 1.5)
	var tilt := randf_range(-0.35, 0.35)
	for turn: float in [-SLASH_CROSS_RADIANS, SLASH_CROSS_RADIANS]:
		var axis := along.rotated(view.normalized(), turn + tilt)
		var half := axis * length * 0.5
		var cut := _bolt(local - half, local + half, SLASH_WIDTH_METERS, view, 2.6, 0.05)
		_set_parameter(cut, "reveal", 0.15)
		var tween := cut.create_tween().set_ignore_time_scale(true)
		var material := cut.material_override as ShaderMaterial
		tween.tween_property(material, "shader_parameter/reveal", 1.0, SLASH_SECONDS * 0.3)
		tween.tween_property(material, "shader_parameter/intensity", 0.0, SLASH_SECONDS)
		tween.tween_callback(cut.queue_free)
	_spray(local, direction)


## The running hit count over the circle; it punches on every hit and flares on the last.
func show_combo(count: int, final: bool) -> void:
	if _combo_label == null:
		_combo_label = Label3D.new()
		_combo_label.font = COMBO_FONT
		_combo_label.font_size = COMBO_FONT_SIZE
		_combo_label.outline_size = 22
		_combo_label.modulate = PALE
		_combo_label.outline_modulate = Color(0.35, 0.14, 0.0)
		_combo_label.pixel_size = 0.0105
		_combo_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_combo_label.no_depth_test = true
		_combo_label.render_priority = 10
		_combo_label.outline_render_priority = 9
		add_child(_combo_label)
		_combo_label.position = Vector3.UP * COMBO_HEIGHT_METERS
	_combo_label.text = COMBO_FORMAT % count
	if _combo_tween != null and _combo_tween.is_valid():
		_combo_tween.kill()
	var rest := Vector3.ONE * (COMBO_FINAL_SCALE if final else 1.0)
	_combo_label.scale = rest * 1.45
	_combo_label.transparency = 0.0
	_combo_tween = _combo_label.create_tween().set_ignore_time_scale(true)
	_combo_tween.tween_property(_combo_label, "scale", rest, 0.1).set_trans(Tween.TRANS_BACK)
	_combo_tween.tween_interval(0.55 if final else 0.4)
	_combo_tween.tween_property(_combo_label, "transparency", 1.0, 0.25)


## The finale: the whole weave flares and stays burnt on the ground, lightning strikes the
## corners and the circle bursts twice.
func burst() -> void:
	_end_dash()
	for line in _preview:
		line.hide()
	for trace in _traces:
		var material := trace.material_override as ShaderMaterial
		_resize_ribbon(trace, FINALE_WIDTH_METERS)
		material.set_shader_parameter("reveal", 1.0)
		var flare := trace.create_tween()
		flare.tween_property(material, "shader_parameter/intensity", 1.5, 0.05)
		flare.tween_property(material, "shader_parameter/intensity", SCAR_INTENSITY, 0.2)
		flare.tween_property(material, "shader_parameter/intensity", 0.0, SCAR_SECONDS)
	for index in mini(_star_corners, _path.size()):
		_pillar(_path[index], 0.85)
	_pillar(Vector3.ZERO, 1.4)
	var wave := create_tween()
	var roll := wave.tween_method(_set_ground_burst, 0.0, 1.0, BURST_SECONDS)
	roll.set_ease(Tween.EASE_OUT)
	_echo_wave()
	_sparks()
	_flash(Vector3.UP * BLADE_HEIGHT_METERS, 1.5)
	for node in _implosion:
		node.queue_free()
	_implosion.clear()
	for wall in _walls:
		_set_parameter(wall, "intensity", 1.5)
		_fade_parameter(wall, "intensity", 0.0, BURST_SECONDS)
	if _motes != null:
		_motes.speed_scale = 4.0
		_motes.emitting = false
	_dome()
	var core := _upright(Vector3.ZERO, CORE_PILLAR_HEIGHT, CORE_PILLAR_WIDTH, 2.6, 0.28)
	var drain := _fade_parameter(core, "intensity", 0.0, BURST_SECONDS)
	drain.set_ease(Tween.EASE_IN)
	_ground_forks()
	_crawling_arcs()
	dismiss(BURST_SECONDS)


## Fades everything out after `delay_seconds` and frees the node. Safe to call twice.
func dismiss(delay_seconds: float = 0.0) -> void:
	if _leaving:
		return
	_leaving = true
	_end_dash()
	var tween := create_tween()
	tween.tween_interval(delay_seconds)
	tween.tween_property(_ground_material, "shader_parameter/opacity", 0.0, FADE_SECONDS)
	var lines := _preview if delay_seconds > 0.0 else _preview + _traces + _walls
	if delay_seconds <= 0.0:
		for node in _implosion:
			node.hide()
		if _motes != null:
			_motes.emitting = false
			_motes.hide()
	for line in lines:
		tween.parallel().tween_property(
			line.material_override, "shader_parameter/intensity", 0.0, FADE_SECONDS
		)
	tween.tween_interval(maxf(SPARK_SECONDS, SCAR_SECONDS if delay_seconds > 0.0 else 0.0))
	tween.tween_callback(queue_free)


func _build() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * _radius * 2.0 * GROUND_MARGIN
	_ground_material = ShaderMaterial.new()
	_ground_material.shader = GROUND_SHADER
	_ground_material.set_shader_parameter("margin", GROUND_MARGIN)
	# Tweens only animate parameters that already hold a value.
	_ground_material.set_shader_parameter("charge", 0.0)
	_ground_material.set_shader_parameter("burst", 0.0)
	_ground_material.set_shader_parameter("opacity", 1.0)
	var disc := _instance(plane, _ground_material)
	disc.position = Vector3.UP * GROUND_LIFT_METERS
	for index in _path.size() - 1:
		var from := _path[index] + Vector3.UP * LINE_LIFT_METERS
		var to := _path[index + 1] + Vector3.UP * LINE_LIFT_METERS
		var line := _bolt(from, to, PREVIEW_WIDTH_METERS, Vector3.UP, PREVIEW_INTENSITY, 0.1)
		_set_parameter(line, "reveal", 0.0)
		_preview.append(line)


func _add_cut(edge: int) -> void:
	var from := _path[edge]
	var to := _path[edge + 1]
	var lift := Vector3.UP * (LINE_LIFT_METERS + 0.02)
	_traces.append(_bolt(from + lift, to + lift, TRACE_WIDTH_METERS, Vector3.UP, 1.0, 0.45))
	var camera := get_viewport().get_camera_3d()
	var view := camera.global_basis.z if camera != null else Vector3.UP
	var height := Vector3.UP * BLADE_HEIGHT_METERS
	var blade := _bolt(from + height, to + height, BLADE_WIDTH_METERS, view, 1.5, 0.3)
	var fade := blade.create_tween()
	fade.tween_property(
		blade.material_override, "shader_parameter/intensity", 0.0, BLADE_FADE_SECONDS
	)
	fade.tween_callback(blade.queue_free)
	var wall := _wall(_path[edge], _path[edge + 1])
	_walls.append(wall)
	_fade_parameter(wall, "intensity", WALL_REST_INTENSITY, WALL_SETTLE_SECONDS)


func _end_dash() -> void:
	_holding_camera = false
	if is_instance_valid(_trail):
		_trail.call("finish")
		_trail = null
	if _speed_material != null:
		var tween := create_tween().set_ignore_time_scale(true)
		tween.tween_property(
			_speed_material, "shader_parameter/intensity", 0.0, SPEED_LINES_SECONDS * 2.0
		)


func _build_speed_lines() -> void:
	var layer := CanvasLayer.new()
	layer.layer = SPEED_LINES_LAYER
	add_child(layer)
	var screen := ColorRect.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speed_material = ShaderMaterial.new()
	_speed_material.shader = SPEED_SHADER
	var size := get_viewport().get_visible_rect().size
	_speed_material.set_shader_parameter("aspect", size.x / maxf(1.0, size.y))
	_speed_material.set_shader_parameter("intensity", 0.0)
	screen.material = _speed_material
	layer.add_child(screen)
	var tween := create_tween().set_ignore_time_scale(true)
	tween.tween_property(
		_speed_material, "shader_parameter/intensity", SPEED_LINES_STRENGTH, SPEED_LINES_SECONDS
	)


## A second, wider ring chasing the first.
func _echo_wave() -> void:
	var material := _ground_material.duplicate() as ShaderMaterial
	material.set_shader_parameter("margin", ECHO_MARGIN)
	material.set_shader_parameter("charge", 0.0)
	material.set_shader_parameter("burst", 0.0)
	material.set_shader_parameter("opacity", 0.0)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * _radius * 2.0 * ECHO_MARGIN
	var ring := _instance(plane, material)
	ring.position = Vector3.UP * (GROUND_LIFT_METERS + 0.03)
	var tween := ring.create_tween()
	tween.tween_interval(ECHO_DELAY_SECONDS)
	tween.tween_property(material, "shader_parameter/opacity", 0.6, 0.02)
	tween.tween_property(material, "shader_parameter/burst", 1.0, BURST_SECONDS)
	tween.tween_callback(ring.queue_free)


## A standing sheet of light from the ground up along the edge.
func _wall(from: Vector3, to: Vector3) -> MeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = BLADE_SHADER
	var length := maxf(0.01, from.distance_to(to))
	material.set_shader_parameter("length_meters", length)
	material.set_shader_parameter("reveal", 0.0)
	material.set_shader_parameter("intensity", WALL_INTENSITY)
	material.set_shader_parameter("seed", randf() * 100.0)
	var sheet := ImmediateMesh.new()
	sheet.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for point: Array in [[from, 0.0], [to, length]]:
		for level in 2:
			sheet.surface_set_uv(Vector2(point[1], level))
			sheet.surface_add_vertex(point[0] + Vector3.UP * WALL_HEIGHT_METERS * level)
	sheet.surface_end()
	return _instance(sheet, material)


## A ring lying on the ground at `at`; its `burst` parameter rolls it outward.
func _ground_ring(at: Vector3, radius: float) -> MeshInstance3D:
	var material := _ground_material.duplicate() as ShaderMaterial
	material.set_shader_parameter("margin", GROUND_MARGIN)
	material.set_shader_parameter("charge", 0.0)
	material.set_shader_parameter("burst", 0.0)
	material.set_shader_parameter("opacity", 0.9)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0 * GROUND_MARGIN
	var ring := _instance(plane, material)
	ring.position = at + Vector3.UP * (GROUND_LIFT_METERS + 0.03)
	return ring


## A bolt standing on `at`, facing the camera.
func _upright(
	at: Vector3, height_scale: float, width: float, intensity: float, jag: float
) -> MeshInstance3D:
	var camera := get_viewport().get_camera_3d()
	var view := camera.global_basis.z if camera != null else Vector3.BACK
	var top := at + Vector3.UP * PILLAR_HEIGHT_METERS * height_scale
	return _bolt(top, at, width, Vector3(view.x, 0.0, view.z), intensity, jag)


func _fade_parameter(
	line: MeshInstance3D, parameter: String, value: float, seconds: float
) -> PropertyTweener:
	return line.create_tween().tween_property(
		line.material_override, "shader_parameter/" + parameter, value, seconds
	)


## Slow embers filling the circle, as if the air itself had nearly stopped.
func _build_motes() -> void:
	_motes = _spark_particles(MOTE_COUNT, MOTE_SECONDS, 0.12)
	_motes.one_shot = false
	_motes.explosiveness = 0.0
	_motes.preprocess = MOTE_SECONDS * 0.5
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_motes.emission_ring_axis = Vector3.UP
	_motes.emission_ring_radius = _radius * 1.15
	_motes.emission_ring_inner_radius = 0.2
	_motes.emission_ring_height = 2.4
	_motes.direction = Vector3.UP
	_motes.spread = 40.0
	_motes.gravity = Vector3.ZERO
	_motes.initial_velocity_min = 0.08
	_motes.initial_velocity_max = 0.4
	add_child(_motes)
	_motes.position = Vector3.UP * 1.3
	_motes.emitting = true


## A shock dome swelling out to the edge of the circle.
func _dome() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 1.0
	sphere.is_hemisphere = true
	sphere.radial_segments = 48
	sphere.rings = 16
	var material := ShaderMaterial.new()
	material.shader = DOME_SHADER
	material.set_shader_parameter("opacity", 1.0)
	var dome := _instance(sphere, material)
	dome.scale = Vector3.ONE * 0.4
	var full := Vector3(_radius, _radius * DOME_HEIGHT_SHARE, _radius) * 1.12
	var swell := dome.create_tween().set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	swell.tween_property(dome, "scale", full, DOME_SECONDS)
	(
		swell
		. parallel()
		. tween_property(material, "shader_parameter/opacity", 0.0, DOME_SECONDS)
		. set_trans(Tween.TRANS_LINEAR)
	)
	swell.tween_callback(dome.queue_free)


## Forked lightning running along the ground from the centre past the rim.
func _ground_forks() -> void:
	for index in GROUND_FORKS:
		var turn := TAU * (index + randf() * 0.7) / GROUND_FORKS
		var reach := _radius * randf_range(0.85, FORK_REACH)
		var lift := Vector3.UP * (LINE_LIFT_METERS + 0.04)
		var end := Vector3.RIGHT.rotated(Vector3.UP, turn) * reach + lift
		var fork := _bolt(lift, end, randf_range(0.55, 1.0), Vector3.UP, 2.0, 0.75)
		_set_parameter(fork, "reveal", 0.0)
		var tween := fork.create_tween()
		var material := fork.material_override as ShaderMaterial
		tween.tween_property(material, "shader_parameter/reveal", 1.0, 0.09)
		tween.tween_property(material, "shader_parameter/intensity", 0.0, randf_range(0.25, 0.5))
		tween.tween_callback(fork.queue_free)


## Short arcs jumping about the scar, one after another, as the charge bleeds away.
func _crawling_arcs() -> void:
	var tween := create_tween()
	for index in ARC_COUNT:
		tween.tween_callback(_arc)
		tween.tween_interval(ARC_INTERVAL_SECONDS)


func _arc() -> void:
	var from := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * _radius * sqrt(randf())
	var step := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * ARC_LENGTH_METERS
	var lift := Vector3.UP * (LINE_LIFT_METERS + 0.03)
	var arc := _bolt(from + lift, from + step + lift, 0.45, Vector3.UP, 1.3, 0.8)
	var fade := arc.create_tween()
	fade.tween_property(arc.material_override, "shader_parameter/intensity", 0.0, ARC_SECONDS)
	fade.tween_callback(arc.queue_free)


## Starts one-shot particles at `at` and removes them after `seconds`.
func _emit_once(particles: CPUParticles3D, at: Vector3, seconds: float) -> void:
	add_child(particles)
	particles.position = at
	particles.emitting = true
	particles.create_tween().tween_callback(particles.queue_free).set_delay(seconds)


## Sparks flung onward along the slash.
func _spray(at: Vector3, direction: Vector3) -> void:
	var sparks := _spark_particles(SLASH_SPARKS, 0.28, 0.16)
	sparks.direction = (direction + Vector3.UP * 0.4).normalized()
	sparks.spread = 28.0
	sparks.initial_velocity_min = 6.0
	sparks.initial_velocity_max = 13.0
	_emit_once(sparks, at, 0.5)


## Lightning striking down at `at`, drawn as an upright ribbon that faces the camera.
func _pillar(at: Vector3, size: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var view := camera.global_basis.z if camera != null else Vector3.BACK
	var top := at + Vector3.UP * PILLAR_HEIGHT_METERS * size
	var pillar := _bolt(top, at, PILLAR_WIDTH_METERS * size, Vector3(view.x, 0.0, view.z), 1.4, 0.6)
	var fade := pillar.create_tween()
	fade.tween_interval(0.05)
	fade.tween_property(
		pillar.material_override, "shader_parameter/intensity", 0.0, PILLAR_FADE_SECONDS
	)
	fade.tween_callback(pillar.queue_free)


## A ribbon from `from` to `to` whose flat side faces `normal`.
func _bolt(
	from: Vector3, to: Vector3, width: float, normal: Vector3, intensity: float, jag: float
) -> MeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = BOLT_SHADER
	material.set_shader_parameter("glow_color", GOLD)
	material.set_shader_parameter("core_color", PALE)
	material.set_shader_parameter("length_meters", maxf(0.01, from.distance_to(to)))
	material.set_shader_parameter("reveal", 1.0)
	material.set_shader_parameter("intensity", intensity)
	material.set_shader_parameter("jag", jag)
	material.set_shader_parameter("seed", randf() * 100.0)
	var line := _instance(ImmediateMesh.new(), material)
	line.set_meta(&"ends", [from, to, normal])
	_resize_ribbon(line, width)
	return line


func _resize_ribbon(line: MeshInstance3D, width: float) -> void:
	var ends: Array = line.get_meta(&"ends")
	var from: Vector3 = ends[0]
	var to: Vector3 = ends[1]
	var across := (ends[2] as Vector3).cross(to - from).normalized()
	if across.is_zero_approx():
		across = Vector3.RIGHT
	var ribbon := line.mesh as ImmediateMesh
	ribbon.clear_surfaces()
	ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for point: Array in [[from, 0.0], [to, from.distance_to(to)]]:
		for side in 2:
			ribbon.surface_set_uv(Vector2(point[1], side))
			ribbon.surface_add_vertex(point[0] + across * width * (side - 0.5))
	ribbon.surface_end()


func _instance(shape: Mesh, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = shape
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	return instance


func _set_parameter(line: MeshInstance3D, parameter: StringName, value: float) -> void:
	(line.material_override as ShaderMaterial).set_shader_parameter(parameter, value)


func _set_ground_burst(value: float) -> void:
	_ground_material.set_shader_parameter("burst", value)


func _flash(at: Vector3, size: float) -> void:
	var flash := FLASH_VFX.instantiate() as Node3D
	flash.set("effect_color", Color(GOLD, 0.9))
	flash.set("core_color", PALE)
	flash.set("ring_count", 0)
	flash.set("spark_count", 7)
	flash.set("spark_streak_length", 1.8)
	add_child(flash)
	flash.position = at
	flash.scale = Vector3.ONE * size
	flash.call("burst", 0.4)


func _sparks() -> void:
	var sparks := _spark_particles(BURST_SPARKS, SPARK_SECONDS, 0.22)
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	sparks.emission_ring_axis = Vector3.UP
	sparks.emission_ring_radius = _radius * 0.85
	sparks.emission_ring_inner_radius = _radius * 0.2
	sparks.emission_ring_height = 0.2
	sparks.direction = Vector3.UP
	sparks.spread = 55.0
	sparks.initial_velocity_min = 4.0
	sparks.initial_velocity_max = 12.0
	add_child(sparks)
	sparks.position = Vector3.UP * 0.3
	sparks.emitting = true


## One-shot falling gold sparks; the caller shapes the throw, places and starts them.
func _spark_particles(amount: int, seconds: float, size: float) -> CPUParticles3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = SPARK_TEXTURE
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = material
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	ramp.colors = PackedColorArray([PALE, GOLD, Color(GOLD, 0.0)])
	var sparks := CPUParticles3D.new()
	sparks.mesh = quad
	sparks.amount = amount
	sparks.lifetime = seconds
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.gravity = Vector3(0.0, -16.0, 0.0)
	sparks.scale_amount_min = 0.5
	sparks.scale_amount_max = 1.5
	sparks.color_ramp = ramp
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return sparks
