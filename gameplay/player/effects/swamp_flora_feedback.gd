class_name SwampFloraFeedback
extends Node3D
## Player-owned visual feedback for Swamp Flora buffs and debuffs (Mist-Sight, Wind Surge, Spores).

const CALLOUT_DEDUPE_SECONDS: float = 0.45
const CALLOUT_FONT: FontFile = preload("res://assets/fonts/MarkoftheBeastBB.ttf")
const CALLOUT_FONT_SIZE: int = 30
const CALLOUT_HEIGHT_OFFSET_METERS: float = 2.25
const CALLOUT_LAYER: int = 3
const CALLOUT_LIFETIME_SECONDS: float = 1.45
const CALLOUT_RISE_PIXELS: float = 68.0
const CALLOUT_STAGGER_PIXELS: float = 34.0
const HALO_RING_SHADER: Shader = preload("res://gameplay/player/effects/soft_halo_ring.gdshader")
const HOP_DURATION_SECONDS: float = 0.36
const HOP_HEIGHT_METERS: float = 0.52
const MIST_AURA_DIAMETER: float = 2.9
const MIST_COLOR := Color(0.58, 1.0, 0.84, 1.0)
const MIST_LIGHT_BASE_ENERGY: float = 1.45
const MIST_LIGHT_PULSE_ENERGY: float = 0.38
const MIST_ORBIT_FIREFLY_COUNT: int = 5
const MIST_ORBIT_RADIUS: float = 0.96
const ORB_TEXTURE_SIZE: int = 64
const SCREEN_FLASH_LAYER: int = 0
const SPORE_COLOR := Color(0.86, 0.36, 0.96, 1.0)
const WIND_AURA_DIAMETER: float = 2.35
const WIND_COLOR := Color(0.32, 0.96, 1.0, 1.0)
const WIND_ORBIT_COUNT: int = 4
const WIND_ORBIT_RADIUS: float = 0.84
const WIND_SPIN_RADIANS_PER_SECOND: float = 6.2

static var _cached_orb_texture: ImageTexture

@export var player: Player
@export var visual: Node3D
@export var health: HealthComponent

var _elapsed_seconds: float = 0.0
var _soft_orb_texture: ImageTexture
var _mist_ring: MeshInstance3D
var _mist_ring_mat: ShaderMaterial
var _mist_light: OmniLight3D
var _mist_fireflies: Array[Sprite3D] = []
var _mist_motes: GPUParticles3D
var _wind_ring: MeshInstance3D
var _wind_ring_mat: ShaderMaterial
var _wind_wisps: Array[Sprite3D] = []
var _wind_trail: GPUParticles3D
var _spore_motes: GPUParticles3D
var _flash_rect: ColorRect
var _flash_tween: Tween
var _hop_tween: Tween
var _visual_rest_y: float = 0.0
var _callout_layer: CanvasLayer
var _active_callouts: Array[Dictionary] = []
var _last_callout_seconds: float = -10.0
var _last_callout_text: String = ""


## Returns a shared soft Gaussian circular orb texture with transparent perimeter for rounded FX.
static func get_soft_orb_texture() -> ImageTexture:
	if _cached_orb_texture != null:
		return _cached_orb_texture
	var img := Image.create(ORB_TEXTURE_SIZE, ORB_TEXTURE_SIZE, false, Image.FORMAT_RGBA8)
	var center := float(ORB_TEXTURE_SIZE - 1) * 0.5
	var inv_radius := 1.0 / maxf(center, 1.0)
	for y in ORB_TEXTURE_SIZE:
		for x in ORB_TEXTURE_SIZE:
			var dx := (float(x) - center) * inv_radius
			var dy := (float(y) - center) * inv_radius
			var d := sqrt(dx * dx + dy * dy)
			if d >= 1.0:
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, 0.0))
				continue
			# Bright circular core feathering smoothly into a delicate luminous halo.
			var core := 1.0 - smoothstep(0.0, 0.34, d)
			var halo := pow(1.0 - smoothstep(0.0, 1.0, d), 2.4)
			var alpha := clampf(core * 0.45 + halo * 0.72, 0.0, 1.0)
			var brightness := lerpf(0.86, 1.0, core)
			img.set_pixel(x, y, Color(brightness, brightness, brightness, alpha))
	_cached_orb_texture = ImageTexture.create_from_image(img)
	return _cached_orb_texture


func _ready() -> void:
	if not is_instance_valid(player):
		return
	if is_instance_valid(visual):
		_visual_rest_y = visual.position.y
	_soft_orb_texture = get_soft_orb_texture()
	_build_visual_nodes()
	if player.has_signal(&"mist_vision_started"):
		player.mist_vision_started.connect(_on_mist_vision_started)
	if player.has_signal(&"speed_boost_started"):
		player.speed_boost_started.connect(_on_speed_boost_started)
	if player.has_signal(&"dizzy_started"):
		player.dizzy_started.connect(_on_dizzy_started)
	if is_instance_valid(health):
		health.damaged.connect(_on_player_damaged)
		health.died.connect(_on_player_died)


func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	var step := maxf(delta, 0.0)
	_elapsed_seconds += step

	_sync_mist_visuals(player.has_mist_vision())
	_sync_wind_visuals(player.has_speed_boost(), step)

	var spore_active := player.is_poisoned() or player.is_dizzy() or player.is_snared()
	if is_instance_valid(_spore_motes):
		_spore_motes.emitting = spore_active
	_update_screen_callouts(step)


func _build_visual_nodes() -> void:
	var mist_built := _create_soft_halo_ring(
		"MistSightRing", MIST_AURA_DIAMETER, MIST_COLOR, 0.06, 0.37, 0.075, 2.4, 0.12
	)
	_mist_ring = mist_built["mesh"] as MeshInstance3D
	_mist_ring_mat = mist_built["material"] as ShaderMaterial

	var light := OmniLight3D.new()
	light.name = "MistSightLight"
	light.position = Vector3(0.0, 1.15, 0.25)
	light.light_color = MIST_COLOR
	light.light_energy = MIST_LIGHT_BASE_ENERGY
	light.omni_range = 5.6
	light.omni_attenuation = 1.2
	light.visible = false
	add_child(light)
	_mist_light = light

	_mist_fireflies = _create_orbit_orbs(
		"MistFirefly", MIST_ORBIT_FIREFLY_COUNT, 0.0050, Color(1.0, 0.98, 0.68, 0.98)
	)
	_mist_motes = _create_aura_particles(
		"MistSightMotes",
		14,
		1.35,
		Vector3(0.0, 0.58, 0.0),
		MIST_COLOR,
		0.11,
		0.38,
		0.78,
		24.0,
	)

	var wind_built := _create_soft_halo_ring(
		"WindSurgeRing", WIND_AURA_DIAMETER, WIND_COLOR, 0.11, 0.35, 0.085, 6.2, 0.09
	)
	_wind_ring = wind_built["mesh"] as MeshInstance3D
	_wind_ring_mat = wind_built["material"] as ShaderMaterial

	_wind_wisps = _create_orbit_orbs(
		"WindWisp", WIND_ORBIT_COUNT, 0.0046, Color(0.55, 1.0, 0.95, 0.98)
	)
	_wind_trail = _create_aura_particles(
		"WindSurgeTrail",
		18,
		0.55,
		Vector3(0.0, 0.45, 0.0),
		WIND_COLOR,
		0.12,
		1.0,
		2.0,
		42.0,
	)

	_spore_motes = _create_aura_particles(
		"SporeDebuffMotes",
		14,
		1.05,
		Vector3(0.0, 0.65, 0.0),
		SPORE_COLOR,
		0.12,
		0.40,
		0.85,
		48.0,
	)

	var flash_layer := CanvasLayer.new()
	flash_layer.name = "FloraScreenFlashLayer"
	flash_layer.layer = SCREEN_FLASH_LAYER
	add_child(flash_layer)
	var rect := ColorRect.new()
	rect.name = "FloraScreenFlash"
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color(1.0, 1.0, 1.0, 0.0)
	rect.visible = false
	flash_layer.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash_rect = rect

	# Keep popup callouts strictly above ScreenFogVeil (layer = -1) so fog never washes out text.
	var callout_layer := CanvasLayer.new()
	callout_layer.name = "FloraCalloutLayer"
	callout_layer.layer = CALLOUT_LAYER
	add_child(callout_layer)
	_callout_layer = callout_layer


func _create_orbit_orbs(
	prefix: String, count: int, pixel_size: float, color: Color
) -> Array[Sprite3D]:
	var orbs: Array[Sprite3D] = []
	for i in count:
		var orb := Sprite3D.new()
		orb.name = "%s%d" % [prefix, i]
		orb.texture = _soft_orb_texture
		orb.pixel_size = pixel_size
		orb.modulate = color
		orb.shaded = false
		orb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		orb.no_depth_test = true
		orb.render_priority = 4
		orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		orb.visible = false
		add_child(orb)
		orbs.append(orb)
	return orbs


func _create_soft_halo_ring(
	node_name: String,
	diameter: float,
	color: Color,
	height: float,
	ring_radius: float,
	ring_width: float,
	shimmer_speed: float,
	inner_glow: float,
) -> Dictionary:
	var ring := MeshInstance3D.new()
	ring.name = node_name
	ring.position = Vector3(0.0, height, 0.0)
	ring.visible = false
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var plane := PlaneMesh.new()
	plane.size = Vector2(diameter, diameter)
	var mat := ShaderMaterial.new()
	mat.shader = HALO_RING_SHADER
	mat.render_priority = 3
	mat.set_shader_parameter("ring_color", color)
	mat.set_shader_parameter("ring_radius", ring_radius)
	mat.set_shader_parameter("ring_width", ring_width)
	mat.set_shader_parameter("shimmer_speed", shimmer_speed)
	mat.set_shader_parameter("inner_glow_strength", inner_glow)
	mat.set_shader_parameter("opacity", 0.42)
	plane.material = mat
	ring.mesh = plane
	add_child(ring)
	return {"mesh": ring, "material": mat}


func _create_aura_particles(
	node_name: String,
	count: int,
	lifetime: float,
	offset: Vector3,
	color: Color,
	quad_size: float,
	speed_min: float,
	speed_max: float,
	spread_degrees: float,
) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.name = node_name
	particles.amount = count
	particles.lifetime = lifetime
	particles.local_coords = false
	particles.emitting = false
	particles.position = offset
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.22, 0.72, 1.0])
	gradient.colors = PackedColorArray(
		[
			Color(color.r, color.g, color.b, 0.0),
			Color(1.0, 1.0, 1.0, 0.88),
			Color(color.r, color.g, color.b, 0.65),
			Color(color.r, color.g, color.b, 0.0),
		]
	)
	var color_tex := GradientTexture1D.new()
	color_tex.gradient = gradient

	var scale_curve := Curve.new()
	scale_curve.add_point(Vector2(0.0, 0.35))
	scale_curve.add_point(Vector2(0.32, 1.0))
	scale_curve.add_point(Vector2(1.0, 0.15))
	var scale_tex := CurveTexture.new()
	scale_tex.curve = scale_curve

	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	proc.emission_sphere_radius = 0.58
	proc.direction = Vector3.UP
	proc.spread = spread_degrees
	proc.initial_velocity_min = speed_min
	proc.initial_velocity_max = speed_max
	proc.gravity = Vector3(0.0, 0.18, 0.0)
	proc.scale_min = 0.65
	proc.scale_max = 1.25
	proc.scale_curve = scale_tex
	proc.color_ramp = color_tex
	particles.process_material = proc

	var quad := QuadMesh.new()
	quad.size = Vector2(quad_size, quad_size)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _soft_orb_texture
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	mat.no_depth_test = true
	mat.render_priority = 4
	quad.material = mat
	particles.draw_pass_1 = quad
	add_child(particles)
	return particles


func _sync_mist_visuals(active: bool) -> void:
	if is_instance_valid(_mist_ring):
		_mist_ring.visible = active
		if active:
			var pulse := 0.5 + 0.5 * sin(_elapsed_seconds * 2.6)
			var scale_xy := lerpf(0.95, 1.05, pulse)
			_mist_ring.scale = Vector3(scale_xy, 1.0, scale_xy)
			if _mist_ring_mat != null:
				_mist_ring_mat.set_shader_parameter("opacity", lerpf(0.32, 0.50, pulse))
	if is_instance_valid(_mist_light):
		_mist_light.visible = active
		if active:
			_mist_light.light_energy = (
				MIST_LIGHT_BASE_ENERGY + sin(_elapsed_seconds * 2.8) * MIST_LIGHT_PULSE_ENERGY
			)
	_animate_orbit_orbs(_mist_fireflies, active, MIST_ORBIT_RADIUS, 1.9, 0.72, 0.22, 1.6, 4.2)
	if is_instance_valid(_mist_motes):
		_mist_motes.emitting = active


func _sync_wind_visuals(active: bool, delta: float) -> void:
	if is_instance_valid(_wind_ring):
		_wind_ring.visible = active
		if active:
			_wind_ring.rotation.y += delta * WIND_SPIN_RADIANS_PER_SECOND
			var stretch := 1.0 + sin(_elapsed_seconds * 7.5) * 0.08
			_wind_ring.scale = Vector3(stretch, 1.0, 0.94)
			if _wind_ring_mat != null:
				_wind_ring_mat.set_shader_parameter(
					"opacity", 0.36 + 0.14 * sin(_elapsed_seconds * 6.5)
				)
	_animate_orbit_orbs(_wind_wisps, active, WIND_ORBIT_RADIUS, 4.4, 0.62, 0.18, 2.2, 6.2)
	if is_instance_valid(_wind_trail):
		_wind_trail.emitting = active


func _animate_orbit_orbs(
	orbs: Array[Sprite3D],
	active: bool,
	radius: float,
	orbit_speed: float,
	base_height: float,
	bob_amp: float,
	bob_freq: float,
	pulse_speed: float,
) -> void:
	var count := maxi(orbs.size(), 1)
	for i in orbs.size():
		var orb := orbs[i]
		if not is_instance_valid(orb):
			continue
		orb.visible = active
		if active:
			var phase := _elapsed_seconds * orbit_speed + float(i) * (TAU / float(count))
			var orbit_y := base_height + sin(phase * bob_freq + float(i)) * bob_amp
			orb.position = Vector3(cos(phase) * radius, orbit_y, sin(phase) * radius)
			var glow := 0.78 + 0.22 * sin(_elapsed_seconds * pulse_speed + float(i) * 2.0)
			orb.scale = Vector3.ONE * glow


func _on_mist_vision_started(_duration_seconds: float) -> void:
	_play_screen_flash(MIST_COLOR, 0.16, 0.42)
	_spawn_player_pulse_ring(MIST_COLOR, 4.4, 0.48)
	_spawn_player_callout("MIST SIGHT! Clears Fog", MIST_COLOR)


func _on_speed_boost_started(_duration_seconds: float, _multiplier: float) -> void:
	_play_screen_flash(WIND_COLOR, 0.14, 0.36)
	_spawn_player_pulse_ring(WIND_COLOR, 4.0, 0.4)
	_play_wind_hop()
	_spawn_player_callout("WIND SURGE! Blast + Speed", WIND_COLOR)


func _on_dizzy_started(_duration_seconds: float) -> void:
	_play_screen_flash(SPORE_COLOR, 0.13, 0.36)
	_spawn_player_pulse_ring(SPORE_COLOR, 3.4, 0.4)
	_spawn_player_callout("MIRE SPORES! Dizzy & Slow", SPORE_COLOR)


func _play_wind_hop() -> void:
	if not is_instance_valid(visual):
		return
	if _hop_tween != null and _hop_tween.is_valid():
		_hop_tween.kill()
	visual.position.y = _visual_rest_y
	_hop_tween = create_tween()
	(
		_hop_tween
		. tween_property(
			visual, "position:y", _visual_rest_y + HOP_HEIGHT_METERS, HOP_DURATION_SECONDS * 0.42
		)
		. set_trans(Tween.TRANS_QUAD)
		. set_ease(Tween.EASE_OUT)
	)
	(
		_hop_tween
		. tween_property(visual, "position:y", _visual_rest_y, HOP_DURATION_SECONDS * 0.58)
		. set_trans(Tween.TRANS_QUAD)
		. set_ease(Tween.EASE_IN)
	)


func _spawn_player_pulse_ring(
	color: Color, target_diameter: float, duration_seconds: float
) -> void:
	if not is_instance_valid(player) or not is_inside_tree():
		return
	var ring := MeshInstance3D.new()
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.0, 1.0)
	var mat := ShaderMaterial.new()
	mat.shader = HALO_RING_SHADER
	mat.render_priority = 3
	mat.set_shader_parameter("ring_color", color)
	mat.set_shader_parameter("ring_radius", 0.36)
	mat.set_shader_parameter("ring_width", 0.085)
	mat.set_shader_parameter("inner_glow_strength", 0.06)
	mat.set_shader_parameter("opacity", 0.85)
	plane.material = mat
	ring.mesh = plane
	add_child(ring)
	ring.top_level = true
	ring.global_position = player.global_position + Vector3(0.0, 0.14, 0.0)
	ring.scale = Vector3(1.1, 1.0, 1.1)
	var tween := ring.create_tween()
	(
		tween
		. tween_property(
			ring, "scale", Vector3(target_diameter, 1.0, target_diameter), duration_seconds
		)
		. set_trans(Tween.TRANS_QUAD)
		. set_ease(Tween.EASE_OUT)
	)
	tween.parallel().tween_method(
		func(val: float) -> void:
			if is_instance_valid(mat):
				mat.set_shader_parameter("opacity", val),
		0.85,
		0.0,
		duration_seconds,
	)
	tween.tween_callback(ring.queue_free)


func _spawn_player_callout(text: String, color: Color) -> void:
	if (
		text.is_empty()
		or not is_instance_valid(player)
		or not is_instance_valid(_callout_layer)
		or not is_inside_tree()
	):
		return
	if (
		text == _last_callout_text
		and _elapsed_seconds - _last_callout_seconds < CALLOUT_DEDUPE_SECONDS
	):
		return
	_last_callout_seconds = _elapsed_seconds
	_last_callout_text = text

	# Push active callouts upward so stacked announcements never collide in screen space.
	for active_item: Dictionary in _active_callouts:
		active_item["stack_offset_y"] = (
			float(active_item["stack_offset_y"]) - CALLOUT_STAGGER_PIXELS
		)
		_update_single_callout(active_item)

	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", CALLOUT_FONT)
	label.add_theme_font_size_override("font_size", CALLOUT_FONT_SIZE)
	var bright := color.lerp(Color.WHITE, 0.35)
	label.add_theme_color_override("font_color", Color(bright.r, bright.g, bright.b, 1.0))
	label.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.07, 0.98))
	label.add_theme_constant_override("outline_size", 8)
	_callout_layer.add_child(label)

	var anchor_world := player.global_position + Vector3(0.0, CALLOUT_HEIGHT_OFFSET_METERS, 0.0)
	(
		_active_callouts
		. append(
			{
				"label": label,
				"world_pos": anchor_world,
				"stack_offset_y": 0.0,
				"elapsed": 0.0,
			}
		)
	)
	_update_single_callout(_active_callouts.back())


func _update_screen_callouts(delta: float) -> void:
	if _active_callouts.is_empty():
		return
	for i in range(_active_callouts.size() - 1, -1, -1):
		var item: Dictionary = _active_callouts[i]
		var label := item["label"] as Label
		var elapsed := float(item["elapsed"]) + delta
		item["elapsed"] = elapsed
		if not is_instance_valid(label) or elapsed >= CALLOUT_LIFETIME_SECONDS:
			if is_instance_valid(label):
				label.queue_free()
			_active_callouts.remove_at(i)
			continue
		_update_single_callout(item)


func _update_single_callout(item: Dictionary) -> void:
	var label := item["label"] as Label
	if not is_instance_valid(label):
		return
	var elapsed := float(item["elapsed"])
	var progress := clampf(elapsed / CALLOUT_LIFETIME_SECONDS, 0.0, 1.0)
	var world_anchor: Vector3 = (
		(
			player.global_position + Vector3(0.0, CALLOUT_HEIGHT_OFFSET_METERS, 0.0)
			if is_instance_valid(player)
			else item["world_pos"]
		)
		as Vector3
	)
	var screen_pos := _project_world_to_screen(world_anchor)
	var rise_px := ease(progress, 0.45) * CALLOUT_RISE_PIXELS
	var label_size := label.get_combined_minimum_size()
	label.size = label_size
	label.position = Vector2(
		screen_pos.x - label_size.x * 0.5,
		screen_pos.y + float(item["stack_offset_y"]) - rise_px - label_size.y * 0.5,
	)
	label.pivot_offset = label_size * 0.5
	var pop_scale := 1.0
	if progress < 0.12:
		pop_scale = lerpf(0.75, 1.14, progress / 0.12)
	elif progress < 0.24:
		pop_scale = lerpf(1.14, 1.0, (progress - 0.12) / 0.12)
	label.scale = Vector2.ONE * pop_scale
	label.modulate.a = 1.0 - smoothstep(0.62, 1.0, progress)


func _project_world_to_screen(world_pos: Vector3) -> Vector2:
	var viewport := get_viewport()
	if viewport == null:
		return Vector2(640.0, 240.0)
	var cam := viewport.get_camera_3d()
	if is_instance_valid(cam):
		return cam.unproject_position(world_pos)
	var vp_size := viewport.get_visible_rect().size
	return Vector2(vp_size.x * 0.5, vp_size.y * 0.36)


func _play_screen_flash(color: Color, max_alpha: float, duration_seconds: float) -> void:
	if not is_instance_valid(_flash_rect):
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_rect.color = Color(color.r, color.g, color.b, max_alpha)
	_flash_rect.show()
	_flash_tween = create_tween().set_ignore_time_scale(true)
	(
		_flash_tween
		. tween_property(_flash_rect, "color:a", 0.0, duration_seconds)
		. set_trans(Tween.TRANS_QUAD)
		. set_ease(Tween.EASE_OUT)
	)
	_flash_tween.tween_callback(_flash_rect.hide)


func _on_player_damaged(_amount: float) -> void:
	if _hop_tween != null and _hop_tween.is_valid():
		_hop_tween.kill()
		if is_instance_valid(visual):
			visual.position.y = _visual_rest_y


func _on_player_died() -> void:
	_on_player_damaged(0.0)
	_sync_mist_visuals(false)
	_sync_wind_visuals(false, 0.0)
	if is_instance_valid(_spore_motes):
		_spore_motes.emitting = false
