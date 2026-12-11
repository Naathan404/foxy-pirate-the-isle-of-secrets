class_name SeraphinaCombatVfx
extends RefCounted
## Spawns Seraphina's slam dust, expanding shockwaves, shed skin decoys, acid pools, and bolts.

const ACID_POOL_SCRIPT := preload("res://gameplay/enemies/venom_vine/venom_acid_pool.gd")
const PROJECTILE_SCRIPT := preload("res://gameplay/enemies/venom_vine/venom_pool_projectile.gd")
const HAIR_BOLT_SCRIPT := preload("res://gameplay/bosses/seraphina/seraphina_hair_bolt.gd")
const SHOCKWAVE_SCRIPT := preload("res://gameplay/bosses/seraphina/seraphina_shockwave.gd")
const LANDING_DISC_HEIGHT_METERS := 2.0
const SHED_DECOY_SCRIPT := preload("res://gameplay/bosses/seraphina/seraphina_shed_decoy.gd")
const THORN_RING_SCRIPT := preload("res://gameplay/bosses/seraphina/seraphina_thorn_ring.gd")

const SLAM_DUST_COUNT := 16
const CAMERA_SMOOTH_SPEED := 5.5
const CAMERA_BASE_SCALE := 1.24
const CAMERA_MAX_SCALE := 1.55
const CAMERA_SPAN_WEIGHT := 0.015
const DEFAULT_WHIP_BOLT_CFG := {"spread": 28.0, "range": 6.0, "speed": 15.0, "damage": 1.5}
const DEFAULT_VENOM_SHOT_CFG := {"flight": 0.56, "arc": 2.6, "dmg": 1.5, "min_r": 2.2, "max_r": 8.5}
const DEFAULT_VENOM_POOL_CFG := {
	"radius_meters": 1.75,
	"duration_seconds": 5.5,
	"tick_interval_seconds": 0.9,
	"tick_damage_hp": 0.5,
	"snare_slow_ratio": 0.0,
	"allow_dash_cancel": true,
	"allow_visual_upgrade": false,
}


static func spawn_slam_impact(parent: Node, world_pos: Vector3, spray_dir: Vector3) -> void:
	if not is_instance_valid(parent):
		return
	var dir := (
		Vector3(spray_dir.x, 0.75, spray_dir.z).normalized()
		if not spray_dir.is_zero_approx()
		else Vector3.UP
	)
	VenomVineVfx.spawn_dirt_dust_burst(
		parent, "SeraphinaSlamDirt", world_pos + Vector3(0.0, 0.18, 0.0), dir, SLAM_DUST_COUNT, 0.48
	)


static func spawn_shockwave(
	parent: Node,
	owner: Node,
	world_pos: Vector3,
	start_radius: float,
	end_radius: float,
	duration_seconds: float,
	damage_hp: float,
	color: Color,
	active_waves: Array[SeraphinaShockwave],
) -> SeraphinaShockwave:
	if not is_instance_valid(parent):
		return null
	var wave := SHOCKWAVE_SCRIPT.new() as SeraphinaShockwave
	wave.setup(owner, world_pos, start_radius, end_radius, duration_seconds, damage_hp, color)
	wave.finished.connect(func(w: SeraphinaShockwave) -> void: active_waves.erase(w))
	parent.add_child(wave)
	active_waves.append(wave)
	return wave


static func spawn_shed_decoy(
	parent: Node,
	owner: Node,
	world_pos: Vector3,
	mist_radius: float,
	mist_duration: float,
	active_decoys: Array[SeraphinaShedDecoy],
	max_decoys: int = 2,
) -> SeraphinaShedDecoy:
	if not is_instance_valid(parent):
		return null
	while active_decoys.size() >= max_decoys:
		var oldest := active_decoys.pop_front() as SeraphinaShedDecoy
		if is_instance_valid(oldest):
			oldest.cancel()
	var decoy := SHED_DECOY_SCRIPT.new() as SeraphinaShedDecoy
	decoy.setup(owner, world_pos, mist_radius, mist_duration)
	decoy.cleared.connect(func(d: SeraphinaShedDecoy) -> void: active_decoys.erase(d))
	parent.add_child(decoy)
	active_decoys.append(decoy)
	return decoy


static func spawn_filtered_trail_pool(
	owner: Node3D, world_pos: Vector3, ground_y: float, radius: float, duration: float,
	active_pools: Array[VenomAcidPool], cap: int
) -> void:
	var safe_pos := SeraphinaLocomotion.filter_landing_spot(owner, world_pos, ground_y)
	spawn_acid_trail_pool(
		owner.get_parent(), owner, safe_pos, ground_y, radius, duration, active_pools, cap
	)


static func spawn_acid_trail_pool(
	parent: Node,
	owner: Node,
	world_pos: Vector3,
	ground_y: float,
	radius_meters: float,
	duration_seconds: float,
	active_pools: Array[VenomAcidPool],
	cap: int,
	pool_cfg: Dictionary = DEFAULT_VENOM_POOL_CFG,
) -> void:
	if not is_instance_valid(parent):
		return
	var pool := ACID_POOL_SCRIPT.new() as VenomAcidPool
	pool.position = Vector3(world_pos.x, ground_y, world_pos.z)
	(
		pool
		. setup(
			owner,
			CombatTeams.ENEMY,
			radius_meters,
			duration_seconds,
			float(pool_cfg["tick_interval_seconds"]),
			float(pool_cfg["tick_damage_hp"]),
		)
	)
	parent.add_child(pool)
	active_pools.append(pool)
	enforce_pool_cap(active_pools, cap)


static func spawn_venom_projectile(
	parent: Node,
	owner: Node,
	mouth_pos: Vector3,
	landing_pos: Vector3,
	flight_seconds: float,
	arc_height_meters: float,
	direct_damage_hp: float,
	pool_cfg: Dictionary,
	active_projectiles: Array[VenomPoolProjectile],
	active_pools: Array[VenomAcidPool],
	pool_cap: int,
) -> void:
	if not is_instance_valid(parent):
		return
	var proj := PROJECTILE_SCRIPT.new() as VenomPoolProjectile
	(
		proj
		. setup(
			owner,
			CombatTeams.ENEMY,
			mouth_pos,
			landing_pos,
			flight_seconds,
			arc_height_meters,
			direct_damage_hp,
			pool_cfg,
		)
	)
	proj.impacted.connect(
		func(_landing: Vector3, pool: VenomAcidPool) -> void:
			active_projectiles.erase(proj)
			if is_instance_valid(pool):
				active_pools.append(pool)
				enforce_pool_cap(active_pools, pool_cap)
	)
	parent.add_child(proj)
	active_projectiles.append(proj)


static func enforce_pool_cap(active_pools: Array[VenomAcidPool], cap: int) -> void:
	var write_idx := 0
	for idx: int in range(active_pools.size()):
		var pool: VenomAcidPool = active_pools[idx]
		if is_instance_valid(pool) and not pool.is_fading():
			active_pools[write_idx] = pool
			write_idx += 1
	active_pools.resize(write_idx)
	while active_pools.size() > cap:
		var oldest := active_pools.pop_front() as VenomAcidPool
		if is_instance_valid(oldest):
			oldest.begin_fade_out()


static func spawn_whip_fan_bolts(
	parent: Node,
	owner: Node,
	mouth_pos: Vector3,
	base_angle: float,
	is_p3: bool,
	active_bolts: Array[SeraphinaHairBolt],
	bolt_cfg: Dictionary = DEFAULT_WHIP_BOLT_CFG,
) -> void:
	(
		HAIR_BOLT_SCRIPT
		. spawn_fan_in(
			parent,
			owner,
			mouth_pos,
			base_angle,
			float(bolt_cfg["spread"]),
			float(bolt_cfg["speed"]),
			float(bolt_cfg["range"]),
			float(bolt_cfg["damage"]),
			is_p3,
			active_bolts,
		)
	)


static func spawn_venom_shot_for_boss(
	owner: Node3D,
	target: Node,
	mouth_pos: Vector3,
	ground_y: float,
	active_projectiles: Array[VenomPoolProjectile],
	active_pools: Array[VenomAcidPool],
	pool_cap: int,
	shot_cfg: Dictionary = DEFAULT_VENOM_SHOT_CFG,
	pool_cfg: Dictionary = DEFAULT_VENOM_POOL_CFG,
) -> void:
	var target_pos := (
		(target as Node3D).global_position if is_instance_valid(target) else owner.global_position
	)
	var offset := target_pos - owner.global_position
	offset.y = 0.0
	if target is CharacterBody3D:
		var vel := (target as CharacterBody3D).velocity
		offset += (Vector3(vel.x, 0.0, vel.z) * 0.14).limit_length(0.9)
	var dist := offset.length()
	var aim_dir := offset / dist if dist > 0.05 else Vector3.BACK
	var range_m := clampf(dist, float(shot_cfg["min_r"]), float(shot_cfg["max_r"]))
	var spot := SeraphinaLocomotion.filter_landing_spot(
		owner, owner.global_position + aim_dir * range_m, ground_y
	)
	spawn_venom_projectile(
		owner.get_parent(),
		owner,
		mouth_pos,
		spot,
		float(shot_cfg["flight"]),
		float(shot_cfg["arc"]),
		float(shot_cfg["dmg"]),
		pool_cfg,
		active_projectiles,
		active_pools,
		pool_cap,
	)


static func apply_venomous_gaze(
	owner: Node3D,
	target: Node,
	gaze_dir: Vector3,
	cone_deg: float,
	range_m: float,
	damage_hp: float,
	facing_dot_threshold: float,
) -> void:
	if not is_instance_valid(target) or not (target is Player):
		return
	var player := target as Player
	if player.dead:
		return
	var to_player := player.global_position - owner.global_position
	to_player.y = 0.0
	var dist := to_player.length()
	if dist > range_m or dist < 0.05:
		return
	var to_player_dir := to_player / dist
	if to_player_dir.dot(gaze_dir) < cos(deg_to_rad(cone_deg * 0.5)):
		return
	var face := Vector3(player.last_facing_direction.x, 0.0, player.last_facing_direction.z)
	if face.is_zero_approx() or face.normalized().dot(-to_player_dir) < facing_dot_threshold:
		return
	player.apply_snare(1.5, 0.55)
	player.apply_dizzy(1.1)
	player.apply_dizzy_wave(1.4, 0.82, Color(0.95, 0.22, 0.28, 1.0), Color(1.0, 0.48, 0.52, 1.0))
	var dmg := DamageContext.new()
	dmg.source = owner
	dmg.source_team = CombatTeams.ENEMY
	dmg.base_amount_hp = damage_hp
	dmg.amount_hp = damage_hp
	dmg.tag = &"seraphina_gaze"
	dmg.origin = owner.global_position
	var hurt := player.get_node_or_null("HurtBox") as HurtBox
	if hurt != null:
		hurt.take_damage(dmg)
	else:
		player.receive_damage(dmg)


static func update_boss_camera(
	cam: BoundedFollowCamera3D,
	owner: Node3D,
	target_pos: Vector3,
	has_target: bool,
	begin: bool,
	delta: float = 0.016,
	state: Dictionary = {},
) -> void:
	if not is_instance_valid(cam):
		return
	var raw_focus := owner.global_position.lerp(target_pos, 0.45)
	var span := owner.global_position.distance_to(target_pos)
	var raw_scale := clampf(
		CAMERA_BASE_SCALE + span * CAMERA_SPAN_WEIGHT, CAMERA_BASE_SCALE, CAMERA_MAX_SCALE
	)
	if begin or not state.has("focus"):
		state["focus"] = raw_focus
		state["scale"] = raw_scale
		if begin:
			cam.begin_area_framing(owner, raw_focus, raw_scale, 0.45)
		elif has_target:
			cam.update_area_framing(owner, raw_focus, raw_scale)
		return
	if not has_target:
		return
	var blend := 1.0 - exp(-CAMERA_SMOOTH_SPEED * maxf(delta, 0.0))
	var cur_focus: Vector3 = (state["focus"] as Vector3).lerp(raw_focus, blend)
	var cur_scale: float = lerpf(float(state["scale"]), raw_scale, blend)
	state["focus"] = cur_focus
	state["scale"] = cur_scale
	cam.update_area_framing(owner, cur_focus, cur_scale)


static func begin_sphere_attack(
	hitbox: HitBox,
	shape_node: CollisionShape3D,
	owner: Node3D,
	attack_id: int,
	amount_hp: float,
	tag: StringName,
	radius_meters: float,
	local_offset: Vector3,
	kb: float,
	ground_disc: bool = false,
) -> void:
	if not is_instance_valid(hitbox) or not is_instance_valid(shape_node):
		return
	if ground_disc:
		var disc := CylinderShape3D.new()
		disc.radius = radius_meters
		disc.height = LANDING_DISC_HEIGHT_METERS
		shape_node.shape = disc
	else:
		var sphere := SphereShape3D.new()
		sphere.radius = radius_meters
		shape_node.shape = sphere
	hitbox.global_position = owner.global_position + local_offset
	var ctx := DamageContext.new()
	ctx.source = owner
	ctx.source_team = CombatTeams.ENEMY
	ctx.base_amount_hp = amount_hp
	ctx.amount_hp = amount_hp
	ctx.attack_id = attack_id
	ctx.tag = tag
	ctx.origin = owner.global_position
	ctx.knockback_multiplier = kb
	hitbox.begin_attack_with_context(ctx)
	hitbox.sample_shape()


static func spawn_ring_encircle(
	owner: Node3D,
	center_pos: Vector3,
	radius_meters: float,
	duration_s: float,
	gap_count: int,
	is_crimson: bool,
	active_rings: Array[SeraphinaThornRing],
) -> SeraphinaThornRing:
	var muds := SeraphinaLocomotion.collect_mud_zones(owner)
	return (
		THORN_RING_SCRIPT
		. spawn_progressive_in(
			owner.get_parent(),
			owner,
			center_pos,
			radius_meters,
			duration_s,
			gap_count,
			muds,
			is_crimson,
			active_rings,
		)
	)


static func cleanup_boss_hazards(
	include_pools: bool,
	bolts: Array,
	rings: Array,
	waves: Array,
	projectiles: Array,
	pools: Array,
	decoys: Array,
) -> void:
	var groups: Array = [[bolts, &"cancel"], [rings, &"retract_all"], [waves, &"cancel"]]
	if include_pools:
		groups.append_array(
			[[projectiles, &"cancel"], [pools, &"begin_fade_out"], [decoys, &"cancel"]]
		)
	for pair: Array in groups:
		var items := pair[0] as Array
		var method := pair[1] as StringName
		while not items.is_empty():
			var item: Variant = items.pop_back()
			if is_instance_valid(item):
				item.call(method)


static func show_phase3_banner(parent_node: Node) -> void:
	if not is_instance_valid(parent_node):
		return
	var stage := parent_node.get_node_or_null("BossCutsceneStage")
	if stage != null and stage.has_method("show_banner"):
		var title := TranslationServer.translate(&"SERAPHINA_PHASE3_BANNER_TITLE")
		var sub := TranslationServer.translate(&"SERAPHINA_PHASE3_BANNER_SUBTITLE")
		stage.call("show_banner", title, sub, Color(0.92, 0.16, 0.22, 1.0), 2.4)
