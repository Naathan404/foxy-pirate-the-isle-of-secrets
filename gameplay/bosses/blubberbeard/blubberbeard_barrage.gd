class_name BlubberbeardBarrage
extends RefCounted
## Powder Barrel Barrage: waves of lobbed barrels, each with its warning shown from the moment
## the throw is prepared. Driven by the boss while it winds up the skill.

const HAZARD = preload("res://gameplay/bosses/blubberbeard/boss_hazard.gd")
const MAX_BARRELS := 8
const MIN_STEP_SECONDS := 0.25
const DEFAULT_STEP_SECONDS := 0.56
const GROUND_LIFT_METERS := 0.08
## From phase two the tracking waves aim this far ahead of Foxy's movement.
const LEAD_SECONDS := 0.45

var pending_hazards: Array[Node3D] = []
var wave_queue: Array[int] = []
var used_spots: Array[Vector3] = []
var released: bool = false
var step_duration: float = DEFAULT_STEP_SECONDS

var _boss: BlubberbeardBoss
var _wave_index: int = 0
var _step_elapsed: float = 0.0
var _gap_remaining: float = 0.0


func setup(owner_boss: BlubberbeardBoss) -> void:
	_boss = owner_boss


func begin() -> void:
	clear_pending()
	used_spots.clear()
	_gap_remaining = 0.0
	_wave_index = 0
	wave_queue = _build_wave_queue()
	_start_next_wave()


func update(delta: float) -> void:
	if _gap_remaining > 0.0:
		_gap_remaining = maxf(0.0, _gap_remaining - delta)
		if _gap_remaining <= 0.0:
			_start_next_wave()
		return
	var visual := _boss.visual
	var skill := _boss.skill
	_step_elapsed += delta
	visual.windup_progress = clampf(_step_elapsed / maxf(0.05, step_duration), 0.0, 1.0)
	if not released and visual.windup_progress >= visual.THROW_RELEASE_PROGRESS:
		_release_pending()
	if _step_elapsed < step_duration:
		return
	_wave_index += 1
	if _wave_index >= wave_queue.size():
		_boss.finish_attack()
		return
	var gap_min := minf(skill.barrel_throw_gap_min, skill.barrel_throw_gap_max)
	var gap_max := maxf(skill.barrel_throw_gap_min, skill.barrel_throw_gap_max)
	_gap_remaining = randf_range(gap_min, gap_max)
	visual.begin_recovery(BlubberbeardSkillData.Kind.POWDER_BARREL)
	if _gap_remaining <= 0.0:
		_start_next_wave()


func roll_throw_count() -> int:
	var skill := _boss.skill
	if skill == null:
		return 1
	if not skill.randomize_barrel_throws:
		return clampi(skill.barrel_throw_count, 1, MAX_BARRELS)
	var low := mini(skill.barrel_throw_min, skill.barrel_throw_max)
	var high := maxi(skill.barrel_throw_min, skill.barrel_throw_max)
	return randi_range(clampi(low, 1, MAX_BARRELS), clampi(high, 1, MAX_BARRELS))


## `fuse_seconds` and `radius_meters` of 0 keep the running skill's own values.
func spawn_barrel(
	at: Vector3,
	hold_until_release: bool = false,
	fuse_seconds: float = 0.0,
	radius_meters: float = 0.0
) -> Node3D:
	var skill := _boss.skill
	if not is_instance_valid(_boss.get_parent()) or skill == null:
		return null
	var hazard := HAZARD.new()
	hazard.source = _boss
	hazard.damage = skill.damage
	var own_radius := skill.radius * _boss.boss_size_scale
	hazard.radius = radius_meters if radius_meters > 0.0 else own_radius
	hazard.remaining = fuse_seconds if fuse_seconds > 0.0 else maxf(0.55, skill.windup)
	hazard.detonated.connect(_boss.on_barrel_detonated.bind(hazard, hazard.radius))
	_boss.get_parent().add_child(hazard)
	hazard.global_position = Vector3(at.x, _boss.get_ground_y() + GROUND_LIFT_METERS, at.z)
	if hold_until_release:
		hazard.hold_barrel_for_throw()
	else:
		hazard.animate_barrel(_boss.global_position + Vector3.UP * 0.6)
	return hazard


func has_live_barrels() -> bool:
	for node: Node in _boss.get_tree().get_nodes_in_group(HAZARD.BARREL_GROUP):
		if not node.is_queued_for_deletion() and not bool(node.get("exploded")):
			return true
	return false


func clear_pending() -> void:
	for barrel in pending_hazards:
		if is_instance_valid(barrel):
			barrel.queue_free()
	pending_hazards.clear()


func _build_wave_queue() -> Array[int]:
	var skill := _boss.skill
	if skill != null and skill.barrel_escalating_burst:
		var low := mini(skill.barrel_final_burst_min, skill.barrel_final_burst_max)
		var high := maxi(skill.barrel_final_burst_min, skill.barrel_final_burst_max)
		return [1, 2, randi_range(clampi(low, 1, MAX_BARRELS), clampi(high, 1, MAX_BARRELS))]
	var queue: Array[int] = []
	for _i in roll_throw_count():
		queue.append(1)
	return queue


func _start_next_wave() -> void:
	if not is_instance_valid(_boss.target) or _wave_index >= wave_queue.size():
		_boss.finish_attack()
		return
	clear_pending()
	var spots := _pick_wave_spots(wave_queue[_wave_index])
	used_spots.append_array(spots)
	_boss.face_point(spots[0])
	released = false
	_step_elapsed = 0.0
	var skill := _boss.skill
	step_duration = maxf(
		MIN_STEP_SECONDS, skill.barrel_throw_duration if skill != null else DEFAULT_STEP_SECONDS
	)
	_boss.visual.begin_windup(BlubberbeardSkillData.Kind.POWDER_BARREL)
	_boss.play_voice(1.15 + float(_wave_index) * 0.08)
	for spot in spots:
		var barrel := spawn_barrel(spot, true)
		if is_instance_valid(barrel):
			pending_hazards.append(barrel)


func _pick_wave_spots(count: int) -> Array[Vector3]:
	if not is_instance_valid(_boss.target):
		return [_boss.global_position]
	var skill := _boss.skill
	var track_player := (
		_wave_index <= 1 if (skill == null or skill.barrel_escalating_burst) else _wave_index == 0
	)
	var radius := (skill.radius if skill != null else 2.5) * _boss.boss_size_scale
	var spread_min := maxf(0.8, skill.barrel_spread_min_radius if skill != null else 2.0)
	var spread_max := maxf(
		spread_min + 0.4, skill.barrel_spread_max_radius if skill != null else 4.6
	)
	var boss_gap := maxf(0.0, skill.barrel_min_boss_distance if skill != null else 4.0)
	var aim := _boss.target.global_position
	if track_player:
		aim += _boss.predicted_lead(LEAD_SECONDS)
	return HAZARD.pick_wave_spots(
		_boss,
		aim,
		_boss.get_ground_y(),
		count,
		radius,
		spread_min,
		spread_max,
		boss_gap,
		track_player
	)


func _release_pending() -> void:
	released = true
	var hand := _boss.visual.get_barrel_release_world_position()
	for barrel in pending_hazards:
		if is_instance_valid(barrel):
			barrel.release_barrel_from(hand)
	pending_hazards.clear()
	_boss.visual.impact(0.14, 0.14)
	_boss.feedback.emit_skill_cue(&"barrel_launch", hand)
