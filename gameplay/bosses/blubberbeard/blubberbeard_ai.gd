class_name BlubberbeardAI
extends RefCounted
## Chooses varied attacks that suit the distance, with cooldowns and hazard exclusions.

const DEFAULT_BOUNDARY_MARGIN_METERS := 3.6
const THUNDER_PHASE_INDEX := 2
const RECENT_ATTACK_WEIGHT := 0.45
const MELEE_APPROACH_MARGIN_METERS := 1.5
const SIGNATURE_GAP_SECONDS := 6.0
const MELEE_WEIGHT := 3.0
const WHIRLWIND_WEIGHT := 2.0
const LEAP_NEAR_WEIGHT := 0.8
const LEAP_FAR_WEIGHT := 3.0
const BARREL_NEAR_WEIGHT := 0.75
const BARREL_FAR_WEIGHT := 2.0
const SIGNATURE_KINDS: Array[int] = [
	BlubberbeardSkillData.Kind.TIDAL_QUAKE,
	BlubberbeardSkillData.Kind.POWDER_SHOW,
	BlubberbeardSkillData.Kind.THUNDER_RINGS,
	BlubberbeardSkillData.Kind.THUNDER_SPIRAL,
]
## Venom pools slow Foxy, which would make the rings unfair; they wait until the pools are gone.
const THUNDER_AFTER_VENOM_SECONDS := 6.5
const PLANTED_ANCHOR_BLOCKS: Array[int] = [
	BlubberbeardSkillData.Kind.ANCHOR_SLAM,
	BlubberbeardSkillData.Kind.ANCHOR_WHIRLWIND,
	BlubberbeardSkillData.Kind.THUNDER_RINGS,
	BlubberbeardSkillData.Kind.THUNDER_SPIRAL,
]
## Keeps the fight from opening on the quake.
const OPENING_QUAKE_DELAY_SECONDS := 7.0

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

var reading := BlubberbeardPlayerReading.new()
## While the anchor stands in the sand, moves that need it wait, and so does the other big
## lightning.
var anchor_planted := false
## Geyser and barrel circles must never cross, so one waits for the other to clear.
var pattern_zones_live := false
var barrels_live := false

var _cooldowns: Dictionary[int, float] = {}
var _last_kind: int = -1
var _previous_kind: int = -1
var _signature_gap_left: float = 0.0


func tick(delta: float) -> void:
	var step := maxf(0.0, delta)
	_signature_gap_left = maxf(0.0, _signature_gap_left - step)
	for kind: int in _cooldowns.keys():
		var left: float = _cooldowns[kind] - step
		if left <= 0.0:
			_cooldowns.erase(kind)
		else:
			_cooldowns[kind] = left


func reset() -> void:
	_cooldowns.clear()
	_last_kind = -1
	_previous_kind = -1
	_signature_gap_left = 0.0
	_cooldowns[BlubberbeardSkillData.Kind.TIDAL_QUAKE] = OPENING_QUAKE_DELAY_SECONDS
	reading.reset()


func mark_used(kind: int, custom_cooldown: float = -1.0) -> void:
	_previous_kind = _last_kind
	_last_kind = kind
	if SIGNATURE_KINDS.has(kind):
		_signature_gap_left = SIGNATURE_GAP_SECONDS
	var cd := (
		custom_cooldown
		if custom_cooldown >= 0.0
		else float(DEFAULT_COOLDOWNS_SECONDS.get(kind, 3.5))
	)
	if cd > 0.0:
		_cooldowns[kind] = cd
	if kind == BlubberbeardSkillData.Kind.VENOM_SPIT:
		var thunder := BlubberbeardSkillData.Kind.THUNDER_RINGS
		_cooldowns[thunder] = maxf(get_cooldown_left(thunder), THUNDER_AFTER_VENOM_SECONDS)


func get_cooldown_left(kind: int) -> float:
	return float(_cooldowns.get(kind, 0.0))


## Cooldowns never fall back to an unavailable move. A repeat is only allowed when it is
## the sole suitable attack, so backing into a corner cannot stall the whole encounter.
func select_skill_index(
	phase: BossPhaseData,
	phase_index: int,
	player_distance: float,
	damage_size_scale: float,
	player_near_boundary: bool = false
) -> int:
	if phase == null or phase.skills.is_empty():
		return -1
	var choices: Array[int] = []
	var weights: Array[float] = []
	var repeat_index := -1
	var total_weight := 0.0
	for index in phase.skills.size():
		var candidate := phase.skills[index] as BlubberbeardSkillData
		if candidate == null:
			continue
		if (
			player_near_boundary
			and (
				candidate.kind
				in [
					BlubberbeardSkillData.Kind.SKY_DIVE,
					BlubberbeardSkillData.Kind.TIDAL_QUAKE,
				]
			)
		):
			continue
		if (
			get_cooldown_left(candidate.kind) > 0.0
			or not _is_allowed_in_phase(candidate.kind, phase_index)
		):
			continue
		var weight := _distance_weight(candidate, player_distance, damage_size_scale)
		if weight <= 0.0:
			continue
		if candidate.kind == _last_kind:
			repeat_index = index
			continue
		if candidate.kind == _previous_kind:
			weight *= RECENT_ATTACK_WEIGHT
		choices.append(index)
		weights.append(weight)
		total_weight += weight
	if choices.is_empty():
		return repeat_index
	var roll := randf() * total_weight
	for index in choices.size():
		roll -= weights[index]
		if roll <= 0.0:
			return choices[index]
	return choices.back()


func _distance_weight(move: BlubberbeardSkillData, distance: float, size_scale: float) -> float:
	var close_reach := move.radius * size_scale + MELEE_APPROACH_MARGIN_METERS
	match move.kind:
		BlubberbeardSkillData.Kind.SPIKY_INFLATION, BlubberbeardSkillData.Kind.ANCHOR_SLAM:
			return MELEE_WEIGHT if distance <= close_reach else 0.0
		BlubberbeardSkillData.Kind.ANCHOR_WHIRLWIND:
			var reach := move.whirlwind_reach_radius * size_scale + MELEE_APPROACH_MARGIN_METERS
			return WHIRLWIND_WEIGHT if distance <= reach else 0.0
		BlubberbeardSkillData.Kind.SKY_DIVE:
			return LEAP_NEAR_WEIGHT if distance <= close_reach else LEAP_FAR_WEIGHT
		BlubberbeardSkillData.Kind.POWDER_BARREL:
			return (
				BARREL_NEAR_WEIGHT
				if distance < move.barrel_min_boss_distance
				else BARREL_FAR_WEIGHT
			)
	return 1.0


func _is_allowed_in_phase(kind: int, phase_index: int) -> bool:
	# Major arena patterns get a regular attack between them and never stack with the wheel.
	if SIGNATURE_KINDS.has(kind):
		if _signature_gap_left > 0.0 or SIGNATURE_KINDS.has(_last_kind):
			return false
		if anchor_planted or pattern_zones_live or barrels_live:
			return false
	if anchor_planted and PLANTED_ANCHOR_BLOCKS.has(kind):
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
