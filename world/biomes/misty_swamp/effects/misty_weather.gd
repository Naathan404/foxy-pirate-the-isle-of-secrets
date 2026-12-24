class_name MistyWeather
extends Node3D
## Weather of one Misty Swamp district: rain, ash, petals, chaff, sparks or spores around Foxy.
## MistyRoomLook adds it from its `weather` export, so scenes never place it by hand.
##
## Kept cheap on purpose: one GPU emitter (two for rain) that follows Foxy, so the particle count
## does not grow with the room. It reuses the shared weather sprites and plain particle materials:
## no new shader, no extra full-screen pass, no shadow, no turbulence.

enum Kind { NONE, DRIZZLE, RAIN, ASH, PETALS, CHAFF, SPARKS, BLOOD_EMBERS, SPORES, MOTES }

const PLAYER_GROUP := &"player"
const STREAK: Texture2D = preload("res://assets/sprites/effects/weather/rain_streak.png")
const RIPPLE: Texture2D = preload("res://assets/sprites/effects/weather/rain_ripple.png")
const FLAKE: Texture2D = preload("res://assets/sprites/effects/weather/ash_flake.png")
const SPARK: Texture2D = preload("res://assets/sprites/effects/weather/ember_spark.png")
const AREA_HALF_METERS := Vector2(16.0, 12.0)
## The camera looks north, so the visible ground reaches further on that side of Foxy.
const AREA_OFFSET_Z_METERS := -2.0
const RAIN_HEIGHT_METERS := 13.0
const RAIN_LIFETIME_SECONDS := 0.62
const RAIN_SIZE_METERS := Vector2(0.1, 1.5)
const RAIN_COLOR := Color(0.8, 0.9, 1.0, 0.85)
const SPLASH_LIFETIME_SECONDS := 0.4
const SPLASH_SIZE_METERS := 0.6
const SPLASH_COLOR := Color(0.82, 0.9, 1.0, 0.45)
const RAIN_DROPS: Dictionary[Kind, int] = {Kind.DRIZZLE: 220, Kind.RAIN: 480}
const RAIN_SPLASHES: Dictionary[Kind, int] = {Kind.DRIZZLE: 35, Kind.RAIN: 80}
## Low graphics quality keeps the weather readable with half the particles.
const LOW_QUALITY_RATIO := 0.5
const DRIFT_FPS := 30
const RAIN_FPS := 60

## Everything that floats: `velocity` in m/s, `height` where it is born, `glow` adds light.
const DRIFTS: Dictionary[Kind, Dictionary] = {
	Kind.ASH:
	{
		"texture": FLAKE,
		"color": Color(0.2, 0.21, 0.24, 0.9),
		"count": 130,
		"size": 0.34,
		"height": 7.0,
		"velocity": Vector3(0.25, -0.85, 0.05),
		"lifetime": 8.0,
		"glow": false,
	},
	Kind.PETALS:
	{
		"texture": FLAKE,
		"color": Color(1.0, 0.56, 0.72, 0.95),
		"count": 110,
		"size": 0.42,
		"height": 6.0,
		"velocity": Vector3(1.1, -0.9, 0.25),
		"lifetime": 7.0,
		"glow": false,
	},
	Kind.CHAFF:
	{
		"texture": FLAKE,
		"color": Color(1.0, 0.86, 0.45, 0.9),
		"count": 110,
		"size": 0.32,
		"height": 2.0,
		"velocity": Vector3(2.6, -0.1, 0.4),
		"lifetime": 6.0,
		"glow": false,
	},
	Kind.SPARKS:
	{
		"texture": SPARK,
		"color": Color(1.0, 0.68, 0.28, 0.95),
		"count": 80,
		"size": 0.42,
		"height": 0.4,
		"velocity": Vector3(0.25, 0.85, 0.0),
		"lifetime": 6.0,
		"glow": true,
	},
	Kind.BLOOD_EMBERS:
	{
		"texture": SPARK,
		"color": Color(1.0, 0.3, 0.16, 0.95),
		"count": 90,
		"size": 0.4,
		"height": 0.3,
		"velocity": Vector3(0.45, 1.2, 0.0),
		"lifetime": 4.5,
		"glow": true,
	},
	Kind.SPORES:
	{
		"texture": SPARK,
		"color": Color(0.55, 0.75, 1.0, 0.95),
		"count": 90,
		"size": 0.46,
		"height": 0.4,
		"velocity": Vector3(0.1, 0.4, 0.05),
		"lifetime": 8.0,
		"glow": true,
	},
	Kind.MOTES:
	{
		"texture": SPARK,
		"color": Color(1.0, 0.94, 0.7, 0.75),
		"count": 70,
		"size": 0.36,
		"height": 3.0,
		"velocity": Vector3(0.15, -0.25, 0.05),
		"lifetime": 9.0,
		"glow": true,
	},
}

var kind := Kind.NONE
var _player: Node3D


func _ready() -> void:
	if RAIN_DROPS.has(kind):
		_add_rain()
	elif DRIFTS.has(kind):
		_add_drift(DRIFTS[kind])
	else:
		set_process(false)


func _process(_delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(PLAYER_GROUP) as Node3D
	if is_instance_valid(_player):
		var anchor := _player.global_position
		global_position = Vector3(anchor.x, global_position.y, anchor.z)


func _add_rain() -> void:
	var fall := _process_material(0.5)
	fall.particle_flag_align_y = true
	fall.direction = Vector3(0.2, -1.0, 0.06)
	fall.spread = 3.0
	fall.initial_velocity_min = 20.0
	fall.initial_velocity_max = 24.0
	var drop := QuadMesh.new()
	drop.size = RAIN_SIZE_METERS
	drop.material = _draw_material(STREAK, RAIN_COLOR, false, false)
	var rain := _emitter("Rain", RAIN_DROPS[kind], RAIN_LIFETIME_SECONDS, RAIN_FPS, fall, drop)
	rain.position.y = RAIN_HEIGHT_METERS

	var ring := PlaneMesh.new()
	ring.size = Vector2.ONE * SPLASH_SIZE_METERS
	ring.material = _draw_material(RIPPLE, SPLASH_COLOR, false, false)
	var splashes := _emitter(
		"Splashes",
		RAIN_SPLASHES[kind],
		SPLASH_LIFETIME_SECONDS,
		DRIFT_FPS,
		_process_material(0.0),
		ring
	)
	splashes.position.y = 0.4


func _add_drift(drift: Dictionary) -> void:
	var velocity: Vector3 = drift["velocity"]
	var motion := _process_material(1.5)
	motion.direction = velocity.normalized()
	motion.spread = 25.0
	motion.initial_velocity_min = velocity.length() * 0.6
	motion.initial_velocity_max = velocity.length() * 1.3
	motion.angle_min = -180.0
	motion.angle_max = 180.0
	motion.angular_velocity_min = -50.0
	motion.angular_velocity_max = 50.0
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * float(drift["size"])
	quad.material = _draw_material(drift["texture"], drift["color"], drift["glow"], true)
	var emitter := _emitter("Drift", drift["count"], drift["lifetime"], DRIFT_FPS, motion, quad)
	emitter.position.y = drift["height"]


func _emitter(
	emitter_name: String,
	count: int,
	lifetime_seconds: float,
	fps: int,
	motion: ParticleProcessMaterial,
	mesh: Mesh
) -> GPUParticles3D:
	var emitter := GPUParticles3D.new()
	emitter.name = emitter_name
	emitter.position.z = AREA_OFFSET_Z_METERS
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emitter.amount = count
	emitter.amount_ratio = _amount_ratio()
	emitter.lifetime = lifetime_seconds
	# Start with a full sky instead of filling up in front of the player.
	emitter.preprocess = lifetime_seconds
	emitter.fixed_fps = fps
	emitter.local_coords = false
	emitter.visibility_aabb = AABB(Vector3(-24.0, -16.0, -21.0), Vector3(48.0, 28.0, 42.0))
	emitter.process_material = motion
	emitter.draw_pass_1 = mesh
	add_child(emitter)
	return emitter


func _amount_ratio() -> float:
	var settings := get_node_or_null("/root/GameSettings")
	if settings == null or settings.call("get_quality") != 2:
		return 1.0
	return LOW_QUALITY_RATIO


func _process_material(height_half_meters: float) -> ParticleProcessMaterial:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 0.8, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	var motion := ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	motion.emission_box_extents = Vector3(
		AREA_HALF_METERS.x, height_half_meters, AREA_HALF_METERS.y
	)
	motion.gravity = Vector3.ZERO
	motion.scale_min = 0.6
	motion.scale_max = 1.3
	motion.color_ramp = ramp
	return motion


func _draw_material(
	texture: Texture2D, color: Color, glow: bool, billboard: bool
) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if glow else BaseMaterial3D.BLEND_MODE_MIX
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.albedo_color = color
	material.albedo_texture = texture
	if billboard:
		material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	return material
