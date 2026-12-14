class_name BlubberbeardAI
extends RefCounted
## Chọn chiêu theo vị trí Player (gần / trung / xa, sát biên), phase, thói quen chơi đã quan sát
## được và chiêu vừa dùng (đòn nối chuỗi).

enum DistanceZone { CLOSE, MID, FAR }

const DEFAULT_CLOSE_RANGE_METERS := 4.5
const DEFAULT_MID_RANGE_METERS := 9.5
const DEFAULT_BOUNDARY_MARGIN_METERS := 3.6
const REPEAT_PENALTY := 0.24
const OLDER_REPEAT_PENALTY := 0.6
## The final phase keeps bringing its signature attack back after this long without it.
const SIGNATURE_OVERDUE_SECONDS := 18.0
const SIGNATURE_OVERDUE_WEIGHT := 2.5
const THUNDER_PHASE_INDEX := 2
## Venom pools slow Foxy, which would make the rings unfair; they wait until the pools are gone.
const THUNDER_AFTER_VENOM_SECONDS := 6.5
## The big patterns never follow each other closely.
const SIGNATURE_KINDS: Array[int] = [
	BlubberbeardSkillData.Kind.TIDAL_QUAKE,
	BlubberbeardSkillData.Kind.POWDER_SHOW,
	BlubberbeardSkillData.Kind.THUNDER_SPIRAL,
]
const SIGNATURE_SPACING_SECONDS := 7.0
const GROUND_ZONE_KINDS: Array[int] = [
	BlubberbeardSkillData.Kind.TIDAL_QUAKE,
	BlubberbeardSkillData.Kind.POWDER_SHOW,
]
const PLANTED_ANCHOR_BLOCKS: Array[int] = [
	BlubberbeardSkillData.Kind.ANCHOR_WHIRLWIND,
	BlubberbeardSkillData.Kind.THUNDER_RINGS,
	BlubberbeardSkillData.Kind.THUNDER_SPIRAL,
]
## Keeps the fight from opening on the quake.
const OPENING_QUAKE_DELAY_SECONDS := 7.0

## Follow-ups that punish the natural dodge of the skill that just ended, per distance zone.
const FOLLOW_UPS := {
	BlubberbeardSkillData.Kind.SKY_DIVE:
	{
		DistanceZone.CLOSE:
		[BlubberbeardSkillData.Kind.SPIKY_INFLATION, BlubberbeardSkillData.Kind.ANCHOR_WHIRLWIND],
		DistanceZone.MID:
		[BlubberbeardSkillData.Kind.VENOM_SPIT, BlubberbeardSkillData.Kind.POWDER_BARREL],
		DistanceZone.FAR: [BlubberbeardSkillData.Kind.POWDER_BARREL],
	},
	BlubberbeardSkillData.Kind.POWDER_BARREL:
	{
		DistanceZone.CLOSE: [BlubberbeardSkillData.Kind.SPIKY_INFLATION],
		DistanceZone.MID:
		[BlubberbeardSkillData.Kind.SKY_DIVE, BlubberbeardSkillData.Kind.VENOM_SPIT],
		DistanceZone.FAR: [BlubberbeardSkillData.Kind.SKY_DIVE],
	},
	BlubberbeardSkillData.Kind.SPIKY_INFLATION:
	{
		DistanceZone.CLOSE: [BlubberbeardSkillData.Kind.ANCHOR_WHIRLWIND],
		DistanceZone.MID:
		[BlubberbeardSkillData.Kind.VENOM_SPIT, BlubberbeardSkillData.Kind.POWDER_BARREL],
		DistanceZone.FAR: [BlubberbeardSkillData.Kind.SKY_DIVE],
	},
	BlubberbeardSkillData.Kind.ANCHOR_SLAM:
	{
		DistanceZone.CLOSE: [BlubberbeardSkillData.Kind.SPIKY_INFLATION],
		DistanceZone.MID: [BlubberbeardSkillData.Kind.POWDER_BARREL],
		DistanceZone.FAR: [BlubberbeardSkillData.Kind.SKY_DIVE],
	},
	BlubberbeardSkillData.Kind.ANCHOR_WHIRLWIND:
	{
		DistanceZone.CLOSE: [BlubberbeardSkillData.Kind.SPIKY_INFLATION],
		DistanceZone.MID:
		[BlubberbeardSkillData.Kind.SKY_DIVE, BlubberbeardSkillData.Kind.VENOM_SPIT],
		DistanceZone.FAR:
		[BlubberbeardSkillData.Kind.SKY_DIVE, BlubberbeardSkillData.Kind.POWDER_BARREL],
	},
	BlubberbeardSkillData.Kind.VENOM_SPIT:
	{
		DistanceZone.CLOSE: [BlubberbeardSkillData.Kind.SPIKY_INFLATION],
		DistanceZone.MID: [BlubberbeardSkillData.Kind.SKY_DIVE],
		DistanceZone.FAR: [BlubberbeardSkillData.Kind.SKY_DIVE],
	},
}

const DEFAULT_COOLDOWNS_SECONDS := {
	BlubberbeardSkillData.Kind.POWDER_BARREL: 3.4,
	BlubberbeardSkillData.Kind.SKY_DIVE: 3.4,
	BlubberbeardSkillData.Kind.SPIKY_INFLATION: 4.0,
	BlubberbeardSkillData.Kind.ANCHOR_SLAM: 4.2,
	BlubberbeardSkillData.Kind.ANCHOR_WHIRLWIND: 3.2,
	BlubberbeardSkillData.Kind.VENOM_SPIT: 5.5,
	BlubberbeardSkillData.Kind.THUNDER_RINGS: 15.0,
	BlubberbeardSkillData.Kind.TIDAL_QUAKE: 10.0,
	BlubberbeardSkillData.Kind.POWDER_SHOW: 10.0,
	BlubberbeardSkillData.Kind.THUNDER_SPIRAL: 15.0,
}

## Bảng quy tắc trọng số theo [DistanceZone, player_near_boundary].
const POSITION_RULES := {
	DistanceZone.CLOSE:
	{
		"open":
		{
			BlubberbeardSkillData.Kind.SPIKY_INFLATION: 5.0,
			BlubberbeardSkillData.Kind.ANCHOR_WHIRLWIND: 3.8,
			BlubberbeardSkillData.Kind.ANCHOR_SLAM: 1.8,
			BlubberbeardSkillData.Kind.VENOM_SPIT: 0.4,
			BlubberbeardSkillData.Kind.POWDER_BARREL: 0.0,
			BlubberbeardSkillData.Kind.SKY_DIVE: 0.0,
			BlubberbeardSkillData.Kind.THUNDER_RINGS: 3.0,
			BlubberbeardSkillData.Kind.TIDAL_QUAKE: 3.0,
			BlubberbeardSkillData.Kind.POWDER_SHOW: 2.8,
			BlubberbeardSkillData.Kind.THUNDER_SPIRAL: 4.0,
		},
		"boundary":
		{
			BlubberbeardSkillData.Kind.SPIKY_INFLATION: 5.2,
			BlubberbeardSkillData.Kind.ANCHOR_WHIRLWIND: 2.2,
			BlubberbeardSkillData.Kind.POWDER_BARREL: 1.5,
			BlubberbeardSkillData.Kind.ANCHOR_SLAM: 0.9,
			BlubberbeardSkillData.Kind.VENOM_SPIT: 0.0,
			BlubberbeardSkillData.Kind.SKY_DIVE: 0.0,
			BlubberbeardSkillData.Kind.THUNDER_RINGS: 3.0,
			BlubberbeardSkillData.Kind.POWDER_SHOW: 2.8,
			BlubberbeardSkillData.Kind.THUNDER_SPIRAL: 4.0,
		},
	},
	DistanceZone.MID:
	{
		"open":
		{
			BlubberbeardSkillData.Kind.ANCHOR_WHIRLWIND: 3.2,
			BlubberbeardSkillData.Kind.VENOM_SPIT: 3.2,
			BlubberbeardSkillData.Kind.SKY_DIVE: 2.8,
			BlubberbeardSkillData.Kind.POWDER_BARREL: 2.6,
			BlubberbeardSkillData.Kind.SPIKY_INFLATION: 0.65,
			BlubberbeardSkillData.Kind.ANCHOR_SLAM: 0.0,
			BlubberbeardSkillData.Kind.THUNDER_RINGS: 3.4,
			BlubberbeardSkillData.Kind.TIDAL_QUAKE: 4.0,
			BlubberbeardSkillData.Kind.POWDER_SHOW: 3.8,
			BlubberbeardSkillData.Kind.THUNDER_SPIRAL: 4.2,
		},
		"boundary":
		{
			BlubberbeardSkillData.Kind.POWDER_BARREL: 4.6,
			BlubberbeardSkillData.Kind.ANCHOR_WHIRLWIND: 1.4,
			BlubberbeardSkillData.Kind.SPIKY_INFLATION: 1.0,
			BlubberbeardSkillData.Kind.SKY_DIVE: 0.0,
			BlubberbeardSkillData.Kind.VENOM_SPIT: 0.0,
			BlubberbeardSkillData.Kind.ANCHOR_SLAM: 0.0,
			BlubberbeardSkillData.Kind.THUNDER_RINGS: 3.4,
			BlubberbeardSkillData.Kind.POWDER_SHOW: 3.8,
			BlubberbeardSkillData.Kind.THUNDER_SPIRAL: 4.2,
		},
	},
	DistanceZone.FAR:
	{
		"open":
		{
			BlubberbeardSkillData.Kind.SKY_DIVE: 3.8,
			BlubberbeardSkillData.Kind.POWDER_BARREL: 3.2,
			BlubberbeardSkillData.Kind.VENOM_SPIT: 2.6,
			BlubberbeardSkillData.Kind.SPIKY_INFLATION: 0.0,
			BlubberbeardSkillData.Kind.ANCHOR_WHIRLWIND: 0.0,
			BlubberbeardSkillData.Kind.ANCHOR_SLAM: 0.0,
			BlubberbeardSkillData.Kind.THUNDER_RINGS: 1.2,
			BlubberbeardSkillData.Kind.TIDAL_QUAKE: 4.0,
			BlubberbeardSkillData.Kind.POWDER_SHOW: 3.6,
			BlubberbeardSkillData.Kind.THUNDER_SPIRAL: 3.2,
		},
		"boundary":
		{
			BlubberbeardSkillData.Kind.POWDER_BARREL: 5.0,
			BlubberbeardSkillData.Kind.SKY_DIVE: 0.0,
			BlubberbeardSkillData.Kind.VENOM_SPIT: 0.0,
			BlubberbeardSkillData.Kind.SPIKY_INFLATION: 0.0,
			BlubberbeardSkillData.Kind.ANCHOR_WHIRLWIND: 0.0,
			BlubberbeardSkillData.Kind.ANCHOR_SLAM: 0.0,
			BlubberbeardSkillData.Kind.THUNDER_RINGS: 1.4,
			BlubberbeardSkillData.Kind.POWDER_SHOW: 3.6,
			BlubberbeardSkillData.Kind.THUNDER_SPIRAL: 3.2,
		},
	},
}

var close_range_meters: float = DEFAULT_CLOSE_RANGE_METERS
var mid_range_meters: float = DEFAULT_MID_RANGE_METERS
var reading := BlubberbeardPlayerReading.new()
## While the anchor stands in the sand, moves that need it wait, and so does the other big
## lightning.
var anchor_planted := false
## Geyser and barrel circles must never cross, so one waits for the other to clear.
var pattern_zones_live := false
var barrels_live := false

var _cooldowns: Dictionary[int, float] = {}
var _last_skill_kind: int = -1
var _same_skill_streak: int = 0
var _older_skill_kind: int = -1
var _since_signature_seconds: float = 0.0


func tick(delta: float) -> void:
	var step := maxf(0.0, delta)
	_since_signature_seconds += step
	for kind: int in _cooldowns.keys():
		var left: float = _cooldowns[kind] - step
		if left <= 0.0:
			_cooldowns.erase(kind)
		else:
			_cooldowns[kind] = left


func reset() -> void:
	_cooldowns.clear()
	_last_skill_kind = -1
	_same_skill_streak = 0
	_older_skill_kind = -1
	_since_signature_seconds = 0.0
	_cooldowns[BlubberbeardSkillData.Kind.TIDAL_QUAKE] = OPENING_QUAKE_DELAY_SECONDS
	reading.reset()


func mark_used(kind: int, custom_cooldown: float = -1.0) -> void:
	var cd := (
		custom_cooldown
		if custom_cooldown >= 0.0
		else float(DEFAULT_COOLDOWNS_SECONDS.get(kind, 3.5))
	)
	if cd > 0.0:
		_cooldowns[kind] = cd
	if SIGNATURE_KINDS.has(kind):
		for other: int in SIGNATURE_KINDS:
			_cooldowns[other] = maxf(get_cooldown_left(other), SIGNATURE_SPACING_SECONDS)
	if kind == BlubberbeardSkillData.Kind.THUNDER_RINGS:
		_since_signature_seconds = 0.0
	if kind == BlubberbeardSkillData.Kind.VENOM_SPIT:
		var thunder := BlubberbeardSkillData.Kind.THUNDER_RINGS
		_cooldowns[thunder] = maxf(get_cooldown_left(thunder), THUNDER_AFTER_VENOM_SECONDS)
	if kind == _last_skill_kind:
		_same_skill_streak += 1
	else:
		_older_skill_kind = _last_skill_kind
		_last_skill_kind = kind
		_same_skill_streak = 1


func get_cooldown_left(kind: int) -> float:
	return float(_cooldowns.get(kind, 0.0))


func resolve_zone(distance_meters: float) -> DistanceZone:
	if distance_meters <= close_range_meters:
		return DistanceZone.CLOSE
	if distance_meters <= mid_range_meters:
		return DistanceZone.MID
	return DistanceZone.FAR


func score_weight(
	kind: int, distance_meters: float, phase_index: int, player_near_boundary: bool = false
) -> float:
	if not _is_allowed_in_phase(kind, phase_index):
		return 0.0
	var zone := resolve_zone(distance_meters)
	var zone_key := "boundary" if player_near_boundary else "open"
	var rule_map: Dictionary = POSITION_RULES[zone][zone_key]
	var weight := float(rule_map.get(kind, 0.0))
	if kind == BlubberbeardSkillData.Kind.ANCHOR_WHIRLWIND and distance_meters > 7.2:
		weight *= 0.35
	return weight


func select_skill_index(
	phase: BossPhaseData,
	phase_index: int,
	distance_meters: float,
	fallback_index: int,
	player_near_boundary: bool = false
) -> int:
	if phase == null or phase.skills.is_empty():
		return 0
	if phase.skills.size() == 1:
		return 0
	var weights: Array[float] = []
	var total := 0.0
	for index in phase.skills.size():
		var candidate := phase.skills[index] as BlubberbeardSkillData
		if candidate == null:
			weights.append(0.0)
			continue
		var weight := score_weight(
			candidate.kind, distance_meters, phase_index, player_near_boundary
		)
		if weight <= 0.0 or get_cooldown_left(candidate.kind) > 0.0:
			weight = 0.0
		elif candidate.kind == _last_skill_kind:
			weight *= 0.0 if _same_skill_streak >= 2 else REPEAT_PENALTY
		elif candidate.kind == _older_skill_kind:
			weight *= OLDER_REPEAT_PENALTY
		weight *= _situational_multiplier(candidate.kind)
		weights.append(weight)
		total += weight
	if total <= 0.0:
		return _pick_position_fallback(
			phase, phase_index, distance_meters, fallback_index, player_near_boundary
		)
	var roll := randf() * total
	var accum := 0.0
	for index in weights.size():
		accum += weights[index]
		if roll <= accum and weights[index] > 0.0:
			return index
	return clampi(fallback_index % phase.skills.size(), 0, phase.skills.size() - 1)


## Index of a skill to chain straight after `finished_kind`, or -1 when none is ready and sensible
## from here.
func pick_follow_up(
	phase: BossPhaseData,
	phase_index: int,
	finished_kind: int,
	distance_meters: float,
	player_near_boundary: bool = false
) -> int:
	if phase == null or not FOLLOW_UPS.has(finished_kind):
		return -1
	var wanted: Array = FOLLOW_UPS[finished_kind][resolve_zone(distance_meters)]
	var choices: Array[int] = []
	for index in phase.skills.size():
		var candidate := phase.skills[index] as BlubberbeardSkillData
		if candidate == null or not wanted.has(candidate.kind):
			continue
		if get_cooldown_left(candidate.kind) > 0.0:
			continue
		if score_weight(candidate.kind, distance_meters, phase_index, player_near_boundary) > 0.0:
			choices.append(index)
	return choices.pick_random() if not choices.is_empty() else -1


func _situational_multiplier(kind: int) -> float:
	var result := reading.weight_multiplier(kind)
	if (
		kind == BlubberbeardSkillData.Kind.THUNDER_RINGS
		and _since_signature_seconds >= SIGNATURE_OVERDUE_SECONDS
	):
		result *= SIGNATURE_OVERDUE_WEIGHT
	return result


func _is_allowed_in_phase(kind: int, phase_index: int) -> bool:
	if anchor_planted and PLANTED_ANCHOR_BLOCKS.has(kind):
		return false
	if (pattern_zones_live or barrels_live) and GROUND_ZONE_KINDS.has(kind):
		return false
	if pattern_zones_live and kind == BlubberbeardSkillData.Kind.POWDER_BARREL:
		return false
	if kind == BlubberbeardSkillData.Kind.THUNDER_RINGS and phase_index < THUNDER_PHASE_INDEX:
		return false
	if (
		phase_index <= 0
		and (
			kind == BlubberbeardSkillData.Kind.ANCHOR_WHIRLWIND
			or kind == BlubberbeardSkillData.Kind.VENOM_SPIT
		)
	):
		return false
	return true


func _pick_position_fallback(
	phase: BossPhaseData,
	phase_index: int,
	distance_meters: float,
	fallback_index: int,
	player_near_boundary: bool
) -> int:
	var best_idx := -1
	var best_score := -INF
	for index in phase.skills.size():
		var candidate := phase.skills[index] as BlubberbeardSkillData
		if candidate == null or not _is_allowed_in_phase(candidate.kind, phase_index):
			continue
		var rule_weight := score_weight(
			candidate.kind, distance_meters, phase_index, player_near_boundary
		)
		var cd_penalty := get_cooldown_left(candidate.kind)
		var repeat_penalty := 1.0 if candidate.kind == _last_skill_kind else 0.0
		var score := rule_weight * 4.0 - cd_penalty - repeat_penalty
		if score > best_score:
			best_score = score
			best_idx = index
	if best_idx >= 0:
		return best_idx
	return clampi(fallback_index % phase.skills.size(), 0, phase.skills.size() - 1)


static func is_position_near_boundary(
	space: PhysicsDirectSpaceState3D,
	pos: Vector3,
	ground_y: float,
	margin_meters: float,
	excluded: Array[RID]
) -> bool:
	if space == null or margin_meters <= 0.0:
		return false
	var origin := Vector3(pos.x, ground_y + 1.25, pos.z)
	var has_floor := _has_floor_below(space, origin, excluded)
	for step in 8:
		var angle := TAU * float(step) / 8.0
		var probe_end := origin + Vector3(cos(angle), 0.0, sin(angle)) * margin_meters
		if _hits_boundary_wall(space, origin, probe_end, excluded):
			return true
		if has_floor and not _has_floor_below(space, probe_end, excluded):
			return true
	return false


static func spot_crosses_boundary(
	space: PhysicsDirectSpaceState3D,
	from_pos: Vector3,
	candidate: Vector3,
	ground_y: float,
	excluded: Array[RID]
) -> bool:
	if space == null:
		return false
	var origin := Vector3(from_pos.x, ground_y + 1.25, from_pos.z)
	var dest := Vector3(candidate.x, ground_y + 1.25, candidate.z)
	if _hits_boundary_wall(space, origin, dest, excluded):
		return true
	return _has_floor_below(space, origin, excluded) and not _has_floor_below(space, dest, excluded)


static func _hits_boundary_wall(
	space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, excluded: Array[RID]
) -> bool:
	var mask := CombatLayers.WORLD | CombatLayers.PLAYER_BOUNDARY
	var query := PhysicsRayQueryParameters3D.create(from, to, mask, excluded)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return not space.intersect_ray(query).is_empty()


static func _has_floor_below(
	space: PhysicsDirectSpaceState3D, probe: Vector3, excluded: Array[RID]
) -> bool:
	var query := PhysicsRayQueryParameters3D.create(
		probe, probe + Vector3.DOWN * 2.6, CombatLayers.WORLD, excluded
	)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return not space.intersect_ray(query).is_empty()
