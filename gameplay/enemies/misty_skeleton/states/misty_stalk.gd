extends EnemyState
## Haunts the target from the mist: only its flame shows, circling from one side to another.
## Nothing can touch it there. It steps out only to attack.

## About what one more flight to another side takes.
const FLIGHT_SECONDS := 1.0

var _hover_position := Vector3.ZERO


func _enter() -> void:
	_hover_position = enemy.global_position


func _update(delta: float) -> void:
	var skeleton := enemy as MistySkeleton
	if not skeleton.has_target():
		request_state(&"roam")
		return
	skeleton._set_horizontal_velocity(Vector3.ZERO)
	if skeleton.is_burrowed:
		# Mist collides with nothing, so gravity would pull it through the floor.
		skeleton.velocity = Vector3.ZERO
		skeleton.global_position = _hover_position
	var offset := skeleton.target.global_position - skeleton.global_position
	offset.y = 0.0
	var in_range := offset.length() <= skeleton.attack_range
	if in_range and _is_rested(skeleton) and skeleton.is_group_ready():
		if skeleton.is_burrowed and _takes_feint(skeleton) and skeleton.plan_flank_drift():
			request_state(&"drift")
			return
		request_state(&"attack")
		return
	# One flight takes about this long; a shorter wait is spent hovering.
	var flies_on := (
		skeleton.cooldown_remaining > skeleton.haunt_seconds
		and skeleton.has_mist_time(FLIGHT_SECONDS)
	)
	if not skeleton.is_burrowed or not in_range or flies_on:
		if skeleton.plan_flank_drift():
			request_state(&"drift")
			return
	if skeleton.is_burrowed:
		return
	# No room for a flight: it has to walk.
	if in_range:
		skeleton.face_direction(offset)
		skeleton.stand()
	else:
		skeleton.walk_towards(offset.normalized(), delta)


## It does not hide for long: after a while it attacks even without having rested.
func _is_rested(skeleton: MistySkeleton) -> bool:
	return (
		skeleton.cooldown_remaining <= 0.0
		or (skeleton.is_burrowed and not skeleton.has_mist_time())
	)


func _takes_feint(skeleton: MistySkeleton) -> bool:
	return (
		skeleton.combo_left == 0
		and skeleton.has_mist_time(FLIGHT_SECONDS)
		and skeleton.takes_feint()
	)
