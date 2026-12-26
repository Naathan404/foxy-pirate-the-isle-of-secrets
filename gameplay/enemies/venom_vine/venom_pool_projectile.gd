class_name VenomPoolProjectile
extends Node3D
## Đạn nọc axit bay parabol và sinh VenomAcidPool khi chạm đất.

signal impacted(landing_position: Vector3, pool: VenomAcidPool)

const VENOM_POOL_SOUND_DB := -16.0
const VENOM_POOL_SOUND := preload("res://assets/audio/enemies/venom_pool.wav")
const ACID_POOL_SCRIPT := preload("res://gameplay/enemies/venom_vine/venom_acid_pool.gd")
const GLOB_SHEET := preload("res://assets/sprites/enemies/venom_vine/venom_glob_and_pool.png")
const PARTICLE_SHEET := preload("res://assets/sprites/enemies/venom_vine/venom_acid_particles.png")

const PARTICLE_CELL_SIZE := 128.0
const GLOB_PIXEL_SCALE := 1.5
const FRAME_SPLASH_BURST := 3
const MIN_FLIGHT_SECONDS := 0.15
const MIN_ARC_HEIGHT_METERS := 0.4
const DIRECT_HIT_RADIUS_METERS := 0.42
const SHADOW_GROUND_OFFSET_METERS := 0.025
const IMPACT_RING_GROUND_OFFSET_METERS := 0.04
const SPLASH_GROUND_OFFSET_METERS := 0.55
const RING_PIXEL_DIVISOR := 100.0
const GROUND_RAY_UP_METERS := 1.5
const GROUND_RAY_DOWN_METERS := 4.0
const POOL_SEPARATION_BUFFER_METERS := 0.15
const IMPACT_DROPLET_LIFETIME := 0.36
const DROPLET_BURST_SPEED_MIN := 1.8
const DROPLET_BURST_SPEED_MAX := 3.6
const TRAIL_QUAD_METERS := 0.22
const GLOB_MOTE_COUNT := 56
const GLOB_MOTE_LIFETIME_SECONDS := 0.9
const GLOB_EMISSION_RADIUS_METERS := 0.14
const GLOB_MOTE_VELOCITY_MIN := 0.08
const GLOB_MOTE_VELOCITY_MAX := 0.28
const GLOB_MOTE_GRAVITY_Y := 0.16
const GLOB_MOTE_ORBIT_VELOCITY_MIN := 0.22
const GLOB_MOTE_ORBIT_VELOCITY_MAX := 0.58
const GLOB_MOTE_SCALE_MIN := 0.45
const GLOB_MOTE_SCALE_MAX := 1.0
const GLOB_MOTE_COLOR_START := Color(0.95, 1.0, 0.48, 0.9)
const GLOB_MOTE_COLOR_END := Color(0.55, 0.98, 0.16, 0.0)
const SPOT_SEARCH_ANGLES_DEG := [
	0.0,
	24.0,
	-24.0,
	48.0,
	-48.0,
	72.0,
	-72.0,
	100.0,
	-100.0,
	135.0,
	-135.0,
]
const SPOT_RADIAL_OFFSETS := [0.0, 1.1, 2.2, -0.75]

var _source: Node
var _source_team: int = CombatTeams.ENEMY
var _start_position: Vector3 = Vector3.ZERO
var _landing_position: Vector3 = Vector3.ZERO
var _flight_duration_seconds: float = 0.65
var _arc_height_meters: float = 2.4
var _direct_damage_hp: float = 1.0
var _pool_config: Dictionary = {}
var _elapsed_seconds: float = 0.0
var _detonated: bool = false

var _glob_particles: GPUParticles3D
var _pod_sprite: Sprite3D
var _flight_light: OmniLight3D
var _shadow_mesh: MeshInstance3D
var _trail_particles: GPUParticles3D
var _direct_hitbox: HitBox


static func collect_active_pool_spots(tree_owner: Node) -> Array[Dictionary]:
	var spots: Array[Dictionary] = []
	if not is_instance_valid(tree_owner) or not tree_owner.is_inside_tree():
		return spots
	for node in tree_owner.get_tree().get_nodes_in_group(ACID_POOL_SCRIPT.POOL_GROUP):
		var pool := node as VenomAcidPool
		if pool == null or not is_instance_valid(pool) or pool.is_fading():
			continue
		spots.append({"pos": pool.global_position, "radius": pool.get_radius()})
	return spots


static func resolve_landing_spot(
	origin_position: Vector3,
	desired_position: Vector3,
	ground_y: float,
	pool_radius_meters: float,
	occupied_spots: Array[Dictionary],
	space: PhysicsDirectSpaceState3D,
	excluded_rids: Array[RID] = [],
	min_distance_meters: float = 1.2,
	max_distance_meters: float = INF
) -> Vector3:
	var to_desired := desired_position - origin_position
	to_desired.y = 0.0
	var min_d := maxf(0.8, min_distance_meters)
	var max_d := maxf(min_d, max_distance_meters)
	var base_dist := clampf(to_desired.length(), min_d, max_d)
	var base_dir := to_desired.normalized() if not to_desired.is_zero_approx() else Vector3.BACK
	var fallback := origin_position + base_dir * base_dist
	fallback.y = ground_y
	var snapped := _snap_to_walkable_ground(space, fallback, ground_y, excluded_rids)
	if snapped.has("pos"):
		fallback = snapped["pos"] as Vector3
	var best_clearance := _min_spot_clearance(fallback, pool_radius_meters, occupied_spots)
	var has_floor_check := (
		space != null
		and _has_ground_at(
			space, Vector3(origin_position.x, ground_y, origin_position.z), ground_y, excluded_rids
		)
	)

	for angle_deg in SPOT_SEARCH_ANGLES_DEG:
		var cand_dir := base_dir.rotated(Vector3.UP, deg_to_rad(angle_deg))
		for r_mult in SPOT_RADIAL_OFFSETS:
			var cand_dist := clampf(base_dist + float(r_mult) * pool_radius_meters, min_d, max_d)
			var candidate := origin_position + cand_dir * cand_dist
			candidate.y = ground_y
			var cand_y := ground_y
			if has_floor_check:
				var hit := _snap_to_walkable_ground(space, candidate, ground_y, excluded_rids)
				if not hit.has("pos"):
					continue
				candidate = hit["pos"] as Vector3
				cand_y = candidate.y
			candidate.y = cand_y
			var clearance := _min_spot_clearance(candidate, pool_radius_meters, occupied_spots)
			if clearance >= 0.0:
				return candidate
			if clearance > best_clearance:
				best_clearance = clearance
				fallback = candidate
	return fallback


static func _has_ground_at(
	space: PhysicsDirectSpaceState3D, point: Vector3, ground_y: float, excluded_rids: Array[RID]
) -> bool:
	return _snap_to_walkable_ground(space, point, ground_y, excluded_rids).has("pos")


static func _snap_to_walkable_ground(
	space: PhysicsDirectSpaceState3D, point: Vector3, ground_y: float, excluded_rids: Array[RID]
) -> Dictionary:
	if space == null:
		return {}
	var ray_from := Vector3(point.x, ground_y + GROUND_RAY_UP_METERS, point.z)
	var ray_to := Vector3(point.x, ground_y - GROUND_RAY_DOWN_METERS, point.z)
	var query := PhysicsRayQueryParameters3D.create(ray_from, ray_to, CombatLayers.WORLD)
	query.exclude = excluded_rids
	var result := space.intersect_ray(query)
	if result.is_empty():
		return {}
	var hit_pos := result["position"] as Vector3
	return {"pos": hit_pos}


static func _min_spot_clearance(
	candidate: Vector3, pool_radius_meters: float, occupied_spots: Array[Dictionary]
) -> float:
	var min_clear := INF
	for spot in occupied_spots:
		var other := spot["pos"] as Vector3
		var other_rad := float(spot["radius"])
		var flat_dist := Vector2(candidate.x - other.x, candidate.z - other.z).length()
		var clearance := (
			flat_dist - (pool_radius_meters + other_rad + POOL_SEPARATION_BUFFER_METERS)
		)
		if clearance < min_clear:
			min_clear = clearance
	return min_clear


func setup(
	owner_node: Node,
	owner_team: int,
	start_position: Vector3,
	landing_ground: Vector3,
	flight_duration_seconds: float,
	arc_height_meters: float,
	direct_damage_hp: float,
	pool_config: Dictionary = {}
) -> void:
	_source = owner_node
	_source_team = owner_team
	_start_position = start_position
	_landing_position = landing_ground
	_flight_duration_seconds = maxf(MIN_FLIGHT_SECONDS, flight_duration_seconds)
	_arc_height_meters = maxf(MIN_ARC_HEIGHT_METERS, arc_height_meters)
	_direct_damage_hp = maxf(0.0, direct_damage_hp)
	_pool_config = pool_config.duplicate(true)


func _ready() -> void:
	add_to_group(TimeDilation.GROUP)
	global_position = _start_position
	_build_flight_visuals()
	_build_direct_hitbox()
	_update_flight_visuals(0.0)


func _physics_process(delta: float) -> void:
	if _detonated:
		return
	var step := maxf(0.0, delta)
	_elapsed_seconds = minf(_flight_duration_seconds, _elapsed_seconds + step)
	var progress := _elapsed_seconds / _flight_duration_seconds
	var arc_offset := Vector3.UP * sin(PI * progress) * _arc_height_meters
	global_position = _start_position.lerp(_landing_position, progress) + arc_offset
	_update_flight_visuals(progress)
	if progress >= 1.0:
		_detonate()


## Builds only the visuals, to be drawn once behind the loading screen.
func build_warmup_visuals() -> void:
	_build_flight_visuals()


func get_landing_position() -> Vector3:
	return _landing_position


func cancel() -> void:
	if _detonated:
		return
	_detonated = true
	if is_instance_valid(_direct_hitbox):
		_direct_hitbox.end_attack()
		_direct_hitbox.set_deferred("monitoring", false)
	queue_free()


func _is_elite_acid() -> bool:
	return float(_pool_config.get("snare_slow_ratio", 0.0)) > 0.0


func _build_flight_visuals() -> void:
	var is_purple := _is_elite_acid()
	_build_glob_particles(is_purple)
	_build_thorny_pod_sprite(is_purple)
	_build_flight_light(is_purple)
	_build_ground_shadow()

	var trail_mesh: QuadMesh = null
	if is_purple:
		trail_mesh = QuadMesh.new()
		trail_mesh.size = Vector2.ONE * TRAIL_QUAD_METERS
		trail_mesh.material = ACID_POOL_SCRIPT.create_purple_particle_material(
			ACID_POOL_SCRIPT.SPARK_TEXTURE, 1.35
		)
	_trail_particles = ACID_POOL_SCRIPT.create_gpu_particles(
		"TrailParticles",
		ACID_POOL_SCRIPT.SPARK_TEXTURE,
		56,
		0.34,
		0.14,
		Vector2.ONE * TRAIL_QUAD_METERS,
		true,
		true,
		false,
		trail_mesh
	)
	var trail_process := _trail_particles.process_material as ParticleProcessMaterial
	trail_process.spread = 180.0
	trail_process.initial_velocity_min = 0.05
	trail_process.initial_velocity_max = 0.25
	trail_process.gravity = Vector3(0.0, -0.35, 0.0)
	trail_process.scale_min = 0.4
	trail_process.scale_max = 1.0
	trail_process.color_ramp = ACID_POOL_SCRIPT.create_fade_ramp_texture(
		Color(0.96, 0.68, 1.0, 0.96) if is_purple else Color(0.88, 1.0, 0.48, 0.96),
		Color(0.58, 0.2, 0.95, 0.0) if is_purple else Color(0.28, 0.95, 0.35, 0.0)
	)
	add_child(_trail_particles)
	_trail_particles.emitting = true


func _build_thorny_pod_sprite(is_purple: bool) -> void:
	if not bool(_pool_config.get("use_thorny_pod", false)):
		return
	var is_master_split := int(_pool_config.get("split_pod_count", 0)) > 0
	_pod_sprite = Sprite3D.new()
	_pod_sprite.name = "ThornyPodSprite"
	_pod_sprite.texture = GLOB_SHEET
	_pod_sprite.hframes = 4
	_pod_sprite.vframes = 2
	_pod_sprite.frame = 2
	_pod_sprite.pixel_size = (0.0024 if is_master_split else 0.0018) * GLOB_PIXEL_SCALE
	_pod_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_pod_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_pod_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if is_purple:
		_pod_sprite.modulate = (
			Color(0.96, 0.56, 1.32, 0.98) if is_master_split else Color(0.88, 0.52, 1.24, 0.94)
		)
	else:
		_pod_sprite.modulate = (
			Color(1.08, 1.0, 1.15, 0.98) if is_master_split else Color(0.95, 1.0, 0.92, 0.92)
		)
	add_child(_pod_sprite)


func _build_glob_particles(is_purple: bool) -> void:
	_glob_particles = ACID_POOL_SCRIPT.create_gpu_particles(
		"LuminousAcidGlob",
		null,
		GLOB_MOTE_COUNT,
		GLOB_MOTE_LIFETIME_SECONDS,
		GLOB_EMISSION_RADIUS_METERS,
		Vector2(0.28, 0.28),
		true,
		true,
		true,
		ACID_POOL_SCRIPT.create_liquid_drop_mesh(is_purple)
	)
	var process := _glob_particles.process_material as ParticleProcessMaterial
	process.initial_velocity_min = GLOB_MOTE_VELOCITY_MIN
	process.initial_velocity_max = GLOB_MOTE_VELOCITY_MAX
	process.gravity = Vector3(0.0, GLOB_MOTE_GRAVITY_Y, 0.0)
	process.orbit_velocity_min = GLOB_MOTE_ORBIT_VELOCITY_MIN
	process.orbit_velocity_max = GLOB_MOTE_ORBIT_VELOCITY_MAX
	process.scale_min = GLOB_MOTE_SCALE_MIN
	process.scale_max = GLOB_MOTE_SCALE_MAX
	process.color_ramp = ACID_POOL_SCRIPT.create_fade_ramp_texture(
		Color(0.96, 0.62, 1.0, 0.94) if is_purple else GLOB_MOTE_COLOR_START,
		Color(0.54, 0.16, 0.92, 0.0) if is_purple else GLOB_MOTE_COLOR_END
	)
	add_child(_glob_particles)
	_glob_particles.emitting = true


func _build_flight_light(is_purple: bool) -> void:
	_flight_light = OmniLight3D.new()
	_flight_light.name = "FlightLight"
	_flight_light.light_color = Color(0.78, 0.28, 1.0) if is_purple else Color(0.52, 1.0, 0.28)
	_flight_light.light_energy = 0.75
	_flight_light.omni_range = 2.6
	_flight_light.shadow_enabled = false
	add_child(_flight_light)


func _build_ground_shadow() -> void:
	var shadow_mat := StandardMaterial3D.new()
	shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow_mat.albedo_color = Color(0.03, 0.05, 0.02, 0.42)
	shadow_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var shadow_cyl := CylinderMesh.new()
	shadow_cyl.top_radius = 0.32
	shadow_cyl.bottom_radius = 0.32
	shadow_cyl.height = 0.02
	shadow_cyl.material = shadow_mat
	_shadow_mesh = MeshInstance3D.new()
	_shadow_mesh.name = "GlobShadow"
	_shadow_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow_mesh.mesh = shadow_cyl
	_shadow_mesh.top_level = true
	add_child(_shadow_mesh)


func _build_direct_hitbox() -> void:
	if _direct_damage_hp <= 0.0:
		return
	_direct_hitbox = HitBox.new()
	_direct_hitbox.name = "DirectHitBox"
	_direct_hitbox.actor = _source if is_instance_valid(_source) else self
	_direct_hitbox.team = _source_team
	_direct_hitbox.collision_layer = CombatLayers.ENEMY_ATTACK
	_direct_hitbox.collision_mask = CombatLayers.PLAYER_HURTBOX
	_direct_hitbox.monitoring = _direct_damage_hp > 0.0
	_direct_hitbox.monitorable = false
	var collision := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = DIRECT_HIT_RADIUS_METERS
	collision.shape = sphere
	_direct_hitbox.add_child(collision)
	_direct_hitbox.damage_applied.connect(_on_direct_hit)
	add_child(_direct_hitbox)

	if _direct_damage_hp > 0.0:
		var context := DamageContext.new()
		context.source = _source if is_instance_valid(_source) else self
		context.source_team = _source_team
		context.base_amount_hp = _direct_damage_hp
		context.amount_hp = _direct_damage_hp
		context.tag = &"projectile"
		context.knockback_multiplier = 0.45
		_direct_hitbox.begin_attack_with_context(context, HitBox.RehitPolicy.ONCE_PER_ATTACK)


func _update_flight_visuals(progress: float) -> void:
	if is_instance_valid(_glob_particles):
		_glob_particles.amount_ratio = lerpf(0.75, 1.0, progress)
	if is_instance_valid(_pod_sprite):
		_pod_sprite.rotation.z = progress * TAU * 1.5
	if is_instance_valid(_shadow_mesh):
		var height := maxf(0.0, global_position.y - _landing_position.y)
		var shadow_scale := clampf(1.0 - height * 0.12, 0.35, 1.0)
		_shadow_mesh.global_position = Vector3(
			global_position.x, _landing_position.y + SHADOW_GROUND_OFFSET_METERS, global_position.z
		)
		_shadow_mesh.scale = Vector3(shadow_scale, 1.0, shadow_scale)


func _on_direct_hit(_damage: DamageContext, _target: Node, _applied: float) -> void:
	if _detonated:
		return
	_landing_position.x = global_position.x
	_landing_position.z = global_position.z
	_detonate()


func _detonate() -> void:
	if _detonated:
		return
	_detonated = true
	get_node("/root/AudioManager").play_sfx_3d(
		VENOM_POOL_SOUND, global_position, VENOM_POOL_SOUND_DB, 1.0
	)
	if is_instance_valid(_direct_hitbox):
		_direct_hitbox.end_attack()
		_direct_hitbox.set_deferred("monitoring", false)

	var pool := _spawn_acid_pool()
	_spawn_splash_burst()
	_spawn_split_pods_if_enabled()
	impacted.emit(_landing_position, pool)
	queue_free()


func _spawn_acid_pool() -> VenomAcidPool:
	var parent := get_parent()
	if not is_instance_valid(parent) or parent.is_queued_for_deletion():
		return null
	var pool := ACID_POOL_SCRIPT.new() as VenomAcidPool
	var pool_radius := float(_pool_config.get("pool_radius", 1.6))
	var pool_duration := float(_pool_config.get("pool_duration_seconds", 4.0))
	var tick_interval := float(_pool_config.get("tick_interval_seconds", 0.85))
	var tick_damage := float(_pool_config.get("tick_damage_hp", 0.5))
	pool.setup(
		_source, _source_team, pool_radius, pool_duration, tick_interval, tick_damage, _pool_config
	)
	if parent is Node3D:
		pool.position = (parent as Node3D).to_local(_landing_position)
	else:
		pool.position = _landing_position
	parent.add_child(pool)
	pool.global_position = _landing_position
	return pool


func _spawn_splash_burst() -> void:
	var parent := get_parent()
	if not is_instance_valid(parent) or parent.is_queued_for_deletion():
		return
	var is_purple := _is_elite_acid()
	var burst := Sprite3D.new()
	burst.name = "AcidSplashBurst"
	burst.texture = GLOB_SHEET
	burst.hframes = 4
	burst.vframes = 2
	burst.frame = FRAME_SPLASH_BURST
	burst.pixel_size = 0.0056 * GLOB_PIXEL_SCALE
	burst.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	burst.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if is_purple:
		burst.modulate = Color(0.92, 0.44, 1.35, 0.96)
	var splash_pos := _landing_position + Vector3.UP * SPLASH_GROUND_OFFSET_METERS
	burst.position = (parent as Node3D).to_local(splash_pos) if parent is Node3D else splash_pos
	parent.add_child(burst)
	burst.global_position = splash_pos
	var tween := burst.create_tween().set_parallel(true)
	tween.tween_property(burst, "scale", Vector3.ONE * 1.45, 0.28)
	tween.tween_property(burst, "modulate:a", 0.0, 0.28)
	tween.chain().tween_callback(burst.queue_free)

	_spawn_impact_ring(parent, is_purple)
	_spawn_impact_droplets(parent, is_purple)


func _spawn_impact_ring(parent: Node, is_purple: bool) -> void:
	var pool_radius := maxf(0.4, float(_pool_config.get("pool_radius", 1.6)))
	var ring_atlas := AtlasTexture.new()
	ring_atlas.atlas = PARTICLE_SHEET
	ring_atlas.region = Rect2(3.0 * PARTICLE_CELL_SIZE, 0.0, PARTICLE_CELL_SIZE, PARTICLE_CELL_SIZE)
	var ring_mat := StandardMaterial3D.new()
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.vertex_color_use_as_albedo = true
	ring_mat.albedo_texture = ring_atlas
	ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var wave := Sprite3D.new()
	wave.name = "AcidImpactWave"
	wave.texture = ring_atlas
	wave.pixel_size = (pool_radius * 2.0) / RING_PIXEL_DIVISOR
	wave.rotation.x = -PI * 0.5
	wave.modulate = Color(0.84, 0.16, 1.45, 0.92) if is_purple else Color(0.65, 1.0, 0.35, 0.9)
	wave.scale = Vector3.ONE * 0.45
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wave.material_override = ring_mat
	var wave_pos: Vector3 = _landing_position + Vector3.UP * IMPACT_RING_GROUND_OFFSET_METERS
	wave.position = (parent as Node3D).to_local(wave_pos) if parent is Node3D else wave_pos
	parent.add_child(wave)
	wave.global_position = wave_pos
	var wave_tween := wave.create_tween().set_parallel(true)
	wave_tween.tween_property(wave, "scale", Vector3.ONE * 1.55, 0.32)
	wave_tween.tween_property(wave, "modulate:a", 0.0, 0.32)
	wave_tween.chain().tween_callback(wave.queue_free)


func _spawn_impact_droplets(parent: Node, is_purple: bool) -> void:
	var particles := CPUParticles3D.new()
	particles.name = "ImpactDroplets"
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.amount = 18
	particles.lifetime = IMPACT_DROPLET_LIFETIME
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.emitting = false
	particles.local_coords = false
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 0.22
	particles.direction = Vector3.UP
	particles.spread = 58.0
	particles.initial_velocity_min = DROPLET_BURST_SPEED_MIN
	particles.initial_velocity_max = DROPLET_BURST_SPEED_MAX
	particles.gravity = Vector3(0.0, -9.8, 0.0)
	particles.scale_amount_min = 0.22
	particles.scale_amount_max = 0.42
	particles.scale_amount_curve = ACID_POOL_SCRIPT.create_scale_curve(1.0, 0.15)
	particles.color_ramp = ACID_POOL_SCRIPT.create_fade_ramp(
		Color(0.96, 0.64, 1.0, 0.96) if is_purple else Color(0.85, 1.0, 0.45, 0.95),
		Color(0.56, 0.16, 0.94, 0.0) if is_purple else Color(0.3, 0.95, 0.2, 0.0)
	)
	particles.mesh = ACID_POOL_SCRIPT.create_particle_quad(2, Vector2(0.45, 0.45), true, is_purple)
	var drop_pos := _landing_position + Vector3.UP * 0.15
	particles.position = (parent as Node3D).to_local(drop_pos) if parent is Node3D else drop_pos
	parent.add_child(particles)
	particles.global_position = drop_pos
	particles.emitting = true
	var cleanup := particles.create_tween()
	cleanup.tween_interval(IMPACT_DROPLET_LIFETIME + 0.2)
	cleanup.tween_callback(particles.queue_free)


func _spawn_split_pods_if_enabled() -> void:
	var split_count := int(_pool_config.get("split_pod_count", 0))
	if split_count <= 0:
		return
	var parent := get_parent()
	if not is_instance_valid(parent) or parent.is_queued_for_deletion():
		return
	var split_radius := maxf(0.5, float(_pool_config.get("split_pool_radius", 0.85)))
	var split_dist := maxf(1.2, float(_pool_config.get("split_distance_meters", 2.0)))
	var primary_radius := maxf(0.4, float(_pool_config.get("pool_radius", 1.2)))
	var sub_config := _pool_config.duplicate(true)
	sub_config["split_pod_count"] = 0
	sub_config["use_thorny_pod"] = false
	sub_config["pool_radius"] = split_radius
	if sub_config.has("split_tick_damage_hp"):
		sub_config["tick_damage_hp"] = float(sub_config["split_tick_damage_hp"])
	var space := (
		get_world_3d().direct_space_state if is_inside_tree() and get_world_3d() != null else null
	)
	var excluded_rids: Array[RID] = []
	if _source is CollisionObject3D and is_instance_valid(_source):
		excluded_rids.append((_source as CollisionObject3D).get_rid())
	var occupied := collect_active_pool_spots(self)
	occupied.append({"pos": _landing_position, "radius": primary_radius})
	var start_angle := randf() * TAU
	for idx in range(split_count):
		var angle := start_angle + TAU * float(idx) / float(split_count)
		var desired := _landing_position + Vector3(cos(angle), 0.0, sin(angle)) * split_dist
		var resolved := resolve_landing_spot(
			_landing_position,
			desired,
			_landing_position.y,
			split_radius,
			occupied,
			space,
			excluded_rids,
			maxf(1.0, split_dist * 0.6),
			split_dist * 1.4
		)
		occupied.append({"pos": resolved, "radius": split_radius})
		var sub_proj := get_script().new() as VenomPoolProjectile
		sub_proj.setup(
			_source,
			_source_team,
			_landing_position + Vector3.UP * 0.35,
			resolved,
			0.38,
			1.4,
			_direct_damage_hp * 0.5,
			sub_config
		)
		if is_instance_valid(_source) and _source.has_method(&"_register_spawned_pool"):
			sub_proj.impacted.connect(
				func(_pos: Vector3, spawned_pool: VenomAcidPool) -> void:
					if is_instance_valid(_source):
						_source.call(&"_register_spawned_pool", spawned_pool)
			)
		parent.add_child(sub_proj)
