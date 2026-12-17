class_name WaterGeyserVfx
extends Node3D
## All visuals of one sea geyser strike: the boiling warning pool, the inked jets, the splash
## crown, spray and the wet patch left behind. StormStrike owns timing and damage and drives it
## with show_warning(), erupt() and show_aftermath().

const COLUMN_SHADER := preload("res://world/gimmick/storm/geyser_column.gdshader")
const GROUND_SHADER := preload("res://world/gimmick/storm/geyser_ground.gdshader")
const DROPLET_SHADER := preload("res://world/gimmick/storm/geyser_droplet.gdshader")
const SPLASH_SHADER := preload("res://gameplay/charms/active/tide_splash.gdshader")
const INK_COLOR := Color(0.03, 0.17, 0.3)
## The ground quad is wider than the hit circle so ripples can run past it.
const GROUND_QUAD_SCALE := 2.8
const GROUND_LIFT_METERS := 0.05
const MAIN_JET_METERS := Vector2(3.6, 6.4)
const SIDE_JET_METERS := Vector2(1.8, 3.4)
## Side jets as ground offsets in shares of the hit radius; positive z is nearer the camera.
const SIDE_JET_OFFSETS: Array[Vector2] = [Vector2(-0.56, 0.22), Vector2(0.6, -0.18)]
const SIDE_JET_DELAY_SECONDS := 0.07
## A pattern geyser has one jet, so it stands taller.
const PATTERN_JET_SCALE := 1.25
const RISE_SECONDS := 0.16
const RISE_OVERSHOOT := 0.14
const HOLD_SECONDS := 0.34
const COLLAPSE_SECONDS := 0.55
const RIPPLE_SECONDS := 0.75
const SPLASH_SECONDS := 0.72
const SPLASH_WIDTH_PER_RADIUS := 2.5
const SPLASH_HEIGHT_METERS := 1.9
## Pushes the splash crown in front of the main jet's foot.
const SPLASH_FORWARD_METERS := 0.25
const RAIN_DELAY_SECONDS := 0.28
const RAIN_HEIGHT_METERS := 3.9
const SEED_RANGE := 100.0

const BUBBLE_COUNT := 16
const BUBBLE_LIFETIME_SECONDS := 0.45
const BUBBLE_START_RATE := 0.45
const BUBBLE_END_RATE := 1.5
const SPRAY_COUNT := 26
const SPRAY_LIFETIME_SECONDS := 0.9
const RAIN_COUNT := 20
const RAIN_LIFETIME_SECONDS := 0.65
const MIST_COUNT := 12
const MIST_LIFETIME_SECONDS := 1.0

var _profile: StormStrikeProfile
var _ground: ShaderMaterial
var _jets: Array[ShaderMaterial] = []
var _jet_delays: Array[float] = []
var _splash: MeshInstance3D
var _splash_material: ShaderMaterial
var _bubbles: CPUParticles3D
var _spray: CPUParticles3D
var _rain: CPUParticles3D
var _mist: CPUParticles3D
var _rain_started := false


## Call before adding the node to the tree.
func setup(strike_profile: StormStrikeProfile) -> void:
	_profile = strike_profile


func _ready() -> void:
	_build_parts()


## Builds every part without running the strike, so the loading screen can draw them once and
## compile their shaders before the first eruption. Call after setup(), before the tree.
func build_warmup_visuals() -> void:
	_build_parts()
	_splash.visible = true


func _build_parts() -> void:
	var radius := _profile.radius_meters
	_build_ground(radius)
	var main_size := MAIN_JET_METERS
	if _profile.part_of_pattern:
		main_size *= PATTERN_JET_SCALE
	_build_jet(main_size, Vector3.ZERO, 0.0)
	if not _profile.part_of_pattern:
		for offset: Vector2 in SIDE_JET_OFFSETS:
			var at := Vector3(offset.x, 0.0, offset.y) * radius
			_build_jet(SIDE_JET_METERS, at, SIDE_JET_DELAY_SECONDS)
	_build_splash(radius)
	_build_particles(radius)


## Longest time any part stays visible after the eruption.
func get_aftermath_seconds() -> float:
	return maxf(
		_profile.scorch_seconds,
		maxf(RAIN_DELAY_SECONDS + RAIN_LIFETIME_SECONDS, MIST_LIFETIME_SECONDS)
	)


func show_warning(progress: float) -> void:
	_ground.set_shader_parameter("progress", progress)
	_bubbles.emitting = true
	_bubbles.speed_scale = lerpf(BUBBLE_START_RATE, BUBBLE_END_RATE, progress)


func erupt() -> void:
	_ground.set_shader_parameter("erupted", 1.0)
	_bubbles.emitting = false
	_bubbles.visible = false
	_spray.restart()
	if _mist != null:
		_mist.restart()
	_splash.visible = true
	show_aftermath(0.0)


func show_aftermath(since_seconds: float) -> void:
	_ground.set_shader_parameter("ripple", clampf(since_seconds / RIPPLE_SECONDS, 0.0, 1.0))
	var wetness := 0.0
	if _profile.scorch_seconds > 0.0:
		wetness = 1.0 - smoothstep(0.35, 1.0, since_seconds / _profile.scorch_seconds)
	_ground.set_shader_parameter("wetness", wetness)

	for index in range(_jets.size()):
		var age := maxf(0.0, since_seconds - _jet_delays[index])
		_jets[index].set_shader_parameter("grow", _jet_growth(age))
		var collapse := clampf((age - RISE_SECONDS - HOLD_SECONDS) / COLLAPSE_SECONDS, 0.0, 1.0)
		_jets[index].set_shader_parameter("collapse", collapse)

	var splash := clampf(since_seconds / SPLASH_SECONDS, 0.0, 1.0)
	_splash_material.set_shader_parameter("progress", splash)
	_splash.visible = splash < 1.0

	if _rain != null and not _rain_started and since_seconds >= RAIN_DELAY_SECONDS:
		_rain_started = true
		_rain.restart()


## Shoots up fast, overshoots, then settles at full height.
func _jet_growth(age_seconds: float) -> float:
	var rise := clampf(age_seconds / RISE_SECONDS, 0.0, 1.0)
	var eased := 1.0 - pow(1.0 - rise, 3.0)
	var settle := clampf((age_seconds - RISE_SECONDS) / HOLD_SECONDS, 0.0, 1.0)
	return eased * (1.0 + RISE_OVERSHOOT * (1.0 - settle))


func _build_ground(radius: float) -> void:
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * radius * GROUND_QUAD_SCALE
	_ground = _make_material(GROUND_SHADER)
	_ground.set_shader_parameter("water_color", _profile.telegraph_color)
	_ground.set_shader_parameter("foam_color", _profile.core_color)
	_ground.set_shader_parameter("ink_color", INK_COLOR)
	_ground.set_shader_parameter("wet_color", _profile.scorch_color)
	_ground.set_shader_parameter("radius_ratio", 2.0 / GROUND_QUAD_SCALE)
	_ground.set_shader_parameter("seed", randf() * SEED_RANGE)
	_add_mesh("Ground", quad, _ground, Vector3.UP * GROUND_LIFT_METERS)


func _build_jet(size: Vector2, offset: Vector3, delay_seconds: float) -> void:
	var material := _make_water_material(COLUMN_SHADER)
	material.set_shader_parameter("size_meters", size)
	material.set_shader_parameter("grow", 0.0)
	material.set_shader_parameter("seed", randf() * SEED_RANGE)
	_add_mesh("Jet%d" % _jets.size(), _make_upright_quad(size), material, offset)
	_jets.append(material)
	_jet_delays.append(delay_seconds)


func _build_splash(radius: float) -> void:
	_splash_material = _make_material(SPLASH_SHADER)
	_splash_material.set_shader_parameter("body_color", _profile.glow_color)
	_splash_material.set_shader_parameter("foam_color", _profile.core_color)
	_splash_material.set_shader_parameter("ink_color", INK_COLOR)
	_splash_material.set_shader_parameter("seed", randf() * SEED_RANGE)
	_splash_material.render_priority = 1
	var size := Vector2(radius * SPLASH_WIDTH_PER_RADIUS, SPLASH_HEIGHT_METERS)
	_splash = _add_mesh(
		"Splash", _make_upright_quad(size), _splash_material, Vector3.BACK * SPLASH_FORWARD_METERS
	)
	_splash.visible = false


func _build_particles(radius: float) -> void:
	var bead := _make_water_material(DROPLET_SHADER)
	bead.render_priority = 2
	var puff := _make_water_material(DROPLET_SHADER)
	puff.set_shader_parameter("body_color", _profile.core_color)
	puff.set_shader_parameter("ink_width", 0.0)
	puff.set_shader_parameter("softness", 0.85)
	puff.render_priority = 1

	_bubbles = _make_particles("Bubbles", bead, BUBBLE_COUNT, BUBBLE_LIFETIME_SECONDS, 0.22)
	_bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_bubbles.emission_box_extents = Vector3(radius * 0.55, 0.0, radius * 0.55)
	_bubbles.direction = Vector3.UP
	_bubbles.spread = 12.0
	_bubbles.initial_velocity_min = 0.8
	_bubbles.initial_velocity_max = 2.2
	_bubbles.gravity = Vector3.DOWN * 7.0

	_spray = _make_particles("Spray", bead, SPRAY_COUNT, SPRAY_LIFETIME_SECONDS, 0.25)
	_spray.one_shot = true
	_spray.explosiveness = 0.88
	_spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_spray.emission_sphere_radius = radius * 0.3
	_spray.position.y = 0.4
	_spray.direction = Vector3.UP
	_spray.spread = 46.0
	_spray.initial_velocity_min = 6.0
	_spray.initial_velocity_max = 12.5
	_spray.gravity = Vector3.DOWN * 17.0
	if _profile.part_of_pattern:
		return

	_rain = _make_particles("Rain", bead, RAIN_COUNT, RAIN_LIFETIME_SECONDS, 0.17)
	_rain.one_shot = true
	_rain.explosiveness = 0.35
	_rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain.emission_box_extents = Vector3(radius, 0.5, radius * 0.7)
	_rain.position.y = RAIN_HEIGHT_METERS
	_rain.direction = Vector3.DOWN
	_rain.spread = 8.0
	_rain.initial_velocity_min = 1.0
	_rain.initial_velocity_max = 3.0
	_rain.gravity = Vector3.DOWN * 16.0

	_mist = _make_particles("Mist", puff, MIST_COUNT, MIST_LIFETIME_SECONDS, 1.3)
	_mist.one_shot = true
	_mist.explosiveness = 0.8
	_mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_mist.emission_sphere_radius = radius * 0.45
	_mist.position.y = 0.35
	_mist.direction = Vector3.UP
	_mist.spread = 85.0
	_mist.flatness = 0.75
	_mist.initial_velocity_min = 1.2
	_mist.initial_velocity_max = 2.8
	_mist.damping_min = 2.0
	_mist.damping_max = 3.0
	_mist.gravity = Vector3.UP * 0.5
	_mist.color = Color(1.0, 1.0, 1.0, 0.5)


## Particles stay local, so a geyser on a moving deck keeps its spray with it.
func _make_particles(
	node_name: String, material: Material, count: int, lifetime_seconds: float, size_meters: float
) -> CPUParticles3D:
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * size_meters
	mesh.material = material
	var particles := CPUParticles3D.new()
	particles.name = node_name
	particles.mesh = mesh
	particles.amount = count
	particles.lifetime = lifetime_seconds
	particles.local_coords = true
	particles.emitting = false
	particles.scale_amount_min = 0.55
	particles.scale_amount_max = 1.2
	particles.color_ramp = _make_fade_ramp()
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(particles)
	return particles


func _make_fade_ramp() -> Gradient:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.65, 1.0])
	ramp.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	return ramp


func _make_water_material(shader: Shader) -> ShaderMaterial:
	var material := _make_material(shader)
	material.set_shader_parameter("body_color", _profile.glow_color)
	material.set_shader_parameter("foam_color", _profile.core_color)
	material.set_shader_parameter("ink_color", INK_COLOR)
	return material


func _make_material(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	return material


## A quad standing on its bottom edge.
func _make_upright_quad(size: Vector2) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = size
	quad.center_offset = Vector3(0.0, size.y * 0.5, 0.0)
	return quad


func _add_mesh(node_name: String, mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.position = at
	add_child(instance)
	return instance
