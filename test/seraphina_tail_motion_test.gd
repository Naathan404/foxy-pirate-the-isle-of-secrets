extends SceneTree
## Exercises geometry and the normal combat state transitions of the live boss scene.

const BOSS_SCENE := preload("res://gameplay/bosses/seraphina/seraphina.tscn")
const LOCOMOTION := preload("res://gameplay/bosses/seraphina/seraphina_locomotion.gd")
const STEP := 1.0 / 60.0
const MAX_BEND := 0.225
# The body turns a little tighter at the edge of a hole.
const MAX_TUNNEL_BEND := 0.27
const LENGTH_TOLERANCE := 0.001
const MAX_TRANSITION_MOVEMENT := 1.4
# The cracking tip is the fastest thing in the fight. Damage checks sample between its frames.
const MAX_WHIP_TIP_MOVEMENT := 3.4
# The body drops from above the screen, so its fall is faster than any crawl.
const MAX_FALL_MOVEMENT := 2.0
const WHIP_STILL_JOINTS := 80
const WHIP_STILL_TOLERANCE := 0.02
const NECK_JOINTS := 46
# The resting head sits at 1.26 m, breathes 0.11 m and may lift 0.25 m over its own body.
const MAX_LOWERED_NECK_HEIGHT := 1.65
const MIN_ERUPT_HEAD_HEIGHT := 3.0
const MAX_HOLE_DISTANCE := 1.4
const MIN_LUNGE_DRAW_BACK := 1.0
const ARENA_OVERHANG := 1.0
const GROUND_TOLERANCE := 0.03
const MAX_GROUND_TRAVEL_LIFT := 0.70
const CROSSING_RAMP_JOINTS := 22
const CROSSING_SKIP_JOINTS := 12
const TAPER_START_JOINT := 80
# Out of a body thickness of 1.72 m. The rest may press in where a crossing starts or ends.
const MIN_CROSSING_DISTANCE := 1.2
const MAX_TRAVEL_SIDE_WHIP_SPEED := 1.25
const START := Vector3(5.0, 0.3, -5.0)
const TARGET := Vector3(1.0, 0.3, -3.0)
const MAX_COMBAT_FRAMES := 1500
const MAX_UNCOIL_FRAMES := 420
# The body in the air is laid out by its own solver, which differs a little at the tip.
const LANDED_SHAPE_TOLERANCE := 0.08
const PARKED_COIL_TOLERANCE := 0.12

var _holes: Array[Vector3] = []
var _failures := PackedStringArray()
var _max_bend := 0.0
var _max_length_error := 0.0
var _max_frame_shift := 0.0
var _lowest_center := INF


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(42)
	# "-- 1", "-- 2", "-- 3" or "-- misc" runs one part, so the parts can run side by side.
	var parts := OS.get_cmdline_user_args()
	if parts.is_empty() or "misc" in parts:
		await _check_shared_motion()
	for phase: int in range(3):
		if not parts.is_empty() and str(phase + 1) not in parts:
			continue
		var data := preload("res://data/bosses/seraphina_data.tres") as BossData
		for entry: BossSkillData in data.phases[phase].skills:
			var skill := entry as SeraphinaSkillData
			await _check_boss(SeraphinaBoss.SkillKind.find_key(skill.kind), skill.kind, phase)
	print("Spine extrema: bend %.4f rad, link error %.5f m, frame motion %.3f m, center %.3f m"
		% [_max_bend, _max_length_error, _max_frame_shift, _lowest_center])
	if _failures.is_empty():
		print("PASS: Seraphina geometry and combat transitions")
	else:
		for message: String in _failures:
			push_error(message)
	quit(0 if _failures.is_empty() else 1)


func _check_shared_motion() -> void:
	_check_lateral_force()
	_check_route_outside_arena()
	_check_trail_tracking()
	_check_opening_coil()
	_check_patrol_and_leap_entry()
	_check_slither_inertia_and_rhythm()
	_check_coil_landing()
	_check_room_scene_loads()
	await _check_coil_guard_damage()
	await _check_body_hit_and_constrict()
	await _check_boss("DESPERATE_EMBRACE", -1, 2)
	await _check_interrupt()


func _check_lateral_force() -> void:
	var tail := SeraphinaTailChain.new()
	root.add_child(tail)
	var anchor := Vector3(8.0, START.y, 0.0)
	tail.reset_chain(anchor, Vector3.BACK)
	tail.set_mode(SeraphinaTailChain.TailMode.SLITHER, Vector3.BACK, 0.0)
	# Move far enough to lay a fresh trail under the body section used by this test.
	for frame: int in range(1, 251):
		var angle := float(frame) * STEP
		var next := Vector3(cos(angle) * 8.0, START.y, sin(angle) * 8.0)
		tail.update_chain(next, (next - anchor) / STEP, 0.0, STEP)
		anchor = next
	var before := tail.get_segment_world_positions()
	var side := (before[66] - before[64]).cross(Vector3.UP).normalized()
	tail.push_sideways(before[65], side * 1.2)
	tail.update_chain(anchor, Vector3.ZERO, 0.0, STEP)
	var after := tail.get_segment_world_positions()
	_check(after[0].distance_to(before[0]) < 0.05, "lateral force should leave the head attached")
	_check((after[65] - before[65]).dot(side) > 0.20,
		"the nearby body should yield to lateral force")
	_check_geometry(tail, "lateral force", START.y)
	tail.free()


func _check_route_outside_arena() -> void:
	# A swing can end past the corner of the arena. The tail must slide back in, lying down.
	var tail := SeraphinaTailChain.new()
	root.add_child(tail)
	var corner := Vector3(LOCOMOTION.ARENA_MAX_X - 4.0, START.y, LOCOMOTION.ARENA_MAX_Z - 4.0)
	var inward := Vector3(-1.0, 0.0, -1.0).normalized()
	tail.set_mode(SeraphinaTailChain.TailMode.SLITHER, inward, 0.0)
	tail.reset_chain(corner, inward)
	var route := PackedVector3Array()
	for i: int in range(SeraphinaTailChain.GUIDE_COUNT):
		route.append(corner - inward * SeraphinaTailChain.SEGMENT_SPACING_METERS * float(i))
	var stack := PackedFloat32Array()
	stack.resize(route.size())
	tail._seed_trail(route, stack, corner)
	tail._points = route.slice(0, SeraphinaTailChain.SEGMENT_COUNT)
	# The swing also leaves the tip in the air.
	for i: int in range(route.size()):
		route[i].y += 0.01 * float(i)
	tail._entry_guide = route
	tail._pose_blend_left = SeraphinaTailChain.POSE_BLEND_SECONDS
	tail._blend_height_only = true
	var highest := 0.0
	for frame: int in range(1, 121):
		tail.update_chain(corner + inward * 4.0 * STEP * float(frame), inward * 4.0, 0.0, STEP)
		for point: Vector3 in tail.get_segment_world_positions():
			highest = maxf(highest, point.y)
	_check(highest < START.y + 2.5, "tail outside the arena rose to %.1f m" % highest)
	tail.free()


func _check_trail_tracking() -> void:
	var tail := SeraphinaTailChain.new()
	root.add_child(tail)
	var anchor := Vector3(0.0, START.y, -4.5)
	var speed := 10.0
	var angle := PI * 0.5
	tail.set_mode(SeraphinaTailChain.TailMode.SLITHER, Vector3.RIGHT, 0.0)
	tail.reset_chain(anchor, Vector3.RIGHT)
	var previous := tail.get_segment_world_positions()
	var max_side_whip := 0.0
	for frame: int in range(1, 241):
		angle += (speed / 4.2 + sin(float(frame) * STEP * 2.2) * 0.5) * STEP
		var dir := Vector3(sin(angle), 0.0, cos(angle))
		var vel := dir * speed
		var next := anchor + vel * STEP
		tail.set_mode(SeraphinaTailChain.TailMode.SLITHER, dir, 0.0)
		tail.update_chain(next, vel, 0.0, STEP)
		anchor = next
		var cur := tail.get_segment_world_positions()
		_check_transition(previous, cur, "trail tracking")
		if not tail.uncoiling:
			_check_ground_travel_ceiling(cur, START.y, "trail tracking")
		if frame > 45:
			var travel_m := float(frame) * STEP * speed - 2.5
			var live_limit := int(travel_m / SeraphinaTailChain.SEGMENT_SPACING_METERS)
			var end_i := mini(mini(101, cur.size() - 1), live_limit)
			for i: int in range(6, end_i):
				var tan := previous[i - 1] - previous[i + 1]
				var tan_xz := Vector2(tan.x, tan.z)
				if tan_xz.length_squared() < 0.0001:
					continue
				var side_xz := Vector2(-tan_xz.y, tan_xz.x).normalized()
				var mv_xz := Vector2(cur[i].x - previous[i].x, cur[i].z - previous[i].z)
				max_side_whip = maxf(max_side_whip, absf(mv_xz.dot(side_xz)) / STEP)
		previous = cur
	var pts := tail.get_segment_world_positions()
	var trail: PackedVector3Array = tail._spine._trail
	var max_dev := 0.0
	for i: int in range(1, mini(90, pts.size())):
		var best := INF
		for sample: Vector3 in trail:
			var d := Vector2(pts[i].x - sample.x, pts[i].z - sample.z).length()
			if d < best:
				best = d
		max_dev = maxf(max_dev, best)
	_check(max_dev <= 0.30,
		"tail deviated %.3f m from head trail (limit 0.30 m)" % max_dev)
	_check(max_side_whip <= MAX_TRAVEL_SIDE_WHIP_SPEED,
		"tail whipped sideways %.2f m/s while moving (limit %.2f m/s)"
		% [max_side_whip, MAX_TRAVEL_SIDE_WHIP_SPEED])
	_check_geometry(tail, "trail tracking", START.y)

	# Let vertical crossing lift settle (0.25s), then assert calm until 1.75s (< 2.2s delay).
	for _frame: int in range(15):
		tail.update_chain(anchor, Vector3.ZERO, 0.0, STEP)
	var stopped_start := tail.get_segment_world_positions()
	for _frame: int in range(90):
		tail.update_chain(anchor, Vector3.ZERO, 0.0, STEP)
	var after_short_stop := tail.get_segment_world_positions()
	var short_shift := 0.0
	for i: int in range(1, after_short_stop.size()):
		var a := Vector2(stopped_start[i].x, stopped_start[i].z)
		var b := Vector2(after_short_stop[i].x, after_short_stop[i].z)
		short_shift = maxf(short_shift, a.distance_to(b))
	_check(short_shift <= 0.025,
		"tail wagged %.3f m during short 0.25-1.75s stop (limit 0.025 m)" % short_shift)
	var long_start := after_short_stop
	var long_shift := 0.0
	for _frame: int in range(150):
		tail.update_chain(anchor, Vector3.ZERO, 0.0, STEP)
		var cur := tail.get_segment_world_positions()
		_check_ground_travel_ceiling(cur, START.y, "long idle sway")
		for i: int in range(1, cur.size()):
			var a := Vector2(long_start[i].x, long_start[i].z)
			var b := Vector2(cur[i].x, cur[i].z)
			long_shift = maxf(long_shift, a.distance_to(b))
	_check(long_shift > 0.005,
		"tail should gently sway after prolonged stillness (moved %.4f m)" % long_shift)
	tail.free()


func _check_slither_inertia_and_rhythm() -> void:
	var first_vel := LOCOMOTION.apply_velocity_inertia(
		Vector3.ZERO, Vector3(0.0, 0.0, 10.0), Vector3.BACK, STEP
	)
	_check(first_vel.length() < 4.0,
		"inertia must ramp smoothly from rest (frame 1 got %.2f m/s)" % first_vel.length())
	var vel := Vector3.ZERO
	for _i: int in range(60):
		vel = LOCOMOTION.apply_velocity_inertia(vel, Vector3(0.0, 0.0, 10.0), Vector3.BACK, STEP)
	_check(vel.length() > 8.5,
		"inertia must reach near target speed within 1s (got %.2f m/s)" % vel.length())
	var straight := LOCOMOTION.apply_velocity_inertia(
		Vector3(0.0, 0.0, 10.0), Vector3(0.0, 0.0, 10.0), Vector3.BACK, STEP
	)
	var corner := LOCOMOTION.apply_velocity_inertia(
		Vector3(0.0, 0.0, 10.0), Vector3(10.0, 0.0, 0.0), Vector3.BACK, STEP
	)
	_check(corner.length() < straight.length(),
		"90-deg turn must decelerate relative to straight travel")
	var rhythm_state: Dictionary = {}
	var min_wave := INF
	var max_wave := -INF
	var min_scale := INF
	var max_scale := -INF
	for _i: int in range(240):
		var out := LOCOMOTION.step_slither_rhythm(rhythm_state, STEP)
		var w := float(out["wave"])
		var s := float(out["speed_scale"])
		min_wave = minf(min_wave, w)
		max_wave = maxf(max_wave, w)
		min_scale = minf(min_scale, s)
		max_scale = maxf(max_scale, s)
	_check(min_wave < -0.05 and max_wave > 0.05,
		"randomized rhythm must undulate both sides (%.3f..%.3f)" % [min_wave, max_wave])
	_check(max_scale - min_scale > 0.15,
		"randomized rhythm must vary speed smoothly (span %.3f)" % (max_scale - min_scale))


func _check_patrol_and_leap_entry() -> void:
	var pos := Vector3(9.4, START.y, 0.0)
	var out := LOCOMOTION.compute_perimeter_patrol_velocity(pos, 0, 0.0, 1.0)
	var half_wave := PI / LOCOMOTION.PATROL_WEAVE_RADIANS_PER_SECOND
	var inward := LOCOMOTION.compute_perimeter_patrol_velocity(pos, 0, half_wave, 1.0)
	var out_radial := Vector3(pos.x, 0.0, -LOCOMOTION.PATROL_FOCUS_DRIFT_METERS).normalized()
	var drift_angle := half_wave * LOCOMOTION.PATROL_FOCUS_DRIFT_RADIANS_PER_SECOND
	var drift := Vector3(sin(drift_angle), 0.0, cos(drift_angle))
	var in_radial := (Vector3(pos.x, 0.0, 0.0)
		- drift * LOCOMOTION.PATROL_FOCUS_DRIFT_METERS).normalized()
	_check(out.dot(out_radial) > 1.0 and inward.dot(in_radial) < -1.0,
		"patrol should weave both ways along the orbit")
	var speed := out.length()
	var duration := LOCOMOTION.leap_coil_duration(0)
	var at := pos
	for frame: int in range(1, 18):
		var entry := LOCOMOTION.leap_coil_velocity(
			pos, out.normalized(), out, at, duration - STEP * frame, duration, STEP
		)
		_check(entry.length() >= speed - LENGTH_TOLERANCE, "the coil lost speed while entering")
		if frame == 1:
			_check(entry.dot(out.normalized()) > speed * 0.9, "the coil turned at its first frame")
		at += entry * STEP


func _check_opening_coil() -> void:
	var tail := SeraphinaTailChain.new()
	root.add_child(tail)
	tail.set_mode(SeraphinaTailChain.TailMode.COILED_THRONE, Vector3.BACK, 0.0)
	tail.reset_chain(START, Vector3.BACK)
	var first := tail.get_segment_world_positions()
	for _frame: int in range(90):
		tail.set_mode(SeraphinaTailChain.TailMode.COILED_THRONE, Vector3.LEFT, 0.0)
		tail.update_chain(START, Vector3.ZERO, 0.0, STEP)
	var posed := tail.get_segment_world_positions()
	for i: int in range(first.size()):
		_check(first[i].distance_to(posed[i]) < 0.02, "the opening coil drifted while idle")
	_check_coil_tip(posed, "opening coil")
	_check_geometry(tail, "opening coil", START.y)
	for _frame: int in range(90):
		tail.set_mode(SeraphinaTailChain.TailMode.REST, Vector3.BACK, 0.0)
		tail.update_chain(START, Vector3.ZERO, 0.0, STEP)
	var parked := tail.get_segment_world_positions()
	for i: int in range(NECK_JOINTS, posed.size()):
		_check(absf(parked[i].y - posed[i].y) < PARKED_COIL_TOLERANCE,
			"the rings sank although the tail never left the coil")
	tail.set_mode(SeraphinaTailChain.TailMode.COILED_THRONE, Vector3.BACK, 0.0)
	tail.reset_chain(START, Vector3.BACK)
	var ground_anchor := START + Vector3.RIGHT * 4.0
	tail.set_spring_anchors(START, ground_anchor, Vector3.BACK)
	tail.set_mode(SeraphinaTailChain.TailMode.SPRING_AIRBORNE, Vector3.BACK, 1.0)
	tail.update_chain(ground_anchor, Vector3.ZERO, 0.0, 0.0)
	var descent := tail.get_segment_world_positions()
	for i: int in range(posed.size()):
		var opening_offset := posed[i] - posed[0]
		_check(opening_offset.distance_to(descent[i] - descent[0]) < LANDED_SHAPE_TOLERANCE,
			"the opening coil and the end of the descent should have the same shape")
	tail.free()


func _check_coil_tip(points: PackedVector3Array, label: String) -> void:
	var last_link := points[-1] - points[-2]
	var earlier_link := points[-11] - points[-12]
	_check(last_link.angle_to(earlier_link) > 0.40, label + " ended with a straight tip")


func _check_boss(label: String, kind: int, phase: int) -> void:
	var arena := Node3D.new()
	root.add_child(arena)
	var player := Node3D.new()
	arena.add_child(player)
	player.position = TARGET
	var boss := BOSS_SCENE.instantiate() as SeraphinaBoss
	boss.position = START if phase != 1 else Vector3(-8.0, 0.3, 8.0)
	if phase == 1:
		player.position = Vector3(-4.0, 0.3, 6.0)
	arena.add_child(boss)
	boss.start_fight(player)
	boss.set_physics_process(false)
	boss.phase_index = phase
	boss.get_visual_bridge().set_phase_visual(phase)
	var tail := boss.get_visual_bridge().get_node_or_null(^"TailChain") as SeraphinaTailChain
	if tail == null:
		_failures.append(label + " could not instantiate the tail")
		arena.free()
		return
	var previous := tail.get_segment_world_positions()
	for frame: int in range(MAX_UNCOIL_FRAMES):
		# Even an overdue skill has to wait until the coil is loose.
		boss._state_remaining_seconds = 0.0 if tail.body_tied_up else 1.0
		boss._on_fight_tick(STEP)
		if frame == 0:
			_check(boss.velocity.length() < 2.5, "the boss rushed out of its opening coil")
		_check(boss.get_current_state_name() == "PATROL", "a skill started inside a tight coil")
		_check_geometry(tail, "opening", boss.position.y)
		_check_transition(previous, tail.get_segment_world_positions(), "opening")
		previous = tail.get_segment_world_positions()
		if not tail.body_tied_up:
			break
	_check(not tail.body_tied_up, "the opening coil never came undone")
	if kind == -1:
		boss._trigger_desperate_open()
		boss.set_physics_process(false)
	else:
		boss.trigger_skill_for_test(kind)

	var visited := PackedStringArray()
	var leap_landings := 0
	var ring_arch_opened := false
	var last_combat_state := ""
	var erupt_height := 0.0
	var windup_start := Vector3.ZERO
	var tag := "%s P%d" % [label, phase + 1]
	_holes.clear()
	for frame: int in range(MAX_COMBAT_FRAMES):
		boss._on_fight_tick(STEP)
		var state := boss.get_current_state_name()
		if state not in visited:
			visited.append(state)
		var points := tail.get_segment_world_positions()
		for hole: MeshInstance3D in boss._burrow._vfx._holes:
			if hole.position not in _holes:
				_holes.append(hole.position)
		_check_geometry(tail, tag + " " + state, boss.position.y)
		_check_transition(previous, points, tag + " " + state)
		if frame > 180 and state in ["LUNGE_DASH", "STOMP_COIL"]:
			_check_ground_travel_ceiling(points, boss.position.y, tag + " " + state)
			_check_sunk_body(points, tag + " " + state)
		if state in ["COBRA_TELEGRAPH_FLASH", "COBRA_SLAM"]:
			var twist := boss.get_visual_bridge().neck_heading.angle_to(boss._cobra_dir)
			_check(twist <= SeraphinaBoss.REAR.cobra_cone(boss) + 0.01,
				tag + " twisted the neck to strike behind the body")
		_check_planted_motion(previous, points, state, last_combat_state, boss.position.y, tag)
		if state == "MIST_ERUPT":
			erupt_height = maxf(erupt_height, points[0].y - boss.position.y)
		if state == "LUNGE_COIL_TELEGRAPH" and last_combat_state != state:
			windup_start = previous[0]
		if state == "LUNGE_DASH" and last_combat_state == "LUNGE_COIL_TELEGRAPH":
			_check(windup_start.distance_to(previous[0]) >= MIN_LUNGE_DRAW_BACK,
				tag + " must draw its head back before the lunge")
		previous = points
		if state == "LEAP_AIRBORNE":
			if last_combat_state != state:
				_check_coil_tip(points, tag + " takeoff")
			_check(_enabled_blockers(tail) == 0, tag + " must disable blockers in flight")
		if state == "LEAP_LAND_SLAM":
			_check(Vector2(points[0].x, points[0].z).distance_to(
				Vector2(boss.position.x, boss.position.z)) < 0.24, tag + " missed the landing marker")
			if frame == 0 or last_combat_state != state:
				leap_landings += 1
				# She only leaps again after a Foxy that got away.
				player.position = Vector3(-signf(boss.position.x) * 9.0, START.y, 0.0)
		if state == "RING_ENCIRCLE" and _enabled_blockers(tail) < tail._collider_bodies.size():
			ring_arch_opened = true
		last_combat_state = state
		if frame % 30 == 0:
			await process_frame
		if state == "PATROL":
			break
	var expected := _expected_states(kind)
	for state: String in expected:
		_check(state in visited, tag + " did not reach " + state)
	_check("PATROL" in visited, tag + " did not return to patrol")
	if kind == SeraphinaBoss.SkillKind.MIST_AMBUSH:
		_check(erupt_height >= MIN_ERUPT_HEAD_HEIGHT, tag + " must rear out of the mist")
	if kind == -1:
		_check(leap_landings in [1, 2], tag + " must land once or twice")
	if kind == SeraphinaBoss.SkillKind.SPRING_LEAP and phase == 2:
		_check(leap_landings in [1, 2], tag + " must land once or twice")
		_check("VULNERABLE" in visited, tag + " must open VULNERABLE after the last leap")
	if kind == SeraphinaBoss.SkillKind.CLINGING_RING:
		_check(ring_arch_opened, tag + " must lift a belly arch portal with disabled blocker")
	print("%s %s" % [tag, ", ".join(visited)])
	arena.free()
	await process_frame


func _check_planted_motion(
	previous: PackedVector3Array, current: PackedVector3Array, state: String,
	last_state: String, ground_y: float, tag: String
) -> void:
	if state == "TAIL_WHIP_SWEEP" and last_state == state:
		for i: int in range(WHIP_STILL_JOINTS):
			_check(previous[i].distance_to(current[i]) <= WHIP_STILL_TOLERANCE,
				tag + " must swing the tail without dragging the body")
	if last_state == "REAR_LOWER" and state != last_state:
		for i: int in range(NECK_JOINTS):
			_check(previous[i].y - ground_y <= MAX_LOWERED_NECK_HEIGHT + _crossing_allowance(previous, i),
				tag + " left the neck humped after lowering the head")
	if state in ["RING_ENCIRCLE", "STOMP_COIL", "STOMP_SLAM"]:
		for point: Vector3 in current:
			_check(point.x >= LOCOMOTION.ARENA_MIN_X - ARENA_OVERHANG
				and point.x <= LOCOMOTION.ARENA_MAX_X + ARENA_OVERHANG
				and point.z >= LOCOMOTION.ARENA_MIN_Z - ARENA_OVERHANG
				and point.z <= LOCOMOTION.ARENA_MAX_Z + ARENA_OVERHANG,
				tag + " " + state + " threw the body out of the arena")


func _expected_states(kind: int) -> PackedStringArray:
	var table := {
		-1: PackedStringArray(["RING_ENCIRCLE", "LEAP_COIL_CHARGE", "LEAP_AIRBORNE",
			"LEAP_LAND_SLAM", "VULNERABLE"]),
		SeraphinaBoss.SkillKind.COBRA_SLAM: PackedStringArray(["COBRA_CHARGE",
			"COBRA_TELEGRAPH_FLASH", "COBRA_SLAM", "REAR_REBOUND", "REAR_LOWER"]),
		SeraphinaBoss.SkillKind.TAIL_WHIP: PackedStringArray(["TAIL_WHIP_CHARGE",
			"TAIL_WHIP_SWEEP", "RECOVERY"]),
		SeraphinaBoss.SkillKind.VENOM_SPIT: PackedStringArray(["VENOM_REAR",
			"VENOM_SPIT", "REAR_LOWER"]),
		SeraphinaBoss.SkillKind.SPRING_LEAP: PackedStringArray(["LEAP_COIL_CHARGE",
			"LEAP_AIRBORNE", "LEAP_LAND_SLAM"]),
		SeraphinaBoss.SkillKind.CLINGING_RING: PackedStringArray(["RING_ENCIRCLE"]),
		SeraphinaBoss.SkillKind.SHED_DECOY: PackedStringArray(["SHED_CHARGE", "SHED_EVADE"]),
		SeraphinaBoss.SkillKind.VENOMOUS_GAZE: PackedStringArray(["GAZE_CHARGE",
			"GAZE_PULSE", "REAR_LOWER"]),
		SeraphinaBoss.SkillKind.SERPENT_LUNGE: PackedStringArray(["LUNGE_COIL_TELEGRAPH",
			"LUNGE_DASH", "RECOVERY"]),
		SeraphinaBoss.SkillKind.MIST_AMBUSH: PackedStringArray(["MIST_DIVE",
			"MIST_STALK", "MIST_ERUPT"]),
		SeraphinaBoss.SkillKind.COIL_STOMP: PackedStringArray(["STOMP_COIL",
			"STOMP_SLAM", "RECOVERY"]),
		SeraphinaBoss.SkillKind.CURSED_VINES: PackedStringArray(["VINE_SUMMON", "RECOVERY"]),
	}
	return table.get(kind, PackedStringArray())


func _check_coil_landing() -> void:
	var coil := PackedVector3Array()
	for i: int in range(24):
		var angle := TAU * float(i) / 24.0
		coil.append(Vector3(cos(angle) - 1.0, 0.0, sin(angle)) * 4.0)
	for corner: Vector3 in [Vector3(20, 0, 20), Vector3(-20, 0, 20), Vector3(-20, 0, -20)]:
		var spot := LOCOMOTION.fit_coil_landing(corner, coil)
		for point: Vector3 in coil:
			var landed := spot + point
			_check(
				landed.is_equal_approx(LOCOMOTION.clamp_to_arena(landed)),
				"a landing coil must fit inside the arena"
			)


func _check_room_scene_loads() -> void:
	var room_scene := ResourceLoader.load("res://world/biomes/misty_swamp/map/room_05.tscn")
	_check(room_scene is PackedScene, "room_05.tscn must load cleanly as a PackedScene")


func _check_coil_guard_damage() -> void:
	var boss := BOSS_SCENE.instantiate() as SeraphinaBoss
	var player := Node3D.new()
	root.add_child(player)
	root.add_child(boss)
	boss.position = Vector3.ZERO
	player.position = Vector3(0.0, 0.0, 5.0)
	boss.start_fight(player)
	boss.set_physics_process(false)
	SeraphinaBoss.BODY_ATTACKS.begin_coil_guard(boss)
	var front := DamageContext.new()
	front.source_team = CombatTeams.PLAYER
	front.amount_hp = 10.0
	front.origin = Vector3(0.0, 0.0, 5.0)
	var front_mult := SeraphinaBoss.BODY_ATTACKS.filter_guarded_damage(boss, front)
	_check(is_equal_approx(front_mult, 0.4), "coil guard must reduce frontal damage by 60%")
	var back := DamageContext.new()
	back.source_team = CombatTeams.PLAYER
	back.amount_hp = 10.0
	back.origin = Vector3(0.0, 0.0, -5.0)
	var back_mult := SeraphinaBoss.BODY_ATTACKS.filter_guarded_damage(boss, back)
	_check(is_equal_approx(back_mult, 1.0), "coil guard must leave rear hits unreduced")
	boss._on_fight_ended()
	boss.free()
	player.free()
	await process_frame


func _check_body_hit_and_constrict() -> void:
	var arena := Node3D.new()
	root.add_child(arena)
	var player := Node3D.new()
	arena.add_child(player)
	player.position = Vector3(3.0, START.y, 0.0)
	var boss := BOSS_SCENE.instantiate() as SeraphinaBoss
	boss.position = Vector3(0.0, START.y, 0.0)
	arena.add_child(boss)
	boss.start_fight(player)
	boss.set_physics_process(false)
	var tail := boss.get_visual_bridge().get_node_or_null(^"TailChain") as SeraphinaTailChain
	var body_hurt := tail.get_node_or_null(^"TailBodyHurtBox") as HurtBox if tail else null
	_check(body_hurt != null, "TailBodyHurtBox must exist on TailChain")
	if body_hurt == null:
		arena.free()
		return
	var previous := tail.get_segment_world_positions()
	for _frame: int in range(MAX_UNCOIL_FRAMES):
		# She must not start a move of her own before the blows.
		boss._state_remaining_seconds = 1.0
		boss._on_fight_tick(STEP)
		previous = tail.get_segment_world_positions()
		if not tail.body_tied_up and SeraphinaBoss.REAR.has_slowed(boss):
			break
	var hit_pt := tail.get_segment_world_positions()[20]
	var dmg := DamageContext.new()
	dmg.source = player
	dmg.source_team = CombatTeams.PLAYER
	dmg.amount_hp = 6.0
	dmg.stagger_damage = 4.0
	dmg.origin = hit_pt
	body_hurt.take_damage(dmg)
	_check(boss.get_current_state_name() != "CONSTRICT_WRAP",
		"1 body hit must not trigger constrict yet")
	dmg.attack_id = 99
	body_hurt.take_damage(dmg)
	_check(boss.get_current_state_name() == "CONSTRICT_WRAP",
		"2 body hits must trigger CONSTRICT_WRAP")
	var visited := PackedStringArray()
	var slashes_sent := 0
	var slam_trimmed_seen := false
	for frame: int in range(900):
		boss._on_fight_tick(STEP)
		var state := boss.get_current_state_name()
		if state not in visited:
			visited.append(state)
		var pts := tail.get_segment_world_positions()
		_check_geometry(tail, "CONSTRICT " + state, boss.position.y)
		_check_transition(previous, pts, "CONSTRICT " + state)
		previous = pts
		if boss._constrict.is_trap_active() and slashes_sent < 3 and frame % 12 == 0:
			slashes_sent += 1
			dmg.attack_id += 1
			dmg.origin = pts[50]
			body_hurt.take_damage(dmg)
			if boss._constrict._slam_trimmed:
				slam_trimmed_seen = true
		if frame % 30 == 0:
			await process_frame
		if state == "PATROL":
			break
	for required: String in [
		"COBRA_CHARGE", "COBRA_TELEGRAPH_FLASH", "COBRA_SLAM",
		"REAR_LOWER", "CONSTRICT_RELEASE", "PATROL",
	]:
		_check(required in visited, "constrict must reach " + required)
	_check(slam_trimmed_seen,
		"3 struggle slashes during trap must register and trim follow-up slam")
	print("CONSTRICT %s" % ", ".join(visited))
	# The wrap is on cooldown now, so more hits on the body must still be answered.
	for _hit: int in range(3):
		dmg.attack_id += 1
		body_hurt.take_damage(dmg)
	_check(boss._active_waves.is_empty(), "blows on the body must not set off a blast")
	for _frame: int in range(MAX_UNCOIL_FRAMES):
		if boss.get_current_state_name() != "PATROL":
			break
		boss._state_remaining_seconds = 1.0
		boss._on_fight_tick(STEP)
	_check(boss.get_current_state_name() in [
		"TAIL_WHIP_CHARGE", "COBRA_CHARGE", "LUNGE_COIL_TELEGRAPH", "CONSTRICT_WRAP",
	], "a body under attack must be answered with a real move")
	boss._on_fight_ended()
	arena.free()
	await process_frame


func _check_interrupt() -> void:
	var boss := BOSS_SCENE.instantiate() as SeraphinaBoss
	var player := Node3D.new()
	root.add_child(player)
	player.position = TARGET
	root.add_child(boss)
	boss.start_fight(player)
	boss.set_physics_process(false)
	boss.trigger_skill_for_test(SeraphinaBoss.SkillKind.VENOM_SPIT)
	for _frame: int in range(35):
		boss._on_fight_tick(STEP)
	boss._handle_stagger_tick(STEP)
	var tail := boss.get_visual_bridge().get_node(^"TailChain") as SeraphinaTailChain
	var raised_y := tail.get_head_world_position().y
	for _frame: int in range(60):
		boss._handle_stagger_tick(STEP)
		_check_geometry(tail, "stagger interrupt")
	_check(tail.get_head_world_position().y < raised_y - 1.5, "stagger must lower the head")
	boss._on_fight_ended()
	_check(_enabled_blockers(tail) == 0, "death must disable blockers")
	boss.free()
	player.free()
	await process_frame


func _enabled_blockers(tail: SeraphinaTailChain) -> int:
	var count := 0
	for node: Node in tail.get_children():
		if node is AnimatableBody3D and not (node.get_child(0) as CollisionShape3D).disabled:
			count += 1
	return count


func _check_geometry(tail: SeraphinaTailChain, label: String, ground_y: float = 0.0) -> void:
	var points := tail.get_segment_world_positions()
	_check(points.size() == SeraphinaTailChain.SEGMENT_COUNT, label + " lost a body segment")
	_check(tail.get_head_world_position() == points[0], label + " head detached from spine")
	var previous := Vector3.ZERO
	for i: int in range(1, points.size()):
		_lowest_center = minf(_lowest_center, points[i].y)
		var fraction := float(i) / float(points.size() - 1)
		var taper := smoothstep(SeraphinaTailChain.TAIL_TAPER_START_FRACTION, 1.0, fraction)
		var radius := SeraphinaTailChain.BEAD_BASE_DIAMETER_METERS * 0.5
		radius *= lerpf(1.0, SeraphinaTailChain.TAIL_TIP_SCALE, taper)
		var in_tunnel: bool = (
			tail.body_tied_up and tail._is_underground(SeraphinaTailChain.SEGMENT_COUNT)
		)
		if in_tunnel:
			_check_hole_crossing(points, i, ground_y, label)
		else:
			_check(points[i].y >= ground_y + radius - GROUND_TOLERANCE,
				label + " sank into the floor")
		var link := points[i] - points[i - 1]
		var error := absf(link.length() - SeraphinaTailChain.SEGMENT_SPACING_METERS)
		_max_length_error = maxf(_max_length_error, error)
		if i > 1:
			var bend := link.angle_to(previous)
			_max_bend = maxf(_max_bend, bend)
			_check(bend <= (MAX_TUNNEL_BEND if in_tunnel else MAX_BEND), label + " folded at a joint")
		_check(points[i].is_finite() and error <= LENGTH_TOLERANCE,
			label + " produced a non-finite or stretched link")
		previous = link


func _check_hole_crossing(
	points: PackedVector3Array, i: int, ground_y: float, label: String
) -> void:
	## A body in a tunnel may only pass the ground where the head dug a hole.
	if (points[i].y < ground_y) == (points[i - 1].y < ground_y):
		return
	var nearest := INF
	for hole: Vector3 in _holes:
		nearest = minf(nearest, LOCOMOTION.planar_distance(points[i], hole))
	_check(nearest <= MAX_HOLE_DISTANCE,
		label + " went through the ground %.1f m from a hole" % nearest)


func _crossing_allowance(points: PackedVector3Array, index: int) -> float:
	# Near a crossing the front of the body climbs over whatever lies below it.
	var top := 0.0
	for i: int in range(maxi(0, index - CROSSING_RAMP_JOINTS), index + CROSSING_RAMP_JOINTS + 1, 2):
		for j: int in range(i + CROSSING_SKIP_JOINTS, points.size(), 2):
			var gap := points[mini(i, points.size() - 1)] - points[j]
			if Vector2(gap.x, gap.z).length() < SeraphinaTailChain.BEAD_BASE_DIAMETER_METERS + 0.3:
				top = maxf(top, points[j].y + SeraphinaTailChain.BEAD_BASE_DIAMETER_METERS)
	return top


func _check_sunk_body(points: PackedVector3Array, label: String) -> void:
	for i: int in range(0, points.size(), 3):
		for j: int in range(i + CROSSING_SKIP_JOINTS, TAPER_START_JOINT, 3):
			_check(points[i].distance_to(points[j]) >= MIN_CROSSING_DISTANCE,
				label + " passed through its own body")


func _check_ground_travel_ceiling(
	points: PackedVector3Array, ground_y: float, label: String
) -> void:
	for i: int in range(points.size()):
		var fraction := float(i) / float(points.size() - 1)
		var taper := smoothstep(SeraphinaTailChain.TAIL_TAPER_START_FRACTION, 1.0, fraction)
		var radius := SeraphinaTailChain.BEAD_BASE_DIAMETER_METERS * 0.5
		radius *= lerpf(1.0, SeraphinaTailChain.TAIL_TIP_SCALE, taper)
		var ceiling := (
			ground_y + SeraphinaTailChain.GROUND_CLEARANCE_METERS + radius + MAX_GROUND_TRAVEL_LIFT
			+ _crossing_allowance(points, i)
		)
		_check(
			points[i].y <= ceiling,
			"%s lifted seg %d to %.3f m (ceiling %.3f m)" % [label, i, points[i].y, ceiling],
		)


func _check_transition(
	previous: PackedVector3Array, current: PackedVector3Array, label: String
) -> void:
	for i: int in range(current.size()):
		var shift := previous[i].distance_to(current[i])
		var limit := MAX_TRANSITION_MOVEMENT
		if label.ends_with("TAIL_WHIP_SWEEP") and i >= WHIP_STILL_JOINTS:
			limit = MAX_WHIP_TIP_MOVEMENT
		elif label.ends_with("LEAP_AIRBORNE") or label.ends_with("LEAP_LAND_SLAM"):
			limit = MAX_FALL_MOVEMENT
		else:
			_max_frame_shift = maxf(_max_frame_shift, shift)
		_check(shift < limit, label + " jumped between frames")


func _check(condition: bool, message: String) -> void:
	if not condition and not _failures.has(message):
		_failures.append(message)
