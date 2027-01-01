class_name MistyImpact
extends RefCounted
## What the blows of a Misty Skeleton do to the ground: cracks, a ring of dust, flying mud
## and chips of bone. Green sparks belong to the soul. Presentation only.

const CRACK_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_ground_cracks.gdshader")
const RING_SHADER := preload("res://gameplay/enemies/misty_skeleton/misty_ring.gdshader")
const GLOW := Color(0.3, 1.0, 0.75)
const BONE := Color(0.87, 0.82, 0.66)
const MUD := Color(0.29, 0.25, 0.17)
const CRACK_COLOR := Color(0.06, 0.08, 0.05, 0.92)
const CRACK_LIFT_METERS := 0.045
const CRACK_RENDER_PRIORITY := 2
const CRACK_FADE_SECONDS := 0.9
const RING_LIFT_METERS := 0.08
const RING_SECONDS := 0.4
const MUD_COUNT := 18
const MUD_SECONDS := 0.65
const SPARK_COUNT := 14
const SPARK_SECONDS := 0.55
const FREE_MARGIN_SECONDS := 0.2

static var _ring_mesh: PlaneMesh
static var _clod_meshes: Dictionary[StringName, SphereMesh] = {}
static var _spark_mesh: QuadMesh
static var _processes: Dictionary[StringName, ParticleProcessMaterial] = {}


## Dust, mud and chips of bone where a strike hits the ground.
static func smash(parent: Node, at: Vector3, radius: float, cracks_open: bool = true) -> void:
	if not _can_spawn(parent):
		return
	if cracks_open:
		var cracks := add_cracks(parent, at, radius)
		open_cracks(cracks, 1.0)
		fade_cracks(cracks)
	# No wider than the warning was: it must not look as if it hurt outside.
	ring(parent, at, radius, true)
	burst(parent, at, &"mud", radius)
	burst(parent, at, &"chip", radius)


## Closed cracks on the ground; open them with `open_cracks`.
static func add_cracks(parent: Node, at: Vector3, radius: float) -> MeshInstance3D:
	var cracks := make_cracks(radius)
	open_cracks(cracks, 0.0)
	parent.add_child(cracks)
	cracks.global_position = at + Vector3.UP * CRACK_LIFT_METERS
	return cracks


static func make_cracks(radius: float) -> MeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = CRACK_SHADER
	material.render_priority = CRACK_RENDER_PRIORITY
	material.set_shader_parameter(&"crack_color", CRACK_COLOR)
	material.set_shader_parameter(&"glow_color", BONE)
	# Set explicitly: a tween can only fade a parameter that already has a value.
	material.set_shader_parameter(&"glow_strength", 1.0)
	material.set_shader_parameter(&"fade", 0.0)
	material.set_shader_parameter(&"seed", randf() * 10.0)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	plane.material = material
	var cracks := MeshInstance3D.new()
	cracks.mesh = plane
	cracks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return cracks


static func open_cracks(cracks: MeshInstance3D, share: float) -> void:
	_get_crack_material(cracks).set_shader_parameter(&"growth", clampf(share, 0.0, 1.0))


static func fade_cracks(cracks: MeshInstance3D) -> void:
	var material := _get_crack_material(cracks)
	var tween := cracks.create_tween().set_parallel()
	tween.tween_property(material, ^"shader_parameter/glow_strength", 0.0, CRACK_FADE_SECONDS)
	tween.tween_property(material, ^"shader_parameter/fade", 1.0, CRACK_FADE_SECONDS).set_ease(
		Tween.EASE_IN
	)
	tween.chain().tween_callback(cracks.queue_free)


static func ring(parent: Node, at: Vector3, radius: float, is_strike: bool = false) -> void:
	if not _can_spawn(parent):
		return
	var wave := make_ring()
	parent.add_child(wave)
	wave.global_position = at + Vector3.UP * RING_LIFT_METERS
	wave.set_instance_shader_parameter(&"dust", 1.0 if is_strike else 0.0)
	wave.scale = Vector3(radius * 2.0, 1.0, radius * 2.0)
	var tween := wave.create_tween()
	tween.tween_method(
		func(share: float) -> void: wave.set_instance_shader_parameter(&"progress", share),
		0.0,
		1.0,
		RING_SECONDS
	)
	tween.tween_callback(wave.queue_free)


## One puff of `&"mud"`, bone `&"chip"`s or soul `&"spark"`s, thrown up from the ground.
static func burst(parent: Node, at: Vector3, kind: StringName, size: float = 1.0) -> void:
	if not _can_spawn(parent):
		return
	var particles := make_particles(kind)
	particles.one_shot = true
	particles.explosiveness = 0.95
	parent.add_child(particles)
	particles.global_position = at + Vector3.UP * 0.15
	particles.scale = Vector3.ONE * size
	particles.restart()
	particles.get_tree().create_timer(particles.lifetime + FREE_MARGIN_SECONDS).timeout.connect(
		particles.queue_free
	)


static func shake(node: Node, pixels: float, seconds: float) -> void:
	node.get_node("/root/ScreenShakeController").request(pixels, seconds)


static func make_ring() -> MeshInstance3D:
	if _ring_mesh == null:
		var material := ShaderMaterial.new()
		material.shader = RING_SHADER
		material.render_priority = CRACK_RENDER_PRIORITY + 1
		_ring_mesh = PlaneMesh.new()
		_ring_mesh.size = Vector2.ONE
		_ring_mesh.material = material
	var wave := MeshInstance3D.new()
	wave.mesh = _ring_mesh
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return wave


static func make_particles(kind: StringName) -> GPUParticles3D:
	var is_solid := kind != &"spark"
	var particles := GPUParticles3D.new()
	particles.emitting = false
	particles.amount = MUD_COUNT if is_solid else SPARK_COUNT
	particles.lifetime = MUD_SECONDS if is_solid else SPARK_SECONDS
	particles.local_coords = false
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.visibility_aabb = AABB(Vector3(-8, -1, -8), Vector3(16, 6, 16))
	particles.process_material = _get_process(kind)
	particles.draw_pass_1 = _get_clod_mesh(kind) if is_solid else _get_spark_mesh()
	return particles


static func _get_process(kind: StringName) -> ParticleProcessMaterial:
	if _processes.has(kind):
		return _processes[kind]
	var is_solid := kind != &"spark"
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(0.6, 0.05, 0.6)
	process.direction = Vector3.UP
	process.spread = 38.0
	process.initial_velocity_min = 3.0 if is_solid else 2.0
	process.initial_velocity_max = 6.5 if is_solid else 5.0
	process.gravity = Vector3(0.0, -16.0 if is_solid else 1.5, 0.0)
	process.damping_max = 0.0 if is_solid else 3.0
	process.angular_velocity_max = 360.0
	process.scale_min = 0.5
	process.scale_max = 1.3
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(0.6, 0.9))
	shrink.add_point(Vector2(1.0, 0.0))
	var curve := CurveTexture.new()
	curve.curve = shrink
	process.scale_curve = curve
	_processes[kind] = process
	return process


static func _get_clod_mesh(kind: StringName) -> SphereMesh:
	if not _clod_meshes.has(kind):
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = MUD if kind == &"mud" else BONE
		var mesh := SphereMesh.new()
		# A few flat faces: a clod, not a ball.
		mesh.radius = 0.09
		mesh.height = 0.14
		mesh.radial_segments = 5
		mesh.rings = 2
		mesh.material = material
		_clod_meshes[kind] = mesh
	return _clod_meshes[kind]


static func _get_spark_mesh() -> QuadMesh:
	if _spark_mesh == null:
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		material.billboard_keep_scale = true
		material.albedo_texture = MistyMist.TEXTURE
		material.albedo_color = GLOW
		_spark_mesh = QuadMesh.new()
		_spark_mesh.size = Vector2.ONE * 0.34
		_spark_mesh.material = material
	return _spark_mesh


static func _get_crack_material(cracks: MeshInstance3D) -> ShaderMaterial:
	return (cracks.mesh as PlaneMesh).material as ShaderMaterial


static func _can_spawn(parent: Node) -> bool:
	return is_instance_valid(parent) and parent.is_inside_tree()
