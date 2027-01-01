class_name MistyMist
extends Node3D
## The mist a Misty Skeleton turns into: it curls in and swallows the body, rolls along behind
## the drifting flame, and bursts open where the body steps out again.

const TEXTURE := preload("res://assets/sprites/effects/fog/fog_mote.png")
const PUFFS := preload("res://assets/sprites/enemies/misty_skeleton/mist_puffs.png")
const PUFF_FRAMES := 4
const PUFF_METERS := 1.15
const TRAIL_COUNT := 20
const TRAIL_SECONDS := 0.85
const SPARK_TRAIL_COUNT := 22
const GATHER_COUNT := 20
const GATHER_SECONDS := 0.62
const BURST_COUNT := 14
const BURST_SECONDS := 0.75
## High enough that the floor does not cut the puffs.
const HEIGHT_METERS := 0.6
const FREE_MARGIN_SECONDS := 0.2

static var _quad: QuadMesh
static var _processes: Dictionary[StringName, ParticleProcessMaterial] = {}

var _trail: GPUParticles3D
var _sparks: GPUParticles3D


func _ready() -> void:
	_trail = _make_particles(&"trail", TRAIL_COUNT, TRAIL_SECONDS)
	_trail.position.y = HEIGHT_METERS
	add_child(_trail)
	_sparks = MistyImpact.make_particles(&"spark")
	_sparks.amount = SPARK_TRAIL_COUNT
	_sparks.position.y = HEIGHT_METERS
	add_child(_sparks)


func set_trail(active: bool) -> void:
	_trail.emitting = active
	_sparks.emitting = active


## Curls inwards around a body that is melting away.
static func gather(parent: Node, at: Vector3, size: float = 1.0) -> void:
	_spawn(parent, at, size, &"gather", GATHER_COUNT, GATHER_SECONDS, 0.45)


## Bursts outwards where a body steps out or a mirage is blown away.
static func burst(parent: Node, at: Vector3, size: float = 1.0) -> void:
	_spawn(parent, at, size, &"burst", BURST_COUNT, BURST_SECONDS, 0.95)


## Detached parts for the loading screen, so their shaders compile before the first fight.
static func build_warmup_visuals() -> Array[Node]:
	var nodes: Array[Node] = []
	for kind: StringName in [&"trail", &"gather", &"burst"]:
		var particles := _make_particles(kind, 2, BURST_SECONDS)
		particles.emitting = true
		nodes.append(particles)
	nodes.append(MistyFlame.make(Vector2.ONE))
	nodes.append(MistyFlame.make_ground_glow())
	nodes.append(MistyImpact.make_ring())
	for kind: StringName in [&"mud", &"spark", &"chip"]:
		var burst_particles := MistyImpact.make_particles(kind)
		burst_particles.emitting = true
		nodes.append(burst_particles)
	nodes.append(MistyImpact.make_cracks(1.0))
	return nodes


static func _spawn(
	parent: Node,
	at: Vector3,
	size: float,
	kind: StringName,
	count: int,
	seconds: float,
	explosiveness: float
) -> void:
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var puff := _make_particles(kind, count, seconds)
	puff.one_shot = true
	puff.explosiveness = explosiveness
	parent.add_child(puff)
	puff.global_position = at + Vector3.UP * HEIGHT_METERS * size
	puff.scale = Vector3.ONE * size
	puff.restart()
	# Particles born last still need their whole life.
	puff.get_tree().create_timer(seconds * 2.0 + FREE_MARGIN_SECONDS).timeout.connect(
		puff.queue_free
	)


static func _make_particles(kind: StringName, count: int, seconds: float) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.emitting = false
	particles.amount = count
	particles.lifetime = seconds
	# Gathering mist is pulled to the middle of its own node.
	particles.local_coords = kind == &"gather"
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.visibility_aabb = AABB(Vector3(-6, -1, -6), Vector3(12, 6, 12))
	particles.process_material = _get_process(kind)
	particles.draw_pass_1 = _get_quad()
	return particles


static func _get_process(kind: StringName) -> ParticleProcessMaterial:
	if _processes.has(kind):
		return _processes[kind]
	var process := ParticleProcessMaterial.new()
	process.angle_min = -40.0
	process.angle_max = 40.0
	process.angular_velocity_min = -50.0
	process.angular_velocity_max = 50.0
	process.anim_offset_max = 1.0
	process.scale_min = 0.65
	process.scale_max = 1.2
	process.direction = Vector3.UP
	process.gravity = Vector3(0.0, 0.5, 0.0)
	# Size over life: [start, peak, end], the puffs shrink away as toon smoke does.
	var sizes: Array[float] = [0.35, 1.0, 0.0]
	match kind:
		&"gather":
			process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
			process.emission_ring_axis = Vector3.UP
			process.emission_ring_radius = 1.15
			process.emission_ring_inner_radius = 0.8
			process.emission_ring_height = 1.1
			process.initial_velocity_min = 0.5
			process.initial_velocity_max = 1.3
			process.spread = 20.0
			process.radial_accel_min = -6.5
			process.radial_accel_max = -4.5
			process.tangential_accel_min = 5.0
			process.tangential_accel_max = 8.0
		&"burst":
			process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			process.emission_box_extents = Vector3(0.3, 0.5, 0.3)
			process.initial_velocity_min = 1.8
			process.initial_velocity_max = 3.8
			process.spread = 85.0
			process.damping_min = 4.0
			process.damping_max = 6.0
			sizes = [0.7, 1.15, 0.0]
		_:
			process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			process.emission_box_extents = Vector3(0.25, 0.1, 0.25)
			process.initial_velocity_min = 0.2
			process.initial_velocity_max = 0.8
			process.spread = 60.0
			sizes = [0.6, 0.85, 0.0]
	var curve := Curve.new()
	curve.max_value = 1.5
	curve.add_point(Vector2(0.0, sizes[0]))
	curve.add_point(Vector2(0.35, sizes[1]))
	curve.add_point(Vector2(1.0, sizes[2]))
	var curve_texture := CurveTexture.new()
	curve_texture.curve = curve
	process.scale_curve = curve_texture
	_processes[kind] = process
	return process


static func _get_quad() -> QuadMesh:
	if _quad == null:
		var material := StandardMaterial3D.new()
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		material.billboard_keep_scale = true
		material.particles_anim_h_frames = PUFF_FRAMES
		material.particles_anim_v_frames = 1
		material.particles_anim_loop = false
		material.albedo_texture = PUFFS
		material.render_priority = 1
		_quad = QuadMesh.new()
		_quad.size = Vector2.ONE * PUFF_METERS
		_quad.material = material
	return _quad
