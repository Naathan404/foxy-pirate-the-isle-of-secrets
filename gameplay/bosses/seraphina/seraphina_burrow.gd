extends RefCounted
## Mist Ambush. Seraphina digs in through one hole and strikes out of another while her tail
## still slides into the first. The body follows the route of the head, depth included, so
## every part of it passes through the same holes.

const LOCOMOTION := preload("res://gameplay/bosses/seraphina/seraphina_locomotion.gd")
const VFX := preload("res://gameplay/bosses/seraphina/seraphina_combat_vfx.gd")
const IMPACT := preload("res://gameplay/bosses/seraphina/seraphina_impact_vfx.gd")
const FEEDBACK := preload("res://gameplay/bosses/seraphina/seraphina_feedback.gd")
const BURROW_VFX := preload("res://gameplay/bosses/seraphina/seraphina_burrow_vfx.gd")

const COOLDOWN_SECONDS := 13.5
const SIGNATURE_GAP_SECONDS := 5.5

# Heights are measured from where the center of the head rests when it lies on the ground.
const GROUND_LEVEL_METERS := -0.9
const TUNNEL_HEIGHT_METERS := -2.9
const CREST_HEIGHT_METERS := 0.35
const HOLE_OPEN_HEIGHT_METERS := -0.35
const BREAKTHROUGH_HEIGHT_METERS := -1.5
const STRAIGHT_RISE_HEIGHT_METERS := 1.0
const LANDED_HEIGHT_METERS := 0.03
# A little wider than the tightest curve of the body, so the body can follow the head exactly.
const TURN_RADIUS_METERS := 3.2
const MIN_PLANAR_SHARE := 0.35

const CREST_PITCH := 0.55
const DIVE_PITCH := -1.2
const RISE_PITCH := 1.2
const LANDING_PITCH := 1.0
const LEVEL_PITCH := 0.35
const DEPTH_HOLD_GAIN := 1.2
# Ground covered while the head turns from level to its steepest rise.
const RISE_RUN_METERS := 3.05

# Ground covered before the head goes under, from the crawl and from the top of a strike.
const DIG_RUN_METERS := 4.8
const FALL_RUN_METERS := 5.5
const DIG_CLEARANCE_METERS := 3.0
const DIG_AIM_TOLERANCE := 0.12
const MAX_SEARCH_SECONDS := 0.65
# A head that still lies on her own body has to slide off it first.
const HEAD_REST_TOLERANCE_METERS := 1.6
const SEARCH_TURNS := [0.0, 0.35, -0.35, 0.7, -0.7, 1.05, -1.05, 1.4, -1.4]
const HEAD_JOINTS := 16

const DIVE_SPEED_METERS := 14.0
const ERUPT_SPEED_METERS := 14.0
const LANDING_SPEED_METERS := 9.0
const SPEED_RESPONSE := 7.5

const MIN_LOCK_METERS := 5.5
const MAX_LOCK_METERS := 8.5
const MIN_REACH_METERS := 4.8
const MAX_LOCK_ANGLE := 0.75
# How long she stays under is a surprise. A long prowl circles Foxy unseen, a quick one strikes
# while the body still arches from hole to hole. Nothing gives her away until the ring appears.
const LONG_PROWL_CHANCE := 0.45
const LONG_PROWL_MIN_SECONDS := 1.6
const LONG_PROWL_MAX_SECONDS := 2.8
const QUICK_PROWL_MIN_SECONDS := 0.3
const QUICK_PROWL_MAX_SECONDS := 0.8
const LOCK_WINDOW_SECONDS := 1.5
const PROWL_RADIUS_METERS := 7.5
const PROWL_STEER_METERS := 3.0
# The ring is the only warning, so it stays long enough to walk out of.
const LOCK_SECONDS := 1.15
const LEAD_SECONDS := 0.36
const LEAD_MAX_METERS := 3.2
# Room for the head to come down again after it strikes next to a wall.
const HOLE_WALL_MARGIN_METERS := 1.5
const HOLE_BODY_CLEARANCE_METERS := 2.0
const HOLE_BODY_STRIDE := 2
const HOLE_SHIFT_ROUNDS := 4
# The strike still has to reach the place it was aimed at.
const HOLE_MAX_SHIFT_METERS := 2.0
const HITBOX_SECONDS := 0.22
const IMPACT_FRACTION := 0.03
const VULNERABLE_SECONDS := 1.15
const SHROUD_RADIUS_METERS := 3.2
const SHROUD_SECONDS := 4.5
const ERUPT_WAVE_SECONDS := 0.3
const SIGHT_TRAIL_COLOR := Color(0.55, 1.0, 0.78, 0.72)

var head_height := 0.0

var _vfx := BURROW_VFX.new()
var _pitch := 0.0
var _speed := 0.0
var _erupts_left := 0
var _crested := false
var _search_seconds := 0.0
var _has_free_ground := false
var _hole_open := false
var _locked := false
var _target_hole := Vector3.ZERO
var _lock_distance := 1.0
var _nearest_left := INF
var _stalk_seconds := 0.0
var _prowl_seconds := 0.0
var _prowled_long := false
var _strike_seconds := 0.0
var _bending_over := false
var _fall_heading := Vector3.BACK


func begin(boss: Variant) -> void:
	boss._set_cooldown(boss.SkillKind.MIST_AMBUSH, COOLDOWN_SECONDS)
	boss._signature_gap_left = SIGNATURE_GAP_SECONDS
	_erupts_left = int(boss._skill_val(boss.SkillKind.MIST_AMBUSH, &"count", 2))
	_pitch = 0.0
	_speed = boss.velocity.length()
	_prowled_long = false
	head_height = 0.0
	VFX.spawn_shed_decoy(
		boss.get_parent(), boss, boss.global_position,
		SHROUD_RADIUS_METERS, SHROUD_SECONDS, boss._active_decoys
	)
	boss._visual_bridge.play_state(
		boss.VISUAL_BRIDGE_SCRIPT.VisualState.MIST_ERUPT, boss._move_heading
	)
	_enter_dive(boss, false)


func cancel() -> void:
	head_height = 0.0
	_pitch = 0.0


func close_holes() -> void:
	_vfx.close_all()


func tick_effects(boss: Variant, delta: float) -> void:
	_vfx.tick(boss, delta)


func tick(boss: Variant, delta: float) -> void:
	match boss._state:
		boss.State.MIST_DIVE:
			_tick_dive(boss, delta)
		boss.State.MIST_STALK:
			_tick_stalk(boss, delta)
		boss.State.MIST_ERUPT:
			_tick_erupt(boss, delta)


func _enter_dive(boss: Variant, crested: bool) -> void:
	boss._state = boss.State.MIST_DIVE
	_crested = crested
	_search_seconds = 0.0
	_hole_open = false


func _tick_dive(boss: Variant, delta: float) -> void:
	# The head lifts over the edge of the hole first, or the body would scrape along the ground.
	var goal := DIVE_PITCH
	var desired: Vector3 = boss._move_heading
	if not _crested and is_zero_approx(head_height) and _search_seconds < MAX_SEARCH_SECONDS:
		_search_seconds += delta
		goal = 0.0
		desired = _free_heading(boss, DIG_RUN_METERS)
		var lift: float = boss._visual_bridge.get_tail_head_position().y - boss._ground_y
		if (_has_free_ground and lift <= HEAD_REST_TOLERANCE_METERS
				and boss._move_heading.angle_to(desired) <= DIG_AIM_TOLERANCE):
			_search_seconds = MAX_SEARCH_SECONDS
	elif not _crested:
		goal = CREST_PITCH
		_crested = head_height >= CREST_HEIGHT_METERS
	elif head_height - TUNNEL_HEIGHT_METERS <= TURN_RADIUS_METERS * (1.0 - cos(_pitch)):
		goal = 0.0
	_advance(boss, goal, desired, DIVE_SPEED_METERS, delta)
	if _crested and not _hole_open and _pitch < 0.0 and head_height <= HOLE_OPEN_HEIGHT_METERS:
		_hole_open = true
		boss._set_airborne_collision(true)
		# The head is under, but the rest of the body can still be hit and still blocks the way.
		boss._visual_bridge.set_tail_colliders_enabled(true)
		var run := (head_height - GROUND_LEVEL_METERS) / tan(minf(_pitch, -LEVEL_PITCH))
		var hole: Vector3 = boss.global_position - boss._move_heading * run
		_vfx.open_hole(boss, hole)
		FEEDBACK.play_mist_dive(boss, hole)
	if _hole_open and is_zero_approx(goal) and _pitch > -LEVEL_PITCH:
		boss._state = boss.State.MIST_STALK
		_locked = false
		_stalk_seconds = 0.0
		_prowl_seconds = _pick_prowl_seconds()


func _tick_stalk(boss: Variant, delta: float) -> void:
	_stalk_seconds += delta
	var speed := float(boss._skill_val(boss.SkillKind.MIST_AMBUSH, &"speed_meters", 15.5))
	if not _locked:
		var lead: Vector3 = boss._pressure.lead_offset(LEAD_SECONDS, LEAD_MAX_METERS)
		var aim := _inside_arena(boss._target_position() + lead)
		var offset := aim - (boss.global_position as Vector3)
		offset.y = 0.0
		_try_lock(boss, aim, offset)
		var desired := offset
		if _stalk_seconds < _prowl_seconds:
			desired = _prowl_heading(boss, offset)
		elif offset.length() < MIN_LOCK_METERS:
			# Foxy is inside the turning circle. Move away first, then come back.
			desired = boss._move_heading
		_advance(boss, _depth_pitch(), desired, speed, delta)
		_show_sight_trail(boss, offset)
		return
	var to_hole: Vector3 = _target_hole - boss.global_position
	to_hole.y = 0.0
	var left := to_hole.length()
	# Rise as well when the head passes beside the spot, or it would circle around it forever.
	var rising := (
		left <= RISE_RUN_METERS or _pitch > LEVEL_PITCH or left > _nearest_left + 0.1
	)
	_nearest_left = minf(_nearest_left, left)
	var goal := RISE_PITCH if rising else _depth_pitch()
	_advance(
		boss, goal, boss._move_heading if rising else to_hole,
		minf(speed, _lock_distance / LOCK_SECONDS), delta, not rising
	)
	var reach := float(boss._skill_val(boss.SkillKind.MIST_AMBUSH, &"reach_meters", 2.4))
	boss._telegraph.show_surge_ring(
		_target_hole, reach, 1.0 - left / _lock_distance, VFX.warning(boss.phase_index)
	)
	if head_height >= BREAKTHROUGH_HEIGHT_METERS and rising:
		_break_through(boss, reach)


func _pick_prowl_seconds() -> float:
	# One long prowl per ambush, or the fight would stand still for too long.
	if not _prowled_long and randf() < LONG_PROWL_CHANCE:
		_prowled_long = true
		return randf_range(LONG_PROWL_MIN_SECONDS, LONG_PROWL_MAX_SECONDS)
	return randf_range(QUICK_PROWL_MIN_SECONDS, QUICK_PROWL_MAX_SECONDS)


func _prowl_heading(boss: Variant, offset: Vector3) -> Vector3:
	## Circles Foxy in the direction she is already going.
	var inward := offset.normalized()
	var around := inward.cross(Vector3.UP)
	if around.dot(boss._move_heading) < 0.0:
		around = -around
	var pull := clampf((offset.length() - PROWL_RADIUS_METERS) / PROWL_STEER_METERS, -1.0, 1.0)
	return (around + inward * pull).normalized()


func _try_lock(boss: Variant, aim: Vector3, offset: Vector3) -> void:
	var distance := offset.length()
	var ahead: Vector3 = boss._move_heading
	var in_line := (
		distance >= MIN_LOCK_METERS and distance <= MAX_LOCK_METERS
		and ahead.angle_to(offset) <= MAX_LOCK_ANGLE
	)
	var spot := _clear_of_body(boss, aim) if in_line else aim
	var way := spot - (boss.global_position as Vector3)
	way.y = 0.0
	var reachable := (
		in_line and way.length() >= MIN_REACH_METERS and ahead.angle_to(way) <= MAX_LOCK_ANGLE
	)
	if not (reachable and _stalk_seconds >= _prowl_seconds):
		if _stalk_seconds < _prowl_seconds + LOCK_WINDOW_SECONDS:
			return
		# Foxy kept out of the way for too long, so she comes up for air straight ahead.
		spot = _inside_arena(boss.global_position + ahead * MIN_LOCK_METERS)
	_locked = true
	_nearest_left = INF
	_target_hole = spot
	_target_hole.y = boss._ground_y
	_lock_distance = maxf(1.0, LOCOMOTION.planar_distance(boss.global_position, _target_hole))
	FEEDBACK.play_mist_lock(boss, _target_hole)


func _free_heading(boss: Variant, run: float) -> Vector3:
	## The straightest way ahead that does not lead down through her own body.
	var body: Array[Vector3] = boss._visual_bridge.body_attack_cmd(&"body")
	var best: Vector3 = boss._move_heading
	var best_gap := 0.0
	for turn: float in SEARCH_TURNS:
		var heading: Vector3 = boss._move_heading.rotated(Vector3.UP, turn)
		var spot: Vector3 = boss.global_position + heading * run
		if not spot.is_equal_approx(_inside_arena(spot)):
			continue
		var gap := INF
		for i: int in range(HEAD_JOINTS, body.size(), HOLE_BODY_STRIDE):
			if body[i].y > boss._ground_y:
				gap = minf(gap, LOCOMOTION.planar_distance(spot, body[i]))
		if gap >= DIG_CLEARANCE_METERS:
			_has_free_ground = true
			return heading
		if gap > best_gap:
			best_gap = gap
			best = heading
	_has_free_ground = false
	return best


func _clear_of_body(boss: Variant, aim: Vector3) -> Vector3:
	## Her own body may lie next to Foxy. The hole moves over so she does not come up through it.
	var spot := aim
	var body: Array[Vector3] = boss._visual_bridge.body_attack_cmd(&"body")
	for _round: int in range(HOLE_SHIFT_ROUNDS):
		var nearest := HOLE_BODY_CLEARANCE_METERS
		var away := Vector3.ZERO
		for i: int in range(0, body.size(), HOLE_BODY_STRIDE):
			var offset := Vector3(spot.x - body[i].x, 0.0, spot.z - body[i].z)
			if body[i].y > boss._ground_y and offset.length() < nearest:
				nearest = offset.length()
				away = offset
		if away.is_zero_approx():
			break
		spot = _inside_arena(spot + away.normalized() * (HOLE_BODY_CLEARANCE_METERS - nearest + 0.1))
	return spot if spot.distance_to(aim) <= HOLE_MAX_SHIFT_METERS else aim


func _break_through(boss: Variant, reach: float) -> void:
	boss._telegraph.clear_all()
	boss._state = boss.State.MIST_ERUPT
	_strike_seconds = 0.0
	_bending_over = false
	var run := (GROUND_LEVEL_METERS - head_height) / tan(maxf(_pitch, LEVEL_PITCH))
	_vfx.open_hole(boss, boss.global_position + boss._move_heading * run)
	var damage := float(boss._skill_val(boss.SkillKind.MIST_AMBUSH, &"damage", 2.5))
	boss._set_airborne_collision(false)
	boss._activate_hitbox(
		damage, DamageContext.POISON_CONTACT_TAG, reach,
		_target_hole - boss.global_position, 1.2, true
	)
	VFX.spawn_slam_impact(boss.get_parent(), _target_hole, Vector3.UP)
	IMPACT.body_slam(boss.get_parent(), _target_hole, reach, VFX.warning(boss.phase_index))
	boss._visual_bridge.body_attack_cmd(&"impact", [IMPACT_FRACTION])
	boss._emit_wave(_target_hole, reach * 0.4, reach, ERUPT_WAVE_SECONDS, 0.0)
	FEEDBACK.play_mist_erupt(boss, _target_hole, boss.phase_index)


func _tick_erupt(boss: Variant, delta: float) -> void:
	_strike_seconds += delta
	if _strike_seconds >= HITBOX_SECONDS:
		boss._end_hitbox()
	if not _bending_over and head_height >= STRAIGHT_RISE_HEIGHT_METERS:
		_bending_over = true
		_fall_heading = _free_heading(boss, FALL_RUN_METERS)
	var goal := RISE_PITCH
	var speed := ERUPT_SPEED_METERS
	if _bending_over and _erupts_left > 1:
		goal = DIVE_PITCH
		if _pitch < 0.0:
			_erupts_left -= 1
			boss._end_hitbox()
			_enter_dive(boss, true)
	elif _bending_over:
		# Flatten out just in time to touch down along the ground.
		var slope := acos(1.0 - clampf(head_height / TURN_RADIUS_METERS, 0.0, 1.0))
		goal = -minf(LANDING_PITCH, slope)
		speed = LANDING_SPEED_METERS
	_advance(boss, goal, _fall_heading if _bending_over else boss._move_heading, speed, delta)
	if _bending_over and _pitch <= 0.0 and head_height <= LANDED_HEIGHT_METERS:
		_land(boss)


func _land(boss: Variant) -> void:
	boss._end_hitbox()
	head_height = 0.0
	_pitch = 0.0
	_erupts_left = 0
	boss._orbit_sign = -boss._orbit_sign
	if boss.phase_index >= 2:
		boss._enter_vulnerable_window(VULNERABLE_SECONDS)
	else:
		boss._enter_idle_state(
			true, float(boss._skill_val(boss.SkillKind.MIST_AMBUSH, &"recovery", 0.75))
		)


func _advance(
	boss: Variant, goal_pitch: float, desired: Vector3, speed: float, delta: float,
	avoid_walls: bool = true
) -> void:
	_speed = lerpf(_speed, speed, 1.0 - exp(-SPEED_RESPONSE * delta))
	_pitch = move_toward(_pitch, goal_pitch, _speed / TURN_RADIUS_METERS * delta)
	var share := cos(_pitch)
	var heading := desired
	if avoid_walls:
		heading = LOCOMOTION.steer_inside_arena(
			boss.global_position, boss._move_heading, desired, TURN_RADIUS_METERS
		)
	# A steep neck turns to another side with little bending.
	var turn_rate := _speed / (TURN_RADIUS_METERS * maxf(share, MIN_PLANAR_SHARE))
	boss._move_heading = LOCOMOTION.steer_heading(boss._move_heading, heading, turn_rate, delta)
	boss._move_planar(boss._move_heading * (_speed * share), delta)
	head_height += sin(_pitch) * _speed * delta


func _depth_pitch() -> float:
	return clampf(
		(TUNNEL_HEIGHT_METERS - head_height) * DEPTH_HOLD_GAIN, -LEVEL_PITCH, LEVEL_PITCH
	)


func _inside_arena(point: Vector3) -> Vector3:
	return Vector3(
		clampf(point.x, LOCOMOTION.ARENA_MIN_X + HOLE_WALL_MARGIN_METERS,
			LOCOMOTION.ARENA_MAX_X - HOLE_WALL_MARGIN_METERS),
		point.y,
		clampf(point.z, LOCOMOTION.ARENA_MIN_Z + HOLE_WALL_MARGIN_METERS,
			LOCOMOTION.ARENA_MAX_Z - HOLE_WALL_MARGIN_METERS)
	)


func _show_sight_trail(boss: Variant, offset: Vector3) -> void:
	if not (boss.target is Player and boss.target.has_mist_vision()):
		boss._telegraph.clear_all()
		return
	var directions: Array[Vector3] = [offset.normalized()]
	boss._telegraph.show_bolt_lines(
		boss.global_position, directions, offset.length(), SIGHT_TRAIL_COLOR, false
	)
