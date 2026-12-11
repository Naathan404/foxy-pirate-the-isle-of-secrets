class_name SeraphinaAI
extends RefCounted
## Distance-weighted skill & zoning selection across 3 phases with mud+poison fairness guard.

const SKILL_DATA := preload("res://data/bosses/seraphina_skill_data.gd")

const CLOSE_RANGE_METERS := 4.8
const MID_RANGE_METERS := 9.5
const REPEAT_WEIGHT_MULTIPLIER := 0.4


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


static func choose_skill(
	distance_meters: float,
	phase_index: int,
	last_skill: int,
	cooldowns: Dictionary,
	is_target_mud_and_poisoned: bool,
) -> int:
	var weights: Dictionary[int, float] = _build_base_weights(distance_meters, phase_index)
	if phase_index < 1:
		weights.erase(SKILL_DATA.Kind.CLINGING_RING)
		weights.erase(SKILL_DATA.Kind.SHED_DECOY)
	if phase_index < 2:
		weights.erase(SKILL_DATA.Kind.VENOMOUS_GAZE)
	if is_target_mud_and_poisoned:
		weights.erase(SKILL_DATA.Kind.VENOM_SPIT)
		weights.erase(SKILL_DATA.Kind.CLINGING_RING)
		weights.erase(SKILL_DATA.Kind.SHED_DECOY)

	var total_weight := 0.0
	var eligible: Array[int] = []
	for kind: int in weights.keys():
		if float(cooldowns.get(kind, 0.0)) > 0.0:
			continue
		var weight := weights[kind]
		if kind == last_skill:
			weight *= REPEAT_WEIGHT_MULTIPLIER
		if weight <= 0.0:
			continue
		weights[kind] = weight
		total_weight += weight
		eligible.append(kind)

	if eligible.is_empty():
		return SKILL_DATA.Kind.COBRA_SLAM

	var roll := randf() * total_weight
	var cursor := 0.0
	for kind: int in eligible:
		cursor += weights[kind]
		if roll <= cursor:
			return kind
	return eligible[0]


static func _build_base_weights(distance_meters: float, phase_index: int) -> Dictionary[int, float]:
	var weights: Dictionary[int, float] = {}
	if distance_meters <= CLOSE_RANGE_METERS:
		weights[SKILL_DATA.Kind.COILING_WHIP] = 48.0
		weights[SKILL_DATA.Kind.COBRA_SLAM] = 24.0
		if phase_index >= 1:
			weights[SKILL_DATA.Kind.SHED_DECOY] = 18.0
		weights[SKILL_DATA.Kind.SPRING_LEAP] = 10.0
	elif distance_meters <= MID_RANGE_METERS:
		weights[SKILL_DATA.Kind.COBRA_SLAM] = 30.0
		weights[SKILL_DATA.Kind.VENOM_SPIT] = 24.0
		if phase_index >= 1:
			weights[SKILL_DATA.Kind.CLINGING_RING] = 20.0
			weights[SKILL_DATA.Kind.SHED_DECOY] = 12.0
		if phase_index >= 2:
			weights[SKILL_DATA.Kind.VENOMOUS_GAZE] = 18.0
		weights[SKILL_DATA.Kind.SPRING_LEAP] = 16.0
	else:
		weights[SKILL_DATA.Kind.SPRING_LEAP] = 42.0
		weights[SKILL_DATA.Kind.COBRA_SLAM] = 18.0
		if phase_index >= 1:
			weights[SKILL_DATA.Kind.CLINGING_RING] = 18.0
		if distance_meters <= 11.5:
			weights[SKILL_DATA.Kind.VENOM_SPIT] = 12.0
		if phase_index >= 2 and distance_meters <= 11.0:
			weights[SKILL_DATA.Kind.VENOMOUS_GAZE] = 12.0
	return weights
