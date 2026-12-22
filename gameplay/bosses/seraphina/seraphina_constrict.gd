extends RefCounted
## Closes one ring of the body around Foxy, then strikes inside it. If Foxy slips out before
## the ring closes, she gives the ring up at once and strikes the way Foxy ran.

const LOCOMOTION := preload("res://gameplay/bosses/seraphina/seraphina_locomotion.gd")
const REAR := preload("res://gameplay/bosses/seraphina/seraphina_rear_combat.gd")
const FEEDBACK := preload("res://gameplay/bosses/seraphina/seraphina_feedback.gd")

const BODY_HIT_DAMAGE_MULT := 0.35
const BODY_HIT_STAGGER_MULT := 0.60
const BODY_HIT_WINDOW_SECONDS := 5.0
const TRIGGER_HITS_NORMAL := 2
# Blows while she cannot close a ring are answered with a strike, at most this often.
const STRIKE_BACK_GAP_SECONDS := 2.4
const COOLDOWN_BY_PHASE := [14.0, 12.0, 10.0]

const WRAP_SECONDS := 1.95
# The loop tightens as it closes, so the second ring settles inside and on top of the first.
const WRAP_START_RADIUS_METERS := 5.2
const WRAP_END_RADIUS_METERS := 3.8
const WRAP_SPEED_METERS := 18.0
const ESCAPE_RADIUS_METERS := 5.8
const SLAMS_BY_PHASE := [2, 2, 3]
# The ring drifts after Foxy. Slower than walking, so running out of it stays possible.
const WRAP_FOLLOW_SPEED_METERS := 3.5
# She also closes in without being hit first, when Foxy is near enough and there is room.
const HUNT_DISTANCE_METERS := 7.0
const HUNT_CHANCE_BY_PHASE := [0.30, 0.42, 0.55]
const HUNT_BONUS_CHANCE := 0.30
const ESCAPE_COOLDOWN_RATIO := 0.5
const CHASE_TURN_SECONDS := 0.25
const SLASHES_TO_TRIM_SLAM := 3

const SLASH_RECOIL_METERS := 1.05
const NORMAL_RECOIL_METERS := 0.55

const RELEASE_SECONDS := 1.05
const RELEASE_SPEED_METERS := 15.5
const FORCED_RECOVERY_SECONDS := 0.55
const NATURAL_RECOVERY_SECONDS := 0.25


var _body_hits: int = 0
var _body_hit_decay: float = 0.0
var _cooldown_left: float = 0.0
var _strike_back_left := 0.0
var _center: Vector3 = Vector3.ZERO
var _trap_active: bool = false
var _trap_slashes: int = 0
var _slam_trimmed: bool = false
var _forced_release: bool = false
var _release_dir: Vector3 = Vector3.BACK
var _chasing := false


func reset() -> void:
	_body_hits = 0
	_body_hit_decay = 0.0
	_cooldown_left = 0.0
	_strike_back_left = 0.0
	_center = Vector3.ZERO
	_trap_active = false
	_trap_slashes = 0
	_slam_trimmed = false
	_forced_release = false
	_release_dir = Vector3.BACK
	_chasing = false


func is_trap_active() -> bool:
	return _trap_active


func clear_trap() -> void:
	_trap_active = false
	_trap_slashes = 0
	_slam_trimmed = false


func tick_cooldowns(delta: float, boss: Variant = null) -> void:
	_cooldown_left = maxf(0.0, _cooldown_left - delta)
	_strike_back_left = maxf(0.0, _strike_back_left - delta)
	if _body_hit_decay > 0.0:
		_body_hit_decay = maxf(0.0, _body_hit_decay - delta)
		if _body_hit_decay <= 0.0:
			_body_hits = 0
	if boss != null and boss._state == boss.State.PATROL and not boss.is_staggered():
		# Hits taken during a skill are answered as soon as it ends.
		_answer_body_hits(boss)


func on_body_hit(
	boss: Variant, damage: DamageContext, hit_pos: Vector3, _seg_idx: int
) -> float:
	if boss.dead or not boss.fighting:
		return 0.0
	var in_trap: bool = _trap_active or boss._state == boss.State.CONSTRICT_WRAP
	var away_origin: Vector3 = boss._target_position()
	if not damage.origin.is_zero_approx():
		away_origin = damage.origin
	var away: Vector3 = hit_pos - away_origin
	away.y = 0.0
	away = away.normalized() if not away.is_zero_approx() else Vector3.RIGHT
	var recoil_m := SLASH_RECOIL_METERS if in_trap else NORMAL_RECOIL_METERS
	boss._visual_bridge.body_attack_cmd(&"push", [hit_pos, away * recoil_m])
	FEEDBACK.play_body_hit(boss, hit_pos, in_trap)

	var applied := 0.0
	var last_head_id: int = boss._last_head_hit_attack_id
	if damage.attack_id == 0 or damage.attack_id != last_head_id:
		var chip := DamageContext.new()
		chip.source = damage.source
		chip.source_team = damage.source_team
		chip.attack_id = damage.attack_id
		chip.base_amount_hp = damage.amount_hp * BODY_HIT_DAMAGE_MULT
		chip.amount_hp = damage.amount_hp * BODY_HIT_DAMAGE_MULT
		chip.stagger_damage = damage.stagger_damage * BODY_HIT_STAGGER_MULT
		chip.tag = &"seraphina_body_hit"
		chip.origin = hit_pos
		applied = float(boss._apply_body_chip_damage(chip))

	if in_trap:
		_trap_slashes += 1
		if _trap_active and not _slam_trimmed and _trap_slashes >= SLASHES_TO_TRIM_SLAM:
			_slam_trimmed = true
			_forced_release = true
			boss._cobras_remaining = maxi(0, int(boss._cobras_remaining) - 1)
		return maxf(applied, 0.25)

	_body_hits += 1
	_body_hit_decay = BODY_HIT_WINDOW_SECONDS
	_answer_body_hits(boss)
	return maxf(applied, 0.25)


func is_body_under_attack() -> bool:
	return _body_hits > 0


func can_wrap(boss: Variant) -> bool:
	return (
		_cooldown_left <= 0.0 and is_instance_valid(boss.target)
		and boss._state in [boss.State.PATROL, boss.State.RECOVERY, boss.State.COIL_GUARD]
		and not boss._visual_bridge.body_tied_up and REAR.has_slowed(boss)
		and not REAR.is_stuck_in_poison(boss)
	)


func wants_to_wrap(boss: Variant, situation: SeraphinaAI.Situation) -> bool:
	if (not can_wrap(boss) or not situation.room_for_ring
			or situation.distance_meters > HUNT_DISTANCE_METERS):
		return false
	var chance := float(HUNT_CHANCE_BY_PHASE[mini(situation.phase_index, 2)])
	if situation.target_still or situation.crowded:
		chance += HUNT_BONUS_CHANCE
	return randf() < chance


func _answer_body_hits(boss: Variant) -> void:
	if _body_hits < TRIGGER_HITS_NORMAL:
		return
	if can_wrap(boss):
		begin_wrap(boss)
		return
	if (_strike_back_left > 0.0 or boss._state not in [boss.State.PATROL, boss.State.RECOVERY]
			or boss._visual_bridge.body_tied_up or not REAR.has_slowed(boss)):
		return
	if REAR.strike_back(boss):
		_body_hits = 0
		_strike_back_left = STRIKE_BACK_GAP_SECONDS


func tick(boss: Variant, delta: float) -> void:
	match boss._state:
		boss.State.CONSTRICT_WRAP:
			_tick_wrap(boss, delta)
		boss.State.CONSTRICT_RELEASE:
			_tick_release(boss, delta)


func begin_release(boss: Variant) -> void:
	_chasing = false
	clear_trap()
	boss._telegraph.clear_all()
	boss._state = boss.State.CONSTRICT_RELEASE
	boss._state_duration_seconds = RELEASE_SECONDS
	boss._state_remaining_seconds = RELEASE_SECONDS
	var away: Vector3 = boss.global_position - _center
	away.y = 0.0
	if away.length() < 0.25:
		away = Vector3(-_center.x, 0.0, -_center.z)
	if away.is_zero_approx():
		away = Vector3.BACK
	_release_dir = away.normalized()
	FEEDBACK.play_constrict_release(boss, boss.global_position, _forced_release)


func begin_wrap(boss: Variant) -> void:
	_body_hits = 0
	_body_hit_decay = 0.0
	_cooldown_left = float(COOLDOWN_BY_PHASE[mini(boss.phase_index, 2)])
	_forced_release = false
	boss._reset_combat_posture(true)
	boss._state = boss.State.CONSTRICT_WRAP
	boss._state_duration_seconds = WRAP_SECONDS
	boss._state_remaining_seconds = WRAP_SECONDS
	var center := LOCOMOTION.clamp_to_arena(boss._target_position())
	center.y = boss._ground_y
	_center = center
	boss._visual_bridge.body_attack_cmd(&"wind_around", [_center])
	boss._visual_bridge.play_state(
		boss.VISUAL_BRIDGE_SCRIPT.VisualState.CONSTRICT, boss._dir_to_target()
	)
	FEEDBACK.play_constrict_start(boss, _center)


func _tick_wrap(boss: Variant, delta: float) -> void:
	boss._state_remaining_seconds -= delta
	var prog := 1.0 - clampf(boss._state_remaining_seconds / WRAP_SECONDS, 0.0, 1.0)
	var radius := lerpf(WRAP_START_RADIUS_METERS, WRAP_END_RADIUS_METERS, prog)
	var goal := LOCOMOTION.clamp_to_arena(boss._target_position())
	goal.y = _center.y
	_center = _center.move_toward(goal, WRAP_FOLLOW_SPEED_METERS * delta)
	boss._visual_bridge.body_attack_cmd(&"wind_around", [_center])
	_orbit_target(boss, radius, WRAP_SPEED_METERS, delta)
	if LOCOMOTION.planar_distance(goal, _center) > ESCAPE_RADIUS_METERS:
		# Going on would only close the ring around nothing.
		_cooldown_left *= ESCAPE_COOLDOWN_RATIO
		begin_release(boss)
		_chasing = true
		return
	if boss._state_remaining_seconds > 0.0:
		return
	_trap_active = true
	_trap_slashes = 0
	_slam_trimmed = false
	_forced_release = false
	boss._cobra_combo_step = 0
	boss._cobras_remaining = int(SLAMS_BY_PHASE[mini(boss.phase_index, 2)])
	boss._begin_cobra_charge(false)


func _tick_release(boss: Variant, delta: float) -> void:
	boss._state_remaining_seconds -= delta
	if _chasing:
		_release_dir = boss._dir_to_target()
		var turned: float = RELEASE_SECONDS - boss._state_remaining_seconds
		if turned >= CHASE_TURN_SECONDS and REAR.strike_back(boss):
			_chasing = false
			return
	var vel := _release_dir * RELEASE_SPEED_METERS
	boss._steer_and_move(vel, boss.EVADE_TURN_RATE_RAD, delta)
	boss._visual_bridge.play_state(
		boss.VISUAL_BRIDGE_SCRIPT.VisualState.PATROL_SLITHER, boss.velocity
	)
	if boss._state_remaining_seconds > 0.0:
		return
	boss._orbit_sign = -boss._orbit_sign
	var rec := FORCED_RECOVERY_SECONDS if _forced_release else NATURAL_RECOVERY_SECONDS
	_forced_release = false
	boss._enter_idle_state(true, rec)


func _orbit_target(boss: Variant, radius: float, speed: float, delta: float) -> void:
	var offset: Vector3 = boss.global_position - _center
	offset.y = 0.0
	if offset.length() < 0.2:
		offset = Vector3.RIGHT * radius
	var ang_step: float = boss._orbit_sign * (speed / maxf(radius, 0.5)) * delta
	var angle := atan2(offset.z, offset.x) + ang_step
	var dest := _center + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
	var desired: Vector3 = (dest - boss.global_position) / maxf(delta, 0.001)
	desired.y = 0.0
	desired = desired.limit_length(speed)
	boss._steer_and_move(desired, speed / 2.5, delta)
	boss._visual_bridge.play_state(
		boss.VISUAL_BRIDGE_SCRIPT.VisualState.CONSTRICT, boss.velocity
	)
