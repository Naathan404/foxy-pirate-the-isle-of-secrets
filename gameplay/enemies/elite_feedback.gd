class_name EliteFeedback
extends Node3D

## Presentation feedback: sprite-bound elite glow, wind-up warning, pulse, and movement dust.
## Combat states decide when to begin and end the telegraph.

const DUST_TEXTURE: Texture2D = preload("res://assets/sprites/effects/Dust Particle.png")
const ELITE_SPRITE_GLOW_SHADER: Shader = preload(
	"res://gameplay/enemies/elite_sprite_glow.gdshader"
)
## Default wind-up ring: warm orange, glowing a deeper orange.
const TELEGRAPH_RING_COLOR := Color(1.0, 0.72, 0.24, 0.72)
const TELEGRAPH_RING_EMISSION := Color(1.0, 0.48, 0.08)
const ELITE_EMBER_SHADER: Shader = preload("res://gameplay/enemies/elite_ember.gdshader")
const AURA_PARTICLE_COUNT := 30
const AURA_LIFETIME_SECONDS := 2.4
const AURA_HEIGHT_METERS := 2.4
const AURA_QUAD_SIZE := Vector2(0.32, 0.65)
const DUST_QUAD_SIZE := Vector2(0.28, 0.28)

## Parts that no elite ever changes are built once and shared. Process materials and the ring
## material are rewritten every frame, so each elite keeps its own copy of those.
static var _dust_ramp: GradientTexture1D
static var _dust_mesh: QuadMesh
static var _aura_ramp: GradientTexture1D
static var _aura_meshes: Dictionary[Color, QuadMesh] = {}
static var _ring_meshes: Dictionary[Vector2, TorusMesh] = {}

@export_group("Elite Identity")
@export_range(0.0, 1.0, 0.01) var elite_glow_strength: float = 0.9
@export var aura_color := Color("bd78ed")
@export_range(0.0, 1.0, 0.05) var aura_strength := 0.85
@export_group("Attack Telegraph")
@export var show_ground_telegraph_ring: bool = true
@export_range(0.5, 5.0, 0.05, "suffix:m") var telegraph_ring_radius: float = 1.35
@export_range(0.01, 0.2, 0.005, "suffix:m") var telegraph_ring_thickness: float = 0.045
@export_group("Movement Dust")
@export_range(0.05, 5.0, 0.05) var movement_dust_minimum_speed: float = 0.3
@export_range(0.3, 3.0, 0.05) var movement_dust_step_distance: float = 1.2
@export_range(0.0, 1.0, 0.01) var movement_dust_heel_offset: float = 0.32

var _movement_smoke: GPUParticles3D
var _source_sprite: Sprite3D
var _elite_sprite_glow_material: ShaderMaterial
var _previous_sprite_overlay: Material
var _telegraph_ring: MeshInstance3D
var _telegraph_ring_material: StandardMaterial3D
var _telegraph_active: bool = false
var _telegraph_elapsed: float = 0.0
var _telegraph_base_modulate: Color = Color.WHITE
var _telegraph_base_scale: Vector3 = Vector3.ONE
var _movement_dust_material: ParticleProcessMaterial
var _movement_dust_puffs: Array[GPUParticles3D] = []
var _movement_dust_next_puff: int = 0
var _movement_dust_distance: float = 0.0
var _identity_aura: GPUParticles3D


func _ready() -> void:
	var enemy := get_parent() as EnemyBase
	if enemy != null:
		# Child _ready runs before EnemyBase caches its @onready visual field.
		_source_sprite = enemy.get_node_or_null("Visual/Sprite3D") as Sprite3D
	_setup_elite_sprite_glow()
	if show_ground_telegraph_ring:
		_create_telegraph_ring()
	_create_movement_smoke()
	_create_identity_aura()


func _process(delta: float) -> void:
	_update_elite_sprite_glow()
	_update_telegraph_flash(delta)
	_update_movement_smoke()
	_update_identity_aura()


## Builds every particle and mesh without a parent enemy, for the loading-screen warmup.
func build_warmup_visuals() -> void:
	_create_telegraph_ring()
	_create_movement_smoke()
	_create_identity_aura()


func _create_identity_aura() -> void:
	var motion := ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	motion.emission_box_extents = Vector3(telegraph_ring_radius * 0.8, 0.4, 0.4)
	motion.direction = Vector3.UP
	motion.spread = 24.0
	motion.initial_velocity_min = 0.35
	motion.initial_velocity_max = 0.8
	motion.gravity = Vector3.ZERO
	motion.scale_min = 0.65
	motion.scale_max = 1.35
	motion.color_ramp = _get_aura_ramp()
	var mesh := _get_aura_mesh()
	_identity_aura = GPUParticles3D.new()
	_identity_aura.name = "EliteIdentityAura"
	_identity_aura.amount = AURA_PARTICLE_COUNT
	_identity_aura.lifetime = AURA_LIFETIME_SECONDS
	_identity_aura.preprocess = AURA_LIFETIME_SECONDS
	_identity_aura.process_material = motion
	_identity_aura.draw_pass_1 = mesh
	_identity_aura.visibility_aabb = AABB(Vector3(-5, -2, -5), Vector3(10, 10, 10))
	_identity_aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_identity_aura)


func _get_aura_ramp() -> GradientTexture1D:
	if _aura_ramp == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.22, 0.65, 1.0])
		gradient.colors = PackedColorArray(
			[Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)]
		)
		_aura_ramp = GradientTexture1D.new()
		_aura_ramp.gradient = gradient
	return _aura_ramp


## One quad and material per aura tint, shared by every elite wearing that tint.
func _get_aura_mesh() -> QuadMesh:
	var tint := Color(aura_color, aura_strength)
	if not _aura_meshes.has(tint):
		var material := ShaderMaterial.new()
		material.shader = ELITE_EMBER_SHADER
		material.set_shader_parameter("tint", tint)
		var mesh := QuadMesh.new()
		mesh.size = AURA_QUAD_SIZE
		mesh.material = material
		_aura_meshes[tint] = mesh
	return _aura_meshes[tint]


func _update_identity_aura() -> void:
	var enemy := get_parent() as EnemyBase
	if enemy == null or not is_instance_valid(_identity_aura):
		return
	var burrowed: Variant = enemy.get("is_burrowed")
	var active: bool = not enemy.dead and enemy.is_visible_in_tree() and burrowed != true
	_identity_aura.visible = active
	_identity_aura.emitting = active and aura_strength > 0.0
	if not active:
		return
	var height := AURA_HEIGHT_METERS
	if is_instance_valid(enemy.visual):
		var top := enemy.visual.get_top_position()
		if top.is_finite():
			height = maxf(1.0, (to_local(top)).y)
	_identity_aura.position.y = height * 0.4
	var motion := _identity_aura.process_material as ParticleProcessMaterial
	motion.emission_box_extents.y = height * 0.35


## `ring_color` marks a different attack, for example an elite's stronger special.
func begin_telegraph(ring_color: Color = TELEGRAPH_RING_COLOR) -> void:
	if _telegraph_ring_material != null:
		_telegraph_ring_material.albedo_color = ring_color
		_telegraph_ring_material.emission = (
			TELEGRAPH_RING_EMISSION if ring_color == TELEGRAPH_RING_COLOR else ring_color
		)
	if is_instance_valid(_source_sprite):
		_telegraph_base_modulate = _source_sprite.modulate
		_telegraph_base_scale = _source_sprite.scale
	_telegraph_active = true
	_telegraph_elapsed = 0.0
	if is_instance_valid(_telegraph_ring):
		_telegraph_ring.visible = true


func end_telegraph() -> void:
	_set_visual_pulse(0.0, 1.0)
	if _telegraph_active and is_instance_valid(_source_sprite):
		_source_sprite.modulate = _telegraph_base_modulate
		_source_sprite.scale = _telegraph_base_scale
	_telegraph_active = false
	if is_instance_valid(_telegraph_ring):
		_telegraph_ring.visible = false


## Reaches renderers such as Spine that do not draw the sprite above.
func _set_visual_pulse(strength: float, size_scale: float) -> void:
	var enemy := get_parent() as EnemyBase
	if enemy != null and is_instance_valid(enemy.visual):
		enemy.visual.set_telegraph_pulse(strength, size_scale)


func _setup_elite_sprite_glow() -> void:
	if not is_instance_valid(_source_sprite):
		return
	_previous_sprite_overlay = _source_sprite.material_overlay
	_elite_sprite_glow_material = ShaderMaterial.new()
	_elite_sprite_glow_material.shader = ELITE_SPRITE_GLOW_SHADER
	_elite_sprite_glow_material.render_priority = 2
	if _previous_sprite_overlay != null:
		var tail := _previous_sprite_overlay
		while tail.next_pass != null:
			tail = tail.next_pass
		tail.next_pass = _elite_sprite_glow_material
	else:
		_source_sprite.material_overlay = _elite_sprite_glow_material
	_sync_elite_sprite_glow_parameters()


func _create_telegraph_ring() -> void:
	_telegraph_ring_material = StandardMaterial3D.new()
	_telegraph_ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_telegraph_ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_telegraph_ring_material.albedo_color = TELEGRAPH_RING_COLOR
	_telegraph_ring_material.emission_enabled = true
	_telegraph_ring_material.emission = TELEGRAPH_RING_EMISSION
	_telegraph_ring_material.emission_energy_multiplier = 1.6
	_telegraph_ring = MeshInstance3D.new()
	_telegraph_ring.name = "EliteAttackTelegraphRing"
	_telegraph_ring.mesh = _get_ring_mesh()
	_telegraph_ring.material_override = _telegraph_ring_material
	_telegraph_ring.position.y = 0.045
	_telegraph_ring.visible = false
	add_child(_telegraph_ring)


func _get_ring_mesh() -> TorusMesh:
	var key := Vector2(telegraph_ring_radius, telegraph_ring_thickness)
	if not _ring_meshes.has(key):
		var mesh := TorusMesh.new()
		mesh.inner_radius = maxf(0.05, telegraph_ring_radius - telegraph_ring_thickness)
		mesh.outer_radius = telegraph_ring_radius
		mesh.rings = 32
		mesh.ring_segments = 8
		_ring_meshes[key] = mesh
	return _ring_meshes[key]


func _create_movement_smoke() -> void:
	_movement_smoke = GPUParticles3D.new()
	_movement_smoke.name = "EliteMovementSmoke"
	_movement_smoke.amount = 24
	_movement_smoke.amount_ratio = 0.18
	_movement_smoke.lifetime = 0.28
	_movement_smoke.fixed_fps = 60
	_movement_smoke.local_coords = false
	_movement_smoke.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 4, 8))
	_movement_smoke.process_material = _make_movement_smoke_material()
	_movement_dust_material = _movement_smoke.process_material as ParticleProcessMaterial
	_movement_smoke.draw_pass_1 = _get_dust_mesh()
	_movement_smoke.emitting = false
	add_child(_movement_smoke)
	_create_movement_dust_puffs()


func _create_movement_dust_puffs() -> void:
	for index in range(3):
		var puff := _movement_smoke.duplicate() as GPUParticles3D
		puff.name = "EliteMovementPuff%d" % index
		puff.process_material = _movement_smoke.process_material.duplicate()
		puff.one_shot = true
		puff.explosiveness = 1.0
		puff.amount_ratio = 1.0
		puff.amount = 4
		puff.lifetime = 0.26
		puff.emitting = false
		var material := puff.process_material as ParticleProcessMaterial
		material.spread = 55.0
		material.initial_velocity_min = 0.55
		material.initial_velocity_max = 1.05
		material.scale_min = 0.72
		material.scale_max = 1.12
		add_child(puff)
		puff.top_level = true
		_movement_dust_puffs.append(puff)


func _make_movement_smoke_material() -> ParticleProcessMaterial:
	var material := ParticleProcessMaterial.new()
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	material.emission_box_extents = Vector3(0.18, 0.01, 0.12)
	material.direction = Vector3(0.0, 0.4, 1.0)
	material.spread = 35.0
	material.initial_velocity_min = 0.35
	material.initial_velocity_max = 0.75
	material.gravity = Vector3(0.0, 0.3, 0.0)
	material.damping_min = 1.5
	material.damping_max = 2.5
	material.scale_min = 0.68
	material.scale_max = 1.18
	material.color_ramp = _get_dust_ramp()
	return material


func _get_dust_ramp() -> GradientTexture1D:
	if _dust_ramp == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.16, 1.0])
		gradient.colors = PackedColorArray(
			[
				Color(0.92, 0.95, 1.0, 0.0),
				Color(0.88, 0.91, 0.96, 0.42),
				Color(0.68, 0.72, 0.8, 0.0),
			]
		)
		_dust_ramp = GradientTexture1D.new()
		_dust_ramp.gradient = gradient
	return _dust_ramp


func _get_dust_mesh() -> QuadMesh:
	if _dust_mesh == null:
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.vertex_color_use_as_albedo = true
		material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		material.albedo_texture = DUST_TEXTURE
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_dust_mesh = QuadMesh.new()
		_dust_mesh.size = DUST_QUAD_SIZE
		_dust_mesh.material = material
	return _dust_mesh


func _update_elite_sprite_glow() -> void:
	if _elite_sprite_glow_material == null or not is_instance_valid(_source_sprite):
		return
	var enemy := get_parent() as EnemyBase
	var burrowed_prop: Variant = enemy.get("is_burrowed") if enemy != null else null
	var is_burrowed_now := (burrowed_prop is bool) and (burrowed_prop as bool)
	var is_hidden_burrowed := (
		enemy != null and (is_burrowed_now or not _source_sprite.is_visible_in_tree())
	)
	if enemy == null or enemy.dead or is_hidden_burrowed:
		_elite_sprite_glow_material.set_shader_parameter("glow_strength", 0.0)
		return
	_sync_elite_sprite_glow_parameters()


func _sync_elite_sprite_glow_parameters() -> void:
	if _elite_sprite_glow_material == null or not is_instance_valid(_source_sprite):
		return
	_elite_sprite_glow_material.set_shader_parameter("glow_strength", elite_glow_strength)
	var hframes := maxi(1, _source_sprite.hframes)
	var vframes := maxi(1, _source_sprite.vframes)
	var frame_count := hframes * vframes
	var frame := clampi(_source_sprite.frame, 0, frame_count - 1)
	var frame_column := frame % hframes
	var frame_row := floori(float(frame) / hframes)
	_elite_sprite_glow_material.set_shader_parameter(
		"frame_uv_offset", Vector2(float(frame_column) / hframes, float(frame_row) / vframes)
	)
	_elite_sprite_glow_material.set_shader_parameter(
		"frame_uv_size", Vector2(1.0 / hframes, 1.0 / vframes)
	)
	var texture_size: Vector2i = Vector2i.ONE
	if _source_sprite.texture != null:
		texture_size = _source_sprite.texture.get_size()
	var frame_aspect := 1.0
	if texture_size.y > 0:
		frame_aspect = (float(texture_size.x) / hframes) / (float(texture_size.y) / vframes)
	_elite_sprite_glow_material.set_shader_parameter("frame_aspect", frame_aspect)


func _update_telegraph_flash(delta: float) -> void:
	if not _telegraph_active:
		return
	_telegraph_elapsed += maxf(0.0, delta)
	var pulse := 0.5 + 0.5 * sin(_telegraph_elapsed * 14.0)
	if is_instance_valid(_source_sprite):
		var brightness := lerpf(0.16, 0.52, pulse)
		var bright_color := Color(1.35, 1.35, 1.35, _telegraph_base_modulate.a)
		_source_sprite.modulate = _telegraph_base_modulate.lerp(bright_color, brightness)
		_source_sprite.scale = _telegraph_base_scale * (1.0 + 0.035 * pulse)
	_set_visual_pulse(lerpf(0.08, 0.4, pulse), 1.0 + 0.035 * pulse)
	_update_telegraph_ring(pulse)


func _update_telegraph_ring(pulse: float) -> void:
	if not is_instance_valid(_telegraph_ring) or _telegraph_ring_material == null:
		return
	# One ground ring blinks during the warning window only; it is gone before the strike starts.
	_telegraph_ring.visible = sin(_telegraph_elapsed * 18.0) >= -0.15
	var alpha := lerpf(0.3, 0.8, pulse)
	var ring_color := _telegraph_ring_material.albedo_color
	ring_color.a = alpha
	_telegraph_ring_material.albedo_color = ring_color
	_telegraph_ring_material.emission_energy_multiplier = lerpf(1.1, 2.0, pulse)


func _update_movement_smoke() -> void:
	if not is_instance_valid(_movement_smoke) or _movement_dust_material == null:
		return
	var enemy := get_parent() as EnemyBase
	if enemy == null or enemy.dead:
		_stop_movement_dust()
		return
	var movement := enemy.get_real_velocity()
	movement.y = 0.0
	if not enemy.is_on_floor() or movement.length() <= movement_dust_minimum_speed:
		_stop_movement_dust()
		return
	var direction := movement.normalized()
	var foot := _get_enemy_foot_position(enemy)
	var speed_ratio := clampf(movement.length() / maxf(0.1, enemy.data.move_speed), 0.0, 1.0)
	_movement_smoke.global_position = foot - direction * movement_dust_heel_offset
	_movement_smoke.amount_ratio = lerpf(0.12, 0.3, speed_ratio)
	_movement_dust_material.direction = (
		_movement_smoke.global_basis.inverse() * (-direction + Vector3.UP * 0.45).normalized()
	)
	_movement_smoke.emitting = true
	_movement_dust_distance += movement.length() * get_process_delta_time()
	if _movement_dust_distance >= movement_dust_step_distance:
		_movement_dust_distance = fmod(_movement_dust_distance, movement_dust_step_distance)
		_emit_movement_dust_puff(foot - direction * movement_dust_heel_offset, direction)


func _stop_movement_dust() -> void:
	if is_instance_valid(_movement_smoke):
		_movement_smoke.emitting = false
	_movement_dust_distance = 0.0


func _emit_movement_dust_puff(origin: Vector3, direction: Vector3) -> void:
	if _movement_dust_puffs.is_empty():
		return
	var puff := _movement_dust_puffs[_movement_dust_next_puff]
	_movement_dust_next_puff = (_movement_dust_next_puff + 1) % _movement_dust_puffs.size()
	if not is_instance_valid(puff):
		return
	puff.global_position = origin
	var material := puff.process_material as ParticleProcessMaterial
	if material != null:
		material.direction = (
			puff.global_basis.inverse() * (-direction + Vector3.UP * 0.35).normalized()
		)
	puff.restart()
	puff.emitting = true


func _get_enemy_foot_position(enemy: EnemyBase) -> Vector3:
	var foot := enemy.global_position
	var collider := enemy.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collider != null and collider.shape is CapsuleShape3D:
		var capsule := collider.shape as CapsuleShape3D
		foot = collider.global_position
		foot.y -= capsule.height * collider.global_basis.y.length() * 0.5
	return foot + Vector3.UP * 0.05


func _exit_tree() -> void:
	if not is_instance_valid(_source_sprite) or _elite_sprite_glow_material == null:
		return
	if _source_sprite.material_overlay == _elite_sprite_glow_material:
		_source_sprite.material_overlay = _previous_sprite_overlay
		return
	var cursor := _source_sprite.material_overlay
	while cursor != null:
		if cursor.next_pass == _elite_sprite_glow_material:
			cursor.next_pass = _elite_sprite_glow_material.next_pass
			break
		cursor = cursor.next_pass
