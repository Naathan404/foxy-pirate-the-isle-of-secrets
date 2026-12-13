class_name BlubberbeardVenomHazard
extends Node3D
## Đạn nọc độc bay parabol tạo vũng axit ăn mòn gây sát thương theo thời gian.

signal splashed(at: Vector3, pool_radius: float)

enum Stage { FLIGHT, POOL }

const GLOB_SHEET := preload("res://assets/sprites/bosses/blubberbeard/venom_glob_sheet.png")
const PARTICLE_SHEET := preload("res://assets/sprites/enemies/venom_vine/venom_acid_particles.png")
const POOL_SHEET := preload("res://assets/sprites/bosses/blubberbeard/venom_pool_sheet.png")
const HAZARD_GROUP := &"blubberbeard_venom_hazards"
const FLIGHT_ARC_HEIGHT := 2.4
const GLOB_FRAMES := 4
const GLOB_PIXEL_SIZE := 0.0081
const SPLASH_FRAME := 3
const SPLASH_PIXEL_SIZE := 0.0133
const PARTICLE_CELLS := 4
const FUME_CELL := 1
const DROPLET_CELL := 2
const FUME_COLOR := Color(0.85, 1.0, 0.75, 0.55)
const DROPLET_COLOR := Color(0.75, 1.0, 0.6, 1.0)
const POOL_LIFT_METERS := 0.04
const POOL_COLUMNS := 4
const POOL_ROWS := 2
const POOL_FRAMES := 8
const POOL_FRAME_FPS := 8.0
const POOL_FRAME_PIXELS := 320.0
## Frame width over the width of the drawn pool, outline excluded.
const POOL_FRAME_MARGIN := 1.18
const POOL_SPIN_RADIANS_PER_SECOND := 0.22
const POOL_SPREAD_SECONDS := 0.32
const POOL_DRY_SECONDS := 0.7
## The splash overshoots its final size by this share, then settles.
const POOL_SPREAD_OVERSHOOT := 0.12
const POOL_MIN_SCALE := 0.01
## Share of `pool_radius` that poisons; the landing warning and the drawn pool show the same.
const POOL_HIT_RADIUS_RATIO := 0.92
## Globs stay in the air long enough to read the landing rings and walk out of them.
const FLIGHT_BASE_SECONDS := 0.58
const FLIGHT_SECONDS_PER_METER := 0.032
const FLIGHT_MIN_SECONDS := 0.65
const FLIGHT_MAX_SECONDS := 1.0
const TARGET_LEAD_SECONDS := 0.22
const MAX_TARGET_LEAD_METERS := 2.2

## Shared by every glob, so a volley allocates no new mesh or material.
static var _particle_mesh: QuadMesh

var source: Node3D
var direct_damage: float = 3.5
var pool_radius: float = 2.4
var pool_duration: float = 4.5
var tick_damage: float = 0.5
var tick_interval: float = 0.75

var glob_sprite: Sprite3D
var puddle: Sprite3D
var warning_ring: BlubberbeardAttackWarning

var _stage: Stage = Stage.FLIGHT
var _start_pos: Vector3 = Vector3.ZERO
var _landing_pos: Vector3 = Vector3.ZERO
var _flight_elapsed: float = 0.0
var _flight_duration: float = 0.48
var _pool_remaining: float = 4.5
var _tick_cooldown: float = 0.12
var _clock: float = 0.0
var _direct_hitbox: HitBox
var _pool_area: Area3D
var _pool_elapsed: float = 0.0
var _pool_phase: float = 0.0
var _trail_particles: CPUParticles3D
var _fume_particles: CPUParticles3D
var _last_hit_time_by_actor: Dictionary[int, float] = {}


static func fire_fan_volley(
	boss: Node3D,
	target_node: Node3D,
	origin: Vector3,
	ground_y: float,
	skill: BlubberbeardSkillData,
	pool_scale: float,
	on_splashed: Callable
) -> Vector3:
	var container := boss.get_parent()
	if not is_instance_valid(container) or skill == null:
		return Vector3.BACK
	var lead := Vector3.ZERO
	if target_node is CharacterBody3D:
		var vel := (target_node as CharacterBody3D).velocity
		vel.y = 0.0
		lead = (vel * TARGET_LEAD_SECONDS).limit_length(MAX_TARGET_LEAD_METERS)
	var target_pos := (
		(target_node.global_position if is_instance_valid(target_node) else boss.global_position)
		+ lead
	)
	var base_vec := target_pos - boss.global_position
	base_vec.y = 0.0
	var pool_rad := maxf(0.5, skill.venom_pool_radius * pool_scale)
	var min_sep := pool_rad * 2.08
	var dist := clampf(base_vec.length(), 3.2, 13.5)
	var aim_dir := base_vec.normalized() if not base_vec.is_zero_approx() else Vector3.BACK
	var shots := maxi(1, skill.venom_shot_count)
	var base_step := (
		deg_to_rad(skill.venom_spread_angle_deg) / float(shots - 1) if shots > 1 else 0.0
	)
	var eff_step := base_step
	if shots > 1 and 2.0 * dist * sin(eff_step * 0.5) < min_sep:
		var needed_sin := clampf(min_sep / (2.0 * maxf(dist, 0.5)), 0.0, 0.99)
		eff_step = minf(deg_to_rad(38.0), maxf(base_step, 2.0 * asin(needed_sin)))
	var side_min_dist := min_sep / maxf(2.0 * sin(eff_step * 0.5), 0.15) if shots > 1 else dist
	var occupied := _collect_active_pool_spots(boss)
	var space := (
		boss.get_world_3d().direct_space_state
		if boss.is_inside_tree() and boss.get_world_3d() != null
		else null
	)
	var check_bounds := _has_walkable_floor(boss, space, ground_y)
	var shot_order := _center_first_order(shots)
	for idx in shot_order:
		var offset_idx := float(idx) - float(shots - 1) * 0.5
		var angle := offset_idx * eff_step
		var desired_dist := dist if is_zero_approx(offset_idx) else maxf(dist, side_min_dist)
		var land := _resolve_non_overlapping_spot(
			boss, aim_dir, angle, desired_dist, ground_y, pool_rad, occupied, space, check_bounds
		)
		occupied.append({"pos": land, "radius": pool_rad})
		var hazard := BlubberbeardVenomHazard.new()
		hazard.setup_shot(
			boss,
			origin,
			land,
			skill.damage,
			pool_rad,
			skill.venom_pool_duration,
			skill.venom_tick_damage,
			skill.venom_tick_interval
		)
		if on_splashed.is_valid():
			hazard.splashed.connect(on_splashed)
		container.add_child(hazard)
	return aim_dir


static func _center_first_order(shots: int) -> Array[int]:
	var order: Array[int] = []
	for i in shots:
		order.append(i)
	var half := float(shots - 1) * 0.5
	order.sort_custom(
		func(a: int, b: int) -> bool:
			var da := absf(float(a) - half)
			var db := absf(float(b) - half)
			if not is_equal_approx(da, db):
				return da < db
			return a < b
	)
	return order


static func _collect_active_pool_spots(boss: Node3D) -> Array[Dictionary]:
	var spots: Array[Dictionary] = []
	if not boss.is_inside_tree():
		return spots
	for node in boss.get_tree().get_nodes_in_group(HAZARD_GROUP):
		if not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		if not (node is Node3D):
			continue
		var hazard_node := node as Node3D
		var pos := hazard_node.global_position
		if int(hazard_node.get("_stage")) == Stage.FLIGHT:
			var landing: Variant = hazard_node.get("_landing_pos")
			if landing is Vector3:
				pos = landing as Vector3
		var radius := float(hazard_node.get("pool_radius"))
		if radius > 0.0:
			spots.append({"pos": pos, "radius": radius})
	return spots


static func _has_walkable_floor(
	boss: Node3D, space: PhysicsDirectSpaceState3D, ground_y: float
) -> bool:
	if space == null:
		return false
	var excluded: Array[RID] = []
	if boss is CollisionObject3D:
		excluded.append((boss as CollisionObject3D).get_rid())
	var center := Vector3(boss.global_position.x, ground_y, boss.global_position.z)
	return not BlubberbeardAI.spot_crosses_boundary(space, center, center, ground_y, excluded)


static func _resolve_non_overlapping_spot(
	boss: Node3D,
	aim_dir: Vector3,
	target_angle: float,
	desired_dist: float,
	ground_y: float,
	pool_rad: float,
	occupied: Array[Dictionary],
	space: PhysicsDirectSpaceState3D,
	check_bounds: bool
) -> Vector3:
	var excluded: Array[RID] = []
	if boss is CollisionObject3D:
		excluded.append((boss as CollisionObject3D).get_rid())
	var from_pos := Vector3(boss.global_position.x, ground_y, boss.global_position.z)
	var fallback_spot := (
		boss.global_position
		+ aim_dir.rotated(Vector3.UP, target_angle) * clampf(desired_dist, 2.4, 18.0)
	)
	fallback_spot.y = ground_y
	var best_clearance := _min_spot_clearance(fallback_spot, pool_rad, occupied)
	for ang_m in [0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6]:
		var cand_angle := target_angle + float(ang_m) * deg_to_rad(20.0)
		var radial_mults := [0.0, 1.1, 2.2, 3.3, 4.4] if ang_m == 0 else [0.0, 1.1, 2.2, 3.3, -0.75]
		for r_mult in radial_mults:
			var cand_dist := clampf(desired_dist + float(r_mult) * pool_rad, 2.4, 18.0)
			var cand := boss.global_position + aim_dir.rotated(Vector3.UP, cand_angle) * cand_dist
			cand.y = ground_y
			if (
				check_bounds
				and BlubberbeardAI.spot_crosses_boundary(space, from_pos, cand, ground_y, excluded)
			):
				continue
			var clearance := _min_spot_clearance(cand, pool_rad, occupied)
			if clearance >= 0.0:
				return cand
			if clearance > best_clearance:
				best_clearance = clearance
				fallback_spot = cand
	return fallback_spot


static func _min_spot_clearance(
	candidate: Vector3, pool_rad: float, occupied: Array[Dictionary]
) -> float:
	var min_clear := INF
	for spot in occupied:
		var other := spot["pos"] as Vector3
		var other_rad := float(spot["radius"])
		var dx := candidate.x - other.x
		var dz := candidate.z - other.z
		var dist := sqrt(dx * dx + dz * dz)
		var clearance := dist - (pool_rad + other_rad + 0.16)
		if clearance < min_clear:
			min_clear = clearance
	return min_clear


static func _shared_particle_mesh() -> QuadMesh:
	if _particle_mesh != null:
		return _particle_mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = PARTICLE_SHEET
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.particles_anim_h_frames = PARTICLE_CELLS
	material.particles_anim_v_frames = 1
	_particle_mesh = QuadMesh.new()
	_particle_mesh.material = material
	return _particle_mesh


func setup_shot(
	owner_node: Node3D,
	spawn_world: Vector3,
	landing_world: Vector3,
	shot_damage: float,
	radius_m: float,
	duration_s: float,
	dot_damage: float,
	dot_interval_s: float
) -> void:
	source = owner_node
	_start_pos = spawn_world
	_landing_pos = landing_world
	direct_damage = maxf(0.1, shot_damage)
	pool_radius = maxf(0.8, radius_m)
	pool_duration = maxf(0.5, duration_s)
	_pool_remaining = pool_duration
	tick_damage = maxf(0.1, dot_damage)
	tick_interval = maxf(0.15, dot_interval_s)
	var flat_dist := (
		Vector2(landing_world.x - spawn_world.x, landing_world.z - spawn_world.z).length()
	)
	_flight_duration = clampf(
		FLIGHT_BASE_SECONDS + flat_dist * FLIGHT_SECONDS_PER_METER,
		FLIGHT_MIN_SECONDS,
		FLIGHT_MAX_SECONDS
	)


func _ready() -> void:
	add_to_group(TimeDilation.GROUP)
	add_to_group(HAZARD_GROUP)
	global_position = _landing_pos
	_build_flight_visuals()
	_build_pool_visuals()
	_build_direct_hitbox()
	_build_pool_area()
	_enter_flight()


func _physics_process(delta: float) -> void:
	var step := maxf(0.0, delta)
	_clock += step
	if _stage == Stage.FLIGHT:
		_tick_flight(step)
	else:
		_tick_pool(step)


func _tick_flight(delta: float) -> void:
	_flight_elapsed += delta
	var progress := clampf(_flight_elapsed / maxf(0.05, _flight_duration), 0.0, 1.0)
	var pos := _start_pos.lerp(_landing_pos, progress)
	pos.y += sin(progress * PI) * FLIGHT_ARC_HEIGHT
	warning_ring.progress = progress
	if is_instance_valid(glob_sprite):
		glob_sprite.global_position = pos
		glob_sprite.frame = 0 if progress < 0.3 else (1 if progress < 0.7 else 2)
		glob_sprite.rotation.z = sin(_clock * 14.0) * 0.16
	if is_instance_valid(_direct_hitbox):
		_direct_hitbox.global_position = pos
	if is_instance_valid(_trail_particles):
		_trail_particles.global_position = pos
	if progress >= 1.0:
		_enter_pool()


func _tick_pool(delta: float) -> void:
	_pool_remaining = maxf(0.0, _pool_remaining - delta)
	_pool_elapsed += delta
	_animate_pool()
	_tick_cooldown -= delta
	if _tick_cooldown <= 0.0:
		_tick_cooldown += tick_interval
		_apply_poison_tick()
	if _pool_remaining <= 0.0:
		queue_free()


## Splashes open with a small overshoot, boils and turns, then shrinks away at the end.
func _animate_pool() -> void:
	var opening := clampf(_pool_elapsed / POOL_SPREAD_SECONDS, 0.0, 1.0)
	var spread := (
		1.0 - pow(1.0 - opening, 3.0) + sin(opening * PI) * POOL_SPREAD_OVERSHOOT * opening
	)
	var drying := clampf(_pool_remaining / POOL_DRY_SECONDS, 0.0, 1.0)
	if drying < 1.0:
		_fume_particles.emitting = false
	puddle.scale = Vector3.ONE * maxf(spread * sqrt(drying), POOL_MIN_SCALE)
	puddle.rotation.y = _pool_phase + _pool_elapsed * POOL_SPIN_RADIANS_PER_SECOND
	puddle.frame = int((_pool_phase + _pool_elapsed) * POOL_FRAME_FPS) % POOL_FRAMES


func _enter_flight() -> void:
	_stage = Stage.FLIGHT
	glob_sprite.visible = true
	puddle.visible = false
	warning_ring.visible = true
	_pool_area.monitoring = false
	_fume_particles.emitting = false
	_trail_particles.emitting = true
	var ctx := DamageContext.new()
	ctx.source = source if is_instance_valid(source) else self
	ctx.source_team = CombatTeams.ENEMY
	ctx.base_amount_hp = direct_damage
	ctx.amount_hp = direct_damage
	ctx.tag = &"boss_venom_hit"
	ctx.knockback_multiplier = 0.65
	_direct_hitbox.begin_attack_with_context(ctx, HitBox.RehitPolicy.ONCE_PER_ATTACK)


func _enter_pool() -> void:
	_stage = Stage.POOL
	_direct_hitbox.end_attack()
	_trail_particles.emitting = false
	warning_ring.visible = false
	glob_sprite.visible = false
	puddle.visible = true
	_animate_pool()
	_pool_area.monitoring = true
	_fume_particles.emitting = true
	splashed.emit(_landing_pos, pool_radius)
	_spawn_splash_burst()
	_apply_poison_tick.call_deferred()


func _apply_poison_tick() -> void:
	if not is_instance_valid(_pool_area):
		return
	for area in _pool_area.get_overlapping_areas():
		_apply_poison_to_hurtbox(area as HurtBox)


func _on_pool_area_entered(area: Area3D) -> void:
	if _stage == Stage.POOL:
		_apply_poison_to_hurtbox(area as HurtBox)


func _apply_poison_to_hurtbox(hurtbox: HurtBox) -> void:
	if hurtbox == null:
		return
	var actor_id := (
		hurtbox.actor.get_instance_id()
		if is_instance_valid(hurtbox.actor)
		else hurtbox.get_instance_id()
	)
	if (
		_last_hit_time_by_actor.has(actor_id)
		and _clock - _last_hit_time_by_actor[actor_id] < tick_interval - 0.02
	):
		return
	_last_hit_time_by_actor[actor_id] = _clock
	var ctx := DamageContext.new()
	ctx.source = source if is_instance_valid(source) else self
	ctx.source_team = CombatTeams.ENEMY
	ctx.base_amount_hp = tick_damage
	ctx.amount_hp = tick_damage
	ctx.tag = &"poison"
	ctx.origin = _landing_pos
	ctx.knockback_multiplier = 0.0
	hurtbox.take_damage(ctx)


func _on_direct_hit(_damage: DamageContext, _target: Node, _applied: float) -> void:
	if _stage == Stage.FLIGHT:
		_landing_pos.x = glob_sprite.global_position.x
		_landing_pos.z = glob_sprite.global_position.z
		global_position = _landing_pos
		_enter_pool()


func _build_flight_visuals() -> void:
	warning_ring = BlubberbeardAttackWarning.new(pool_radius * POOL_HIT_RADIUS_RATIO)
	warning_ring.name = "VenomLandingWarning"
	warning_ring.position = Vector3(0.0, 0.03, 0.0)
	add_child(warning_ring)

	glob_sprite = Sprite3D.new()
	glob_sprite.name = "VenomGlobSprite"
	glob_sprite.top_level = true
	glob_sprite.texture = GLOB_SHEET
	glob_sprite.hframes = GLOB_FRAMES
	glob_sprite.frame = 0
	glob_sprite.pixel_size = GLOB_PIXEL_SIZE
	glob_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	glob_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	glob_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glob_sprite)

	_trail_particles = _create_particles("VenomTrailParticles", DROPLET_CELL)
	_trail_particles.top_level = true
	_trail_particles.amount = 10
	_trail_particles.lifetime = 0.45
	_trail_particles.local_coords = false
	_trail_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_trail_particles.emission_sphere_radius = 0.25
	_trail_particles.gravity = Vector3(0.0, -4.5, 0.0)
	_trail_particles.scale_amount_min = 0.4
	_trail_particles.scale_amount_max = 0.8
	_trail_particles.color_ramp = VenomAcidPool.create_fade_ramp(
		DROPLET_COLOR, Color(DROPLET_COLOR, 0.0)
	)
	add_child(_trail_particles)


func _build_pool_visuals() -> void:
	_pool_phase = randf() * TAU
	puddle = Sprite3D.new()
	puddle.name = "PoisonPuddle"
	puddle.texture = POOL_SHEET
	puddle.hframes = POOL_COLUMNS
	puddle.vframes = POOL_ROWS
	puddle.axis = Vector3.AXIS_Y
	puddle.pixel_size = (
		pool_radius * POOL_HIT_RADIUS_RATIO * POOL_FRAME_MARGIN * 2.0 / POOL_FRAME_PIXELS
	)
	puddle.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	puddle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puddle.position.y = POOL_LIFT_METERS
	add_child(puddle)

	_fume_particles = _create_particles("PoisonFumes", FUME_CELL)
	_fume_particles.amount = 6
	_fume_particles.lifetime = 1.5
	_fume_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_fume_particles.emission_box_extents = Vector3(pool_radius * 0.6, 0.05, pool_radius * 0.6)
	_fume_particles.direction = Vector3.UP
	_fume_particles.spread = 12.0
	_fume_particles.initial_velocity_min = 0.6
	_fume_particles.initial_velocity_max = 1.1
	_fume_particles.gravity = Vector3.ZERO
	_fume_particles.scale_amount_min = 0.45
	_fume_particles.scale_amount_max = 0.8
	_fume_particles.color_ramp = VenomAcidPool.create_fade_ramp(FUME_COLOR, Color(FUME_COLOR, 0.0))
	_fume_particles.position.y = 0.25
	add_child(_fume_particles)


## `cell` picks a drawing of the Misty Swamp acid sheet: bubble, wisp or droplet.
func _create_particles(particles_name: String, cell: int) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.name = particles_name
	particles.emitting = false
	particles.mesh = _shared_particle_mesh()
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cell_offset := (float(cell) + 0.5) / float(PARTICLE_CELLS)
	particles.anim_offset_min = cell_offset
	particles.anim_offset_max = cell_offset
	return particles


func _build_direct_hitbox() -> void:
	_direct_hitbox = HitBox.new()
	_direct_hitbox.name = "VenomDirectHitBox"
	_direct_hitbox.top_level = true
	_direct_hitbox.actor = source if is_instance_valid(source) else self
	_direct_hitbox.team = CombatTeams.ENEMY
	_direct_hitbox.collision_layer = CombatLayers.ENEMY_ATTACK
	_direct_hitbox.collision_mask = CombatLayers.PLAYER_HURTBOX
	_direct_hitbox.damage_applied.connect(_on_direct_hit)
	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.8
	col.shape = sphere
	_direct_hitbox.add_child(col)
	add_child(_direct_hitbox)


func _build_pool_area() -> void:
	_pool_area = Area3D.new()
	_pool_area.name = "PoisonPoolArea"
	_pool_area.collision_layer = 0
	_pool_area.collision_mask = CombatLayers.PLAYER_HURTBOX
	_pool_area.monitoring = false
	_pool_area.monitorable = false
	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = pool_radius * POOL_HIT_RADIUS_RATIO
	cyl.height = 1.6
	col.shape = cyl
	col.position = Vector3(0.0, 0.8, 0.0)
	_pool_area.add_child(col)
	_pool_area.area_entered.connect(_on_pool_area_entered)
	add_child(_pool_area)


func _spawn_splash_burst() -> void:
	var burst := Sprite3D.new()
	burst.name = "VenomSplashBurst"
	burst.texture = GLOB_SHEET
	burst.hframes = GLOB_FRAMES
	burst.frame = SPLASH_FRAME
	burst.pixel_size = SPLASH_PIXEL_SIZE
	burst.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	burst.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	burst.position = Vector3(0.0, 0.9, 0.0)
	add_child(burst)
	var tween := burst.create_tween().set_parallel(true)
	tween.tween_property(burst, "scale", Vector3.ONE * 1.35, 0.25)
	tween.tween_property(burst, "modulate:a", 0.0, 0.25)
	tween.chain().tween_callback(burst.queue_free)
