extends RefCounted
## Winds Seraphina into a coil, throws it at Foxy and lands it once or twice in a row.

const LOCOMOTION := preload("res://gameplay/bosses/seraphina/seraphina_locomotion.gd")
const REAR := preload("res://gameplay/bosses/seraphina/seraphina_rear_combat.gd")
const BODY_ATTACKS := preload("res://gameplay/bosses/seraphina/seraphina_body_attacks.gd")
const VFX := preload("res://gameplay/bosses/seraphina/seraphina_combat_vfx.gd")
const IMPACT := preload("res://gameplay/bosses/seraphina/seraphina_impact_vfx.gd")
const FEEDBACK := preload("res://gameplay/bosses/seraphina/seraphina_feedback.gd")
const AI := preload("res://gameplay/bosses/seraphina/seraphina_ai.gd")

const PREDICT_LEAD_SECONDS := 0.45
const PREDICT_MAX_METERS := 5.5
const COIL_TIMEOUT_SECONDS := 2.0
# The middle of the coil takes the blow of a take-off or a landing.
const IMPACT_FRACTION := 0.4
const LAND_SECONDS := 0.28
# Together with the landing this is one bounce of the coil, so the second leap springs off
# the moment the body is pressed down (`LANDING_BOUNCES_PER_SECOND`).
const REBOUND_SECONDS := 0.10
const RESUMED_COIL_SPEED_SCALE := 1.35
const LAND_WAVE_SECONDS := 0.45
# From phase two on, the coil slips out of its skin and leaves one sac where it took off.
const SHED_SAC_RADIUS_METERS := 2.2
const SHED_SAC_DAMAGE_HP := 1.25
const EMBRACE_VULNERABLE_SECONDS := 1.80
const PHASE_THREE_VULNERABLE_SECONDS := 1.30


static func begin(boss: Variant, reset_sequence: bool = false) -> void:
	boss._leap_coil_speed_scale = 1.0
	if reset_sequence:
		var most := int(boss._skill_val(boss.SkillKind.SPRING_LEAP, &"count", 1))
		boss._leaps_remaining = randi_range(1, maxi(1, most))
		boss._set_cooldown(boss.SkillKind.SPRING_LEAP, 9.0)
	else:
		boss._leap_coil_speed_scale = RESUMED_COIL_SPEED_SCALE
	boss._state = boss.State.LEAP_COIL_CHARGE
	begin_winding(boss)


static func begin_winding(boss: Variant) -> void:
	boss._state_duration_seconds = LOCOMOTION.leap_coil_duration(
		boss.phase_index, boss._leap_coil_speed_scale
	)
	boss._state_remaining_seconds = boss._state_duration_seconds
	boss._leap_launch_pos = boss.global_position
	boss._leap_entry_velocity = boss.velocity
	if not boss._leap_entry_velocity.is_zero_approx():
		boss._move_heading = boss._leap_entry_velocity.normalized()
	boss._visual_bridge.play_state(
		boss.VISUAL_BRIDGE_SCRIPT.VisualState.SPRING_COIL, boss._move_heading
	)
	boss._visual_bridge.set_spring_anchors(
		boss._leap_launch_pos, boss._leap_launch_pos, boss._move_heading
	)


static func tick_winding(boss: Variant, delta: float) -> bool:
	## Returns true once the whole body lies in the coil.
	boss._state_remaining_seconds -= delta
	boss._move_planar(LOCOMOTION.leap_coil_velocity(
		boss._leap_launch_pos, boss._move_heading, boss._leap_entry_velocity,
		boss.global_position, boss._state_remaining_seconds,
		boss._state_duration_seconds, delta
	), delta)
	boss._visual_bridge.set_neck_charge_progress(REAR.state_progress(boss))
	if boss._state_remaining_seconds > 0.0:
		return false
	if boss._visual_bridge.is_spring_coil_ready():
		return true
	if boss._state_remaining_seconds <= -COIL_TIMEOUT_SECONDS:
		boss._reset_combat_posture(true)
		boss._enter_idle_state(true, COIL_TIMEOUT_SECONDS)
	return false


static func tick_charge(boss: Variant, delta: float) -> void:
	if tick_winding(boss, delta):
		_take_off(boss)


static func fly(boss: Variant, delta: float) -> float:
	## Moves the coil along its arc and returns how much of the flight is done.
	boss._state_remaining_seconds -= delta
	var progress := REAR.state_progress(boss)
	var at: Vector3 = boss._leap_launch_pos.lerp(
		boss._leap_target_pos, smoothstep(0.15, 0.78, progress)
	)
	boss.global_position = Vector3(at.x, boss._ground_y, at.z)
	boss._visual_bridge.set_neck_charge_progress(progress)
	return progress


static func tick_airborne(boss: Variant, delta: float) -> void:
	var progress := fly(boss, delta)
	boss._telegraph.show_surge_ring(
		boss._leap_ring_center, boss._leap_radius, progress, VFX.warning(boss.phase_index)
	)
	if boss._state_remaining_seconds > 0.0:
		return
	boss._telegraph.clear_all()
	boss._state = boss.State.LEAP_LAND_SLAM
	boss._state_duration_seconds = LAND_SECONDS
	boss._state_remaining_seconds = LAND_SECONDS
	boss.global_position = Vector3(
		boss._leap_target_pos.x, boss._ground_y, boss._leap_target_pos.z
	)
	boss._set_airborne_collision(false)
	boss._visual_bridge.play_state(
		boss.VISUAL_BRIDGE_SCRIPT.VisualState.SPRING_LAND, boss._dir_to_target()
	)
	boss._visual_bridge.set_neck_charge_progress(0.0)
	_strike_ground(boss)


static func tick_land(boss: Variant, delta: float) -> void:
	boss._state_remaining_seconds -= delta
	boss._visual_bridge.set_neck_charge_progress(REAR.state_progress(boss))
	if boss._state_remaining_seconds > 0.0:
		return
	boss._end_hitbox()
	boss._move_heading = boss._visual_bridge.coil_exit_heading()
	boss._leaps_remaining -= 1
	var gap := LOCOMOTION.planar_distance(boss.global_position, boss._target_position())
	if boss._leaps_remaining > 0 and (
		boss._desperate_leap_pending or gap > AI.LEAP_CHAIN_MIN_METERS
	):
		boss._state = boss.State.LEAP_REBOUND
		boss._state_duration_seconds = REBOUND_SECONDS
		boss._state_remaining_seconds = REBOUND_SECONDS
		boss.velocity = Vector3.ZERO
		return
	boss._orbit_sign = -boss._orbit_sign
	if boss._desperate_leap_pending:
		boss._desperate_leap_pending = false
		boss._enter_vulnerable_window(EMBRACE_VULNERABLE_SECONDS)
	elif boss.phase_index >= 2:
		boss._enter_vulnerable_window(PHASE_THREE_VULNERABLE_SECONDS)
	else:
		boss._enter_idle_state(
			true, float(boss._skill_val(boss.SkillKind.SPRING_LEAP, &"recovery", 1.1))
		)


static func tick_rebound(boss: Variant, delta: float) -> void:
	boss._state_remaining_seconds -= delta
	boss._visual_bridge.set_neck_charge_progress(1.0)
	if boss._state_remaining_seconds <= 0.0:
		_take_off(boss)


static func _take_off(boss: Variant) -> void:
	boss._leap_launch_pos = boss.global_position
	if boss.phase_index >= 1:
		VFX.spawn_venom_skin(
			boss, 1, SHED_SAC_RADIUS_METERS, SHED_SAC_DAMAGE_HP, boss._active_skins
		)
	boss._visual_bridge.body_attack_cmd(&"impact", [IMPACT_FRACTION])
	FEEDBACK.play_leap(boss, boss._leap_launch_pos, false)
	boss._state = boss.State.LEAP_AIRBORNE
	boss._state_duration_seconds = float(
		boss._skill_val(boss.SkillKind.SPRING_LEAP, &"secondary_duration", 1.10)
	)
	boss._state_remaining_seconds = boss._state_duration_seconds
	var circle: Array[Vector3] = boss._visual_bridge.body_attack_cmd(&"coil_circle")
	boss._leap_radius = circle[0].distance_to(circle[1])
	var aim := LOCOMOTION.predict_player_landing_pos(
		boss.target, PREDICT_LEAD_SECONDS, PREDICT_MAX_METERS, boss._ground_y
	)
	boss._leap_target_pos = LOCOMOTION.fit_coil_landing(
		aim - circle[0], PackedVector3Array(boss._visual_bridge.body_attack_cmd(&"body"))
	)
	boss._leap_ring_center = boss._leap_target_pos + circle[0]
	boss._set_airborne_collision(true)
	boss._visual_bridge.play_state(
		boss.VISUAL_BRIDGE_SCRIPT.VisualState.SPRING_AIRBORNE, boss._dir_to_target()
	)
	boss._visual_bridge.set_spring_anchors(
		boss._leap_launch_pos, boss._leap_target_pos, boss._move_heading
	)


static func _strike_ground(boss: Variant) -> void:
	## Every landing hits, cracks the ground and sends out a wave, also the second in a row.
	FEEDBACK.play_leap(boss, boss.global_position, true)
	boss._activate_hitbox(
		float(boss._skill_val(boss.SkillKind.SPRING_LEAP, &"damage", 2.0)),
		DamageContext.POISON_CONTACT_TAG, boss._leap_radius,
		boss._leap_ring_center - boss.global_position, 1.2, true
	)
	VFX.spawn_slam_impact(boss.get_parent(), boss._leap_ring_center, Vector3.UP)
	IMPACT.body_slam(
		boss.get_parent(), boss._leap_ring_center, boss._leap_radius,
		VFX.warning(boss.phase_index), true
	)
	boss._visual_bridge.body_attack_cmd(&"impact", [IMPACT_FRACTION])
	boss._emit_wave(
		boss._leap_ring_center, boss._leap_radius * 0.35, boss._leap_radius, LAND_WAVE_SECONDS, 0.0
	)
