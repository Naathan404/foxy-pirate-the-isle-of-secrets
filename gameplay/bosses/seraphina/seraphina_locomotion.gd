class_name SeraphinaLocomotion
extends RefCounted
## Pure movement math for Seraphina's 2/3-perimeter Z/S patrol, encircle, and vector leap aim.

const ARENA_MIN_X := -13.5
const ARENA_MAX_X := 13.5
const ARENA_MIN_Z := -13.0
const ARENA_MAX_Z := 13.5
const PREFERRED_MIN_DISTANCE_METERS := 4.2
const PREFERRED_MAX_DISTANCE_METERS := 6.5
const RADIAL_STEER_WEIGHT := 0.72
const SLITHER_WEAVE_FREQUENCY := 1.8
const SLITHER_WEAVE_AMPLITUDE := 0.24
const PREDATOR_SPEED_MULTIPLIER := 1.45
const FLANK_PREFERRED_DISTANCE_METERS := 6.8
const FLANK_SPEED_MULTIPLIER := 1.35
const LUNGE_WAVE_AMPLITUDE_METERS := 0.40
const LUNGE_TURN_RATE_RADIANS := 6.2
const HEAD_WAVE_AMPLITUDE_METERS := 1.3
# The spiral is slightly longer than the body, so the whole tail follows it into the coil.
const LEAP_COIL_OUTER_RADIUS_METERS := 5.3
const LEAP_COIL_INNER_RADIUS_METERS := 2.1
const LEAP_COIL_TURNS := 2.20
const LEAP_COIL_SECONDS_BY_PHASE := [2.9, 2.6, 2.35]
const LEAP_COIL_PEAK_SPEED_RATIO := 1.75
const LEAP_COIL_ENTRY_BLEND_SECONDS := 0.32
const LEAP_COIL_ENTRY_SPEED_GAIN := 0.12
const LEAP_COIL_EXIT_SLOPE := 0.28
const ENCIRCLE_WEAVE_RADIANS_PER_SECOND := 1.8
const EVADE_WEAVE_RADIANS_PER_SECOND := 1.8
# The spine folds no tighter than about 2 m. A sharper head turn would throw the body sideways.
const BODY_TURN_RADIUS_METERS := 2.6
# Turning a little earlier than the tightest bend leaves room for a late reaction.
const WALL_TURN_MARGIN := 1.35
# Far enough to notice a closing corner one frame before the last turn that still fits.
const TURN_LOOKAHEAD_METERS := 0.6
const LUNGE_LAUNCH_FRACTION := 0.16
const LUNGE_LAUNCH_SPEED_RATIO := 0.35
const LUNGE_BRAKE_FRACTION := 0.18
const LUNGE_BRAKE_SPEED_RATIO := 0.55
const LUNGE_PEAK_GAIN := 1.1
const BOUNDARY_MARGIN_METERS := 2.2
const PHASE_SPEEDS := [4.6, 5.3, 6.0]

const PATROL_RING_RADIUS_METERS := 9.4
const PATROL_SPEED_MULTIPLIER := 1.5
const PATROL_RADIAL_CORRECTION := 0.55
const PATROL_TURN_RADIUS_METERS := 2.8
const PATROL_WEAVE_METERS := 1.45
const PATROL_WEAVE_RADIANS_PER_SECOND := 1.65
const ENCIRCLE_SPEED_MULTIPLIER := 2.4
const PATROL_FOCUS_TARGET_RATIO := 0.3
const PATROL_FOCUS_DRIFT_METERS := 2.5
const PATROL_FOCUS_DRIFT_RADIANS_PER_SECOND := 0.12
const EVADE_PLAYER_DISTANCE_METERS := 9.0
const EVADE_PLAYER_WEIGHT := 1.6
const EVADE_SPEED_MULTIPLIER := 1.2
const ACTIVE_PATROL_SPEED_MULTIPLIER := 1.3
const RHYTHM_MIN_FREQ := 1.1
const RHYTHM_MAX_FREQ := 2.2
const RHYTHM_MIN_AMP := 0.16
const RHYTHM_MAX_AMP := 0.42
const RHYTHM_MIN_SPEED := 0.72
const RHYTHM_MAX_SPEED := 1.24
const RHYTHM_STROKE_GAIN := 0.12
const RHYTHM_RETARGET_MIN_SECONDS := 1.3
const RHYTHM_RETARGET_MAX_SECONDS := 2.8
const RHYTHM_BLEND_RATE := 1.5
const INERTIA_ACCEL_RATE := 4.2
const INERTIA_DECEL_RATE := 5.5
const INERTIA_CORNER_MIN_SPEED := 0.68


static func get_slither_speed(phase_index: int) -> float:
	var clamped := clampi(phase_index, 0, PHASE_SPEEDS.size() - 1)
	return float(PHASE_SPEEDS[clamped])


static func leap_coil_center(origin: Vector3, heading: Vector3) -> Vector3:
	var direction := heading.normalized() if not heading.is_zero_approx() else Vector3.BACK
	var radius := LEAP_COIL_OUTER_RADIUS_METERS
	var center := origin + Vector3(-direction.z, 0.0, direction.x) * radius
	center = origin + (center - origin) * leap_coil_direction(origin, direction)
	center.x = clampf(center.x, ARENA_MIN_X + radius, ARENA_MAX_X - radius)
	center.z = clampf(center.z, ARENA_MIN_Z + radius, ARENA_MAX_Z - radius)
	return center


static func leap_coil_direction(origin: Vector3, heading: Vector3) -> float:
	var side := Vector3(-heading.z, 0.0, heading.x)
	return -1.0 if side.dot(Vector3(-origin.x, 0.0, -origin.z)) < 0.0 else 1.0


static func leap_coil_duration(phase_index: int, speed_scale: float = 1.0) -> float:
	var phase := clampi(phase_index, 0, LEAP_COIL_SECONDS_BY_PHASE.size() - 1)
	return float(LEAP_COIL_SECONDS_BY_PHASE[phase]) / maxf(0.5, speed_scale)


static func top_crawl_speed(phase_index: int) -> float:
	return (
		get_slither_speed(phase_index) * PREDATOR_SPEED_MULTIPLIER
		* (RHYTHM_MAX_SPEED + RHYTHM_STROKE_GAIN)
	)


static func leap_coil_mean_speed(phase_index: int) -> float:
	var length := (
		TAU * LEAP_COIL_TURNS * (LEAP_COIL_OUTER_RADIUS_METERS + LEAP_COIL_INNER_RADIUS_METERS) * 0.5
	)
	return length / leap_coil_duration(phase_index)


static func leap_coil_velocity(
	origin: Vector3, heading: Vector3, entry_velocity: Vector3, position: Vector3,
	remaining: float, duration: float, delta: float
) -> Vector3:
	var center := leap_coil_center(origin, heading)
	var start := origin - center
	var start_angle := atan2(start.z, start.x)
	var elapsed := clampf(duration - remaining, 0.0, duration)
	var t := elapsed / duration
	var inner := LEAP_COIL_INNER_RADIUS_METERS
	var outer := maxf(inner + 0.5, Vector2(start.x, start.z).length())
	var turn_angle := TAU * LEAP_COIL_TURNS
	var start_path_speed := turn_angle * (outer + inner) * 0.5
	var start_slope := clampf(entry_velocity.length() * duration / start_path_speed, 0.0, 1.5)
	var path_fraction := smoothstep(0.0, 1.0, t)
	path_fraction += start_slope * t * (1.0 - t) * (1.0 - t)
	path_fraction -= LEAP_COIL_EXIT_SLOPE * t * t * (1.0 - t)
	var radius := sqrt(lerpf(outer * outer, inner * inner, path_fraction))
	var turn_fraction := (outer - radius) / (outer - inner)
	var angle := start_angle + leap_coil_direction(origin, heading) * turn_angle * turn_fraction
	var destination := center + Vector3(cos(angle), 0.0, sin(angle)) * radius
	var speed := start_path_speed / duration * LEAP_COIL_PEAK_SPEED_RATIO
	var desired := ((destination - position) / maxf(delta, 0.001)).limit_length(speed)
	if entry_velocity.is_zero_approx() or elapsed >= LEAP_COIL_ENTRY_BLEND_SECONDS:
		return desired
	var blend := smoothstep(0.0, LEAP_COIL_ENTRY_BLEND_SECONDS, elapsed)
	var entry_yaw := atan2(entry_velocity.x, entry_velocity.z)
	var coil_yaw := entry_yaw if desired.is_zero_approx() else atan2(desired.x, desired.z)
	var yaw := lerp_angle(entry_yaw, coil_yaw, blend)
	var entry_speed := entry_velocity.length()
	var speed_floor := lerpf(entry_speed, minf(speed, entry_speed
		* (1.0 + LEAP_COIL_ENTRY_SPEED_GAIN)), blend)
	var blended_speed := maxf(speed_floor, lerpf(entry_speed, desired.length(), blend))
	return Vector3(sin(yaw), 0.0, cos(yaw)) * blended_speed


static func clamp_to_arena(world_pos: Vector3) -> Vector3:
	return Vector3(
		clampf(world_pos.x, ARENA_MIN_X, ARENA_MAX_X),
		world_pos.y,
		clampf(world_pos.z, ARENA_MIN_Z, ARENA_MAX_Z),
	)


static func planar_distance(first: Vector3, second: Vector3) -> float:
	return Vector2(first.x - second.x, first.z - second.z).length()


static func steer_patrol(desired: Vector3, heading: Vector3, delta: float) -> Vector3:
	if desired.is_zero_approx() or heading.is_zero_approx():
		return desired
	var speed := desired.length()
	var turn_budget := speed * delta / PATROL_TURN_RADIUS_METERS
	var yaw := atan2(heading.x, heading.z)
	var goal := atan2(desired.x, desired.z)
	var next := rotate_toward(yaw, goal, turn_budget)
	return Vector3(sin(next), 0.0, cos(next)) * speed


static func compute_perimeter_patrol_velocity(
	boss_pos: Vector3,
	phase_index: int,
	clock_seconds: float,
	orbit_sign: float,
	target_pos: Vector3 = Vector3.ZERO,
) -> Vector3:
	var focus := Vector3(
		clampf(
			target_pos.x * PATROL_FOCUS_TARGET_RATIO
			+ sin(clock_seconds * PATROL_FOCUS_DRIFT_RADIANS_PER_SECOND) * PATROL_FOCUS_DRIFT_METERS,
			-4.5, 4.5
		),
		0.0,
		clampf(
			target_pos.z * PATROL_FOCUS_TARGET_RATIO
			+ cos(clock_seconds * PATROL_FOCUS_DRIFT_RADIANS_PER_SECOND) * PATROL_FOCUS_DRIFT_METERS,
			-4.5, 4.5
		),
	)
	var weave := clock_seconds * PATROL_WEAVE_RADIANS_PER_SECOND
	var trap_r := PATROL_RING_RADIUS_METERS + sin(weave) * PATROL_WEAVE_METERS
	var radial := Vector3(boss_pos.x - focus.x, 0.0, boss_pos.z - focus.z)
	var dist := radial.length()
	var outward := radial / dist if dist > 0.05 else Vector3.BACK
	var sign_dir := 1.0 if orbit_sign >= 0.0 else -1.0
	var tangent := Vector3(-outward.z, 0.0, outward.x) * sign_dir
	var ring_err := clampf((trap_r - dist) * 0.30, -1.0, 1.0)
	var speed := get_slither_speed(phase_index) * PATROL_SPEED_MULTIPLIER
	var radial_speed := cos(weave) * PATROL_WEAVE_METERS * PATROL_WEAVE_RADIANS_PER_SECOND
	var goal_dir := (
		tangent + outward * (ring_err * PATROL_RADIAL_CORRECTION + radial_speed / speed)
		+ _boundary_steer(boss_pos)
	)
	goal_dir.y = 0.0
	goal_dir = tangent if goal_dir.is_zero_approx() else goal_dir.normalized()

	return goal_dir * speed


static func compute_evasive_patrol_velocity(
	boss_pos: Vector3, target_pos: Vector3, phase_index: int, clock_seconds: float,
	orbit_sign: float, focus: Vector3
) -> Vector3:
	var patrol := compute_perimeter_patrol_velocity(
		boss_pos, phase_index, clock_seconds, orbit_sign, focus
	) * ACTIVE_PATROL_SPEED_MULTIPLIER
	var away := Vector3(boss_pos.x - target_pos.x, 0.0, boss_pos.z - target_pos.z)
	var distance := away.length()
	if distance < 0.01 or distance >= EVADE_PLAYER_DISTANCE_METERS:
		return patrol
	var pressure := 1.0 - smoothstep(0.0, EVADE_PLAYER_DISTANCE_METERS, distance)
	var direction := patrol.normalized() + away.normalized() * (pressure * EVADE_PLAYER_WEIGHT)
	direction += _boundary_steer(boss_pos) * pressure
	if direction.is_zero_approx():
		return patrol
	return direction.normalized() * patrol.length() * lerpf(1.0, EVADE_SPEED_MULTIPLIER, pressure)


static func compute_encircle_patrol_velocity(
	boss_pos: Vector3,
	center_pos: Vector3,
	radius_meters: float,
	phase_index: int,
	orbit_sign: float,
	clock_seconds: float = 0.0,
) -> Vector3:
	var offset := Vector3(boss_pos.x - center_pos.x, 0.0, boss_pos.z - center_pos.z)
	var dist := offset.length()
	var outward := offset / dist if dist > 0.05 else Vector3.BACK
	var sign_dir := 1.0 if orbit_sign >= 0.0 else -1.0
	var tangent := Vector3(-outward.z, 0.0, outward.x) * sign_dir
	var radial_fix := clampf((radius_meters - dist) * 0.65, -1.0, 1.0)
	var weave := outward * (sin(clock_seconds * ENCIRCLE_WEAVE_RADIANS_PER_SECOND) * 0.42)
	var move_dir := tangent + outward * radial_fix + weave + _boundary_steer(boss_pos) * 0.5
	move_dir.y = 0.0
	move_dir = tangent if move_dir.is_zero_approx() else move_dir.normalized()
	return move_dir * (get_slither_speed(phase_index) * ENCIRCLE_SPEED_MULTIPLIER)


static func apply_serpent_weave(
	base_dir: Vector3, clock_seconds: float, amp: float = 0.55
) -> Vector3:
	var dir := Vector3(base_dir.x, 0.0, base_dir.z)
	if dir.is_zero_approx():
		dir = Vector3.BACK
	dir = dir.normalized()
	var perp := Vector3(-dir.z, 0.0, dir.x)
	return (dir + perp * (sin(clock_seconds * EVADE_WEAVE_RADIANS_PER_SECOND) * amp)).normalized()


static func steer_heading(
	current_dir: Vector3, desired_dir: Vector3, max_turn_rate_rad: float, delta: float
) -> Vector3:
	var cur := Vector3(current_dir.x, 0.0, current_dir.z)
	var tgt := Vector3(desired_dir.x, 0.0, desired_dir.z)
	if cur.is_zero_approx():
		cur = Vector3.BACK
	else:
		cur = cur.normalized()
	if tgt.is_zero_approx():
		return cur
	tgt = tgt.normalized()
	var cur_yaw := atan2(cur.x, cur.z)
	var tgt_yaw := atan2(tgt.x, tgt.z)
	var max_step := maxf(max_turn_rate_rad * maxf(delta, 0.0), 0.0)
	var step := clampf(wrapf(tgt_yaw - cur_yaw, -PI, PI), -max_step, max_step)
	var next_yaw := cur_yaw + step
	return Vector3(sin(next_yaw), 0.0, cos(next_yaw))


static func body_turn_rate(speed: float) -> float:
	# A head that stops also stops turning. Pivoting in place would leave a fold in the route.
	return speed / BODY_TURN_RADIUS_METERS


static func steer_inside_arena(
	position: Vector3, heading: Vector3, desired: Vector3, turn_radius: float
) -> Vector3:
	## Limits how directly the head may approach a wall so it always has room to curve away.
	var flat := Vector2(desired.x, desired.z).normalized()
	if flat.is_zero_approx():
		return desired
	var reach := turn_radius * WALL_TURN_MARGIN
	var low := Vector2(position.x - ARENA_MIN_X, position.z - ARENA_MIN_Z)
	var high := Vector2(ARENA_MAX_X - position.x, ARENA_MAX_Z - position.z)
	var current := Vector2(heading.x, heading.z)
	for axis: int in range(2):
		var other := 1 - axis
		var outward := signf(flat[axis])
		var limit := _approach_limit(high[axis] if outward > 0.0 else low[axis], reach)
		if absf(flat[axis]) <= limit:
			continue
		# Keep turning the way the head already points instead of reversing at the wall.
		var side := signf(current[other]) if absf(current[other]) > 0.01 else signf(flat[other])
		side = 1.0 if is_zero_approx(side) else side
		var along := sqrt(1.0 - limit * limit)
		var corner_limit := _approach_limit(high[other] if side > 0.0 else low[other], reach)
		if along <= corner_limit:
			flat[axis] = outward * limit
			flat[other] = side * along
		else:
			flat[axis] = -outward * sqrt(1.0 - corner_limit * corner_limit)
			flat[other] = side * corner_limit
			break
	var goal := _turn_away_from_walls(current, flat, low, high, reach)
	return _keep_room_to_turn(position, current, goal, turn_radius)


static func _turn_away_from_walls(
	current: Vector2, goal: Vector2, low: Vector2, high: Vector2, reach: float
) -> Vector2:
	# The shortest turn can sweep the head through a wall. Turn the long way round instead.
	for axis: int in range(2):
		for outward: float in [-1.0, 1.0]:
			if (high[axis] if outward > 0.0 else low[axis]) >= reach:
				continue
			var normal := Vector2.ZERO
			normal[axis] = outward
			var from := normal.angle_to(current)
			var to := normal.angle_to(goal)
			if from * to < 0.0 and absf(from) + absf(to) < PI:
				goal = -normal
	return goal


static func _keep_room_to_turn(
	position: Vector3, current: Vector2, goal: Vector2, radius: float
) -> Vector3:
	## In a corner a turn may fit but leave no way out of it. Take the turn that does.
	var at := Vector2(position.x, position.z)
	var turn := current.angle_to(goal)
	var pivot := current.rotated(signf(turn) * PI * 0.5) * radius
	var fits := true
	for part: float in [0.5, 1.0]:
		fits = fits and _arena_overflow(at + pivot - pivot.rotated(turn * part), 0.0) <= 0.0
	var arrival := at + pivot - pivot.rotated(turn) + goal * TURN_LOOKAHEAD_METERS
	var side := goal.rotated(PI * 0.5) * radius
	if (
		not fits
		or minf(_arena_overflow(arrival + side, radius), _arena_overflow(arrival - side, radius))
		> 0.0
	):
		side = current.rotated(PI * 0.5) * radius
		var left := _arena_overflow(at + side, radius)
		goal = side if left <= _arena_overflow(at - side, radius) else -side
	return Vector3(goal.x, 0.0, goal.y)


static func _arena_overflow(center: Vector2, radius: float) -> float:
	return radius + maxf(
		maxf(ARENA_MIN_X - center.x, center.x - ARENA_MAX_X),
		maxf(ARENA_MIN_Z - center.y, center.y - ARENA_MAX_Z)
	)


static func _approach_limit(room: float, reach: float) -> float:
	# A circle of this radius reaches the wall exactly when the head runs parallel to it.
	var parallel := 1.0 - clampf(room / reach, 0.0, 1.0)
	return sqrt(1.0 - parallel * parallel)


static func lunge_speed_ratio(progress: float) -> float:
	var launch := smoothstep(0.0, LUNGE_LAUNCH_FRACTION, progress)
	var brake := smoothstep(1.0 - LUNGE_BRAKE_FRACTION, 1.0, progress)
	return (
		LUNGE_PEAK_GAIN * lerpf(LUNGE_LAUNCH_SPEED_RATIO, 1.0, launch)
		* lerpf(1.0, LUNGE_BRAKE_SPEED_RATIO, brake)
	)


static func step_slither_rhythm(state: Dictionary, delta: float) -> Dictionary:
	if state.is_empty():
		state["phase"] = randf() * TAU
		state["freq"] = randf_range(RHYTHM_MIN_FREQ, RHYTHM_MAX_FREQ)
		state["target_freq"] = state["freq"]
		state["amp"] = randf_range(RHYTHM_MIN_AMP, RHYTHM_MAX_AMP)
		state["target_amp"] = state["amp"]
		state["speed"] = randf_range(RHYTHM_MIN_SPEED, RHYTHM_MAX_SPEED)
		state["target_speed"] = state["speed"]
		state["retarget_left"] = randf_range(
			RHYTHM_RETARGET_MIN_SECONDS, RHYTHM_RETARGET_MAX_SECONDS
		)
	var step := maxf(delta, 0.0)
	state["retarget_left"] = float(state["retarget_left"]) - step
	if float(state["retarget_left"]) <= 0.0:
		state["target_freq"] = randf_range(RHYTHM_MIN_FREQ, RHYTHM_MAX_FREQ)
		state["target_amp"] = randf_range(RHYTHM_MIN_AMP, RHYTHM_MAX_AMP)
		state["target_speed"] = randf_range(RHYTHM_MIN_SPEED, RHYTHM_MAX_SPEED)
		state["retarget_left"] = randf_range(
			RHYTHM_RETARGET_MIN_SECONDS, RHYTHM_RETARGET_MAX_SECONDS
		)
	var blend := 1.0 - exp(-RHYTHM_BLEND_RATE * step)
	var freq := lerpf(float(state["freq"]), float(state["target_freq"]), blend)
	var amp := lerpf(float(state["amp"]), float(state["target_amp"]), blend)
	var speed := lerpf(float(state["speed"]), float(state["target_speed"]), blend)
	var phase := float(state["phase"]) + step * freq
	state["freq"] = freq
	state["amp"] = amp
	state["speed"] = speed
	state["phase"] = phase
	return {
		"wave": sin(phase) * amp,
		"speed_scale": clampf(speed + RHYTHM_STROKE_GAIN * cos(phase * 2.0), 0.65, 1.35),
	}


static func apply_velocity_inertia(
	current_vel: Vector3,
	desired_vel: Vector3,
	heading: Vector3,
	delta: float,
	accel_rate: float = INERTIA_ACCEL_RATE,
	decel_rate: float = INERTIA_DECEL_RATE,
) -> Vector3:
	var step := maxf(delta, 0.0)
	var cur_speed := Vector2(current_vel.x, current_vel.z).length()
	var des_planar := Vector3(desired_vel.x, 0.0, desired_vel.z)
	var des_speed := des_planar.length()
	var cur_dir := Vector3(heading.x, 0.0, heading.z)
	cur_dir = Vector3.BACK if cur_dir.is_zero_approx() else cur_dir.normalized()
	if des_speed < 0.01:
		var coast := lerpf(cur_speed, 0.0, 1.0 - exp(-decel_rate * step))
		return cur_dir * coast
	var des_dir := des_planar / des_speed
	var turn_dot := clampf(cur_dir.dot(des_dir), -1.0, 1.0)
	var corner_factor := lerpf(
		INERTIA_CORNER_MIN_SPEED, 1.0, clampf((turn_dot + 0.2) / 1.2, 0.0, 1.0)
	)
	var target_speed := des_speed * corner_factor
	var rate := accel_rate if target_speed > cur_speed else decel_rate
	var next_speed := lerpf(cur_speed, target_speed, 1.0 - exp(-rate * step))
	var steered_dir := steer_patrol(des_dir * maxf(next_speed, 0.5), cur_dir, step).normalized()
	return steered_dir * next_speed


static func compute_predator_slither_velocity(
	boss_pos: Vector3,
	target_pos: Vector3,
	phase_index: int,
	clock_seconds: float,
	orbit_sign: float,
	wave_override: float = NAN,
	speed_scale: float = 1.0,
) -> Vector3:
	var to_target := target_pos - boss_pos
	to_target.y = 0.0
	var dist := to_target.length()
	var radial_dir := to_target / dist if dist > 0.01 else Vector3.BACK
	var tangent_dir := (
		Vector3(-radial_dir.z, 0.0, radial_dir.x) * (1.0 if orbit_sign >= 0.0 else -1.0)
	)

	var radial_push := 0.0
	if dist > PREFERRED_MAX_DISTANCE_METERS:
		radial_push = clampf((dist - PREFERRED_MAX_DISTANCE_METERS) * 0.4, 0.25, 1.0)
	elif dist < PREFERRED_MIN_DISTANCE_METERS:
		radial_push = -clampf((PREFERRED_MIN_DISTANCE_METERS - dist) * 0.45, 0.3, 1.0)

	var goal_dir := (
		tangent_dir * 0.72
		+ radial_dir * (radial_push * RADIAL_STEER_WEIGHT)
		+ _boundary_steer(boss_pos)
	)
	goal_dir.y = 0.0
	goal_dir = tangent_dir if goal_dir.is_zero_approx() else goal_dir.normalized()

	var perp_dir := Vector3(-goal_dir.z, 0.0, goal_dir.x)
	var zigzag := (
		sin(clock_seconds * SLITHER_WEAVE_FREQUENCY) * SLITHER_WEAVE_AMPLITUDE
		if is_nan(wave_override)
		else wave_override
	)
	var move_dir := (goal_dir + perp_dir * zigzag).normalized()
	return move_dir * (get_slither_speed(phase_index) * PREDATOR_SPEED_MULTIPLIER * speed_scale)


static func compute_flank_reposition_velocity(
	boss_pos: Vector3,
	target_pos: Vector3,
	phase_index: int,
	clock_seconds: float,
	orbit_sign: float,
	wave_override: float = NAN,
	speed_scale: float = 1.0,
) -> Vector3:
	var to_target := Vector3(target_pos.x - boss_pos.x, 0.0, target_pos.z - boss_pos.z)
	var dist := to_target.length()
	var radial := to_target / dist if dist > 0.05 else Vector3.BACK
	var tangent := Vector3(-radial.z, 0.0, radial.x) * (1.0 if orbit_sign >= 0.0 else -1.0)
	var radial_fix := clampf((dist - FLANK_PREFERRED_DISTANCE_METERS) * 0.35, -0.85, 0.85)
	var weave_val := (
		sin(clock_seconds * EVADE_WEAVE_RADIANS_PER_SECOND) * 0.32
		if is_nan(wave_override)
		else wave_override
	)
	var weave := radial * weave_val
	var dir := tangent + radial * radial_fix + weave + _boundary_steer(boss_pos) * 0.85
	dir.y = 0.0
	dir = tangent if dir.is_zero_approx() else dir.normalized()
	return dir * (get_slither_speed(phase_index) * FLANK_SPEED_MULTIPLIER * speed_scale)


static func compute_lunge_path_velocity(
	lunge_dir: Vector3,
	progress: float,
	speed_meters: float,
	boss_pos: Vector3,
	orbit_sign: float,
	current_heading: Vector3,
	delta: float,
) -> Vector3:
	var forward := Vector3(lunge_dir.x, 0.0, lunge_dir.z)
	forward = Vector3.BACK if forward.is_zero_approx() else forward.normalized()
	var side := Vector3(-forward.z, 0.0, forward.x) * (1.0 if orbit_sign >= 0.0 else -1.0)
	var wave := cos(progress * TAU) * LUNGE_WAVE_AMPLITUDE_METERS * 0.45
	var turn_radius := maxf(speed_meters / LUNGE_TURN_RATE_RADIANS, BODY_TURN_RADIUS_METERS)
	var desired := steer_inside_arena(
		boss_pos, current_heading, forward + side * wave, turn_radius
	)
	var turn_rate := minf(LUNGE_TURN_RATE_RADIANS, body_turn_rate(speed_meters))
	var heading := steer_heading(current_heading, desired, turn_rate, delta)
	return heading * speed_meters


static func predict_player_landing_pos(
	player_node: Node3D,
	lead_seconds: float,
	max_lead_meters: float,
	ground_y: float,
) -> Vector3:
	if not is_instance_valid(player_node):
		return Vector3(0.0, ground_y, 0.0)
	var p := player_node.global_position
	var flat_vel := Vector3.ZERO
	if player_node is CharacterBody3D:
		var vel := (player_node as CharacterBody3D).velocity
		flat_vel = Vector3(vel.x, 0.0, vel.z)
	var lead_offset := (flat_vel * maxf(lead_seconds, 0.0)).limit_length(maxf(max_lead_meters, 0.0))
	return clamp_to_arena(Vector3(p.x + lead_offset.x, ground_y, p.z + lead_offset.z))


static func coil_circle(body: PackedVector3Array, radii: PackedFloat32Array) -> Array[Vector3]:
	## The middle of a coiled body and a point on its outer edge, both seen from the head.
	var low := Vector3.INF
	var high := -Vector3.INF
	for point: Vector3 in body:
		low = low.min(point)
		high = high.max(point)
	var middle := (low + high) * 0.5 - body[0]
	middle.y = 0.0
	var reach := 0.0
	for i: int in range(body.size()):
		reach = maxf(reach, planar_distance(body[i] - body[0], middle) + radii[i])
	return [middle, middle + Vector3.RIGHT * reach]


static func fit_coil_landing(spot: Vector3, body: PackedVector3Array) -> Vector3:
	## Moves a landing spot of the head so that the whole coil comes down inside the arena.
	## Rings pressed flat against the edge would fold the body.
	var low := Vector3.ZERO
	var high := Vector3.ZERO
	for point: Vector3 in body:
		low = low.min(point - body[0])
		high = high.max(point - body[0])
	return Vector3(
		clampf(spot.x, ARENA_MIN_X - low.x, ARENA_MAX_X - high.x), spot.y,
		clampf(spot.z, ARENA_MIN_Z - low.z, ARENA_MAX_Z - high.z),
	)


static func collect_mud_zones(tree_owner: Node) -> Array[MudZone]:
	var zones: Array[MudZone] = []
	if not is_instance_valid(tree_owner) or not tree_owner.is_inside_tree():
		return zones
	for node: Node in tree_owner.get_tree().get_nodes_in_group(MudZone.MUD_ZONE_GROUP):
		var mud := node as MudZone
		if mud != null and mud.enabled:
			zones.append(mud)
	return zones


static func filter_landing_spot(tree_owner: Node, desired: Vector3, ground_y: float) -> Vector3:
	var pos := clamp_to_arena(Vector3(desired.x, ground_y, desired.z))
	for mud: MudZone in collect_mud_zones(tree_owner):
		var mud_pos := mud.global_position
		var clear_radius := maxf(mud.size.x, mud.size.y) * 0.5 + 1.2
		var offset := Vector2(pos.x - mud_pos.x, pos.z - mud_pos.z)
		if offset.length() < clear_radius:
			var push_dir := Vector2(-mud_pos.x, -mud_pos.z)
			push_dir = Vector2.RIGHT if push_dir.is_zero_approx() else push_dir.normalized()
			pos.x = mud_pos.x + push_dir.x * clear_radius
			pos.z = mud_pos.z + push_dir.y * clear_radius
			pos = clamp_to_arena(pos)
	return pos


static func compute_fan_directions(
	aim_dir: Vector3, count: int, total_span_deg: float
) -> Array[Vector3]:
	var dirs: Array[Vector3] = []
	var base_ang := atan2(aim_dir.x, aim_dir.z)
	var span_rad := deg_to_rad(total_span_deg)
	for idx in range(count):
		var frac := 0.0 if count <= 1 else (float(idx) / float(count - 1) - 0.5)
		var ang := base_ang + frac * span_rad
		dirs.append(Vector3(sin(ang), 0.0, cos(ang)))
	return dirs


static func load_texture_safe(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path) and FileAccess.file_exists(res_path + ".import"):
		var res := ResourceLoader.load(res_path) as Texture2D
		if res != null:
			return res
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


static func _boundary_steer(pos: Vector3) -> Vector3:
	var steer := Vector3.ZERO
	if pos.x < ARENA_MIN_X + BOUNDARY_MARGIN_METERS:
		steer.x += 1.0
	elif pos.x > ARENA_MAX_X - BOUNDARY_MARGIN_METERS:
		steer.x -= 1.0
	if pos.z < ARENA_MIN_Z + BOUNDARY_MARGIN_METERS:
		steer.z += 1.0
	elif pos.z > ARENA_MAX_Z - BOUNDARY_MARGIN_METERS:
		steer.z -= 1.0
	return steer
