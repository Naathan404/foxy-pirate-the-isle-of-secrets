class_name BlubberbeardPlayerReading
extends RefCounted
## What the boss has learned about how Foxy is fighting: her recent velocity (to aim ahead of
## her) and habits (hugging the boss, kiting far away, standing still, spamming dashes). The AI
## turns the habits into weight multipliers that favour the skill punishing them.

enum Habit { CROWDING, KITING, PLANTED, DASHING }

const VELOCITY_SMOOTHING_PER_SECOND := 9.0
const MAX_TRACKED_SPEED := 14.0
const MAX_LEAD_METERS := 4.0
## A jump above this speed counts as the start of a dash.
const DASH_SPEED := 11.0
const DASH_MEMORY_SECONDS := 5.0
const DASH_HABIT_COUNT := 3
const STILL_SPEED := 0.8
## A habit shows once the matching meter has built up this long; it drains at the same rate.
const HABIT_SECONDS := 2.2
const HABIT_CAP_SECONDS := 4.0

const HABIT_WEIGHTS := {
	Habit.CROWDING:
	{
		BlubberbeardSkillData.Kind.SPIKY_INFLATION: 1.7,
		BlubberbeardSkillData.Kind.ANCHOR_WHIRLWIND: 1.4,
		BlubberbeardSkillData.Kind.THUNDER_RINGS: 1.5,
	},
	Habit.KITING:
	{
		BlubberbeardSkillData.Kind.SKY_DIVE: 1.9,
		BlubberbeardSkillData.Kind.POWDER_BARREL: 1.3,
		BlubberbeardSkillData.Kind.VENOM_SPIT: 1.3,
	},
	Habit.PLANTED:
	{
		BlubberbeardSkillData.Kind.POWDER_BARREL: 1.6,
		BlubberbeardSkillData.Kind.SKY_DIVE: 1.4,
	},
	Habit.DASHING:
	{
		BlubberbeardSkillData.Kind.VENOM_SPIT: 1.5,
		BlubberbeardSkillData.Kind.ANCHOR_WHIRLWIND: 1.4,
	},
}

var velocity := Vector3.ZERO

var _last_position := Vector3.ZERO
var _has_position := false
var _was_dashing := false
var _dash_times: Array[float] = []
var _clock := 0.0
var _crowding := 0.0
var _kiting := 0.0
var _planted := 0.0


func reset() -> void:
	velocity = Vector3.ZERO
	_has_position = false
	_was_dashing = false
	_dash_times.clear()
	_crowding = 0.0
	_kiting = 0.0
	_planted = 0.0


func observe(
	delta: float,
	boss_position: Vector3,
	player_position: Vector3,
	close_range: float,
	far_range: float
) -> void:
	if delta <= 0.0:
		return
	_clock += delta
	if not _has_position:
		_last_position = player_position
		_has_position = true
		return
	var sample := (player_position - _last_position) / delta
	sample.y = 0.0
	_last_position = player_position
	var speed := sample.length()
	var dashing := speed >= DASH_SPEED
	if dashing and not _was_dashing:
		_dash_times.append(_clock)
	_was_dashing = dashing
	while not _dash_times.is_empty() and _clock - _dash_times[0] > DASH_MEMORY_SECONDS:
		_dash_times.pop_front()
	var blend := 1.0 - exp(-VELOCITY_SMOOTHING_PER_SECOND * delta)
	velocity = velocity.lerp(sample.limit_length(MAX_TRACKED_SPEED), blend)
	var flat := player_position - boss_position
	flat.y = 0.0
	var distance := flat.length()
	_crowding = _build_up(_crowding, distance <= close_range, delta)
	_kiting = _build_up(_kiting, distance > far_range, delta)
	_planted = _build_up(_planted, speed <= STILL_SPEED, delta)


## Horizontal offset from Foxy to where she will be in `seconds` if she keeps going.
func lead_offset(seconds: float) -> Vector3:
	return (velocity * maxf(0.0, seconds)).limit_length(MAX_LEAD_METERS)


func has_habit(habit: Habit) -> bool:
	match habit:
		Habit.CROWDING:
			return _crowding >= HABIT_SECONDS
		Habit.KITING:
			return _kiting >= HABIT_SECONDS
		Habit.PLANTED:
			return _planted >= HABIT_SECONDS
		Habit.DASHING:
			return _dash_times.size() >= DASH_HABIT_COUNT
	return false


func weight_multiplier(kind: int) -> float:
	var result := 1.0
	for habit: Habit in HABIT_WEIGHTS:
		if has_habit(habit):
			result *= float((HABIT_WEIGHTS[habit] as Dictionary).get(kind, 1.0))
	return result


func _build_up(meter: float, active: bool, delta: float) -> float:
	return clampf(meter + (delta if active else -delta), 0.0, HABIT_CAP_SECONDS)
