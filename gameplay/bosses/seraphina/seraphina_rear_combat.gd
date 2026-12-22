extends RefCounted
## Coordinates the recovery and release of Seraphina's raised posture.

const LOCOMOTION := preload("res://gameplay/bosses/seraphina/seraphina_locomotion.gd")
const AI := preload("res://gameplay/bosses/seraphina/seraphina_ai.gd")
const BODY_ATTACKS := preload("res://gameplay/bosses/seraphina/seraphina_body_attacks.gd")
const VFX := preload("res://gameplay/bosses/seraphina/seraphina_combat_vfx.gd")
const SKILL_DATA := preload("res://data/bosses/seraphina_skill_data.gd")
const FRONT_SKILLS := [
	SKILL_DATA.Kind.COBRA_SLAM, SKILL_DATA.Kind.VENOM_SPIT,
	SKILL_DATA.Kind.VENOMOUS_GAZE, SKILL_DATA.Kind.CURSED_VINES,
]
const RECOVERY_PATROL_SPEED_RATIO := 1.0
# Long enough for the tail to take up the crawl before the wait for the coil starts.
const LEAVE_COIL_SECONDS := 0.1
const ESCAPE_LUNGE_METERS := 5.0
# The head and the last part of the neck need this much free ground around them to lie flat.
const SLAM_CLEARANCE_METERS := 2.4
const SLAM_APPROACH_METERS := 2.0
const SLAM_FIRST_BODY_JOINT := 26
# Never moved further than the radius of the hit, so Foxy still has to step out of the ring.
const SLAM_SHIFTS_METERS := [0.0, 0.6, 1.2, 1.8, 2.2]
const SLAM_SHIFT_DIRECTIONS := 12
const COBRA_CONE_RADIANS := deg_to_rad(70.0)
const COBRA_TRAP_CONE_RADIANS := deg_to_rad(100.0)
# The spit flies over the ground in front, never back over her own body.
const VENOM_CONE_RADIANS := deg_to_rad(100.0)
const VENOM_CLEARANCE_METERS := 1.6
const VENOM_REACH_METERS := 8.5
const VENOM_TURN_STEP_RADIANS := deg_to_rad(12.0)
const VENOM_TURN_STEPS := 15
const VENOM_GOOD_AIM_RADIANS := deg_to_rad(20.0)
const VENOM_BODY_STEP := 3
# She leaves a coil as fast as she winds one, but gathers that speed on the way.
const UNCOIL_ACCELERATION := 18.0
const UNCOIL_BRAKING := 26.0
const COBRA_REPEAT_CHANCE_BY_PHASE := [0.0, 0.85, 1.0]


static func drift(boss: Variant, delta: float) -> void:
	var rhythm := LOCOMOTION.step_slither_rhythm(boss._slither_state, delta)
	var desired := flank_velocity(boss, rhythm) * RECOVERY_PATROL_SPEED_RATIO
	_slither(boss, desired, delta)


static func tick_patrol_move(boss: Variant, delta: float) -> void:
	var rhythm := LOCOMOTION.step_slither_rhythm(boss._slither_state, delta)
	var vel := patrol_velocity(boss, rhythm)
	var unwind_left: float = boss._opening_unwind_left
	if unwind_left > 0.0:
		unwind_left = maxf(0.0, unwind_left - delta)
		boss._opening_unwind_left = unwind_left
		var progress := 1.0 - unwind_left / float(boss.OPENING_UNWIND_SECONDS)
		vel *= lerpf(float(boss.OPENING_SPEED_RATIO), 1.0, smoothstep(0.0, 1.0, progress))
	_slither(boss, vel, delta)


static func _slither(boss: Variant, desired: Vector3, delta: float) -> void:
	## The head never turns tighter than the body bends, so the body can follow it exactly.
	var speed := LOCOMOTION.apply_velocity_inertia(
		boss.velocity, desired, boss._move_heading, delta
	).length()
	var current: float = boss.velocity.length()
	var bridge: Variant = boss._visual_bridge
	if bridge.uncoiling and bridge.body_tied_up and boss._opening_unwind_left <= 0.0:
		var goal := maxf(speed, LOCOMOTION.leap_coil_mean_speed(boss.phase_index))
		speed = move_toward(current, goal, UNCOIL_ACCELERATION * delta)
	elif current > speed:
		speed = maxf(speed, current - UNCOIL_BRAKING * delta)
	var safe := LOCOMOTION.steer_inside_arena(
		boss.global_position, boss._move_heading, desired, LOCOMOTION.BODY_TURN_RADIUS_METERS
	)
	boss._move_heading = LOCOMOTION.steer_heading(
		boss._move_heading, safe, LOCOMOTION.body_turn_rate(speed), delta
	)
	boss._move_planar(boss._move_heading * speed, delta)


static func has_slowed(boss: Variant) -> bool:
	## The head rushes out of a coil. Striking from that speed would stop it dead.
	return boss.velocity.length() <= LOCOMOTION.top_crawl_speed(boss.phase_index)


static func patrol_velocity(boss: Variant, rhythm: Dictionary = {}) -> Vector3:
	var wave := NAN if rhythm.is_empty() else float(rhythm["wave"])
	var scale := 1.0 if rhythm.is_empty() else float(rhythm["speed_scale"])
	return LOCOMOTION.compute_predator_slither_velocity(
		boss.global_position, boss._target_position(), boss.phase_index, boss._clock_seconds,
		boss._orbit_sign, wave, scale
	)


static func flank_velocity(boss: Variant, rhythm: Dictionary = {}) -> Vector3:
	var wave := NAN if rhythm.is_empty() else float(rhythm["wave"])
	var scale := 1.0 if rhythm.is_empty() else float(rhythm["speed_scale"])
	return LOCOMOTION.compute_flank_reposition_velocity(
		boss.global_position, boss._target_position(), boss.phase_index, boss._clock_seconds,
		boss._orbit_sign, wave, scale
	)


static func choose_patrol_action(boss: Variant) -> void:
	if boss._embrace_waiting:
		boss._embrace_waiting = false
		if boss._desperate_triggered:
			open_phase_three(boss)
		else:
			boss._trigger_desperate_open()
		return
	var target_velocity: Vector3 = boss._pressure.smoothed_velocity
	if (
		not AI.sees_threat(boss.global_position, boss._target_position(), target_velocity)
		or randf() > AI.ATTACK_WHEN_THREATENED_CHANCE
	):
		boss._state_remaining_seconds = AI.EVASION_RECHECK_SECONDS
		return
	var cooldowns: Dictionary = boss._skill_cooldowns
	if boss._visual_bridge.uncoiling:
		# The lunge draws the neck back over the ground where the last rings still lie.
		cooldowns = cooldowns.duplicate()
		cooldowns[boss.SkillKind.SERPENT_LUNGE] = INF
	if boss._visual_bridge.body_tied_up:
		# The tail is still in the tunnel, so only the front of the body can strike.
		cooldowns = cooldowns.duplicate()
		for kind: int in boss.SkillKind.values():
			if kind not in FRONT_SKILLS:
				cooldowns[kind] = INF
	if not can_slam_at(boss, boss._visual_bridge.get_rear_support_position()):
		cooldowns = cooldowns.duplicate()
		cooldowns[boss.SkillKind.COBRA_SLAM] = INF
	var situation := read_situation(boss)
	if boss._constrict.wants_to_wrap(boss, situation):
		boss._constrict.begin_wrap(boss)
		return
	var picked := AI.choose_skill(situation, cooldowns, boss._pressure.recent_skills)
	if picked < 0:
		boss._state_remaining_seconds = AI.EVASION_RECHECK_SECONDS
	else:
		boss._pressure.remember_skill(picked)
		boss._start_skill(picked)


static func read_situation(boss: Variant) -> AI.Situation:
	var situation := AI.Situation.new()
	var target: Vector3 = boss._target_position()
	var to_target: Vector3 = target - boss.global_position
	to_target.y = 0.0
	situation.phase_index = boss.phase_index
	situation.distance_meters = to_target.length()
	if not to_target.is_zero_approx() and not boss._move_heading.is_zero_approx():
		situation.angle_from_heading = boss._move_heading.angle_to(to_target)
	situation.tail_in_reach = boss._visual_bridge.tail_lash.can_reach(target)
	situation.room_for_ring = BODY_ATTACKS.has_room_for_ring(target)
	situation.crowded = boss._pressure.is_crowded() or boss._constrict.is_body_under_attack()
	situation.kited = boss._pressure.has_ranged_pressure()
	situation.target_still = boss._pressure.is_target_still()
	situation.target_in_venom = VFX.is_in_venom(target, boss._active_pools)
	situation.mud_and_poisoned = is_stuck_in_poison(boss)
	situation.signature_gap_left = boss._signature_gap_left
	situation.vine_count = boss._active_vines.size()
	situation.clear_spit = absf(venom_turn(boss)) <= VENOM_GOOD_AIM_RADIANS
	return situation


static func is_stuck_in_poison(boss: Variant) -> bool:
	return boss.target is Player and boss.target.is_in_mud() and boss.target.is_poisoned()


static func finish_wait(boss: Variant) -> void:
	if boss._leap_resume_pending:
		if boss._visual_bridge.body_tied_up:
			return
		boss._leap_resume_pending = false
		boss.LEAP.begin(boss)
	else:
		boss._enter_idle_state(false, AI.skill_interval(boss.boss_data, boss.phase_index, 1.25))


static func on_boss_damaged(boss: Variant) -> void:
	boss._visual_bridge.trigger_hit_flash()
	if boss._counter_from_player and is_instance_valid(boss.target):
		answer_pressure(boss)


static func answer_pressure(boss: Variant) -> void:
	if (boss._state not in [boss.State.PATROL, boss.State.RECOVERY]
			or boss._visual_bridge.body_tied_up or not has_slowed(boss)):
		return
	var distance := LOCOMOTION.planar_distance(boss.global_position, boss._target_position())
	var max_hp: float = boss.boss_data.max_hp if boss.boss_data != null else 145.0
	var action: StringName = boss._pressure.consume_counter_response(
		boss.phase_index, distance, max_hp, boss._skill_cooldowns, is_stuck_in_poison(boss),
		boss._constrict.can_wrap(boss)
	)
	if action == &"":
		return
	boss._leap_resume_pending = false
	boss._telegraph.clear_all()
	match action:
		&"encircle":
			boss._constrict.begin_wrap(boss)
		&"tail_whip":
			if boss._visual_bridge.tail_lash.can_reach(boss._target_position()):
				BODY_ATTACKS.begin_tail_whip(boss)
			else:
				boss._start_skill(boss.SkillKind.COBRA_SLAM)
		&"shed_decoy":
			boss._shed_to_cobra_pending = false
			boss._begin_shed_charge()
		&"shed_to_cobra":
			boss._shed_to_cobra_pending = true
			boss._begin_shed_charge()
		&"coil_guard":
			BODY_ATTACKS.begin_coil_guard(boss)
		&"serpent_lunge":
			if boss._visual_bridge.uncoiling:
				boss._start_skill(boss.SkillKind.COBRA_SLAM)
			else:
				BODY_ATTACKS.begin_serpent_lunge(boss)


static func strike_back(boss: Variant) -> bool:
	## Foxy slipped out of a closing ring or cuts into the body. She answers with whichever real
	## move gets there.
	var bridge: Variant = boss._visual_bridge
	var target: Vector3 = boss._target_position()
	var distance := LOCOMOTION.planar_distance(boss.global_position, target)
	var kind := -1
	if not bridge.body_tied_up and bridge.tail_lash.can_reach(target):
		kind = boss.SkillKind.TAIL_WHIP
	elif can_slam_at(boss, bridge.get_rear_support_position()):
		kind = boss.SkillKind.COBRA_SLAM
	elif distance > ESCAPE_LUNGE_METERS and not bridge.body_tied_up and not bridge.uncoiling:
		kind = boss.SkillKind.SERPENT_LUNGE
	if kind < 0:
		return false
	boss._pressure.remember_skill(kind)
	boss._start_skill(kind)
	return true


static func cobra_offset(boss: Variant, target: Vector3) -> Vector3:
	## From the raised neck to the target, turned back into the cone in front of the body.
	var offset: Vector3 = target - boss._visual_bridge.get_cobra_support_position()
	offset.y = 0.0
	var ahead: Vector3 = boss._visual_bridge.neck_heading
	var angle := ahead.signed_angle_to(offset, Vector3.UP)
	var limit := cobra_cone(boss)
	return offset.rotated(Vector3.UP, clampf(angle, -limit, limit) - angle)


static func slam_offset(boss: Variant, support: Vector3, target: Vector3) -> Vector3:
	var reach: float = boss._cobra_reach
	var aim := cobra_offset(boss, target).limit_length(reach)
	var spot := clear_slam_spot(boss, support, aim, reach)
	return aim if spot == Vector3.INF else spot


static func can_slam_at(boss: Variant, support: Vector3) -> bool:
	## Foxy behind the body is out of reach. Striking there would twist the neck about itself.
	var offset: Vector3 = boss._target_position() - support
	offset.y = 0.0
	var reach := float(boss._skill_val(
		boss.SkillKind.COBRA_SLAM, &"reach_meters", boss.COBRA_REACH_DEFAULT
	))
	return (
		boss._visual_bridge.neck_heading.angle_to(offset) <= cobra_cone(boss)
		and offset.length() <= reach + boss.COBRA_IMPACT_RADIUS_METERS
		and clear_slam_spot(boss, support, offset.limit_length(reach), reach) != Vector3.INF
	)


static func clear_slam_spot(
	boss: Variant, support: Vector3, aim: Vector3, reach: float
) -> Vector3:
	## The free ground closest to the aim, as an offset from the raised neck. On top of her own
	## body the head would stop high above the ring that warns about it. INF when none is free.
	var body: Array[Vector3] = boss._visual_bridge.body_attack_cmd(&"body")
	var near := PackedVector2Array()
	var center := Vector2(support.x + aim.x, support.z + aim.z)
	var scan := SLAM_SHIFTS_METERS[-1] as float + SLAM_APPROACH_METERS + SLAM_CLEARANCE_METERS
	for i: int in range(SLAM_FIRST_BODY_JOINT, body.size()):
		var joint := Vector2(body[i].x, body[i].z)
		if joint.distance_to(center) <= scan:
			near.append(joint)
	var limit := cobra_cone(boss)
	var ahead: Vector3 = boss._visual_bridge.neck_heading
	for shift: float in SLAM_SHIFTS_METERS:
		for i: int in range(1 if is_zero_approx(shift) else SLAM_SHIFT_DIRECTIONS):
			var side := Vector3.BACK.rotated(Vector3.UP, TAU * float(i) / SLAM_SHIFT_DIRECTIONS)
			var spot := LOCOMOTION.clamp_to_arena(support + aim + side * shift) - support
			spot.y = 0.0
			if spot.length() > reach + 0.01 or ahead.angle_to(spot) > limit + 0.01:
				continue
			if _is_slam_path_clear(support, spot, near):
				return spot
	return Vector3.INF


static func _is_slam_path_clear(
	support: Vector3, spot: Vector3, body: PackedVector2Array
) -> bool:
	var end := Vector2(support.x + spot.x, support.z + spot.z)
	var back := Vector2(spot.x, spot.z).limit_length(SLAM_APPROACH_METERS)
	for joint: Vector2 in body:
		var nearest := Geometry2D.get_closest_point_to_segment(joint, end - back, end)
		if joint.distance_to(nearest) < SLAM_CLEARANCE_METERS:
			return false
	return true


static func venom_turn(boss: Variant) -> float:
	## How far the spit has to turn away from Foxy to keep clear of her own body.
	var from: Vector3 = boss._visual_bridge.get_rear_support_position()
	var offset: Vector3 = boss._target_position() - from
	offset.y = 0.0
	var ahead: Vector3 = boss._visual_bridge.neck_heading
	if offset.is_zero_approx():
		offset = ahead
	offset = offset.limit_length(VENOM_REACH_METERS)
	var body: Array[Vector3] = boss._visual_bridge.body_attack_cmd(&"body")
	for step: int in range(VENOM_TURN_STEPS + 1):
		for side: float in [1.0, -1.0]:
			var turn := VENOM_TURN_STEP_RADIANS * float(step) * side
			var aim := offset.rotated(Vector3.UP, turn)
			if ahead.angle_to(aim) <= VENOM_CONE_RADIANS and _is_spit_clear(from, aim, body):
				return turn
	return offset.signed_angle_to(ahead, Vector3.UP)


static func venom_direction(boss: Variant) -> Vector3:
	return (boss._dir_to_target() as Vector3).rotated(Vector3.UP, venom_turn(boss))


static func venom_obstacles(boss: Variant) -> Array[Dictionary]:
	## The body in the form in which `VFX.spread_landing_spot` takes the pools to avoid.
	var obstacles: Array[Dictionary] = []
	var skin: Array = boss._visual_bridge.body_skin
	for i: int in range(0, (skin[0] as PackedVector3Array).size(), VENOM_BODY_STEP):
		obstacles.append({"pos": skin[0][i], "radius": skin[1][i]})
	return obstacles


static func _is_spit_clear(from: Vector3, aim: Vector3, body: Array[Vector3]) -> bool:
	var start := Vector2(from.x, from.z)
	var end := start + Vector2(aim.x, aim.z)
	for i: int in range(SLAM_FIRST_BODY_JOINT, body.size(), VENOM_BODY_STEP):
		var joint := Vector2(body[i].x, body[i].z)
		var nearest := Geometry2D.get_closest_point_to_segment(joint, start, end)
		if joint.distance_to(nearest) < VENOM_CLEARANCE_METERS:
			return false
	return true


static func cobra_cone(boss: Variant) -> float:
	# A trapped Foxy is in the middle of the coil, which is always beside the neck.
	return COBRA_TRAP_CONE_RADIANS if boss._constrict.is_trap_active() else COBRA_CONE_RADIANS


static func state_progress(boss: Variant) -> float:
	var remaining: float = boss._state_remaining_seconds
	var duration: float = boss._state_duration_seconds
	return 1.0 - clampf(remaining / maxf(0.01, duration), 0.0, 1.0)


static func is_raised(boss: Variant) -> bool:
	return boss._state in [
		boss.State.COBRA_CHARGE, boss.State.COBRA_TELEGRAPH_FLASH, boss.State.COBRA_SLAM,
		boss.State.REAR_REBOUND, boss.State.REAR_LOWER, boss.State.VENOM_REAR,
		boss.State.VENOM_SPIT, boss.State.GAZE_CHARGE, boss.State.GAZE_PULSE,
	]


static func phase_entered(boss: Variant, index: int) -> void:
	boss._visual_bridge.set_phase_visual(index, true)
	boss._request_screen_shake(9.0, 0.28)
	if index != 2 or boss._desperate_triggered:
		return
	if boss._state in [
		boss.State.LEAP_COIL_CHARGE, boss.State.LEAP_AIRBORNE, boss.State.LEAP_LAND_SLAM,
		boss.State.LEAP_REBOUND, boss.State.RING_ENCIRCLE, boss.State.MIST_DIVE,
		boss.State.MIST_STALK, boss.State.MIST_ERUPT, boss.State.STOMP_COIL,
		boss.State.STOMP_SLAM,
	]:
		# A ring bends as tightly as the body can. Cutting it short would swing the whole tail,
		# so the move ends first and the opening follows from the crawl.
		boss._embrace_waiting = true
	elif boss._state == boss.State.REAR_LOWER:
		# The head is already on its way down. Starting over would throw it back up.
		boss._rear_recovery_seconds = -1.0
	elif is_raised(boss):
		boss._reset_combat_posture(true)
		begin_lower(boss, -1.0)
	else:
		boss._trigger_desperate_open()


static func open_phase_three(boss: Variant) -> void:
	## The embrace is a skill like any other, so it waits until the coil is loose.
	if boss._visual_bridge.body_tied_up:
		boss._enter_idle_state(false, LEAVE_COIL_SECONDS)
		boss._embrace_waiting = true
		return
	boss._embrace_waiting = false
	BODY_ATTACKS.begin_ring_encircle(boss)


static func begin_interrupt(boss: Variant) -> void:
	boss._rear_recovery_seconds = -boss.REAR_LOWER_SECONDS if is_raised(boss) else 0.0


static func tick_interrupt(boss: Variant, delta: float) -> void:
	if boss._rear_recovery_seconds >= 0.0:
		return
	var remaining: float = boss._rear_recovery_seconds + delta
	boss._rear_recovery_seconds = minf(-0.0001, remaining)
	var progress: float = clampf(1.0 + remaining / boss.REAR_LOWER_SECONDS, 0.0, 1.0)
	boss._visual_bridge.set_rear_phase(true, progress)
	if progress >= 1.0 and boss._visual_bridge.is_rear_lowered():
		boss._rear_recovery_seconds = 0.0
		var head: Vector3 = boss._visual_bridge.get_tail_head_position()
		boss.global_position = LOCOMOTION.clamp_to_arena(Vector3(head.x, boss._ground_y, head.z))


static func tick_rebound(boss: Variant, delta: float) -> void:
	boss._state_remaining_seconds -= delta
	boss._visual_bridge.set_rear_phase(false, state_progress(boss))
	if boss._state_remaining_seconds > 0.0:
		return
	var support: Vector3 = boss._visual_bridge.get_cobra_support_position()
	var distance := LOCOMOTION.planar_distance(support, boss._target_position())
	var in_trap: bool = boss._constrict.is_trap_active()
	var repeat_chance := (
		1.0 if in_trap else float(COBRA_REPEAT_CHANCE_BY_PHASE[mini(boss.phase_index, 2)])
	)
	if (boss._cobras_remaining > 0 and is_instance_valid(boss.target)
			and (in_trap or not is_stuck_in_poison(boss)) and distance <= boss._cobra_reach
			and can_slam_at(boss, support)
			and randf() < repeat_chance):
		boss._cobra_combo_step += 1
		boss._begin_cobra_telegraph()
		return
	begin_lower(boss, float(boss._skill_val(boss.SkillKind.COBRA_SLAM, &"recovery", 1.1)))


static func sync_hurtbox(boss: Variant) -> void:
	if not is_instance_valid(boss.hurtbox):
		return
	if is_raised(boss) or (boss._state == boss.State.STAGGERED and boss._rear_recovery_seconds < 0.0):
		boss.hurtbox.global_position = boss._visual_bridge.get_tail_head_position()
	else:
		boss.hurtbox.position = Vector3.ZERO


static func begin_lower(boss: Variant, recovery_seconds: float) -> void:
	boss._rear_recovery_seconds = recovery_seconds
	boss._state = boss.State.REAR_LOWER
	boss._state_duration_seconds = boss.REAR_LOWER_SECONDS
	boss._state_remaining_seconds = boss.REAR_LOWER_SECONDS
	boss.velocity = Vector3.ZERO
	boss._visual_bridge.set_rear_phase(true, 0.0)


static func tick_lower(boss: Variant, delta: float) -> void:
	boss._state_remaining_seconds -= delta
	boss._visual_bridge.set_rear_phase(true, state_progress(boss))


static func finish_lower(boss: Variant) -> void:
	BODY_ATTACKS.sync_to_head(boss)
	if boss._rear_recovery_seconds < 0.0:
		boss._constrict.clear_trap()
		boss._trigger_desperate_open()
	elif boss._constrict.is_trap_active():
		boss._constrict.begin_release(boss)
	else:
		boss._enter_idle_state(true, boss._rear_recovery_seconds)
