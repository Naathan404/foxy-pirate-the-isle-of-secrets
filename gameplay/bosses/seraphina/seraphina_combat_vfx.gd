class_name SeraphinaCombatVfx
extends RefCounted
## Spawns Seraphina's slam mist, expanding shockwaves, shed skins and acid pools.

const ACID_POOL_SCRIPT := preload("res://gameplay/enemies/venom_vine/venom_acid_pool.gd")
const PROJECTILE_SCRIPT := preload("res://gameplay/enemies/venom_vine/venom_pool_projectile.gd")
const SHOCKWAVE_SCRIPT := preload("res://gameplay/bosses/seraphina/seraphina_shockwave.gd")
const POOL_OVERLAP_SHARE := 0.7
# Tried in this order when venom already covers the spot. Steps are in pool radii.
const SPREAD_TURNS_DEGREES := [0.0, 25.0, -25.0, 50.0, -50.0, 80.0, -80.0]
const SPREAD_STEPS := [0.0, -1.0, 1.0, -2.0, 2.0]
const LANDING_MARK_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_shed_mist.gdshader")
const LANDING_MARK_LIFT_METERS := 0.05
const LANDING_MARK_PRIORITY := 112
const LANDING_DISC_HEIGHT_METERS := 2.0
const SHED_DECOY_SCRIPT := preload("res://gameplay/bosses/seraphina/seraphina_shed_decoy.gd")
const THORN_RING_SCRIPT := preload("res://gameplay/bosses/seraphina/seraphina_thorn_ring.gd")

const MIST := preload("res://gameplay/bosses/seraphina/seraphina_mist_vfx.gd")
const SLAM_MIST_METERS := 1.3
const SLAM_SPARK_COUNT := 12
const SLAM_SPARK_FORCE := 5.0
const CAMERA_SMOOTH_SPEED := 5.5
const CAMERA_BASE_SCALE := 1.24
const CAMERA_MAX_SCALE := 1.55
const CAMERA_SPAN_WEIGHT := 0.015
const WARNING_COLOR_TOXIC := Color(0.28, 0.96, 0.38, 0.38)
const WARNING_COLOR_CRIMSON := Color(1.0, 0.24, 0.18, 0.44)
const DEFAULT_VENOM_SHOT_CFG := {"flight": 0.70, "arc": 1.3, "dmg": 1.0, "min_r": 2.2, "max_r": 8.5}
const DEFAULT_VENOM_POOL_CFG := {
	"pool_radius": 1.6,
	"pool_duration_seconds": 4.0,
	"tick_interval_seconds": 0.9,
	"tick_damage_hp": 0.25,
	"snare_slow_ratio": 0.0,
	"allow_dash_cancel": true,
	"allow_visual_upgrade": false,
}


static func warning(phase_index: int) -> Color:
	return WARNING_COLOR_CRIMSON if phase_index >= 2 else WARNING_COLOR_TOXIC


static func spawn_slam_impact(parent: Node, world_pos: Vector3, spray_dir: Vector3) -> void:
	if not is_instance_valid(parent):
		return
	var dir := (
		Vector3(spray_dir.x, 0.75, spray_dir.z).normalized()
		if not spray_dir.is_zero_approx()
		else Vector3.UP
	)
	MIST.mist_burst(parent, world_pos, SLAM_MIST_METERS)
	MIST.spark_burst(
		parent, world_pos + Vector3.UP * 0.3, MIST.IMPACT_COLOR, SLAM_SPARK_COUNT, 0.4,
		SLAM_SPARK_FORCE, dir
	)


static func spawn_shockwave(
	parent: Node,
	owner: Node,
	world_pos: Vector3,
	start_radius: float,
	end_radius: float,
	duration_seconds: float,
	damage_hp: float,
	active_waves: Array[SeraphinaShockwave],
) -> SeraphinaShockwave:
	if not is_instance_valid(parent):
		return null
	var wave := SHOCKWAVE_SCRIPT.new() as SeraphinaShockwave
	wave.setup(owner, world_pos, start_radius, end_radius, duration_seconds, damage_hp)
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
	if owner is SeraphinaBoss:
		decoy.wear_skin.callv((owner as SeraphinaBoss).get_visual_bridge().body_skin)
	active_decoys.append(decoy)
	return decoy


static func spawn_venom_skin(
	boss: SeraphinaBoss, sac_count: int, radius: float, damage_hp: float,
	active_skins: Array[SeraphinaVenomSkin], max_skins: int = 2
) -> SeraphinaVenomSkin:
	## The body slides out of its skin. Sacs of venom on that skin burst one after another.
	while active_skins.size() >= max_skins:
		active_skins[0].cancel()
	var skin := SeraphinaVenomSkin.new()
	skin.cleared.connect(func(gone: SeraphinaVenomSkin) -> void: active_skins.erase(gone))
	active_skins.append(skin)
	boss.get_parent().add_child(skin)
	var body: Array = boss.get_visual_bridge().body_skin
	skin.setup(boss, body[0], body[1], sac_count, radius, damage_hp)
	return skin


static func spawn_filtered_trail_pool(
	owner: Node3D, world_pos: Vector3, ground_y: float, radius: float, duration: float,
	active_pools: Array[VenomAcidPool], cap: int
) -> void:
	var safe_pos := SeraphinaLocomotion.filter_landing_spot(owner, world_pos, ground_y)
	if is_in_venom(safe_pos, active_pools, radius):
		return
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
	mark_landing(proj, landing_pos, float(pool_cfg["pool_radius"]), flight_seconds)
	active_projectiles.append(proj)


static func mark_landing(
	shot: VenomPoolProjectile, spot: Vector3, radius: float, flight_seconds: float
) -> void:
	## Shows the ground the venom will cover. It vanishes together with the shot.
	mark_ground(shot, spot, radius, flight_seconds).name = "VenomLandingMark"


static func mark_ground(
	parent: Node, spot: Vector3, radius: float, seconds: float
) -> MeshInstance3D:
	## Shows the ground that will be hit. It is full after the given time.
	var material := ShaderMaterial.new()
	material.shader = LANDING_MARK_SHADER
	material.render_priority = LANDING_MARK_PRIORITY
	material.set_shader_parameter(&"radius_meters", radius)
	material.set_shader_parameter(&"charge", 0.0)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	var mark := MeshInstance3D.new()
	mark.mesh = plane
	mark.material_override = material
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.top_level = true
	parent.add_child(mark)
	mark.global_position = spot + Vector3.UP * LANDING_MARK_LIFT_METERS
	mark.create_tween().tween_property(material, "shader_parameter/charge", 1.0, seconds)
	return mark


static func is_in_venom(
	point: Vector3, active_pools: Array[VenomAcidPool], radius_meters: float = 0.0
) -> bool:
	## With a radius, tells whether a new pool here would mostly cover one that is already there.
	for pool: VenomAcidPool in active_pools:
		if (is_instance_valid(pool) and not pool.is_fading()
				and SeraphinaLocomotion.planar_distance(point, pool.global_position)
					<= pool.get_radius() + radius_meters * POOL_OVERLAP_SHARE):
			return true
	return false


static func spread_landing_spot(
	owner: Node3D, origin: Vector3, desired: Vector3, pool_radius: float,
	min_range: float, max_range: float, in_flight: Array[VenomPoolProjectile],
	own_body: Array[Dictionary] = []
) -> Vector3:
	## Venom on top of venom is wasted. Beside it, it takes away the ground Foxy could flee to.
	## `own_body` lists more spots to keep clear of, in the same form as the pools.
	var taken := PROJECTILE_SCRIPT.collect_active_pool_spots(owner)
	taken.append_array(own_body)
	for shot: VenomPoolProjectile in in_flight:
		if is_instance_valid(shot):
			taken.append({"pos": shot.get_landing_position(), "radius": pool_radius})
	var offset := desired - origin
	offset.y = 0.0
	var best := SeraphinaLocomotion.filter_landing_spot(owner, desired, origin.y)
	var best_gap := _gap_to_venom(best, pool_radius, taken)
	for turn: float in SPREAD_TURNS_DEGREES:
		for step: float in SPREAD_STEPS:
			if best_gap >= 0.0:
				return best
			var reach := clampf(offset.length() + step * pool_radius, min_range, max_range)
			var toward := offset.normalized().rotated(Vector3.UP, deg_to_rad(turn)) * reach
			var spot := SeraphinaLocomotion.filter_landing_spot(owner, origin + toward, origin.y)
			var gap := _gap_to_venom(spot, pool_radius, taken)
			if gap > best_gap:
				best = spot
				best_gap = gap
	return best


static func _gap_to_venom(spot: Vector3, radius: float, taken: Array[Dictionary]) -> float:
	var gap := INF
	for other: Dictionary in taken:
		var distance := SeraphinaLocomotion.planar_distance(spot, other["pos"])
		gap = minf(gap, distance - radius - float(other["radius"]))
	return gap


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


static func spawn_venom_shot_for_boss(
	owner: Node3D,
	target: Node,
	mouth_pos: Vector3,
	ground_y: float,
	active_projectiles: Array[VenomPoolProjectile],
	active_pools: Array[VenomAcidPool],
	pool_cap: int,
	shot_index: int = 0,
	turn_radians: float = 0.0,
	own_body: Array[Dictionary] = [],
	shot_cfg: Dictionary = DEFAULT_VENOM_SHOT_CFG,
	pool_cfg: Dictionary = DEFAULT_VENOM_POOL_CFG,
) -> void:
	var target_pos := (
		(target as Node3D).global_position if is_instance_valid(target) else owner.global_position
	)
	var origin := Vector3(mouth_pos.x, ground_y, mouth_pos.z)
	var offset := target_pos - origin
	offset.y = 0.0
	if target is CharacterBody3D:
		var vel := (target as CharacterBody3D).velocity
		offset += (Vector3(vel.x, 0.0, vel.z) * float(shot_cfg["flight"])).limit_length(2.0)
	offset = offset.rotated(Vector3.UP, turn_radians)
	var side := Vector3(-offset.z, 0.0, offset.x).normalized()
	offset += side * float((shot_index % 3) - 1) * 1.1
	var dist := offset.length()
	var aim_dir := offset / dist if dist > 0.05 else Vector3.BACK
	var range_m := clampf(dist, float(shot_cfg["min_r"]), float(shot_cfg["max_r"]))
	var spot := spread_landing_spot(
		owner, origin, origin + aim_dir * range_m, float(pool_cfg["pool_radius"]),
		float(shot_cfg["min_r"]), float(shot_cfg["max_r"]), active_projectiles, own_body
	)
	var bounded := Vector3(spot.x - origin.x, 0.0, spot.z - origin.z)
	spot = origin + bounded.limit_length(float(shot_cfg["max_r"]))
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


static func spawn_venom_fan_for_boss(
	owner: Node3D,
	aim_dir: Vector3,
	mouth_pos: Vector3,
	ground_y: float,
	range_meters: float,
	count: int,
	span_degrees: float,
	active_projectiles: Array[VenomPoolProjectile],
	active_pools: Array[VenomAcidPool],
	pool_cap: int,
	own_body: Array[Dictionary] = [],
	shot_cfg: Dictionary = DEFAULT_VENOM_SHOT_CFG,
	pool_cfg: Dictionary = DEFAULT_VENOM_POOL_CFG,
) -> void:
	var origin := Vector3(mouth_pos.x, ground_y, mouth_pos.z)
	var base := Vector3(aim_dir.x, 0.0, aim_dir.z)
	base = Vector3.BACK if base.is_zero_approx() else base.normalized()
	var dist := clampf(range_meters, float(shot_cfg["min_r"]), float(shot_cfg["max_r"]))
	var dirs := SeraphinaLocomotion.compute_fan_directions(base, count, span_degrees)
	for dir: Vector3 in dirs:
		var spot := spread_landing_spot(
			owner, origin, origin + dir * dist, float(pool_cfg["pool_radius"]),
			float(shot_cfg["min_r"]), float(shot_cfg["max_r"]), active_projectiles, own_body
		)
		var bounded := Vector3(spot.x - origin.x, 0.0, spot.z - origin.z)
		spot = origin + bounded.limit_length(float(shot_cfg["max_r"]))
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


static func update_boss_camera(
	cam: BoundedFollowCamera3D,
	owner: Node3D,
	target_pos: Vector3,
	has_target: bool,
	begin: bool,
	delta: float = 0.016,
	state: Dictionary = {},
	boss_focus: Vector3 = Vector3.INF,
) -> void:
	if not is_instance_valid(cam):
		return
	var boss_pos := owner.global_position if not boss_focus.is_finite() else boss_focus
	var raw_focus := boss_pos.lerp(target_pos, 0.45)
	var span := boss_pos.distance_to(target_pos)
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
	# A stronger blow pushes further, but never throws Foxy higher.
	ctx.knockback_hop_ratio = 1.0 / maxf(1.0, kb)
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
	rings: Array,
	waves: Array,
	projectiles: Array,
	pools: Array,
	decoys: Array,
	skins: Array,
) -> void:
	var groups: Array = [[rings, &"retract_all"], [waves, &"cancel"]]
	if include_pools:
		groups.append_array(
			[
				[projectiles, &"cancel"], [pools, &"begin_fade_out"], [decoys, &"cancel"],
				[skins, &"cancel"],
			]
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
