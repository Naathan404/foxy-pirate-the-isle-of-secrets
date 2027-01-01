extends EnemyState
## The elite melts into a flame that splits into several. They circle around the target, then each
## takes shape as a figure that strikes on its own, one after another. Mirages burn paler than the
## real one and stay until they are cut down. Hitting the real one calls all of them back into it
## and leaves it exposed.

enum Phase { DISSOLVE, CIRCLE, REFORM, WAIT, WIND_UP, FOLLOW }

const SPOT_TURNS_DEGREES: Array[float] = [0.0, 16.0, -16.0, 32.0, -32.0]
const SPOT_DISTANCE_SCALES: Array[float] = [1.0, 0.8]
const SOUND := preload("res://assets/audio/charms/shadow.wav")
const VOLUME_DB := -10.0
const SPLIT_PITCH := 1.3
## The flames have swung out into their circle by this share of the flight.
const SWING_OUT_SHARE := 0.28
## From this share on every flame homes in on the place where it takes shape.
const HOME_SHARE := 0.72
## How closely the circle keeps up with a running target.
const CIRCLE_RESPONSE := 3.0

var _phase := Phase.DISSOLVE
var _scene: PackedScene = preload(MistyMirage.SCENE_PATH)
var _mirages: Array[MistyMirage] = []
## For every figure, the real one first and then `_mirages` in order.
var _starts: Array[Vector3] = []
var _angles: Array[float] = []
var _places: Array[Vector3] = []
var _center := Vector3.ZERO
var _spin := 1.0
## Whose turn it is to strike; null is the real one.
var _striker: MistyMirage
var _attack := MistySkeleton.Attack.GRASP
var _wind_up := 1.0
var _strike: MistyStrike
## Figures that have not struck yet in this round.
var _queue: Array[MistyMirage] = []
var _broken := false


func _enter() -> void:
	var skeleton := enemy as EliteMistySkeleton
	_broken = false
	_strike = null
	_striker = null
	_queue.clear()
	skeleton.damaged.connect(_on_damaged)
	if skeleton.is_slipping:
		skeleton.set_burrowed(true)
	skeleton.is_slipping = false
	_dissolve(skeleton)


func _exit() -> void:
	var skeleton := enemy as EliteMistySkeleton
	skeleton.damaged.disconnect(_on_damaged)
	if _phase == Phase.WIND_UP:
		_cancel_strike()
	if skeleton.is_burrowed:
		skeleton.leave_mist()
	skeleton.get_art().set_mist(0.0)
	skeleton.get_art().rest()
	skeleton.get_art().set_lantern(MistySkeletonVisual.Lantern.LIT)
	for mirage: MistyMirage in _mirages:
		if _broken:
			mirage.recall(skeleton.get_art())
		else:
			mirage.vanish()
	_mirages.clear()


func _exit_tree() -> void:
	# The room is closing: no puff of mist, as nothing can be added to it any more.
	for mirage: Variant in _mirages:
		if is_instance_valid(mirage):
			(mirage as MistyMirage).queue_free()
	_mirages.clear()


func _update(delta: float) -> void:
	var skeleton := enemy as EliteMistySkeleton
	skeleton._set_horizontal_velocity(Vector3.ZERO)
	for mirage: MistyMirage in _mirages:
		mirage.telegraph.advance(delta)
	var finished := update_timer(delta)
	match _phase:
		Phase.DISSOLVE:
			_set_mist(skeleton, 1.0 - timer / skeleton.dissolve_duration)
			if finished:
				_start_circle(skeleton)
		Phase.CIRCLE:
			_circle(skeleton, 1.0 - timer / skeleton.mirage_circle_duration, delta)
			if finished:
				_take_shape(skeleton)
		Phase.REFORM:
			_set_mist(skeleton, timer / skeleton.reform_duration)
			if finished:
				_wait(skeleton.mirage_standoff)
		Phase.WAIT:
			_wait_for_turn(skeleton, finished)
		Phase.WIND_UP:
			_watch_target(skeleton)
			_get_art(skeleton, _striker).wind_up(
				1.0 - timer / _wind_up, _attack != MistySkeleton.Attack.GRASP
			)
			if finished:
				_land_strike(skeleton)
		Phase.FOLLOW:
			_watch_target(skeleton)
			if finished:
				_wait(skeleton.mirage_turn_gap)


func _dissolve(skeleton: EliteMistySkeleton) -> void:
	_phase = Phase.DISSOLVE
	timer = skeleton.dissolve_duration
	skeleton.stand()
	skeleton.gather_mist()
	skeleton.get_art().set_lantern(MistySkeletonVisual.Lantern.BLAZING)
	for mirage: MistyMirage in _mirages:
		mirage.art.set_lantern(MistySkeletonVisual.Lantern.BLAZING)
	get_node("/root/AudioManager").play_sfx_3d(SOUND, skeleton.global_position, VOLUME_DB, 0.8)


## All flames leave the same point, or the places where they stood if they already were split.
func _start_circle(skeleton: EliteMistySkeleton) -> void:
	skeleton.enter_mist()
	skeleton.set_mist_trail(false)
	var around := (
		skeleton.target.global_position if skeleton.has_target() else (skeleton.last_seen_position)
	)
	_center = MistyDriftPath.ground_under(skeleton, around)
	if _mirages.is_empty():
		_split(skeleton)
	else:
		for mirage: MistyMirage in _mirages:
			mirage.set_flying(true)
	_starts.assign([skeleton.global_position])
	for mirage: MistyMirage in _mirages:
		_starts.append(mirage.global_position)
	var figures := _starts.size()
	var first := randf() * TAU
	_angles.clear()
	for index in figures:
		_angles.append(first + TAU * index / figures)
	_angles.shuffle()
	_places.clear()
	_queue.clear()
	_spin = 1.0 if randf() < 0.5 else -1.0
	_phase = Phase.CIRCLE
	timer = skeleton.mirage_circle_duration


func _split(skeleton: EliteMistySkeleton) -> void:
	var from := skeleton.global_position
	var size := skeleton.visual.scale.x
	for _index in skeleton.mirage_count:
		var mirage := _scene.instantiate() as MistyMirage
		mirage.team = skeleton.team
		mirage.hits_left = skeleton.mirage_hits
		skeleton.get_effect_parent().add_child(mirage)
		mirage.global_position = from
		mirage.reset_physics_interpolation()
		mirage.art.scale = skeleton.visual.scale
		mirage.popped.connect(_on_popped.bind(mirage))
		_mirages.append(mirage)
	MistyImpact.ring(skeleton.get_effect_parent(), from, size * 1.5)
	MistyImpact.burst(skeleton.get_effect_parent(), from + Vector3.UP, &"spark", size)
	get_node("/root/AudioManager").play_sfx_3d(SOUND, from, VOLUME_DB, SPLIT_PITCH)


## They swing out, go around the target together and at last home in on their places.
func _circle(skeleton: EliteMistySkeleton, share: float, delta: float) -> void:
	if _places.is_empty():
		if skeleton.has_target():
			var ahead := skeleton.target.global_position
			ahead.y = _center.y
			_center = _center.lerp(ahead, 1.0 - exp(-CIRCLE_RESPONSE * delta))
		if share >= HOME_SHARE:
			_choose_places(skeleton)
	skeleton.global_position = _get_flight_point(skeleton, 0, share)
	for index in _mirages.size():
		_mirages[index].global_position = _get_flight_point(skeleton, index + 1, share)


func _get_flight_point(skeleton: EliteMistySkeleton, figure: int, share: float) -> Vector3:
	var heading := Vector3.BACK.rotated(Vector3.UP, _get_angle(skeleton, figure, share))
	var point := _starts[figure].lerp(
		_center + heading * skeleton.mirage_circle_radius, smoothstep(0.0, SWING_OUT_SHARE, share)
	)
	if _places.is_empty():
		return point
	return point.lerp(_places[figure], smoothstep(HOME_SHARE, 1.0, share))


func _get_angle(skeleton: EliteMistySkeleton, figure: int, share: float) -> float:
	return _angles[figure] + _spin * TAU * skeleton.mirage_circle_turns * share


## Where each flame ends up, near its side of the circle. A mirage without room is gone; the real
## one can always go back to where it came from.
func _choose_places(skeleton: EliteMistySkeleton) -> void:
	_center = MistyDriftPath.ground_under(skeleton, _center)
	var place: Variant = _find_spot(skeleton, _center, _get_angle(skeleton, 0, 1.0))
	_places.append(place if place is Vector3 else _starts[0])
	for index in range(_mirages.size(), 0, -1):
		place = _find_spot(skeleton, _center, _get_angle(skeleton, index, 1.0))
		if place is Vector3:
			_places.insert(1, place)
			continue
		_mirages.pop_at(index - 1).vanish()
		_starts.remove_at(index)
		_angles.remove_at(index)


func _find_spot(skeleton: EliteMistySkeleton, center: Vector3, angle: float) -> Variant:
	for distance_scale: float in SPOT_DISTANCE_SCALES:
		for degrees: float in SPOT_TURNS_DEGREES:
			var heading := Vector3.BACK.rotated(Vector3.UP, angle + deg_to_rad(degrees))
			# Reachable from the target, so nobody appears behind a closed gate.
			var spot: Variant = MistyDriftPath.validate(
				skeleton, center, center + heading * skeleton.mirage_distance * distance_scale
			)
			if spot is Vector3:
				return spot
	return null


func _take_shape(skeleton: EliteMistySkeleton) -> void:
	_phase = Phase.REFORM
	timer = skeleton.reform_duration
	skeleton.leave_mist()
	skeleton.get_art().set_lantern(MistySkeletonVisual.Lantern.LIT)
	for mirage: MistyMirage in _mirages:
		mirage.set_flying(false)
		mirage.art.set_mist(1.0)
		MistyMist.burst(
			skeleton.get_effect_parent(), mirage.global_position, skeleton.visual.scale.x
		)
	_watch_target(skeleton)


func _wait(seconds: float) -> void:
	_phase = Phase.WAIT
	timer = seconds
	_striker = null


func _wait_for_turn(skeleton: EliteMistySkeleton, finished: bool) -> void:
	if not skeleton.has_target():
		request_state(&"roam")
		return
	if _mirages.is_empty():
		skeleton.cooldown_remaining = skeleton.attack_cooldown
		request_state(skeleton.pick_next_state())
		return
	_watch_target(skeleton)
	if not finished or not skeleton.is_group_ready():
		return
	_striker = _take_turn()
	var away := skeleton.target.global_position - _get_art(skeleton, _striker).global_position
	away.y = 0.0
	if away.length() > skeleton.attack_range:
		# The target has run off: all of them fly after it.
		_striker = null
		_dissolve(skeleton)
		return
	_start_wind_up(skeleton)


## Every figure strikes once before anyone strikes again.
func _take_turn() -> MistyMirage:
	if _queue.is_empty():
		_queue.assign(_mirages)
		_queue.append(null)
		_queue.shuffle()
	return _queue.pop_back()


func _start_wind_up(skeleton: EliteMistySkeleton) -> void:
	var art := _get_art(skeleton, _striker)
	_phase = Phase.WIND_UP
	skeleton.has_caught = false
	skeleton.claim_group_attack()
	_attack = skeleton.choose_attack(false, art.global_position)
	_wind_up = skeleton.get_wind_up_seconds(_attack)
	timer = _wind_up
	art.wind_up_seconds = _wind_up
	art.set_lantern(MistySkeletonVisual.Lantern.BLAZING)
	var warning: EnemyTelegraph
	if _striker == null:
		skeleton.face_target()
		skeleton.play_directional_animation(&"shoot", true)
		warning = skeleton.telegraph_attack(_wind_up, false)
	else:
		_striker.wind_up(skeleton.target.global_position)
		warning = _striker.telegraph
		warning.begin(skeleton, _wind_up, false, art)
	_strike = skeleton.mark_strike(_attack, warning, _wind_up, art)


func _land_strike(skeleton: EliteMistySkeleton) -> void:
	_phase = Phase.FOLLOW
	timer = skeleton.follow_through
	skeleton.learn_dodge()
	var art := _get_art(skeleton, _striker)
	art.show_fire()
	art.strike()
	art.set_lantern(MistySkeletonVisual.Lantern.LIT)


func _cancel_strike() -> void:
	if is_instance_valid(_strike):
		_strike.cancel()
	_strike = null


## Everyone but the figure that is striking keeps turning towards the target.
func _watch_target(skeleton: EliteMistySkeleton) -> void:
	if not skeleton.has_target():
		return
	var is_striking := _phase in [Phase.WIND_UP, Phase.FOLLOW]
	if not is_striking or _striker != null:
		skeleton.face_target()
		skeleton.stand()
	for mirage: MistyMirage in _mirages:
		if not is_striking or mirage != _striker:
			mirage.stand(skeleton.target.global_position)


func _set_mist(skeleton: EliteMistySkeleton, share: float) -> void:
	skeleton.get_art().set_mist(share)
	for mirage: MistyMirage in _mirages:
		mirage.art.set_mist(share)


func _get_art(skeleton: EliteMistySkeleton, figure: MistyMirage) -> MistySkeletonVisual:
	return skeleton.get_art() if figure == null else figure.art


func _on_popped(mirage: MistyMirage) -> void:
	_mirages.erase(mirage)
	_queue.erase(mirage)
	if mirage != _striker:
		return
	if _phase == Phase.WIND_UP:
		_cancel_strike()
	_wait((enemy as EliteMistySkeleton).mirage_turn_gap)


func _on_damaged(_amount: float) -> void:
	if _broken or _mirages.is_empty():
		return
	_broken = true
	(enemy as EliteMistySkeleton).break_mirage()
