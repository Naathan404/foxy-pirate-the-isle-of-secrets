class_name BlubberbeardLocomotion
extends RefCounted
## Between attacks the boss stalks Foxy: closes in from far away, circles at mid range and gives
## ground when crowded. He turns around instead of circling off the island.

const CHASE_SPEED_RATIO := 1.0
## A far target is run down faster, so kiting does not stall the fight.
const HUNT_SPEED_RATIO := 1.2
const HUNT_DISTANCE_METERS := 13.0
const CIRCLE_SPEED_RATIO := 0.72
const RETREAT_SPEED_RATIO := 0.65
const EDGE_LOOKAHEAD_METERS := 2.4
## No two puffs closer than this, however fast the feet go.
const DUST_INTERVAL_SECONDS := 0.28
const DUST_SIDE_OFFSET_METERS := 0.55

var _boss: BlubberbeardBoss
var _strafe_sign: float = 1.0
var _strafe_flip_timer: float = 1.4
var _dust_timer: float = 0.0
var _dust_side: float = 1.0
var _dust_step: int = -1


func setup(owner_boss: BlubberbeardBoss) -> void:
	_boss = owner_boss


func reset_strafe() -> void:
	_strafe_sign = -1.0 if randf() < 0.5 else 1.0
	_strafe_flip_timer = randf_range(1.1, 2.0)


func reverse_strafe() -> void:
	_strafe_sign = -_strafe_sign


func stop() -> void:
	_dust_timer = 0.0
	_dust_step = -1


func patrol(delta: float) -> void:
	var target := _boss.target
	if not is_instance_valid(target):
		_halt()
		return
	_boss.visual.moving = true
	if not _boss.visual.moving:
		_halt()
		return
	_strafe_flip_timer -= delta
	if _strafe_flip_timer <= 0.0:
		_strafe_flip_timer = randf_range(1.2, 2.2)
		reverse_strafe()
	var offset := target.global_position - _boss.global_position
	offset.y = 0.0
	if offset.is_zero_approx():
		_halt()
		return
	var distance := offset.length()
	var toward := offset / distance
	var move := _steer(toward, distance)
	if _leaves_ground(move.direction):
		reverse_strafe()
		move = _steer(toward, distance)
		if _leaves_ground(move.direction):
			move.direction = toward
	var velocity: Vector3 = move.direction * _boss.move_speed * float(move.speed_ratio)
	_boss.velocity.x = velocity.x
	_boss.velocity.z = velocity.z
	_boss.visual.face_direction(toward)
	_kick_up_dust(delta, move.direction)


func _steer(toward: Vector3, distance: float) -> Dictionary:
	var tangent := Vector3(-toward.z, 0.0, toward.x) * _strafe_sign
	if distance > _boss.circle_outer_distance:
		var ratio := HUNT_SPEED_RATIO if distance > HUNT_DISTANCE_METERS else CHASE_SPEED_RATIO
		return {"direction": (toward * 0.9 + tangent * 0.35).normalized(), "speed_ratio": ratio}
	if distance >= _boss.preferred_distance:
		return {
			"direction": (tangent * 0.9 + toward * 0.2).normalized(),
			"speed_ratio": CIRCLE_SPEED_RATIO,
		}
	return {
		"direction": (tangent * 0.85 - toward * 0.35).normalized(),
		"speed_ratio": RETREAT_SPEED_RATIO,
	}


func _leaves_ground(direction: Vector3) -> bool:
	if not _boss.is_inside_tree():
		return false
	return _boss.crosses_boundary(_boss.global_position + direction * EDGE_LOOKAHEAD_METERS)


func _halt() -> void:
	_boss.visual.moving = false
	_boss.dust.emitting = false
	_boss.velocity.x = 0.0
	_boss.velocity.z = 0.0
	stop()


func _kick_up_dust(delta: float, direction: Vector3) -> void:
	_boss.dust.emitting = true
	_dust_timer -= delta
	var step := _boss.visual.step_index
	if _dust_timer > 0.0 or step == _dust_step:
		return
	_dust_step = step
	_dust_timer = DUST_INTERVAL_SECONDS
	_dust_side = -_dust_side
	var side := Vector3(-direction.z, 0.0, direction.x) * (_dust_side * DUST_SIDE_OFFSET_METERS)
	_boss.feedback.spawn_move_dust(_boss.global_position + side, direction, false)
