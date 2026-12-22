class_name SeraphinaPressure
extends RefCounted
## Tracks smoothed player motion, kiting pressure, and deterministic melee/ranged anti-spam.

const SKILL_DATA := preload("res://data/bosses/seraphina_skill_data.gd")

const VELOCITY_SMOOTHING_PER_SECOND := 9.0
const MAX_TRACKED_SPEED_METERS := 14.0
const FAR_DISTANCE_METERS := 8.5
const FAR_DECAY_MULTIPLIER := 2.0
const RANGED_PRESSURE_FAR_SECONDS := 3.5
const REVERSE_ORBIT_FLIP_SECONDS := 2.2
const REVERSE_ORBIT_MIN_SPEED := 1.2

const MELEE_HIT_THRESHOLD := 3
const CROWDED_HITS := 2
const MELEE_DAMAGE_RATIO := 0.12
const MELEE_MAX_DISTANCE_METERS := 5.2
const MELEE_WINDOW_SECONDS := 2.6
const RANGED_HIT_THRESHOLD := 3
const RANGED_MIN_DISTANCE_METERS := 6.5
const RANGED_WINDOW_SECONDS := 2.6
const COUNTER_COOLDOWN_SECONDS := 5.0
const STILL_SPEED_METERS := 1.0
const STILL_SECONDS := 1.1
const REMEMBERED_SKILLS := 2

var smoothed_velocity: Vector3 = Vector3.ZERO
var far_seconds: float = 0.0
var reverse_orbit_seconds: float = 0.0
var recent_skills: Array[int] = []

var _still_seconds := 0.0

var _last_target_pos: Vector3 = Vector3.ZERO
var _has_target_pos: bool = false
var _melee_hits: int = 0
var _melee_damage: float = 0.0
var _melee_window_left: float = 0.0
var _ranged_hits: int = 0
var _ranged_window_left: float = 0.0
var _counter_cooldown_left: float = 0.0


func reset() -> void:
	smoothed_velocity = Vector3.ZERO
	far_seconds = 0.0
	reverse_orbit_seconds = 0.0
	recent_skills.clear()
	_still_seconds = 0.0
	_has_target_pos = false
	_melee_hits = 0
	_melee_damage = 0.0
	_melee_window_left = 0.0
	_ranged_hits = 0
	_ranged_window_left = 0.0
	_counter_cooldown_left = 0.0


func observe(
	delta: float, boss_pos: Vector3, target_pos: Vector3, target_valid: bool, orbit_sign: float
) -> void:
	if delta <= 0.0:
		return
	_counter_cooldown_left = maxf(0.0, _counter_cooldown_left - delta)
	_tick_hit_windows(delta)
	if not target_valid:
		_has_target_pos = false
		smoothed_velocity = Vector3.ZERO
		return
	if not _has_target_pos:
		_last_target_pos = target_pos
		_has_target_pos = true
		return
	var sample := (target_pos - _last_target_pos) / delta
	sample.y = 0.0
	_last_target_pos = target_pos
	var blend := 1.0 - exp(-VELOCITY_SMOOTHING_PER_SECOND * delta)
	smoothed_velocity = smoothed_velocity.lerp(sample.limit_length(MAX_TRACKED_SPEED_METERS), blend)

	_still_seconds = (
		_still_seconds + delta if smoothed_velocity.length() < STILL_SPEED_METERS else 0.0
	)

	var radial := Vector3(target_pos.x - boss_pos.x, 0.0, target_pos.z - boss_pos.z)
	var dist := radial.length()
	if dist > FAR_DISTANCE_METERS:
		far_seconds = minf(far_seconds + delta, RANGED_PRESSURE_FAR_SECONDS * 2.0)
	else:
		far_seconds = maxf(0.0, far_seconds - delta * FAR_DECAY_MULTIPLIER)

	if dist > 0.5:
		var outward := radial / dist
		var tangent := Vector3(-outward.z, 0.0, outward.x) * (1.0 if orbit_sign >= 0.0 else -1.0)
		var tangential_speed := smoothed_velocity.dot(tangent)
		if tangential_speed < -REVERSE_ORBIT_MIN_SPEED:
			reverse_orbit_seconds += delta
		else:
			reverse_orbit_seconds = maxf(0.0, reverse_orbit_seconds - delta)


func lead_offset(seconds: float, max_meters: float) -> Vector3:
	return (smoothed_velocity * maxf(0.0, seconds)).limit_length(maxf(0.0, max_meters))


func should_flip_orbit() -> bool:
	if reverse_orbit_seconds >= REVERSE_ORBIT_FLIP_SECONDS:
		reverse_orbit_seconds = 0.0
		return true
	return false


func has_ranged_pressure() -> bool:
	return _ranged_hits >= RANGED_HIT_THRESHOLD or far_seconds >= RANGED_PRESSURE_FAR_SECONDS


func is_target_still() -> bool:
	return _still_seconds >= STILL_SECONDS


func is_crowded() -> bool:
	return _melee_hits >= CROWDED_HITS


func remember_skill(kind: int) -> void:
	recent_skills.append(kind)
	if recent_skills.size() > REMEMBERED_SKILLS:
		recent_skills.pop_front()


func record_player_hit(distance_meters: float, damage_hp: float, max_hp: float) -> void:
	if damage_hp <= 0.0 or max_hp <= 0.0:
		return
	if distance_meters <= MELEE_MAX_DISTANCE_METERS:
		_melee_hits += 1
		_melee_damage += damage_hp
		_melee_window_left = MELEE_WINDOW_SECONDS
	elif distance_meters >= RANGED_MIN_DISTANCE_METERS:
		_ranged_hits += 1
		_ranged_window_left = RANGED_WINDOW_SECONDS


func consume_counter_response(
	phase_index: int,
	distance_meters: float,
	max_hp: float,
	cooldowns: Dictionary,
	mud_and_poisoned: bool,
	can_encircle: bool = false,
) -> StringName:
	if _counter_cooldown_left > 0.0 or mud_and_poisoned:
		return &""
	var melee_triggered := (
		(_melee_hits >= MELEE_HIT_THRESHOLD or _melee_damage >= max_hp * MELEE_DAMAGE_RATIO)
		and distance_meters <= MELEE_MAX_DISTANCE_METERS
	)
	if melee_triggered:
		_reset_melee_counters()
		_counter_cooldown_left = COUNTER_COOLDOWN_SECONDS
		# Closing the body around Foxy is the surest way to stop hits from close up.
		if can_encircle:
			return &"encircle"
		if phase_index <= 0:
			return &"tail_whip"
		var shed_ready := float(cooldowns.get(SKILL_DATA.Kind.SHED_DECOY, 0.0)) <= 0.0
		if phase_index == 1:
			return &"shed_decoy" if shed_ready else &"tail_whip"
		return &"shed_to_cobra" if shed_ready else &"coil_guard"

	if _ranged_hits >= RANGED_HIT_THRESHOLD:
		_ranged_hits = 0
		_ranged_window_left = 0.0
		_counter_cooldown_left = COUNTER_COOLDOWN_SECONDS
		if phase_index <= 0:
			return &"serpent_lunge"
		return &"coil_guard" if distance_meters <= 11.5 else &"serpent_lunge"
	return &""


func _tick_hit_windows(delta: float) -> void:
	if _melee_window_left > 0.0:
		_melee_window_left = maxf(0.0, _melee_window_left - delta)
		if _melee_window_left <= 0.0:
			_reset_melee_counters()
	if _ranged_window_left > 0.0:
		_ranged_window_left = maxf(0.0, _ranged_window_left - delta)
		if _ranged_window_left <= 0.0:
			_ranged_hits = 0


func _reset_melee_counters() -> void:
	_melee_hits = 0
	_melee_damage = 0.0
	_melee_window_left = 0.0
