class_name SeraphinaAI
extends RefCounted
## Distance-weighted skill selection with cooldown gating and mud+poison fairness guard.

const SKILL_DATA := preload("res://data/bosses/seraphina_skill_data.gd")

const CLOSE_RANGE_METERS := 4.8
const MID_RANGE_METERS := 9.0
const REPEAT_WEIGHT_MULTIPLIER := 0.4


static func choose_skill(
	distance_meters: float,
	phase_index: int,
	last_skill: int,
	cooldowns: Dictionary,
	is_target_mud_and_poisoned: bool,
) -> int:
	var weights: Dictionary[int, float] = _build_base_weights(distance_meters, phase_index)
	if phase_index < 1:
		weights.erase(SKILL_DATA.Kind.CLINGING_GRASP)
	if is_target_mud_and_poisoned:
		weights.erase(SKILL_DATA.Kind.VENOM_GLIDE)
		weights.erase(SKILL_DATA.Kind.CLINGING_GRASP)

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
		return SKILL_DATA.Kind.SLITHER_LUNGE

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
		weights[SKILL_DATA.Kind.COILING_WHIP] = 50.0
		weights[SKILL_DATA.Kind.SLITHER_LUNGE] = 25.0
		if phase_index >= 1:
			weights[SKILL_DATA.Kind.CLINGING_GRASP] = 15.0
		weights[SKILL_DATA.Kind.MIRE_SUBMERGE] = 10.0
	elif distance_meters <= MID_RANGE_METERS:
		weights[SKILL_DATA.Kind.SLITHER_LUNGE] = 32.0
		weights[SKILL_DATA.Kind.VENOM_GLIDE] = 28.0
		if phase_index >= 1:
			weights[SKILL_DATA.Kind.CLINGING_GRASP] = 24.0
		weights[SKILL_DATA.Kind.MIRE_SUBMERGE] = 16.0
	else:
		weights[SKILL_DATA.Kind.MIRE_SUBMERGE] = 40.0
		weights[SKILL_DATA.Kind.VENOM_GLIDE] = 30.0
		if phase_index >= 1:
			weights[SKILL_DATA.Kind.CLINGING_GRASP] = 18.0
		weights[SKILL_DATA.Kind.SLITHER_LUNGE] = 12.0
	return weights
