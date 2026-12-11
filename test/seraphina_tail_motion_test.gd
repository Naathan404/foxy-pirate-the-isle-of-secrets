extends SceneTree
## Regression checks for tail length and the coil-to-slither transition.

const CHAIN := preload("res://gameplay/bosses/seraphina/seraphina_tail_chain.gd")
const CURVE := preload("res://gameplay/bosses/seraphina/seraphina_tail_curve.gd")
const LOOP_FLIP := preload("res://gameplay/bosses/seraphina/seraphina_tail_loop_flip.gd")
const COORDINATOR := preload("res://gameplay/bosses/seraphina/seraphina_motion_coordinator.gd")
const STEP_SECONDS := 1.0 / 60.0
const MAX_TOTAL_LENGTH_RATIO := 1.1
const MAX_LINK_RATIO := 1.4

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_check_curve_sampling()
	_check_loop_lift()
	_check_straight_wave()
	var tail := CHAIN.new()
	root.add_child(tail)
	var anchor := Vector3(0.0, 0.3, 0.0)
	var heading := Vector3.RIGHT
	tail.set_mode(CHAIN.TailMode.SLITHER)
	tail.reset_chain(anchor, heading)
	var rear_start := tail.get_segment_world_positions()[125]
	for i: int in range(240):
		var desired := Vector3.RIGHT * 4.0
		var velocity := tail.coordinate_patrol(anchor, desired, heading, Vector3.RIGHT, STEP_SECONDS)
		if not velocity.is_zero_approx():
			heading = velocity.normalized()
		anchor += velocity * STEP_SECONDS
		tail.set_mode(CHAIN.TailMode.SLITHER, heading)
		tail.update_chain(anchor, velocity, 0.0, STEP_SECONDS)
		if i % 30 == 0:
			_check_chain(tail, "patrol transition %d" % i)
	_check_chain(tail, "patrol")
	_check(anchor.x > 1.0, "head should move during patrol")
	_check(
		tail.get_segment_world_positions()[125].distance_to(rear_start) > 1.0,
		"rear should participate in patrol movement"
	)
	var cobra_ready := false
	for i: int in range(360):
		tail.set_cobra_pose(anchor, heading, false, minf(float(i) / 60.0, 1.0))
		tail.update_chain(anchor, Vector3.ZERO, 0.0, STEP_SECONDS)
		if i % 30 == 0:
			_check_chain(tail, "cobra preparation %d" % i)
		if i >= 60 and tail.is_cobra_rear_ready():
			cobra_ready = true
			break
	_check(cobra_ready, "cobra preparation should finish with body support")
	var spring_ready := false
	for i: int in range(360):
		tail.set_mode(CHAIN.TailMode.SPRING_COIL_CHARGE, heading, minf(float(i) / 60.0, 1.0))
		tail.update_chain(anchor, Vector3.ZERO, 0.0, STEP_SECONDS)
		if i % 30 == 0:
			_check_chain(tail, "spring transition %d" % i)
		if i >= 60 and tail.is_spring_coil_ready():
			spring_ready = true
			break
	_check(spring_ready, "spring preparation should finish with body support")
	_check_chain(tail, "spring preparation")
	tail.set_spring_leap_anchors(anchor, anchor + Vector3(0.0, 0.0, 3.0))
	for i: int in range(61):
		tail.set_mode(CHAIN.TailMode.SPRING_AIRBORNE, heading, float(i) / 60.0)
		tail.update_chain(anchor, Vector3.ZERO, 0.0, STEP_SECONDS)
	for i: int in range(61):
		tail.set_mode(CHAIN.TailMode.SPRING_LAND_SLAM, heading, float(i) / 60.0)
		tail.update_chain(anchor, Vector3.ZERO, 0.0, STEP_SECONDS)
		if i % 15 == 0:
			_check_chain(tail, "landing transition %d" % i)
	_check_chain(tail, "landing")
	for i: int in range(240):
		var angle := float(i) * 0.012
		var desired := Vector3(cos(angle), 0.0, sin(angle)) * 4.0
		var velocity := tail.coordinate_patrol(anchor, desired, heading, Vector3.RIGHT, STEP_SECONDS)
		if not velocity.is_zero_approx():
			heading = velocity.normalized()
		anchor += velocity * STEP_SECONDS
		tail.set_mode(CHAIN.TailMode.SLITHER, heading)
		tail.update_chain(anchor, velocity, 0.0, STEP_SECONDS)
		if i % 30 == 0:
			_check_chain(tail, "uncoiling transition %d" % i)
	_check_chain(tail, "return to patrol")
	var landing_samples: Array[Vector3] = []
	for variant: int in range(3):
		tail.set_mode(CHAIN.TailMode.SPRING_AIRBORNE, heading, 1.0)
		tail.update_chain(anchor, Vector3.ZERO, 0.0, STEP_SECONDS)
		tail.set_mode(CHAIN.TailMode.SPRING_LAND_SLAM, heading, 1.0)
		tail.update_chain(anchor, Vector3.ZERO, 0.0, STEP_SECONDS)
		landing_samples.append(tail.get_segment_world_positions()[100])
	_check(landing_samples[0].distance_to(landing_samples[1]) > 0.25, "landing variants should differ")
	_check(landing_samples[1].distance_to(landing_samples[2]) > 0.25, "third landing should differ")
	tail.free()
	for failure: String in _failures:
		push_error(failure)
	print("Seraphina tail motion: ", "PASS" if _failures.is_empty() else "FAIL")
	quit(0 if _failures.is_empty() else 1)


func _check_curve_sampling() -> void:
	var path := PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3(1.0, 0.0, 1.0)])
	var points := CURVE.sample_path(path, 12, CHAIN.SEGMENT_SPACING_METERS)
	_check(points.size() == 12, "curve sampling should return the requested joint count")
	for i: int in range(1, points.size()):
		_check(
			points[i].distance_to(points[i - 1]) <= CHAIN.SEGMENT_SPACING_METERS + 0.0001,
			"curve sampling should not create stretched links"
		)


func _check_loop_lift() -> void:
	var path := PackedVector3Array()
	var corners := [
		Vector3(-2.0, 1.0, -2.0), Vector3(2.0, 1.0, 2.0),
		Vector3(2.0, 1.0, -2.0), Vector3(-2.0, 1.0, 2.0),
	]
	for segment: int in range(corners.size() - 1):
		for i: int in range(20):
			path.append(corners[segment].lerp(corners[segment + 1], float(i) / 20.0))
	path.append(corners[-1])
	var flip := LOOP_FLIP.new()
	var lifted: PackedVector3Array = flip.advance(path, STEP_SECONDS)
	var maximum_lift := 0.0
	var maximum_shift := 0.0
	for i: int in range(path.size()):
		maximum_lift = maxf(maximum_lift, lifted[i].y - path[i].y)
		maximum_shift = maxf(maximum_shift, lifted[i].distance_to(path[i]))
	_check(maximum_lift > 0.0, "self-crossing should lift the upper arc")
	_check(maximum_shift <= 0.45 * STEP_SECONDS + 0.0001, "loop lift should not teleport joints")


func _check_straight_wave() -> void:
	var points := PackedVector3Array()
	for i: int in range(CHAIN.SEGMENT_COUNT):
		points.append(Vector3(float(i) * CHAIN.SEGMENT_SPACING_METERS, 1.0, 0.0))
	var coordinator := COORDINATOR.new()
	coordinator.prepare_straight_wave(points, STEP_SECONDS)
	coordinator.prepare_straight_wave(points, STEP_SECONDS)
	var first: int = coordinator.get("_straight_start")
	var last: int = coordinator.get("_straight_end")
	_check(first >= 0 and last > first, "long straight section should be detected")
	if first >= 0 and last > first:
		_check(coordinator.straight_motion_strength() > 0.0,
			"detected straight section should increase coordinated body motion")


func _check_chain(tail: SeraphinaTailChain, label: String) -> void:
	var points: PackedVector3Array = tail.get_segment_world_positions()
	var total := 0.0
	var max_link := 0.0
	var max_index := 0
	for i: int in range(1, points.size()):
		var length := points[i].distance_to(points[i - 1])
		total += length
		if length > max_link:
			max_link = length
			max_index = i
	var rest_length := CHAIN.SEGMENT_SPACING_METERS * float(CHAIN.SEGMENT_COUNT - 1)
	_check(total <= rest_length * MAX_TOTAL_LENGTH_RATIO, "%s stretched the full tail" % label)
	_check(
		max_link <= CHAIN.SEGMENT_SPACING_METERS * MAX_LINK_RATIO,
		"%s stretched link %d to %.3f" % [label, max_index, max_link]
	)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
