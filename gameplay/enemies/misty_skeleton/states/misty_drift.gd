extends EnemyState
## Its soul swallows the body and crosses the ground to `drift_destination` as a flame that can be
## followed by eye, but never takes the straight way nor keeps its pace. Near a target it
## stays in the mist; otherwise it takes shape there.

enum Phase { DISSOLVE, TRAVEL, REFORM }

const SOUND := preload("res://assets/audio/charms/shadow.wav")
const VOLUME_DB := -14.0
const MIN_TRAVEL_SECONDS := 0.25
## Where on the way it swings out to one side and then to the other.
const TURN_SHARES: Array[float] = [0.3, 0.72]
const SWING_RANGE := Vector2(0.5, 1.3)
## The second swing is this much of the first one; below zero it crosses over to the other side.
const SECOND_SWING_RANGE := Vector2(-1.0, 0.4)
## How much it hurries and dawdles: below 1 / TAU, or it would fly backwards.
const PACE_SWAY := 0.11
const LENGTH_STEPS := 8

var _phase := Phase.DISSOLVE
var _dissolve_seconds := 1.0
var _from := Vector3.ZERO
var _travel_seconds := 0.0
## Control points of the curve between its start and `drift_destination`.
var _turns: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _pace := 0.0


func _enter() -> void:
	var skeleton := enemy as MistySkeleton
	skeleton.stand()
	skeleton.get_art().set_lantern(MistySkeletonVisual.Lantern.BLAZING)
	if skeleton.is_burrowed:
		_start_travel(skeleton)
		return
	_phase = Phase.DISSOLVE
	skeleton.get_art().set_heading(skeleton.drift_destination - skeleton.global_position)
	_dissolve_seconds = skeleton.dissolve_duration
	if skeleton.is_slipping:
		# Nothing can hold on to it any more, the flame only has to catch up.
		_dissolve_seconds = skeleton.slip_dissolve_duration
		skeleton.set_burrowed(true)
	skeleton.is_slipping = false
	timer = _dissolve_seconds
	skeleton.gather_mist()
	get_node("/root/AudioManager").play_sfx_3d(
		SOUND, skeleton.global_position, VOLUME_DB, randf_range(0.9, 1.05)
	)


func _exit() -> void:
	# A grapple or a fall may cut the drift short.
	var skeleton := enemy as MistySkeleton
	if not skeleton.is_burrowed:
		skeleton.get_art().set_mist(0.0)


func _update(delta: float) -> void:
	var skeleton := enemy as MistySkeleton
	skeleton.velocity = Vector3.ZERO
	var finished := update_timer(delta)
	match _phase:
		Phase.DISSOLVE:
			skeleton.get_art().set_mist(1.0 - timer / _dissolve_seconds)
			if finished:
				_start_travel(skeleton)
		Phase.TRAVEL:
			var share := 1.0 - timer / _travel_seconds
			var pace := clampf(share + _pace * sin(share * TAU), 0.0, 1.0)
			skeleton.global_position = _get_point(skeleton, pace)
			if finished and skeleton.has_target():
				request_state(&"stalk")
			elif finished:
				_start_reform(skeleton)
		Phase.REFORM:
			skeleton.get_art().set_mist(timer / skeleton.reform_duration)
			if finished:
				skeleton.get_art().strike()
				request_state(skeleton.get_behavior_state())


func _start_travel(skeleton: MistySkeleton) -> void:
	_phase = Phase.TRAVEL
	_from = skeleton.global_position
	_plan_turns(skeleton)
	_pace = randf_range(-PACE_SWAY, PACE_SWAY)
	_travel_seconds = maxf(MIN_TRAVEL_SECONDS, _get_length(skeleton) / skeleton.drift_speed)
	if skeleton.has_target():
		_travel_seconds = minf(_travel_seconds, skeleton.mist_limit)
	timer = _travel_seconds
	skeleton.face_direction(skeleton.drift_destination - _from)
	skeleton.enter_mist()


func _plan_turns(skeleton: MistySkeleton) -> void:
	var way := skeleton.drift_destination - _from
	var side := way.cross(Vector3.UP) * skeleton.drift_swing * (1.0 if randf() < 0.5 else -1.0)
	var swing := randf_range(SWING_RANGE.x, SWING_RANGE.y)
	var before := _from
	for index in TURN_SHARES.size():
		var straight := _from + way * TURN_SHARES[index]
		# Only as far as the ground is free, so it never cuts through a wall or a closed gate.
		var spot: Variant = MistyDriftPath.validate(skeleton, before, straight + side * swing)
		_turns[index] = spot if spot is Vector3 else straight
		before = _turns[index]
		swing *= randf_range(SECOND_SWING_RANGE.x, SECOND_SWING_RANGE.y)


func _get_point(skeleton: MistySkeleton, share: float) -> Vector3:
	return _from.bezier_interpolate(_turns[0], _turns[1], skeleton.drift_destination, share)


func _get_length(skeleton: MistySkeleton) -> float:
	var length := 0.0
	var before := _from
	for step in range(1, LENGTH_STEPS + 1):
		var point := _get_point(skeleton, float(step) / LENGTH_STEPS)
		length += before.distance_to(point)
		before = point
	return length


func _start_reform(skeleton: MistySkeleton) -> void:
	_phase = Phase.REFORM
	timer = skeleton.reform_duration
	skeleton.leave_mist()
	skeleton.face_target()
	skeleton.get_art().set_lantern(MistySkeletonVisual.Lantern.LIT)
