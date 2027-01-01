extends EnemyState
## Stands idle and wanders from wherever it is now. It first follows the trail of a lost target.

var _pausing := true
var _segment_remaining := 0.0
var _drift_remaining := 0.0
var _heading := Vector3.ZERO
var _notice_remaining := 0.0


func _enter() -> void:
	var skeleton := enemy as MistySkeleton
	skeleton.get_art().set_lantern(MistySkeletonVisual.Lantern.LIT)
	skeleton.stand()
	_notice_remaining = skeleton.notice_duration
	_pausing = true
	_segment_remaining = skeleton.wander_pause_seconds
	_drift_remaining = skeleton.wander_drift_interval * randf_range(0.7, 1.3)


func _update(delta: float) -> void:
	var skeleton := enemy as MistySkeleton
	if skeleton.is_exposed():
		request_state(&"exposed")
		return
	if skeleton.has_target():
		_notice(skeleton, delta)
		return
	_notice_remaining = skeleton.notice_duration
	if skeleton.has_trail:
		skeleton.has_trail = false
		if skeleton.plan_trail_drift():
			request_state(&"drift")
			return
	_drift_remaining -= delta
	if _drift_remaining <= 0.0:
		_drift_remaining = skeleton.wander_drift_interval
		if skeleton.plan_wander_drift():
			request_state(&"drift")
			return
	_wander(skeleton, delta)


func _notice(skeleton: MistySkeleton, delta: float) -> void:
	skeleton.face_target()
	skeleton.stand()
	_notice_remaining -= delta
	if _notice_remaining <= 0.0:
		request_state(skeleton.get_behavior_state())


func _wander(skeleton: MistySkeleton, delta: float) -> void:
	_segment_remaining -= delta
	if _segment_remaining <= 0.0:
		_pausing = not _pausing
		_segment_remaining = (
			skeleton.wander_pause_seconds if _pausing else skeleton.wander_walk_seconds
		)
		_heading = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	if _pausing:
		skeleton.stand()
	elif skeleton.walk_towards(_heading, delta):
		_heading = skeleton.last_facing_direction
	else:
		_segment_remaining = 0.0
