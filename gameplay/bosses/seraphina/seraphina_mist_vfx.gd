extends RefCounted
## Mist and bright sparks shared by all of Seraphina's moves. They clean up after themselves
## and deal no damage.

const PUFF_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_mist_puff.gdshader")
const FOG_NOISE := preload("res://world/gimmick/fog/fog_noise.tres")
const SPARK_TEXTURE := preload("res://assets/sprites/enemies/firefly/firefly_spark_mote.png")

const IMPACT_COLOR := Color(0.80, 0.92, 0.88, 0.62)
const POISON_COLOR := Color(0.46, 0.96, 0.36, 0.72)
const CURSED_COLOR := Color(1.0, 0.42, 0.34, 0.66)
const MIST_SECONDS := 0.9
const MIST_LIFT_METERS := 0.45
const PUFFS_PER_METER := 4.0
const MIN_PUFFS := 6
const MAX_PUFFS := 26
const PUFF_SIZE_METERS := 1.9
# Above the warnings painted on the ground, so the mist seems to stand on it.
const RENDER_PRIORITY := 113
const SPARK_SECONDS := 0.65
const SPARK_SIZE_METERS := 0.34
const CRUMBLE_SPARK_COUNT := 60
const BURST_EXPLOSIVENESS := 0.95
const CRUMBLE_EXPLOSIVENESS := 0.6

# Shared by every burst, so a fight does not build them again and again.
static var _puff: QuadMesh
static var _spark: QuadMesh


static func poison_color(phase_index: int) -> Color:
	return CURSED_COLOR if phase_index >= 2 else POISON_COLOR


static func mist_burst(
	parent: Node, at: Vector3, radius: float, color: Color = IMPACT_COLOR
) -> void:
	## Mist pressed out along the ground up to the given radius.
	if not _can_spawn(parent):
		return
	var mist := CPUParticles3D.new()
	mist.name = "SeraphinaMistBurst"
	mist.amount = clampi(int(radius * PUFFS_PER_METER), MIN_PUFFS, MAX_PUFFS)
	mist.lifetime = MIST_SECONDS
	# It starts beside whatever came down, not hidden below it.
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	mist.emission_ring_axis = Vector3.UP
	mist.emission_ring_height = 0.2
	mist.emission_ring_radius = radius * 0.85
	mist.emission_ring_inner_radius = radius * 0.55
	mist.direction = Vector3.UP
	mist.spread = 60.0
	mist.initial_velocity_max = 0.6
	mist.radial_accel_min = radius * 0.5
	mist.radial_accel_max = radius * 1.1
	mist.gravity = Vector3.UP * 0.7
	mist.scale_amount_min = 0.7
	mist.scale_amount_max = 1.4
	var growth := Curve.new()
	growth.add_point(Vector2(0.0, 0.4))
	growth.add_point(Vector2(1.0, 1.0))
	mist.scale_amount_curve = growth
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	ramp.colors = PackedColorArray([color, Color(color, color.a * 0.7), Color(color, 0.0)])
	mist.color_ramp = ramp
	mist.mesh = puff_mesh()
	_release(mist, parent, at + Vector3.UP * MIST_LIFT_METERS)


static func spark_burst(
	parent: Node, at: Vector3, color: Color, amount: int, spread_radius: float, force: float,
	direction: Vector3 = Vector3.UP
) -> void:
	## Bright motes thrown out of a blow.
	if not _can_spawn(parent):
		return
	var sparks := CPUParticles3D.new()
	sparks.name = "SeraphinaSparks"
	sparks.amount = amount
	sparks.lifetime = SPARK_SECONDS
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = spread_radius
	sparks.direction = direction
	sparks.spread = 70.0
	sparks.initial_velocity_min = force * 0.5
	sparks.initial_velocity_max = force * 1.3
	sparks.gravity = Vector3.DOWN * 6.0
	sparks.scale_amount_min = 0.5
	sparks.scale_amount_max = 1.2
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	sparks.scale_amount_curve = shrink
	sparks.color = Color(color, 1.0)
	sparks.mesh = spark_mesh()
	_release(sparks, parent, at)


static func crumble_sparks(
	parent: Node, points: PackedVector3Array, color: Color, seconds: float
) -> void:
	## Motes that rise along a whole body while it falls apart.
	if not _can_spawn(parent):
		return
	var sparks := CPUParticles3D.new()
	sparks.name = "SeraphinaCrumble"
	sparks.top_level = true
	sparks.amount = CRUMBLE_SPARK_COUNT
	sparks.lifetime = seconds
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	sparks.emission_points = points
	sparks.direction = Vector3.UP
	sparks.spread = 60.0
	sparks.initial_velocity_min = 0.6
	sparks.initial_velocity_max = 2.4
	sparks.gravity = Vector3.ZERO
	sparks.color = Color(color, 1.0)
	sparks.mesh = spark_mesh()
	# The points are world positions.
	_release(sparks, parent, Vector3.ZERO, CRUMBLE_EXPLOSIVENESS)


static func puff_mesh() -> QuadMesh:
	if _puff == null:
		var material := ShaderMaterial.new()
		material.shader = PUFF_SHADER
		material.render_priority = RENDER_PRIORITY
		material.set_shader_parameter(&"noise_texture", FOG_NOISE)
		_puff = _quad(PUFF_SIZE_METERS, material)
	return _puff


static func spark_mesh() -> QuadMesh:
	if _spark == null:
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.vertex_color_use_as_albedo = true
		material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		material.albedo_texture = SPARK_TEXTURE
		material.render_priority = RENDER_PRIORITY + 1
		_spark = _quad(SPARK_SIZE_METERS, material)
	return _spark


static func _quad(size_meters: float, material: Material) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size_meters
	quad.material = material
	return quad


static func _release(
	particles: CPUParticles3D, parent: Node, at: Vector3,
	explosiveness: float = BURST_EXPLOSIVENESS
) -> void:
	particles.emitting = false
	particles.one_shot = true
	particles.explosiveness = explosiveness
	parent.add_child(particles)
	particles.global_position = at
	particles.finished.connect(particles.queue_free)
	particles.emitting = true


static func _can_spawn(parent: Node) -> bool:
	return (
		is_instance_valid(parent) and parent.is_inside_tree()
		and not parent.is_queued_for_deletion()
	)
