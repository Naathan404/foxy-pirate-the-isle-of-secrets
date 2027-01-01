extends EnemyState
## Steps out of the mist, and only once it stands there whole marks the ground,
## strikes and lives with the result. If it caught its target it feeds on them and melts away at
## once; if it struck nothing its lantern goes out and it stands exposed.

enum Phase { EMERGE, WIND_UP, FOLLOW }

## It stays at least for this share of the wind-up, until its bones are on their way.
const CALL_SHARE := 0.35

var _phase := Phase.EMERGE
var _attack := MistySkeleton.Attack.GRASP
var _wind_up := 1.0
var _rounds_left := 0
var _strike: MistyStrike


func _enter() -> void:
	var skeleton := enemy as MistySkeleton
	skeleton._set_horizontal_velocity(Vector3.ZERO)
	skeleton.has_caught = false
	# It may have flown to another side in the middle of a row of strikes.
	_rounds_left = skeleton.combo_left if skeleton.combo_left > 0 else skeleton.combo_length
	skeleton.combo_left = 0
	skeleton.claim_group_attack()
	if not skeleton.is_burrowed:
		_start_first(skeleton)
		return
	_phase = Phase.EMERGE
	skeleton.is_rooted = true
	timer = skeleton.reform_duration
	skeleton.leave_mist()
	skeleton.face_target()
	skeleton.stand()


func _exit() -> void:
	var skeleton := enemy as MistySkeleton
	if _phase == Phase.WIND_UP and not skeleton.is_slipping and is_instance_valid(_strike):
		_strike.cancel()
	_strike = null
	skeleton.is_rooted = false
	skeleton.get_art().set_mist(0.0)
	skeleton.get_art().rest()
	skeleton.get_art().set_lantern(MistySkeletonVisual.Lantern.LIT)


func _update(delta: float) -> void:
	var skeleton := enemy as MistySkeleton
	skeleton._set_horizontal_velocity(Vector3.ZERO)
	var finished := update_timer(delta)
	if _phase == Phase.EMERGE:
		skeleton.get_art().set_mist(timer / skeleton.reform_duration)
		if finished:
			_start_first(skeleton)
	elif _phase == Phase.WIND_UP:
		skeleton.is_rooted = 1.0 - timer / _wind_up < CALL_SHARE
		skeleton.get_art().wind_up(1.0 - timer / _wind_up, _attack != MistySkeleton.Attack.GRASP)
		if finished:
			_land_strike(skeleton)
	elif finished:
		_settle(skeleton)


func _start_first(skeleton: MistySkeleton) -> void:
	skeleton.get_art().set_mist(0.0)
	if not skeleton.has_target():
		# Nothing is marked yet, so there is nothing to keep.
		request_state(&"roam")
		return
	_attack = skeleton.choose_attack()
	_start_wind_up(skeleton, skeleton.get_wind_up_seconds(_attack))


func _start_wind_up(skeleton: MistySkeleton, seconds: float) -> void:
	_phase = Phase.WIND_UP
	_wind_up = seconds
	timer = seconds
	skeleton.is_rooted = true
	skeleton.face_target()
	skeleton.get_art().wind_up_seconds = seconds
	skeleton.get_art().set_lantern(MistySkeletonVisual.Lantern.BLAZING)
	skeleton.play_directional_animation(&"shoot", true)
	_strike = skeleton.mark_strike(_attack, skeleton.telegraph_attack(seconds, false), seconds)


func _land_strike(skeleton: MistySkeleton) -> void:
	_phase = Phase.FOLLOW
	_rounds_left -= 1
	# Now it has to live with the result.
	skeleton.is_rooted = true
	skeleton.learn_dodge()
	skeleton.get_art().show_fire()
	skeleton.get_art().strike()
	timer = skeleton.follow_through


## The strike is over: reward whoever dodged it, or feed on whoever did not.
func _settle(skeleton: MistySkeleton) -> void:
	if not skeleton.has_caught and _rounds_left > 0 and skeleton.has_target():
		var flies := skeleton.has_had_enough() or randf() < skeleton.combo_flight_chance
		if flies and skeleton.plan_flank_drift():
			skeleton.combo_left = _rounds_left
			skeleton.cooldown_remaining = 0.0
			request_state(&"drift")
			return
		_attack = skeleton.choose_attack(false)
		_start_wind_up(skeleton, skeleton.get_wind_up_seconds(_attack, true))
		return
	skeleton.finish_attack()
	if skeleton.has_caught:
		request_state(skeleton.pick_next_state())
	else:
		skeleton.expose()
