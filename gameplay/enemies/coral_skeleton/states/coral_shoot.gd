extends EnemyState

const LANE_LENGTH_METERS := 5.5
const LANE_WIDTH_METERS := 0.55

var delay := 0.0
var fired := 0
var finishing := false
var _active_shot_mode := CoralSkeleton.ShotMode.FAN
var _special_attack := false
var _telegraph_active := false
var _telegraph: EnemyTelegraph
var _lane_angles := PackedFloat32Array()
var _lanes: Array[int] = []


func _enter() -> void:
	var skeleton := enemy as CoralSkeleton
	skeleton._set_horizontal_velocity(Vector3.ZERO)
	skeleton.play_directional_animation(&"shoot", true)
	_special_attack = skeleton.is_special_attack_ready()
	_active_shot_mode = skeleton.choose_shot_mode()
	delay = skeleton.fire_delay
	skeleton.release_aim()
	_telegraph = skeleton.telegraph_attack(delay)
	fired = 0
	finishing = false
	_telegraph_active = false
	if _special_attack:
		var feedback := _get_feedback()
		if feedback != null:
			feedback.begin_telegraph()
			_telegraph_active = true
	_add_lanes(skeleton)


func _exit() -> void:
	_end_telegraph()
	(enemy as CoralSkeleton).release_aim()


func _update(delta: float) -> void:
	var skeleton := enemy as CoralSkeleton
	if not skeleton.has_target():
		_end_telegraph()
		request_state(&"return")
		return
	skeleton._set_horizontal_velocity(Vector3.ZERO)
	delay -= maxf(0.0, delta)
	if not finishing and fired == 0:
		_aim(skeleton)
	if delay > 0.0:
		return
	if finishing:
		request_state(&"chase")
		return
	if _special_attack:
		_end_telegraph()
		skeleton.fire_special_attack()
		skeleton.notify_special_burst_completed()
		_finish(skeleton)
		return
	if _active_shot_mode == CoralSkeleton.ShotMode.FAN:
		skeleton.fire_fan()
		skeleton.notify_normal_burst_completed()
		_finish(skeleton)
		return
	while delay <= 0.0 and fired < maxi(1, skeleton.bullets_per_burst):
		skeleton.fire_bullet()
		fired += 1
		delay += maxf(0.01, skeleton.shot_interval)
	if fired >= maxi(1, skeleton.bullets_per_burst):
		skeleton.notify_normal_burst_completed()
		_finish(skeleton)


## One strip per bullet of a fan, a single one for a stream, so the two read apart. The
## special lob marks its landing spots instead.
func _add_lanes(skeleton: CoralSkeleton) -> void:
	_lanes.clear()
	_lane_angles.clear()
	if not skeleton.has_target():
		return
	if _special_attack:
		for spot: Vector3 in skeleton.plan_special_landings():
			_lanes.append(
				_telegraph.add_circle(spot, skeleton.get_special_landing_radius(), false, true)
			)
		return
	if _active_shot_mode == CoralSkeleton.ShotMode.FAN:
		_lane_angles = skeleton.get_fan_angles()
	else:
		_lane_angles.append(0.0)
	var from := _lane_start(skeleton)
	for angle: float in _lane_angles:
		var to := from + skeleton.get_lane_direction(angle) * LANE_LENGTH_METERS
		_lanes.append(_telegraph.add_lane(from, to, LANE_WIDTH_METERS, true, true))


func _lane_start(skeleton: CoralSkeleton) -> Vector3:
	var from := skeleton.muzzle.global_position
	from.y = skeleton.global_position.y
	return from


## Follows the target until the sparkle, then holds still through the whole burst.
func _aim(skeleton: CoralSkeleton) -> void:
	if skeleton.is_aim_locked():
		return
	skeleton.face_target()
	if _telegraph.is_aim_locked():
		skeleton.lock_aim()
	if not _telegraph.is_winding_up():
		return
	if _special_attack:
		var spots := skeleton.plan_special_landings()
		var radius := skeleton.get_special_landing_radius()
		for index in mini(_lanes.size(), spots.size()):
			_telegraph.set_circle(_lanes[index], spots[index], radius, false)
		return
	var from := _lane_start(skeleton)
	for index in _lanes.size():
		var to := from + skeleton.get_lane_direction(_lane_angles[index]) * LANE_LENGTH_METERS
		_telegraph.set_lane(_lanes[index], from, to, LANE_WIDTH_METERS)


func _finish(skeleton: CoralSkeleton) -> void:
	skeleton.cooldown_remaining = skeleton.burst_cooldown
	finishing = true
	delay = skeleton.shoot_recovery_time


func _end_telegraph() -> void:
	if _telegraph_active:
		_telegraph_active = false
		var feedback := _get_feedback()
		if feedback != null:
			feedback.end_telegraph()


func _get_feedback() -> EliteFeedback:
	return enemy.get_node_or_null("EliteFeedback") as EliteFeedback
