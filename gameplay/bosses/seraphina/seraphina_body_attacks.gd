extends RefCounted
## Coordinates Seraphina's long-body attacks and active coil guard.

const LOCOMOTION := preload("res://gameplay/bosses/seraphina/seraphina_locomotion.gd")
const VFX := preload("res://gameplay/bosses/seraphina/seraphina_combat_vfx.gd")
const REAR := preload("res://gameplay/bosses/seraphina/seraphina_rear_combat.gd")
const IMPACT := preload("res://gameplay/bosses/seraphina/seraphina_impact_vfx.gd")
const FEEDBACK := preload("res://gameplay/bosses/seraphina/seraphina_feedback.gd")
const AI := preload("res://gameplay/bosses/seraphina/seraphina_ai.gd")

const WHIP_SWEEP_SECONDS := 0.30
const WHIP_HIT_MARGIN_METERS := 0.25
const WHIP_WARNING_HALF_WIDTH_METERS := 0.85
# The tip is at its fastest here.
const WHIP_CRACK_PROGRESS := 0.78
const WHIP_CRACK_RADIUS_METERS := 1.9
const WHIP_TIP_FRACTION := 0.9
const WHIP_DUST_INTERVAL_SECONDS := 0.05
const WHIP_KNOCKBACK_MULT := 1.7
const WHIP_WAVE_RADIUS_METERS := 3.4
const WHIP_WAVE_SECONDS := 0.34

const LUNGE_AIM_STEPS := 6
const LUNGE_AIM_STEP_RADIANS := 0.20
const LUNGE_PATH_STEP_SECONDS := 1.0 / 60.0
const LUNGE_LEAD_SECONDS := 0.42
const LUNGE_LEAD_MAX_METERS := 4.0
const LUNGE_STRIP_HALF_WIDTH_METERS := 1.65
const LUNGE_HIT_RADIUS_METERS := 1.70
const LUNGE_POOL_COUNT_BY_PHASE := [0, 2, 2]
const LUNGE_DUST_INTERVAL := 0.14

const GUARD_DURATION_SECONDS := 1.0
const GUARD_FRONT_HALF_ANGLE_DEG := 70.0
const GUARD_DAMAGE_MULTIPLIER := 0.40

const RING_JOIN_SHARE := 0.22
const RING_SPIRAL_SHARE := 0.62
const RING_SPIRAL_METERS := 2.0
const RING_MAX_SHIFT_METERS := 3.0


static func begin_tail_whip(boss: Variant) -> void:
	boss._state = boss.State.TAIL_WHIP_CHARGE
	var windup := float(boss._skill_val(boss.SkillKind.TAIL_WHIP, &"windup", 0.58))
	boss._state_duration_seconds = maxf(0.32, windup)
	boss._state_remaining_seconds = boss._state_duration_seconds
	boss._set_cooldown(boss.SkillKind.TAIL_WHIP, 6.0)
	boss._whip_impact_done = false
	boss._whip_progress = 0.5
	boss.velocity = Vector3.ZERO
	var heading: Vector3 = boss._move_heading.normalized()
	if heading.is_zero_approx():
		heading = Vector3.BACK
	boss._visual_bridge.body_attack_cmd(&"plan_whip", [boss._target_position()])
	boss._visual_bridge.play_state(boss.VISUAL_BRIDGE_SCRIPT.VisualState.TAIL_WHIP, heading)
	boss._visual_bridge.set_neck_charge_progress(0.0)
	boss._telegraph.show_sweep(
		boss._visual_bridge.tail_lash.sweep_lines(), WHIP_WARNING_HALF_WIDTH_METERS,
		VFX.warning(boss.phase_index), boss._ground_y
	)


static func tick_tail_whip_charge(boss: Variant, delta: float) -> void:
	boss._state_remaining_seconds -= delta
	var prog := REAR.state_progress(boss)
	boss._visual_bridge.set_neck_charge_progress(prog * 0.5)
	boss._telegraph.set_sweep_progress(prog)
	if boss._state_remaining_seconds > 0.0:
		return
	boss._state = boss.State.TAIL_WHIP_SWEEP
	boss._state_duration_seconds = WHIP_SWEEP_SECONDS
	boss._state_remaining_seconds = WHIP_SWEEP_SECONDS


static func tick_tail_whip_sweep(boss: Variant, delta: float) -> void:
	boss._state_remaining_seconds -= delta
	var prog := REAR.state_progress(boss)
	var lash_progress := 0.5 + prog * 0.5
	boss._visual_bridge.set_neck_charge_progress(lash_progress)
	boss._telegraph.set_sweep_progress(1.0 - prog)
	_strike_with_tail(boss, boss._whip_progress, lash_progress)
	boss._whip_progress = lash_progress
	_kick_up_whip_dust(boss, delta)
	if not boss._whip_impact_done and prog >= WHIP_CRACK_PROGRESS:
		boss._whip_impact_done = true
		_play_whip_crack(boss)
	if boss._state_remaining_seconds > 0.0:
		return
	boss._telegraph.clear_all()
	boss._end_hitbox()
	sync_to_head(boss)
	boss._enter_idle_state(true, float(boss._skill_val(boss.SkillKind.TAIL_WHIP, &"recovery", 0.8)))


static func sync_to_head(boss: Variant) -> void:
	## Planted poses move the head by bending the neck, so the actor follows the head
	## and leaves in the direction it faces.
	var head: Vector3 = boss._visual_bridge.get_tail_head_position()
	boss.global_position = LOCOMOTION.clamp_to_arena(Vector3(head.x, boss._ground_y, head.z))
	boss._move_heading = boss._visual_bridge.body_attack_cmd(&"heading")[0]


static func begin_serpent_lunge(boss: Variant) -> void:
	boss._state = boss.State.LUNGE_COIL_TELEGRAPH
	var windup := float(boss._skill_val(boss.SkillKind.SERPENT_LUNGE, &"windup", 0.60))
	boss._state_duration_seconds = maxf(0.35, windup)
	boss._state_remaining_seconds = boss._state_duration_seconds
	boss._set_cooldown(boss.SkillKind.SERPENT_LUNGE, 7.5)
	var lead: Vector3 = boss._pressure.lead_offset(LUNGE_LEAD_SECONDS, LUNGE_LEAD_MAX_METERS)
	var aim_pos := LOCOMOTION.clamp_to_arena(boss._target_position() + lead)
	boss._lunge_pools_left = int(LUNGE_POOL_COUNT_BY_PHASE[mini(boss.phase_index, 2)])
	boss._lunge_fx_timer = 0.0
	boss.velocity = Vector3.ZERO
	_plan_lunge_line(boss, aim_pos)
	boss._visual_bridge.set_neck_charge_progress(0.0)


static func tick_lunge_telegraph(boss: Variant, delta: float) -> void:
	boss._state_remaining_seconds -= delta
	var prog := REAR.state_progress(boss)
	boss._visual_bridge.set_neck_charge_progress(prog)
	sync_to_head(boss)
	boss._telegraph.set_sweep_progress(prog)
	if boss._state_remaining_seconds > 0.0:
		return
	boss._telegraph.clear_all()
	boss._state = boss.State.LUNGE_DASH
	boss._state_duration_seconds = _lunge_seconds(boss)
	boss._state_remaining_seconds = boss._state_duration_seconds
	var dmg := float(boss._skill_val(boss.SkillKind.SERPENT_LUNGE, &"damage", 1.5))
	FEEDBACK.play_lunge(boss, boss.global_position)
	boss._activate_hitbox(
		dmg, DamageContext.POISON_CONTACT_TAG, LUNGE_HIT_RADIUS_METERS, Vector3.ZERO, 1.25, true
	)


static func _plan_lunge_line(boss: Variant, aim: Vector3) -> void:
	# The head draws back while it coils, then curves as it launches. Try a few launch angles
	# and keep the one whose real path passes closest to Foxy.
	var target := Vector2(aim.x, aim.z)
	var to_aim: Vector3 = boss._dir_to_target()
	var best_dir := to_aim
	var best_path := PackedVector2Array()
	var best_gap := INF
	for step: int in range(-LUNGE_AIM_STEPS, LUNGE_AIM_STEPS + 1):
		boss._lunge_dir = to_aim.rotated(Vector3.UP, float(step) * LUNGE_AIM_STEP_RADIANS)
		var strike: Array[Vector3] = boss._visual_bridge.body_attack_cmd(
			&"strike_head", [boss._lunge_dir]
		)
		var path := _lunge_path(boss, strike[0], strike[1])
		var gap := INF
		for point: Vector2 in path:
			gap = minf(gap, point.distance_to(target))
		if gap < best_gap:
			best_gap = gap
			best_dir = boss._lunge_dir
			best_path = path
	boss._lunge_dir = best_dir
	boss._visual_bridge.play_state(boss.VISUAL_BRIDGE_SCRIPT.VisualState.LUNGE_WINDUP, best_dir)
	var lines: Array[PackedVector2Array] = [best_path]
	boss._telegraph.show_sweep(
		lines, LUNGE_STRIP_HALF_WIDTH_METERS, VFX.warning(boss.phase_index), boss._ground_y
	)


static func _lunge_path(
	boss: Variant, start: Vector3, start_heading: Vector3
) -> PackedVector2Array:
	## Follows the same steering as the dash, including the curve away from a wall.
	var position := LOCOMOTION.clamp_to_arena(start)
	var heading := start_heading
	var path := PackedVector2Array([Vector2(position.x, position.z)])
	var steps := ceili(_lunge_seconds(boss) / LUNGE_PATH_STEP_SECONDS)
	for step: int in range(1, steps + 1):
		var velocity := _lunge_velocity(
			boss, float(step) / float(steps), position, heading, LUNGE_PATH_STEP_SECONDS
		)
		heading = velocity.normalized()
		position = LOCOMOTION.clamp_to_arena(position + velocity * LUNGE_PATH_STEP_SECONDS)
		path.append(Vector2(position.x, position.z))
	return path


static func _lunge_seconds(boss: Variant) -> float:
	var seconds := float(boss._skill_val(boss.SkillKind.SERPENT_LUNGE, &"secondary_duration", 0.72))
	return maxf(0.4, seconds)


static func _lunge_velocity(
	boss: Variant, progress: float, position: Vector3, heading: Vector3, delta: float
) -> Vector3:
	var speed := float(boss._skill_val(boss.SkillKind.SERPENT_LUNGE, &"speed_meters", 17.5))
	speed *= LOCOMOTION.lunge_speed_ratio(progress)
	return LOCOMOTION.compute_lunge_path_velocity(
		boss._lunge_dir, progress, speed, position, boss._orbit_sign, heading, delta
	)


static func tick_lunge_dash(boss: Variant, delta: float) -> void:
	boss._state_remaining_seconds -= delta
	var prog := REAR.state_progress(boss)
	var vel := _lunge_velocity(boss, prog, boss.global_position, boss._move_heading, delta)
	if not vel.is_zero_approx():
		boss._move_heading = vel.normalized()
	boss._move_planar(vel, delta)
	boss._visual_bridge.play_state(
		boss.VISUAL_BRIDGE_SCRIPT.VisualState.SERPENT_LUNGE, boss._move_heading
	)
	boss._visual_bridge.set_neck_charge_progress(prog)
	if is_instance_valid(boss._attack_hitbox) and boss._attack_hitbox.is_active():
		boss._attack_hitbox.global_position = boss.global_position
		boss._attack_hitbox.sample_shape()
	boss._lunge_fx_timer -= delta
	if boss._lunge_fx_timer <= 0.0:
		boss._lunge_fx_timer = LUNGE_DUST_INTERVAL
		VFX.spawn_slam_impact(boss.get_parent(), boss.global_position, -boss._move_heading)
		if boss._lunge_pools_left > 0 and prog >= 0.30:
			boss._lunge_pools_left -= 1
			boss._spawn_trail_pool(boss.global_position)
	if boss._state_remaining_seconds > 0.0:
		return
	boss._end_hitbox()
	boss._orbit_sign = -boss._orbit_sign
	boss._enter_idle_state(
		true, float(boss._skill_val(boss.SkillKind.SERPENT_LUNGE, &"recovery", 0.85))
	)


static func begin_coil_guard(boss: Variant) -> void:
	boss._state = boss.State.COIL_GUARD
	boss._state_duration_seconds = GUARD_DURATION_SECONDS
	boss._state_remaining_seconds = GUARD_DURATION_SECONDS
	boss.velocity = Vector3.ZERO
	boss._visual_bridge.play_state(
		boss.VISUAL_BRIDGE_SCRIPT.VisualState.COIL_GUARD, boss._dir_to_target()
	)
	boss._visual_bridge.set_neck_charge_progress(0.0)
	boss._visual_bridge.body_attack_cmd(&"guard", [1.0])


static func tick_coil_guard(boss: Variant, delta: float) -> void:
	boss._state_remaining_seconds -= delta
	var prog := REAR.state_progress(boss)
	boss._visual_bridge.set_neck_charge_progress(prog)
	if boss._state_remaining_seconds > 0.0:
		return
	boss._visual_bridge.body_attack_cmd(&"guard", [0.0])
	if boss._visual_bridge.tail_lash.can_reach(boss._target_position()):
		begin_tail_whip(boss)
	else:
		boss._begin_venom_rear()


static func filter_guarded_damage(boss: Variant, damage: DamageContext) -> float:
	if boss._state != boss.State.COIL_GUARD or damage == null:
		return 1.0
	var incoming: Vector3 = damage.origin - boss.global_position
	incoming.y = 0.0
	if incoming.is_zero_approx():
		return GUARD_DAMAGE_MULTIPLIER
	var facing: Vector3 = boss._dir_to_target()
	var front_dot := facing.dot(incoming.normalized())
	if front_dot >= cos(deg_to_rad(GUARD_FRONT_HALF_ANGLE_DEG)):
		return GUARD_DAMAGE_MULTIPLIER
	return 1.0


static func begin_ring_encircle(boss: Variant) -> void:
	boss._state = boss.State.RING_ENCIRCLE
	boss._state_duration_seconds = boss.RING_ENCIRCLE_SECONDS
	boss._state_remaining_seconds = boss.RING_ENCIRCLE_SECONDS
	boss._set_cooldown(boss.SkillKind.CLINGING_RING, 12.5)
	boss._signature_gap_left = AI.SIGNATURE_GAP_SECONDS
	boss._ring_center = _fit_ring_center(boss._target_position())
	boss._ring_center.y = boss._ground_y
	var initial_offset: Vector3 = boss.global_position - boss._ring_center
	boss._ring_start_angle = atan2(initial_offset.z, initial_offset.x)
	boss._ring_start_radius = Vector2(initial_offset.x, initial_offset.z).length()
	# Go around the way she already faces. Turning back first would cut through the ring.
	var sideways := Vector3(-initial_offset.z, 0.0, initial_offset.x)
	boss._orbit_sign = -1.0 if sideways.dot(boss._move_heading) < 0.0 else 1.0
	var gap_count := int(boss.RING_GAP_COUNT_BY_PHASE[mini(boss.phase_index, 2)])
	var dur := float(boss._skill_val(boss.SkillKind.CLINGING_RING, &"secondary_duration", 5.0))
	boss._active_encircle_ring = VFX.spawn_ring_encircle(
		boss, boss._ring_center, boss.RING_THORN_RADIUS_METERS, dur, gap_count,
		boss.phase_index >= 2, boss._active_rings
	)
	boss._visual_bridge.body_attack_cmd(&"arches", [2 if boss.phase_index == 1 else 1])
	boss._visual_bridge.play_state(
		boss.VISUAL_BRIDGE_SCRIPT.VisualState.RING_ENCIRCLE, boss._dir_to_target()
	)


static func _fit_ring_center(target: Vector3) -> Vector3:
	## Shifts the ring away from the edge of the arena, but never so far that Foxy is outside.
	return target + _ring_shift(target).limit_length(RING_MAX_SHIFT_METERS)


static func has_room_for_ring(target: Vector3) -> bool:
	return _ring_shift(target).length() <= RING_MAX_SHIFT_METERS


static func _ring_shift(target: Vector3) -> Vector3:
	var reach := SeraphinaBoss.RING_RADIUS_METERS + LOCOMOTION.WALL_TURN_MARGIN
	return Vector3(
		clampf(target.x, LOCOMOTION.ARENA_MIN_X + reach, LOCOMOTION.ARENA_MAX_X - reach),
		target.y,
		clampf(target.z, LOCOMOTION.ARENA_MIN_Z + reach, LOCOMOTION.ARENA_MAX_Z - reach),
	) - target


static func tick_ring_encircle(boss: Variant, delta: float) -> void:
	var progress := REAR.state_progress(boss)
	# Speeds up once and then keeps gliding, so the body never bunches up behind the head.
	var circle := progress * progress * (2.0 - progress)
	var angle: float = (
		boss._ring_start_angle + boss._orbit_sign * TAU * boss.RING_CIRCLE_TURNS * circle
	)
	var radius := lerpf(
		boss._ring_start_radius, boss.RING_RADIUS_METERS, smoothstep(0.0, RING_JOIN_SHARE, circle)
	)
	# The body is longer than one lap. The head ends up outside of its own tail.
	radius += RING_SPIRAL_METERS * smoothstep(RING_SPIRAL_SHARE, 1.0, circle)
	var dest: Vector3 = boss._ring_center + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
	var displacement: Vector3 = dest - boss.global_position
	displacement.y = 0.0
	var vel := displacement / maxf(delta, 0.001)
	var max_speed: float = boss.RING_HEAD_SPEED_METERS_PER_SECOND
	boss._steer_and_move(vel.limit_length(max_speed), max_speed / 2.5, delta)
	boss._visual_bridge.play_state(
		boss.VISUAL_BRIDGE_SCRIPT.VisualState.RING_ENCIRCLE, boss.velocity
	)
	boss._visual_bridge.set_neck_charge_progress(progress)
	if is_instance_valid(boss._active_encircle_ring):
		var boss_ang := atan2(
			boss.global_position.z - boss._ring_center.z,
			boss.global_position.x - boss._ring_center.x
		)
		boss._active_encircle_ring.erupt_near_angle(
			boss_ang, PackedVector3Array(boss._visual_bridge.body_attack_cmd(&"body"))
		)
		boss._telegraph.show_wall_slots(
			boss._ring_center, boss.RING_THORN_RADIUS_METERS, SeraphinaThornRing.WALL_DEPTH_METERS,
			TAU / float(SeraphinaThornRing.TOTAL_RING_SLOTS),
			boss._active_encircle_ring.get_pending_angles(), VFX.warning(boss.phase_index)
		)
	boss._state_remaining_seconds -= delta
	if boss._state_remaining_seconds > 0.0:
		return
	boss._telegraph.clear_all()
	boss._visual_bridge.body_attack_cmd(&"arches", [0])
	if is_instance_valid(boss._active_encircle_ring):
		boss._active_encircle_ring.drop_pending()
	boss._active_encircle_ring = null
	var dist := LOCOMOTION.planar_distance(boss.global_position, boss._target_position())
	if boss._desperate_leap_pending:
		boss.LEAP.begin(boss, true)
	elif _has_left_ring(boss) and REAR.strike_back(boss):
		return
	elif (boss.phase_index >= 2 and dist <= 10.5
			and float(boss._skill_cooldowns.get(boss.SkillKind.VENOMOUS_GAZE, 0.0)) <= 0.0):
		boss._gaze.begin(boss)
	elif dist <= 8.5:
		boss._begin_cobra_charge(false)
		boss._cobras_remaining = 2
	else:
		boss._begin_venom_rear()


static func _has_left_ring(boss: Variant) -> bool:
	var from_center := LOCOMOTION.planar_distance(boss._target_position(), boss._ring_center)
	return from_center > boss.RING_THORN_RADIUS_METERS + SeraphinaThornRing.WALL_DEPTH_METERS


static func begin_shed_charge(boss: Variant) -> void:
	boss._state = boss.State.SHED_CHARGE
	boss._state_duration_seconds = float(boss._skill_val(boss.SkillKind.SHED_DECOY, &"windup", 0.45))
	boss._state_remaining_seconds = boss._state_duration_seconds
	boss._set_cooldown(boss.SkillKind.SHED_DECOY, 10.5)
	boss.velocity = Vector3.ZERO
	boss._visual_bridge.play_state(
		boss.VISUAL_BRIDGE_SCRIPT.VisualState.SHED_DECOY, boss._dir_to_target()
	)


static func tick_shed_charge(boss: Variant, delta: float) -> void:
	REAR.drift(boss, delta)
	boss._state_remaining_seconds -= delta
	if boss._state_remaining_seconds > 0.0:
		return
	VFX.spawn_venom_skin(
		boss, int(boss._skill_val(boss.SkillKind.SHED_DECOY, &"count", 3)),
		float(boss._skill_val(boss.SkillKind.SHED_DECOY, &"reach_meters", 2.2)),
		float(boss._skill_val(boss.SkillKind.SHED_DECOY, &"damage", 1.0)), boss._active_skins
	)
	boss._state = boss.State.SHED_EVADE
	boss._state_duration_seconds = boss.SHED_EVADE_SECONDS
	boss._state_remaining_seconds = boss.SHED_EVADE_SECONDS
	boss._shed_invuln_left = boss.SHED_EVADE_INVULN_SECONDS
	boss._orbit_sign = -boss._orbit_sign
	var to_target: Vector3 = boss._dir_to_target()
	var flank: Vector3 = Vector3(-to_target.z, 0.0, to_target.x) * boss._orbit_sign
	boss._shed_evade_dir = (flank + to_target * 0.25).normalized()
	boss._visual_bridge.push_tail_sideways(
		boss._shed_evade_dir.cross(Vector3.UP) * (boss._orbit_sign * boss.SHED_BODY_PUSH_METERS)
	)
	boss._visual_bridge.play_state(
		boss.VISUAL_BRIDGE_SCRIPT.VisualState.PATROL_SLITHER, boss._shed_evade_dir
	)


static func tick_shed_evade(boss: Variant, delta: float) -> void:
	boss._state_remaining_seconds -= delta
	var dir := LOCOMOTION.apply_serpent_weave(boss._shed_evade_dir, boss._clock_seconds)
	boss._steer_and_move(
		dir * (boss.SHED_EVADE_DISTANCE / boss.SHED_EVADE_SECONDS), boss.EVADE_TURN_RATE_RAD, delta
	)
	if boss._state_remaining_seconds > 0.0:
		return
	var chain_cobra: bool = boss._shed_to_cobra_pending
	boss._shed_to_cobra_pending = false
	var dist := LOCOMOTION.planar_distance(boss.global_position, boss._target_position())
	if chain_cobra and dist <= 7.5:
		boss._begin_cobra_charge(false)
		boss._cobras_remaining = 1
	else:
		boss._enter_idle_state(
			true, float(boss._skill_val(boss.SkillKind.SHED_DECOY, &"recovery", 0.55))
		)


static func _strike_with_tail(boss: Variant, from_progress: float, to_progress: float) -> void:
	var contact: Dictionary = boss._visual_bridge.tail_lash.contact(
		boss._target_position(), from_progress, to_progress
	)
	if contact.is_empty():
		boss._end_hitbox()
		return
	var point: Vector3 = contact["point"]
	var impact := Vector3(point.x, boss._ground_y, point.z)
	if boss._attack_hitbox.is_active():
		boss._attack_hitbox.global_position = impact
		boss._attack_hitbox.sample_shape()
		return
	FEEDBACK.play_whip_hit(boss, impact, _whip_travel(boss))
	boss._activate_hitbox(
		float(boss._skill_val(boss.SkillKind.TAIL_WHIP, &"damage", 1.5)),
		DamageContext.POISON_CONTACT_TAG, float(contact["radius"]) + WHIP_HIT_MARGIN_METERS,
		impact - boss.global_position, WHIP_KNOCKBACK_MULT, true
	)


static func _play_whip_crack(boss: Variant) -> void:
	var tip: Vector3 = boss._visual_bridge.tail_lash.tip()
	var impact := Vector3(tip.x, boss._ground_y, tip.z)
	var travel := _whip_travel(boss)
	VFX.spawn_slam_impact(boss.get_parent(), impact, travel)
	IMPACT.body_slam(
		boss.get_parent(), impact, WHIP_CRACK_RADIUS_METERS, VFX.warning(boss.phase_index), true
	)
	# Only air: the tail itself is what hurts.
	boss._emit_wave(impact, 0.5, WHIP_WAVE_RADIUS_METERS, WHIP_WAVE_SECONDS, 0.0)
	boss._visual_bridge.body_attack_cmd(&"impact", [WHIP_TIP_FRACTION])
	FEEDBACK.play_whip(boss, impact, travel)


static func _whip_travel(boss: Variant) -> Vector3:
	return boss._visual_bridge.tail_lash.tip_travel()


static func _kick_up_whip_dust(boss: Variant, delta: float) -> void:
	boss._lunge_fx_timer -= delta
	if boss._lunge_fx_timer > 0.0:
		return
	boss._lunge_fx_timer = WHIP_DUST_INTERVAL_SECONDS
	var joints: PackedVector3Array = boss._visual_bridge.tail_lash.striking_joints()
	if joints.is_empty():
		return
	for joint: Vector3 in [joints[int(joints.size() * 0.5)], joints[-1]]:
		VFX.spawn_slam_impact(
			boss.get_parent(), Vector3(joint.x, boss._ground_y, joint.z), _whip_travel(boss)
		)
