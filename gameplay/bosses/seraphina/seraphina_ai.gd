class_name SeraphinaAI
extends RefCounted
## Scores every skill for the current situation and picks among the ones that fit best.

const SKILL_DATA := preload("res://data/bosses/seraphina_skill_data.gd")

const THREAT_DISTANCE_METERS := 12.5
const APPROACH_THREAT_DISTANCE_METERS := 16.0
const APPROACH_SPEED_METERS_PER_SECOND := 0.8
const ATTACK_WHEN_THREATENED_CHANCE := 0.92
const EVASION_RECHECK_SECONDS := 0.45
const SIGNATURE_GAP_SECONDS := 5.5
const MAX_ACTIVE_VINES := 3
const BESIDE_HEAD_RADIANS := 1.3
# Another leap from here would only carry her over Foxy.
const LEAP_CHAIN_MIN_METERS := 4.5
# Skills that fit almost as well as the best one stay possible, so she is not predictable.
const CLOSE_CHOICE_RATIO := 0.6
const REPEAT_PENALTY := 0.45
const SIGNATURE_KINDS := [
	SKILL_DATA.Kind.CLINGING_RING,
	SKILL_DATA.Kind.MIST_AMBUSH,
	SKILL_DATA.Kind.COIL_STOMP,
	SKILL_DATA.Kind.CURSED_VINES,
]
const FIRST_PHASE := {
	SKILL_DATA.Kind.CLINGING_RING: 1, SKILL_DATA.Kind.SHED_DECOY: 1,
	SKILL_DATA.Kind.MIST_AMBUSH: 1, SKILL_DATA.Kind.COIL_STOMP: 1,
	SKILL_DATA.Kind.CURSED_VINES: 1, SKILL_DATA.Kind.VENOMOUS_GAZE: 2,
}
## Weight, then the distances in meters from the head to Foxy where a skill starts to make
## sense, fits fully, stops fitting fully, and becomes pointless.
const FITS := {
	SKILL_DATA.Kind.COBRA_SLAM: [30.0, -2.0, -1.0, 6.5, 9.0],
	SKILL_DATA.Kind.TAIL_WHIP: [40.0, -2.0, -1.0, 16.0, 24.0],
	SKILL_DATA.Kind.VENOM_SPIT: [28.0, 3.0, 5.0, 8.0, 9.5],
	SKILL_DATA.Kind.SPRING_LEAP: [36.0, 6.5, 9.0, 30.0, 40.0],
	SKILL_DATA.Kind.CLINGING_RING: [26.0, 2.5, 4.5, 9.5, 12.5],
	SKILL_DATA.Kind.SHED_DECOY: [16.0, -2.0, -1.0, 4.0, 6.5],
	SKILL_DATA.Kind.VENOMOUS_GAZE: [24.0, 2.5, 4.0, 9.5, 11.0],
	SKILL_DATA.Kind.SERPENT_LUNGE: [34.0, 5.0, 7.5, 16.0, 22.0],
	SKILL_DATA.Kind.MIST_AMBUSH: [22.0, -2.0, -1.0, 20.0, 30.0],
	SKILL_DATA.Kind.COIL_STOMP: [22.0, -2.0, -1.0, 8.0, 11.0],
	SKILL_DATA.Kind.CURSED_VINES: [20.0, 5.0, 7.0, 14.0, 18.0],
}
# Foxy keeps hitting from close up: get around or away from Foxy instead of trading blows.
const WHEN_CROWDED := {
	SKILL_DATA.Kind.TAIL_WHIP: 1.4, SKILL_DATA.Kind.CLINGING_RING: 1.6,
	SKILL_DATA.Kind.SHED_DECOY: 2.0, SKILL_DATA.Kind.MIST_AMBUSH: 1.5,
	SKILL_DATA.Kind.COIL_STOMP: 1.6,
}
const WHEN_KITED := {
	SKILL_DATA.Kind.SERPENT_LUNGE: 1.8, SKILL_DATA.Kind.SPRING_LEAP: 1.5,
	SKILL_DATA.Kind.MIST_AMBUSH: 1.3,
}
const WHEN_STANDING_STILL := {
	SKILL_DATA.Kind.CLINGING_RING: 1.5, SKILL_DATA.Kind.SERPENT_LUNGE: 1.4,
	SKILL_DATA.Kind.COBRA_SLAM: 1.3, SKILL_DATA.Kind.CURSED_VINES: 1.3,
}
# More venom on the same spot adds nothing.
const WHEN_IN_VENOM := {
	SKILL_DATA.Kind.VENOM_SPIT: 0.15, SKILL_DATA.Kind.CURSED_VINES: 0.5,
	SKILL_DATA.Kind.COBRA_SLAM: 1.2,
}
# Foxy is beside or behind the head, where only the rest of the body can reach.
const WHEN_BESIDE_HEAD := {
	SKILL_DATA.Kind.TAIL_WHIP: 1.6, SKILL_DATA.Kind.SHED_DECOY: 1.4,
	SKILL_DATA.Kind.MIST_AMBUSH: 1.3, SKILL_DATA.Kind.VENOM_SPIT: 0.5,
	SKILL_DATA.Kind.VENOMOUS_GAZE: 0.3, SKILL_DATA.Kind.SERPENT_LUNGE: 0.6,
}


## What Seraphina knows at the moment she picks her next move.
class Situation:
	extends RefCounted

	var phase_index := 0
	var distance_meters := 0.0
	var angle_from_heading := 0.0
	var tail_in_reach := false
	var clear_spit := true
	var room_for_ring := true
	var crowded := false
	var kited := false
	var target_still := false
	var target_in_venom := false
	var mud_and_poisoned := false
	var signature_gap_left := 0.0
	var vine_count := 0


static func skill_value(
	data: BossData, phase_index: int, kind: int, property: StringName, fallback: Variant
) -> Variant:
	if data != null and not data.phases.is_empty():
		var phase := clampi(phase_index, 0, data.phases.size() - 1)
		for base_skill: BossSkillData in data.phases[phase].skills:
			var skill := base_skill as SeraphinaSkillData
			if skill != null and int(skill.kind) == kind:
				return skill.get(property)
	return fallback


static func skill_interval(data: BossData, phase_index: int, fallback: float) -> float:
	if data != null and phase_index >= 0 and phase_index < data.phases.size():
		return data.phases[phase_index].skill_interval
	return fallback


static func sees_threat(boss_pos: Vector3, target_pos: Vector3, target_velocity: Vector3) -> bool:
	var offset := Vector3(boss_pos.x - target_pos.x, 0.0, boss_pos.z - target_pos.z)
	var distance := offset.length()
	if distance <= THREAT_DISTANCE_METERS:
		return true
	if distance > APPROACH_THREAT_DISTANCE_METERS:
		return false
	return Vector3(target_velocity.x, 0.0, target_velocity.z).dot(offset.normalized()) >= (
		APPROACH_SPEED_METERS_PER_SECOND
	)


static func choose_skill(
	situation: Situation, cooldowns: Dictionary, recent: Array[int] = []
) -> int:
	## Picks among the skills that fit the situation best, or -1 when none does.
	var scores: Dictionary[int, float] = {}
	var best := 0.0
	for kind: int in FITS:
		if float(cooldowns.get(kind, 0.0)) > 0.0:
			continue
		var score := skill_score(kind, situation)
		if not recent.is_empty() and kind in recent:
			score *= REPEAT_PENALTY
		if score > 0.0:
			scores[kind] = score
			best = maxf(best, score)
	if scores.size() > 1 and not recent.is_empty() and scores.has(recent.back()):
		scores.erase(recent.back())
		best = scores.values().max()
	var total := 0.0
	for kind: int in scores.keys():
		if scores[kind] < best * CLOSE_CHOICE_RATIO:
			scores.erase(kind)
		else:
			total += scores[kind]
	var roll := randf() * total
	for kind: int in scores:
		roll -= scores[kind]
		if roll <= 0.0:
			return kind
	return -1 if scores.is_empty() else scores.keys().back()


static func skill_score(kind: int, situation: Situation) -> float:
	if not _is_allowed(kind, situation):
		return 0.0
	var fit: Array = FITS[kind]
	var distance := situation.distance_meters
	var score := float(fit[0]) * smoothstep(float(fit[1]), float(fit[2]), distance)
	score *= 1.0 - smoothstep(float(fit[3]), float(fit[4]), distance)
	if situation.crowded:
		score *= float(WHEN_CROWDED.get(kind, 1.0))
	if situation.kited:
		score *= float(WHEN_KITED.get(kind, 1.0))
	if situation.target_still:
		score *= float(WHEN_STANDING_STILL.get(kind, 1.0))
	if situation.target_in_venom:
		score *= float(WHEN_IN_VENOM.get(kind, 1.0))
	if situation.angle_from_heading > BESIDE_HEAD_RADIANS:
		score *= float(WHEN_BESIDE_HEAD.get(kind, 1.0))
	return score


static func _is_allowed(kind: int, situation: Situation) -> bool:
	if situation.phase_index < int(FIRST_PHASE.get(kind, 0)):
		return false
	if kind == SKILL_DATA.Kind.TAIL_WHIP and not situation.tail_in_reach:
		return false
	if kind == SKILL_DATA.Kind.VENOM_SPIT and not situation.clear_spit:
		return false
	if kind == SKILL_DATA.Kind.CLINGING_RING and not situation.room_for_ring:
		return false
	if situation.signature_gap_left > 0.0 and kind in SIGNATURE_KINDS:
		return false
	if kind == SKILL_DATA.Kind.CURSED_VINES and situation.vine_count >= MAX_ACTIVE_VINES:
		return false
	# Foxy can hardly move, so do not pile more hazards on top.
	return not (situation.mud_and_poisoned and kind in [
		SKILL_DATA.Kind.VENOM_SPIT, SKILL_DATA.Kind.CLINGING_RING,
		SKILL_DATA.Kind.SHED_DECOY, SKILL_DATA.Kind.CURSED_VINES,
	])
