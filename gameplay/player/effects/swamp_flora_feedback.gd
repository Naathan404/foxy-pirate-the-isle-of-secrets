class_name SwampFloraFeedback
extends Node3D
## Purely player-mounted visual feedback for Swamp Flora & Mud states (no floor rings or HUD text).

const HOP_DURATION_SECONDS: float = 0.36
const HOP_HEIGHT_METERS: float = 0.52
const MIRE_MOVE_SPEED_THRESHOLD: float = 0.2
const MIRE_SINK_METERS: float = 0.13
const MIRE_TRUDGE_SWAY_HZ: float = 5.4
const MIRE_TRUDGE_TILT_RADIANS: float = 0.075
const MIST_COLOR := Color(0.66, 1.0, 0.80, 1.0)
const MIST_LIGHT_BASE_ENERGY: float = 1.65
const MIST_LIGHT_PULSE_ENERGY: float = 0.42
const MIST_ORBIT_FIREFLY_COUNT: int = 5
const MIST_ORBIT_RADIUS: float = 0.96
const ORB_TEXTURE_SIZE: int = 64
const SPORE_COLOR := Color(0.95, 0.42, 1.0, 1.0)
const WIND_COLOR := Color(0.42, 0.98, 1.0, 1.0)
const WIND_ORBIT_COUNT: int = 4
const WIND_ORBIT_RADIUS: float = 0.88

static var _cached_orb_texture: ImageTexture

@export var player: Player
@export var visual: Node3D
@export var health: HealthComponent

var _elapsed_seconds: float = 0.0
var _soft_orb_texture: ImageTexture
var _mist_light: OmniLight3D
var _mist_fireflies: Array[Sprite3D] = []
var _mist_motes: GPUParticles3D
var _wind_wisps: Array[Sprite3D] = []
var _wind_trail: GPUParticles3D
var _spore_motes: GPUParticles3D
var _hop_tween: Tween
var _jolt_tween: Tween
var _visual_rest_y: float = 0.0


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
			# Crisp round core tapering smoothly into a visible luminous rim at gameplay camera distance.
			var core := 1.0 - smoothstep(0.12, 0.52, d)
			var halo := pow(1.0 - smoothstep(0.0, 1.0, d), 1.8)
			var alpha := clampf(core * 0.72 + halo * 0.65, 0.0, 1.0)
			var brightness := lerpf(0.88, 1.0, core)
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
	if player.has_signal(&"speed_boost_started"):
		player.speed_boost_started.connect(_on_speed_boost_started)
	if player.has_signal(&"action_rejected"):
		player.action_rejected.connect(_on_player_action_rejected)
	if is_instance_valid(health):
		health.damaged.connect(_on_player_damaged)
		health.died.connect(_on_player_died)


func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	var step := maxf(delta, 0.0)
	_elapsed_seconds += step

	_sync_mist_visuals(player.has_mist_vision())
	_sync_wind_visuals(player.has_speed_boost())
	_sync_mire_visuals(player.is_in_mud() and not player.has_speed_boost(), step)

	var spore_active := player.is_poisoned() or player.is_dizzy() or player.is_snared()
	if is_instance_valid(_spore_motes):
		_spore_motes.emitting = spore_active


func _build_visual_nodes() -> void:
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
		"MistFirefly", MIST_ORBIT_FIREFLY_COUNT, 0.0094, Color(1.0, 0.96, 0.54, 1.0)
	)
	_mist_motes = _create_aura_particles(
		"MistSightMotes",
		18,
		1.35,
		Vector3(0.0, 0.85, 0.0),
		MIST_COLOR,
		0.22,
		Vector2(0.42, 0.86),
		28.0,
	)

	_wind_wisps = _create_orbit_orbs(
		"WindWisp", WIND_ORBIT_COUNT, 0.0082, Color(0.46, 0.99, 1.0, 1.0)
	)
	_wind_trail = _create_aura_particles(
		"WindSurgeTrail",
		22,
		0.55,
		Vector3(0.0, 0.64, 0.0),
		WIND_COLOR,
		0.24,
		Vector2(1.0, 2.1),
		42.0,
	)

	_spore_motes = _create_aura_particles(
		"SporeDebuffMotes",
		22,
		1.05,
		Vector3(0.0, 0.88, 0.0),
		SPORE_COLOR,
		0.22,
		Vector2(0.45, 0.95),
		52.0,
	)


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
		orb.render_priority = 8
		orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		orb.visible = false
		add_child(orb)
		orbs.append(orb)
	return orbs


func _create_aura_particles(
	node_name: String,
	count: int,
	lifetime: float,
	offset: Vector3,
	color: Color,
	quad_size: float,
	speed_range: Vector2,
	spread_degrees: float,
	use_additive: bool = true,
	gravity_y: float = 0.18,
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
	var peak_color := (
		Color(1.0, 1.0, 1.0, 0.88) if use_additive else Color(color.r, color.g, color.b, 0.92)
	)
	gradient.colors = PackedColorArray(
		[
			Color(color.r, color.g, color.b, 0.0),
			peak_color,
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
	proc.emission_sphere_radius = 0.55
	proc.direction = Vector3.UP
	proc.spread = spread_degrees
	proc.initial_velocity_min = speed_range.x
	proc.initial_velocity_max = speed_range.y
	proc.gravity = Vector3(0.0, gravity_y, 0.0)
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
	if use_additive:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _soft_orb_texture
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	mat.no_depth_test = true
	mat.render_priority = 8
	quad.material = mat
	particles.draw_pass_1 = quad
	add_child(particles)
	return particles


func _sync_mist_visuals(active: bool) -> void:
	if is_instance_valid(_mist_light):
		_mist_light.visible = active
		if active:
			_mist_light.light_energy = (
				MIST_LIGHT_BASE_ENERGY + sin(_elapsed_seconds * 2.8) * MIST_LIGHT_PULSE_ENERGY
			)
	_animate_orbit_orbs(_mist_fireflies, active, MIST_ORBIT_RADIUS, 1.9, 1.02, 0.22, 1.6, 4.2)
	if is_instance_valid(_mist_motes):
		_mist_motes.emitting = active


func _sync_wind_visuals(active: bool) -> void:
	_animate_orbit_orbs(_wind_wisps, active, WIND_ORBIT_RADIUS, 4.4, 0.82, 0.20, 2.2, 6.2)
	if is_instance_valid(_wind_trail):
		_wind_trail.emitting = active


func _sync_mire_visuals(active: bool, delta: float) -> void:
	var moving := (
		active
		and is_instance_valid(player)
		and Vector2(player.velocity.x, player.velocity.z).length() > MIRE_MOVE_SPEED_THRESHOLD
	)

	if is_instance_valid(visual) and (_hop_tween == null or not _hop_tween.is_valid()):
		var target_y := _visual_rest_y - (MIRE_SINK_METERS if active else 0.0)
		visual.position.y = move_toward(visual.position.y, target_y, maxf(delta, 0.016) * 1.4)
		if _jolt_tween == null or not _jolt_tween.is_valid():
			var target_tilt := (
				sin(_elapsed_seconds * MIRE_TRUDGE_SWAY_HZ) * MIRE_TRUDGE_TILT_RADIANS
				if moving
				else 0.0
			)
			visual.rotation.z = move_toward(
				visual.rotation.z, target_tilt, maxf(delta, 0.016) * 1.2
			)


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


func _on_speed_boost_started(_duration_seconds: float, _multiplier: float) -> void:
	_play_wind_hop()


func _on_player_action_rejected(action_name: StringName) -> void:
	if action_name != &"dash" or not is_instance_valid(player) or not player.is_in_mud():
		return
	if is_instance_valid(visual):
		if _jolt_tween != null and _jolt_tween.is_valid():
			_jolt_tween.kill()
		_jolt_tween = create_tween()
		_jolt_tween.tween_property(visual, "rotation:z", 0.09, 0.06)
		_jolt_tween.tween_property(visual, "rotation:z", -0.08, 0.07)
		_jolt_tween.tween_property(visual, "rotation:z", 0.0, 0.09)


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


func _on_player_damaged(_amount: float) -> void:
	if _hop_tween != null and _hop_tween.is_valid():
		_hop_tween.kill()
		if is_instance_valid(visual):
			visual.position.y = _visual_rest_y


func _on_player_died() -> void:
	_on_player_damaged(0.0)
	_sync_mist_visuals(false)
	_sync_wind_visuals(false)
	_sync_mire_visuals(false, 0.0)
	if is_instance_valid(_spore_motes):
		_spore_motes.emitting = false
	if is_instance_valid(visual):
		visual.rotation.z = 0.0
