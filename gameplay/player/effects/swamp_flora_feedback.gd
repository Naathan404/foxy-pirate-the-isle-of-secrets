extends Node3D
## Player-owned visual feedback for Swamp Flora buffs and debuffs (Mist-Sight, Wind Surge, Spores).

const CALLOUT_FONT: FontFile = preload("res://assets/fonts/MarkoftheBeastBB.ttf")
const CALLOUT_HEIGHT_OFFSET_METERS: float = 2.65
const CALLOUT_LIFETIME_SECONDS: float = 1.5
const CALLOUT_RISE_METERS: float = 1.05
const CALLOUT_STAGGER_METERS: float = 0.65
const CALLOUT_STAGGER_WINDOW_SECONDS: float = 0.65
const HOP_DURATION_SECONDS: float = 0.36
const HOP_HEIGHT_METERS: float = 0.52
const MIST_AURA_RADIUS: float = 1.55
const MIST_COLOR := Color(0.58, 1.0, 0.84, 1.0)
const MIST_LIGHT_BASE_ENERGY: float = 1.45
const MIST_LIGHT_PULSE_ENERGY: float = 0.38
const SCREEN_FLASH_LAYER: int = 0
const SPORE_COLOR := Color(0.86, 0.36, 0.96, 1.0)
const WIND_AURA_RADIUS: float = 1.25
const WIND_COLOR := Color(0.32, 0.96, 1.0, 1.0)
const WIND_SPIN_RADIANS_PER_SECOND: float = 7.0

@export var player: Player
@export var visual: Node3D
@export var health: HealthComponent

var _elapsed_seconds: float = 0.0
var _mist_ring: MeshInstance3D
var _mist_ring_mat: StandardMaterial3D
var _mist_light: OmniLight3D
var _mist_motes: GPUParticles3D
var _wind_ring: MeshInstance3D
var _wind_ring_mat: StandardMaterial3D
var _wind_trail: GPUParticles3D
var _spore_motes: GPUParticles3D
var _flash_rect: ColorRect
var _flash_tween: Tween
var _hop_tween: Tween
var _visual_rest_y: float = 0.0
var _last_callout_seconds: float = -10.0
var _callout_stack_index: int = 0


func _ready() -> void:
	if not is_instance_valid(player):
		return
	if is_instance_valid(visual):
		_visual_rest_y = visual.position.y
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

	var mist_active := player.has_mist_vision()
	_sync_mist_visuals(mist_active)

	var wind_active := player.has_speed_boost()
	_sync_wind_visuals(wind_active, step)

	var spore_active := player.is_poisoned() or player.is_dizzy() or player.is_snared()
	if is_instance_valid(_spore_motes):
		_spore_motes.emitting = spore_active


func _build_visual_nodes() -> void:
	var mist_built := _create_aura_ring("MistSightRing", MIST_AURA_RADIUS, MIST_COLOR, 0.08)
	_mist_ring = mist_built["mesh"] as MeshInstance3D
	_mist_ring_mat = mist_built["material"] as StandardMaterial3D

	var light := OmniLight3D.new()
	light.name = "MistSightLight"
	light.position = Vector3(0.0, 1.2, 0.25)
	light.light_color = MIST_COLOR
	light.light_energy = MIST_LIGHT_BASE_ENERGY
	light.omni_range = 5.6
	light.omni_attenuation = 1.2
	light.visible = false
	add_child(light)
	_mist_light = light

	_mist_motes = _create_aura_particles(
		"MistSightMotes", 18, 1.15, Vector3(0.0, 0.48, 0.0), MIST_COLOR, 0.17, 0.9, 1.7
	)

	var wind_built := _create_aura_ring("WindSurgeRing", WIND_AURA_RADIUS, WIND_COLOR, 0.16)
	_wind_ring = wind_built["mesh"] as MeshInstance3D
	_wind_ring_mat = wind_built["material"] as StandardMaterial3D

	_wind_trail = _create_aura_particles(
		"WindSurgeTrail", 28, 0.48, Vector3(0.0, 0.42, 0.0), WIND_COLOR, 0.24, 1.8, 3.6
	)

	_spore_motes = _create_aura_particles(
		"SporeDebuffMotes", 18, 0.95, Vector3(0.0, 0.65, 0.0), SPORE_COLOR, 0.2, 0.55, 1.2
	)

	var layer := CanvasLayer.new()
	layer.name = "FloraScreenFlashLayer"
	layer.layer = SCREEN_FLASH_LAYER
	add_child(layer)
	var rect := ColorRect.new()
	rect.name = "FloraScreenFlash"
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color(1.0, 1.0, 1.0, 0.0)
	rect.visible = false
	layer.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash_rect = rect


func _create_aura_ring(node_name: String, radius: float, color: Color, height: float) -> Dictionary:
	var ring := MeshInstance3D.new()
	ring.name = node_name
	ring.position = Vector3(0.0, height, 0.0)
	ring.scale = Vector3(radius, 0.14, radius)
	ring.visible = false
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var torus := TorusMesh.new()
	torus.inner_radius = 0.84
	torus.outer_radius = 1.0
	torus.rings = 32
	torus.ring_segments = 4
	ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = true
	mat.albedo_color = Color(color.r, color.g, color.b, 0.58)
	ring.material_override = mat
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
) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.name = node_name
	particles.amount = count
	particles.lifetime = lifetime
	particles.local_coords = false
	particles.emitting = false
	particles.position = offset
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(0.48, 0.28, 0.48)
	proc.direction = Vector3.UP
	proc.spread = 52.0
	proc.initial_velocity_min = speed_min
	proc.initial_velocity_max = speed_max
	proc.gravity = Vector3(0.0, 0.25, 0.0)
	proc.scale_min = 0.7
	proc.scale_max = 1.35
	particles.process_material = proc
	var quad := QuadMesh.new()
	quad.size = Vector2(quad_size, quad_size)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, 0.85)
	quad.material = mat
	particles.draw_pass_1 = quad
	add_child(particles)
	return particles


func _sync_mist_visuals(active: bool) -> void:
	if is_instance_valid(_mist_ring):
		_mist_ring.visible = active
		if active:
			var pulse := 0.5 + 0.5 * sin(_elapsed_seconds * 3.2)
			var scale_xy := MIST_AURA_RADIUS * lerpf(0.92, 1.08, pulse)
			_mist_ring.scale = Vector3(scale_xy, 0.14, scale_xy)
			if _mist_ring_mat != null:
				_mist_ring_mat.albedo_color.a = lerpf(0.36, 0.66, pulse)
	if is_instance_valid(_mist_light):
		_mist_light.visible = active
		if active:
			_mist_light.light_energy = (
				MIST_LIGHT_BASE_ENERGY + sin(_elapsed_seconds * 3.2) * MIST_LIGHT_PULSE_ENERGY
			)
	if is_instance_valid(_mist_motes):
		_mist_motes.emitting = active


func _sync_wind_visuals(active: bool, delta: float) -> void:
	if is_instance_valid(_wind_ring):
		_wind_ring.visible = active
		if active:
			_wind_ring.rotation.y += delta * WIND_SPIN_RADIANS_PER_SECOND
			var stretch := WIND_AURA_RADIUS * (1.0 + sin(_elapsed_seconds * 9.0) * 0.12)
			_wind_ring.scale = Vector3(stretch, 0.16, WIND_AURA_RADIUS * 0.9)
			if _wind_ring_mat != null:
				_wind_ring_mat.albedo_color.a = 0.5 + 0.25 * sin(_elapsed_seconds * 8.0)
	if is_instance_valid(_wind_trail):
		_wind_trail.emitting = active


func _on_mist_vision_started(_duration_seconds: float) -> void:
	_play_screen_flash(MIST_COLOR, 0.18, 0.45)
	_spawn_player_pulse_ring(MIST_COLOR, 3.6, 0.45)
	_spawn_player_callout("MIST SIGHT! Clears Fog", MIST_COLOR)


func _on_speed_boost_started(_duration_seconds: float, _multiplier: float) -> void:
	_play_screen_flash(WIND_COLOR, 0.16, 0.38)
	_spawn_player_pulse_ring(WIND_COLOR, 3.4, 0.38)
	_play_wind_hop()
	_spawn_player_callout("WIND SURGE! Blast + Speed", WIND_COLOR)


func _on_dizzy_started(_duration_seconds: float) -> void:
	_play_screen_flash(SPORE_COLOR, 0.14, 0.38)
	_spawn_player_pulse_ring(SPORE_COLOR, 2.8, 0.4)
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


func _spawn_player_pulse_ring(color: Color, target_radius: float, duration_seconds: float) -> void:
	if not is_instance_valid(player) or not is_inside_tree():
		return
	var ring := MeshInstance3D.new()
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var torus := TorusMesh.new()
	torus.inner_radius = 0.72
	torus.outer_radius = 1.0
	torus.rings = 32
	torus.ring_segments = 4
	ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = true
	mat.albedo_color = Color(color.r, color.g, color.b, 0.9)
	ring.material_override = mat
	add_child(ring)
	ring.top_level = true
	ring.global_position = player.global_position + Vector3(0.0, 0.15, 0.0)
	ring.scale = Vector3(0.45, 0.16, 0.45)
	var tween := ring.create_tween()
	(
		tween
		. tween_property(
			ring, "scale", Vector3(target_radius, 0.06, target_radius), duration_seconds
		)
		. set_trans(Tween.TRANS_QUAD)
		. set_ease(Tween.EASE_OUT)
	)
	tween.parallel().tween_property(mat, "albedo_color:a", 0.0, duration_seconds).set_ease(
		Tween.EASE_IN
	)
	tween.tween_callback(ring.queue_free)


func _spawn_player_callout(text: String, color: Color) -> void:
	if text.is_empty() or not is_instance_valid(player) or not is_inside_tree():
		return
	if _elapsed_seconds - _last_callout_seconds < CALLOUT_STAGGER_WINDOW_SECONDS:
		_callout_stack_index = (_callout_stack_index + 1) % 3
	else:
		_callout_stack_index = 0
	_last_callout_seconds = _elapsed_seconds
	var callout := Label3D.new()
	callout.text = text
	callout.font = CALLOUT_FONT
	callout.font_size = 72
	callout.pixel_size = 0.01
	callout.outline_size = 24
	callout.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	callout.no_depth_test = true
	callout.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var bright := color.lerp(Color.WHITE, 0.25)
	callout.modulate = Color(bright.r, bright.g, bright.b, 1.0)
	callout.outline_modulate = Color(0.03, 0.04, 0.06, 0.98)
	add_child(callout)
	callout.top_level = true
	var y_offset := (
		CALLOUT_HEIGHT_OFFSET_METERS + float(_callout_stack_index) * CALLOUT_STAGGER_METERS
	)
	callout.global_position = player.global_position + Vector3(0.0, y_offset, 0.0)
	callout.scale = Vector3.ONE * 0.55
	var tween := callout.create_tween()
	(
		tween
		. tween_property(callout, "scale", Vector3.ONE * 1.18, 0.12)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)
	tween.tween_property(callout, "scale", Vector3.ONE, 0.12)
	(
		tween
		. parallel()
		. tween_property(
			callout,
			"global_position:y",
			callout.global_position.y + CALLOUT_RISE_METERS,
			CALLOUT_LIFETIME_SECONDS
		)
		. set_trans(Tween.TRANS_QUAD)
		. set_ease(Tween.EASE_OUT)
	)
	(
		tween
		. parallel()
		. tween_property(callout, "modulate:a", 0.0, CALLOUT_LIFETIME_SECONDS * 0.45)
		. set_delay(CALLOUT_LIFETIME_SECONDS * 0.55)
	)
	(
		tween
		. parallel()
		. tween_property(callout, "outline_modulate:a", 0.0, CALLOUT_LIFETIME_SECONDS * 0.45)
		. set_delay(CALLOUT_LIFETIME_SECONDS * 0.55)
	)
	tween.tween_callback(callout.queue_free)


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
