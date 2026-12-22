@tool
extends RefCounted
## Records the head's route and fits a length-preserving centerline through a pose guide.

const SAMPLE_STEP_METERS := 0.22
const TRAIL_MARGIN_METERS := 9.0
const SMOOTH_RADIUS_METERS := 1.05
const MAX_YAW_PER_SAMPLE := 0.17
const MAX_PITCH_PER_SAMPLE := 0.13
const HEIGHT_BRAKE_SHARE := 0.8
const MAX_ROUTE_GAP_METERS := 0.9
const PRESHARPEN_ITERATIONS := 4
const EPSILON := 0.00001
const CONTACT_STRIDE := 3
const CONTACT_NEIGHBOR_METERS := 4.0
# Long enough for the body to climb onto a crossing without a sharp bend.
const CONTACT_RAMP_METERS := 4.2
const CONTACT_GAP_METERS := 0.10
const CONTACT_RESPONSE := 11.0
const CONTACT_RELEASE := 4.0
# Settle quickly once the body stops, so it does not keep creeping while it lies still.
const CONTACT_RELEASE_STILL := 11.0
# Two layers of body under the crossing part.
const MAX_SEPARATION_LIFT_METERS := 3.8
const CONTACT_LOOKAHEAD_LINKS := 12
# Neighboring joints are never further apart than this share of a link.
const CONTACT_SKIP_LINK_SHARE := 1.3
# Height gained per link when a posed front climbs from its plant onto the body.
const SUPPORT_CLIMB_PER_LINK_METERS := 0.15
const BODY_RESPONSE_METERS_PER_SECOND := 30.0
const MAX_UNLIMITED_STEP_METERS := 0.70
const RESPONSE_ATTEMPTS := 3
const TUNNEL_JOIN_SECONDS := 0.45
const MAX_TUNNEL_BEND := 0.17
const RELAX_ROUNDS := 90
const RELAX_SHARE := 0.6
const HOLE_CLEAR_LINKS := 14
const CONTACT_RELEASE_AT_HOLE := 14.0
const HUMP_SETTLE_PER_SECOND := 2.6
const HUMP_KEEP_METERS := 9.0
# The body cannot lie flat right beside a steep hole, so a low arch stays there.
const HUMP_REST_METERS := 0.9
const HUMP_REST_LENGTH_METERS := 11.0
const MAX_ROOT_YAW_RADIANS_PER_SECOND := 8.0
const REJOIN_START_METERS := 0.25
const REJOIN_FULL_METERS := 1.20
const REJOIN_LOOKAHEAD_LINKS := 6
const PLANT_ITERATIONS := 80
const PLANT_TOLERANCE_METERS := 0.0004
const PLANT_BLEND_LINKS := 10
const MAX_PLANTED_BEND := 0.205
const PLANTED_RESPONSE_METERS_PER_SECOND := 13.0
const PLANTED_MAX_TRACKING_METERS_PER_SECOND := 44.0
const PLANTED_MAX_CATCH_UP_METERS := 1.1
const PLANTED_SWING_ITERATIONS := 16
const PLANTED_SWING_FLOOR_TOLERANCE_METERS := 0.015
const PLANTED_GROUND_AIM_TOLERANCE_METERS := 0.04

var _trail := PackedVector3Array()
var _contact := PackedFloat32Array()
var _contact_head := Vector3.INF
var _tunnel_offsets := PackedVector3Array()
var _tunnel_seconds := 0.0
var _live_head := Vector3.ZERO
var _until_sample := SAMPLE_STEP_METERS
var _max_samples := 0


func reset(points: PackedVector3Array, body_length: float) -> void:
	_live_head = points[0]
	_trail = points.duplicate()
	_contact.clear()
	_until_sample = SAMPLE_STEP_METERS
	_max_samples = ceili((body_length + TRAIL_MARGIN_METERS) / SAMPLE_STEP_METERS) + 2


func reroute(points: PackedVector3Array) -> void:
	## Continues from where the body really lies. The heights of its crossings stay as they are.
	_live_head = points[0]
	_trail = points.duplicate()
	_until_sample = SAMPLE_STEP_METERS


func record(head: Vector3) -> void:
	var offset := head - _live_head
	var length := offset.length()
	if length < EPSILON:
		return
	var direction := offset / length
	var distance := _until_sample
	while distance <= length:
		_trail.insert(0, _live_head + direction * distance)
		distance += SAMPLE_STEP_METERS
	_until_sample = distance - length
	_live_head = head
	if _trail.size() > _max_samples:
		_trail.resize(_max_samples)


func settle_humps(delta: float) -> void:
	## The arch the head left in the air sinks to the ground once the head has moved on.
	var ratio := exp(-HUMP_SETTLE_PER_SECOND * delta)
	var beside := _beside_holes(_trail, 0.0, int(HUMP_REST_LENGTH_METERS / SAMPLE_STEP_METERS))
	for i: int in range(int(HUMP_KEEP_METERS / SAMPLE_STEP_METERS), _trail.size()):
		var rest := HUMP_REST_METERS * beside[i]
		if _trail[i].y > rest:
			_trail[i].y = lerpf(rest, _trail[i].y, ratio)


func crossing_lift(joint: int) -> float:
	return _contact[joint] if joint < _contact.size() else 0.0


func trail(spacing: float, count: int) -> PackedVector3Array:
	var path := _trail.duplicate()
	if _live_head.distance_squared_to(path[0]) > EPSILON * EPSILON:
		path.insert(0, _live_head)
	# Past its end the route goes on level. Following the slope of a ring would lead it below
	# the ground, as if the tail were in a tunnel.
	var end := path[path.size() - 1]
	var onward := end - path[path.size() - 2]
	path.append(end + Vector3(onward.x, 0.0, onward.z).normalized() * TRAIL_MARGIN_METERS)
	return sample(path, spacing, count)


func solve(
	guide: PackedVector3Array, radii: PackedFloat32Array, spacing: float,
	delta: float, floor_y: float, grounded: bool,
	previous: PackedVector3Array = PackedVector3Array(), keep_previous_pitch: float = 0.0,
	tunneling: bool = false
) -> PackedVector3Array:
	var count := radii.size()
	var smooth := smooth_path(sample(guide, spacing, guide.size()), spacing)
	# A head that digs in does not climb over what lies in front of it.
	var lookahead := 0 if tunneling else CONTACT_LOOKAHEAD_LINKS
	_separate(smooth, radii, spacing, delta, grounded, floor_y, lookahead)
	if tunneling:
		return _follow_tunnel(smooth, spacing, count, previous, delta)
	_tunnel_offsets.clear()
	_tunnel_seconds = 0.0
	var path := sample(smooth, spacing, count)
	var tracking := delta > 0.0 and previous.size() == count
	var response := 1.0
	var settled := previous
	if tracking:
		# Move the head directly. Rate-limit the bend of the body relative to that head.
		settled = _slide_forward(previous, path[0], spacing)
		response = minf(1.0, BODY_RESPONSE_METERS_PER_SECOND * delta / _pose_change(path, previous))
	var result := _bend(
		path, radii, spacing, delta, floor_y, settled, keep_previous_pitch, response
	)
	if tracking:
		# Steering back to the route can move the body further than the route itself moved.
		var limit := maxf(BODY_RESPONSE_METERS_PER_SECOND * delta, MAX_UNLIMITED_STEP_METERS)
		for _attempt: int in range(RESPONSE_ATTEMPTS):
			var change := _pose_change(result, previous)
			if change <= limit:
				break
			response *= limit / change
			result = _bend(
				path, radii, spacing, delta, floor_y, settled, keep_previous_pitch, response
			)
	return result


func _follow_tunnel(
	path: PackedVector3Array, spacing: float, count: int,
	previous: PackedVector3Array, delta: float
) -> PackedVector3Array:
	var result := thread(path, spacing, count)
	if is_zero_approx(_tunnel_seconds) and previous.size() == count:
		# The body does not lie exactly on the new route yet. Let it slide over gradually.
		var settled := _slide_forward(previous, path[0], spacing)
		_tunnel_offsets.resize(count)
		for i: int in range(count):
			_tunnel_offsets[i] = settled[i] - result[i]
	_tunnel_seconds += delta
	var share := 1.0 - smoothstep(0.0, TUNNEL_JOIN_SECONDS, _tunnel_seconds)
	if share > 0.0 and not _tunnel_offsets.is_empty():
		for i: int in range(1, count):
			result[i] += _tunnel_offsets[i] * share
	var folds := Vector2i(1, count - 2)
	for _round: int in range(RELAX_ROUNDS):
		folds = _relax_folds(result, maxi(1, folds.x - 1), mini(count - 2, folds.y + 1))
		if folds.x > folds.y:
			break
	return thread(result, spacing, count)


static func _relax_folds(points: PackedVector3Array, first: int, last: int) -> Vector2i:
	## Pulls joints that are bent too far toward their neighbors. Returns the range that still
	## had any, which is empty (x > y) once the body is smooth.
	var folds := Vector2i(last + 1, first - 1)
	var limit := cos(MAX_TUNNEL_BEND)
	for i: int in range(first, last + 1):
		var before := (points[i] - points[i - 1]).normalized()
		if before.dot((points[i + 1] - points[i]).normalized()) < limit:
			points[i] = points[i].lerp((points[i - 1] + points[i + 1]) * 0.5, RELAX_SHARE)
			folds = Vector2i(mini(folds.x, i), maxi(folds.y, i))
	return folds


static func thread(path: PackedVector3Array, spacing: float, count: int) -> PackedVector3Array:
	## Puts every joint exactly on the route, one link apart. In a tunnel any drift would show,
	## because the whole body has to come through the same hole.
	var result := PackedVector3Array()
	result.resize(count)
	result[0] = path[0]
	var segment := 1
	for i: int in range(1, count):
		var from := result[i - 1]
		while (segment < path.size() - 1
				and from.distance_squared_to(path[segment]) < spacing * spacing):
			segment += 1
		var start := path[segment - 1]
		var along := path[segment] - start
		var offset := start - from
		# Where the route leaves the sphere of one link around the previous joint.
		var a := maxf(along.length_squared(), EPSILON)
		var b := offset.dot(along)
		var inside := maxf(0.0, b * b - a * (offset.length_squared() - spacing * spacing))
		result[i] = start + along * ((sqrt(inside) - b) / a)
	return result


static func hang(
	guide: PackedVector3Array, radii: PackedFloat32Array, spacing: float, floor_y: float
) -> PackedVector3Array:
	## Lays the body along a curve in the air. A link that points straight up has no compass
	## heading, so bends are limited in space here instead of by yaw and pitch.
	var path := sample(
		smooth_path(sample(guide, spacing, guide.size()), spacing), spacing, radii.size()
	)
	var result := path.duplicate()
	var direction := (path[1] - path[0]).normalized()
	for i: int in range(1, path.size()):
		var goal := (path[i] - path[i - 1]).normalized()
		var ahead := mini(i + REJOIN_LOOKAHEAD_LINKS, path.size() - 1)
		var drift := path[i - 1].distance_to(result[i - 1])
		if ahead > i and drift > REJOIN_START_METERS:
			goal = goal.slerp(
				(path[ahead] - result[i - 1]).normalized(),
				smoothstep(REJOIN_START_METERS, REJOIN_FULL_METERS, drift)
			)
		var bend := direction.angle_to(goal)
		if bend > MAX_PLANTED_BEND:
			var axis := direction.cross(goal)
			axis = Vector3.UP if axis.length_squared() < EPSILON else axis.normalized()
			goal = direction.rotated(axis, MAX_PLANTED_BEND)
		direction = goal
		var lowest := floor_y + radii[i]
		if result[i - 1].y + direction.y * spacing < lowest:
			direction.y = clampf((lowest - result[i - 1].y) / spacing, -1.0, 1.0)
			var flat := Vector2(direction.x, direction.z).normalized()
			flat *= sqrt(1.0 - direction.y * direction.y)
			direction = Vector3(flat.x, direction.y, flat.y)
		result[i] = result[i - 1] + direction * spacing
	return result


static func rests_on_route(
	points: PackedVector3Array, route: PackedVector3Array, spacing: float
) -> bool:
	## A leap starts from the route. A body that still lags behind it would jump there at once.
	var goal := sample(route, spacing, points.size())
	for i: int in range(points.size()):
		if points[i].distance_to(goal[i]) > MAX_ROUTE_GAP_METERS:
			return false
	return true


static func _slide_forward(
	previous: PackedVector3Array, head: Vector3, spacing: float
) -> PackedVector3Array:
	## A body that cannot reach its route yet keeps sliding along its own shape. Holding its
	## angles instead would drag it sideways as one stiff piece and never bring it back.
	var forward := previous[0] - previous[1]
	var step := head - previous[0]
	step.y = 0.0
	if step.length_squared() <= EPSILON or step.dot(forward) <= 0.0:
		return previous
	var route := previous.duplicate()
	route.insert(0, Vector3(head.x, previous[0].y, head.z))
	return sample(route, spacing, previous.size())


static func _pose_change(pose: PackedVector3Array, previous: PackedVector3Array) -> float:
	var head_shift := pose[0] - previous[0]
	var change := EPSILON
	for i: int in range(1, previous.size()):
		var trail_step := pose[i].distance_to(previous[i])
		var rigid_step := pose[i].distance_to(previous[i] + head_shift)
		change = maxf(change, minf(trail_step, rigid_step))
	return change


static func _bend(
	path: PackedVector3Array, radii: PackedFloat32Array, spacing: float, delta: float,
	floor_y: float, previous: PackedVector3Array, keep_previous_pitch: float,
	response: float
) -> PackedVector3Array:
	var count := radii.size()
	var result := path.duplicate()
	var yaw := 0.0
	var pitch := 0.0
	var nearest := 0
	for i: int in range(1, count):
		var goal := path[i] - path[i - 1]
		# A fold tighter than the body can bend pushes it off the route. Steer back to the route
		# instead of copying its angles, or the rest of the body drifts away and flips over.
		while (nearest + 1 < count and _planar_squared(path[nearest + 1], result[i - 1])
				<= _planar_squared(path[nearest], result[i - 1])):
			nearest += 1
		var drift := sqrt(_planar_squared(path[nearest], result[i - 1]))
		if drift > REJOIN_START_METERS and nearest + REJOIN_LOOKAHEAD_LINKS < count:
			var back := path[nearest + REJOIN_LOOKAHEAD_LINKS] - result[i - 1]
			var along := path[nearest + 1] - path[nearest]
			goal = along.lerp(
				back.normalized() * spacing,
				smoothstep(REJOIN_START_METERS, REJOIN_FULL_METERS, drift)
			)
		var heading := atan2(goal.x, goal.z) if Vector2(goal.x, goal.z).length() > EPSILON else yaw
		if response < 1.0:
			var old := previous[i] - previous[i - 1]
			if Vector2(old.x, old.z).length() > EPSILON:
				heading = lerp_angle(atan2(old.x, old.z), heading, response)
		if i == 1 and delta > 0.0 and previous.size() == count:
			var prev_root := previous[1] - previous[0]
			if Vector2(prev_root.x, prev_root.z).length() > EPSILON:
				var prev_yaw := atan2(prev_root.x, prev_root.z)
				heading = rotate_toward(prev_yaw, heading, MAX_ROOT_YAW_RADIANS_PER_SECOND * delta)
		yaw = heading if i == 1 else rotate_toward(yaw, heading, MAX_YAW_PER_SAMPLE)
		var tilt := _pitch_to_route(path[i - 1].y, path[i].y, result[i - 1].y, spacing)
		if keep_previous_pitch > 0.0 and previous.size() == count:
			var last_rise := clampf((previous[i].y - previous[i - 1].y) / spacing, -1.0, 1.0)
			tilt = lerpf(tilt, asin(last_rise), keep_previous_pitch)
		var floor_gap := maxf(0.0, result[i - 1].y - floor_y - radii[i])
		tilt = maxf(tilt, safe_descent_pitch(floor_gap, spacing))
		pitch = tilt if i == 1 else move_toward(pitch, tilt, MAX_PITCH_PER_SAMPLE)
		var direction := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
		result[i] = result[i - 1] + direction * spacing
	return result


static func _pitch_to_route(from_y: float, to_y: float, body_y: float, spacing: float) -> float:
	## Follows the slope of the route and closes the gap in height no faster than the body can
	## level out again. Aiming straight at the height would overshoot, more with every joint.
	var gap := (from_y - body_y) / spacing
	var brake := HEIGHT_BRAKE_SHARE * sqrt(2.0 * MAX_PITCH_PER_SAMPLE * absf(gap))
	var catch_up := signf(gap) * minf(asin(minf(1.0, absf(gap))), brake)
	var slope := asin(clampf((to_y - from_y) / spacing, -1.0, 1.0))
	return clampf(slope + catch_up, -PI * 0.5, PI * 0.5)


static func _planar_squared(first: Vector3, second: Vector3) -> float:
	var x := first.x - second.x
	var z := first.z - second.z
	return x * x + z * z


static func smooth_path(path: PackedVector3Array, spacing: float) -> PackedVector3Array:
	var radius := maxi(1, roundi(SMOOTH_RADIUS_METERS / spacing))
	var smooth := path.duplicate()
	for i: int in range(1, path.size() - 1):
		var width := mini(radius, mini(i, path.size() - 1 - i))
		var point := path[i] * float(width + 1)
		for j: int in range(1, width + 1):
			point += (path[i - j] + path[i + j]) * float(width + 1 - j)
		smooth[i] = point / float((width + 1) * (width + 1))
	return smooth


static func presharpen(path: PackedVector3Array, spacing: float) -> PackedVector3Array:
	## Widens the bends so smoothing returns the given path instead of cutting its corners.
	var sharp := path.duplicate()
	for _iteration: int in range(PRESHARPEN_ITERATIONS):
		var smooth := smooth_path(sharp, spacing)
		for i: int in range(path.size()):
			sharp[i] += path[i] - smooth[i]
	return sharp


static func plant_suffix(
	pose: PackedVector3Array, previous: PackedVector3Array, planted: PackedVector3Array,
	radii: PackedFloat32Array, spacing: float, floor_y: float, joint: int, delta: float
) -> PackedVector3Array:
	var result := pose.duplicate()
	var head := pose[0]
	var base := planted[joint]
	var correction := base - pose[joint]
	for i: int in range(1, joint):
		var weight := smoothstep(0.0, float(joint), float(i))
		var align := smoothstep(float(joint - PLANT_BLEND_LINKS), float(joint), float(i))
		var target := (pose[i] + correction * weight).lerp(planted[i], align)
		result[i] = previous[i].move_toward(target, PLANTED_RESPONSE_METERS_PER_SECOND * delta)
		result[i].y = maxf(result[i].y, floor_y + radii[i])
	var base_tangent := (base - planted[joint + 1]).normalized()
	for _iteration: int in range(PLANT_ITERATIONS):
		_fit_from_plant(result, radii, joint, base, base_tangent, spacing, floor_y, 1)
		result[0] = head
		var tangent := (result[1] - head).normalized()
		for i: int in range(1, joint + 1):
			result[i] = fit_link(result[i - 1], result[i], tangent, spacing, floor_y + radii[i])
			tangent = (result[i] - result[i - 1]).normalized()
		if (result[joint].distance_squared_to(base) <= PLANT_TOLERANCE_METERS ** 2
				and tangent.angle_to(-base_tangent) <= MAX_PLANTED_BEND):
			for i: int in range(joint, result.size()):
				result[i] = planted[i]
			return _keep_plant_continuous(result, previous, radii, joint, head, floor_y, delta)
	# Finish from the fixed end. Rotate the front links to reach without opening the seam.
	_fit_from_plant(result, radii, joint, base, base_tangent, spacing, floor_y, 0)
	for i: int in range(joint, result.size()):
		result[i] = planted[i]
	for _iteration: int in range(PLANTED_SWING_ITERATIONS):
		if result[0].distance_squared_to(head) <= PLANT_TOLERANCE_METERS ** 2:
			break
		for i: int in range(1, joint + 1):
			_swing_toward_head(result, radii, i, head, floor_y)
	return _keep_plant_continuous(result, previous, radii, joint, head, floor_y, delta)


static func _keep_plant_continuous(
	pose: PackedVector3Array, previous: PackedVector3Array, radii: PackedFloat32Array,
	joint: int, head: Vector3, floor_y: float, delta: float
) -> PackedVector3Array:
	# A neck that could not follow for a while catches up over several frames, not in one.
	var travel := clampf(
		head.distance_to(previous[0]), PLANTED_MAX_TRACKING_METERS_PER_SECOND * delta,
		PLANTED_MAX_CATCH_UP_METERS
	)
	var limit_squared := travel * travel
	for i: int in range(joint):
		if pose[i].distance_squared_to(previous[i]) > limit_squared:
			# Several curves can reach the same point. Continue from the previous curve if
			# solving from the pose guide would jump to a different one.
			var continuous := previous.duplicate()
			for _iteration: int in range(PLANTED_SWING_ITERATIONS):
				if continuous[0].distance_squared_to(head) <= PLANT_TOLERANCE_METERS ** 2:
					break
				for index: int in range(1, joint + 1):
					_swing_toward_head(continuous, radii, index, head, floor_y, previous, limit_squared)
			return continuous
	return pose


static func _fit_from_plant(
	points: PackedVector3Array, radii: PackedFloat32Array, joint: int,
	base: Vector3, tangent: Vector3, spacing: float, floor_y: float, stop: int
) -> void:
	points[joint] = base
	for i: int in range(joint - 1, stop - 1, -1):
		points[i] = fit_link(points[i + 1], points[i], tangent, spacing, floor_y + radii[i])
		tangent = (points[i] - points[i + 1]).normalized()


static func _swing_toward_head(
	points: PackedVector3Array, radii: PackedFloat32Array, joint: int, head: Vector3, floor_y: float,
	previous: PackedVector3Array = PackedVector3Array(), travel_limit_squared: float = INF
) -> void:
	var pivot := points[joint]
	var to_tip := points[0] - pivot
	var to_goal := head - pivot
	if to_tip.is_zero_approx() or to_goal.is_zero_approx():
		return
	var child := (points[joint - 1] - pivot).normalized()
	var tangent := (pivot - points[joint + 1]).normalized()
	if absf(to_tip.y - to_goal.y) < PLANTED_GROUND_AIM_TOLERANCE_METERS:
		# Finish floor-level aim in the horizontal plane so it cannot press other links down.
		var yaw := wrapf(atan2(to_goal.x, to_goal.z) - atan2(to_tip.x, to_tip.z), -PI, PI)
		if _apply_plant_swing(points, radii, joint, head, floor_y, previous,
				travel_limit_squared, Quaternion(Vector3.UP, yaw)):
			return
	var rotation := Quaternion(to_tip.normalized(), to_goal.normalized())
	var rotated_child := rotation * child
	var bend := tangent.angle_to(rotated_child)
	if bend > MAX_PLANTED_BEND:
		var clamped := tangent.slerp(rotated_child, MAX_PLANTED_BEND / bend).normalized()
		rotation = Quaternion(child, clamped)
	_apply_plant_swing(points, radii, joint, head, floor_y, previous, travel_limit_squared, rotation)


static func _apply_plant_swing(
	points: PackedVector3Array, radii: PackedFloat32Array, joint: int, head: Vector3, floor_y: float,
	previous: PackedVector3Array, travel_limit_squared: float, desired_rotation: Quaternion
) -> bool:
	var pivot := points[joint]
	var to_tip := points[0] - pivot
	var child := (points[joint - 1] - pivot).normalized()
	var tangent := (pivot - points[joint + 1]).normalized()
	var rotation := desired_rotation
	var before := points[0].distance_squared_to(head)
	for _iteration: int in range(6):
		if ((pivot + rotation * to_tip).distance_squared_to(head) >= before
				or tangent.angle_to(rotation * child) > MAX_PLANTED_BEND):
			rotation = Quaternion.IDENTITY.slerp(rotation, 0.5)
			continue
		var clears_floor := true
		for i: int in range(joint):
			var rotated := pivot + rotation * (points[i] - pivot)
			if (rotated.y < floor_y + radii[i] - PLANTED_SWING_FLOOR_TOLERANCE_METERS
					or (not previous.is_empty()
						and rotated.distance_squared_to(previous[i]) > travel_limit_squared)):
				clears_floor = false
				break
		if clears_floor:
			for i: int in range(joint):
				points[i] = pivot + rotation * (points[i] - pivot)
			return true
		rotation = Quaternion.IDENTITY.slerp(rotation, 0.5)
	return false


static func fit_link(
	center: Vector3, target: Vector3, tangent: Vector3, spacing: float, floor_y: float
) -> Vector3:
	var to_target := target - center
	var direction := to_target.normalized() if not to_target.is_zero_approx() else tangent
	var angle := tangent.angle_to(direction)
	if angle > MAX_PLANTED_BEND:
		direction = tangent.slerp(direction, MAX_PLANTED_BEND / angle).normalized()
	var tip := center + direction * spacing
	if tip.y >= floor_y:
		return tip
	var rise := clampf(floor_y - center.y, -spacing, spacing)
	var side := direction.slide(Vector3.UP).normalized()
	if side.is_zero_approx():
		side = Vector3.BACK
	return center + side * sqrt(maxf(0.0, spacing * spacing - rise * rise)) + Vector3.UP * rise


static func safe_descent_pitch(gap: float, spacing: float) -> float:
	# Leave enough vertical space to flatten at the maximum permitted change of pitch.
	var budget := minf(1.0, gap * MAX_PITCH_PER_SAMPLE / spacing)
	var brake := maxf(0.0, acos(1.0 - budget) - MAX_PITCH_PER_SAMPLE * 0.5)
	return -minf(brake, asin(minf(1.0, gap / spacing)))


static func sample(path: PackedVector3Array, spacing: float, count: int) -> PackedVector3Array:
	var points := PackedVector3Array()
	points.resize(count)
	points[0] = path[0]
	var segment := 1
	var start := path[0]
	var direction := Vector3.FORWARD
	for i: int in range(1, count):
		var remaining := spacing
		while segment < path.size():
			var offset := path[segment] - start
			var length := offset.length()
			if length > EPSILON:
				direction = offset / length
			if length > remaining:
				break
			remaining -= length
			start = path[segment]
			segment += 1
		start += direction * remaining
		points[i] = start
	return points


func _separate(
	path: PackedVector3Array, radii: PackedFloat32Array, spacing: float,
	delta: float, grounded: bool, floor_y: float, lookahead: int
) -> void:
	## Lays the body over itself where its route crosses. The part nearer the head came later,
	## so it lies on top. It comes down again as the part below slides away.
	var count := radii.size()
	var moved := _slide_contact(path[0], spacing, count)
	var release := CONTACT_RELEASE if moved else CONTACT_RELEASE_STILL
	var goal := PackedFloat32Array()
	goal.resize(count)
	if grounded:
		var skip := ceili(CONTACT_NEIGHBOR_METERS / spacing)
		var ahead := path[0] - path[2]
		ahead = Vector3(ahead.x, 0.0, ahead.z).normalized() * spacing
		# From the tail to the head, so a part is in place before anything is laid on it.
		var last := count - 1 - skip
		var widest := _widest(radii)
		var skip_meters := spacing * CONTACT_STRIDE * CONTACT_SKIP_LINK_SHARE
		for i: int in range(last, -lookahead - 1, -CONTACT_STRIDE):
			# The head starts to climb before it reaches the body in front of it.
			var point := path[i] if i >= 0 else path[0] - ahead * float(i)
			if point.y < floor_y:
				# Below the ground the body passes under itself.
				continue
			var lift := _lift_over_body(
				point, radii[maxi(i, 0)], maxi(i, 0) + skip, path, radii, goal, widest, skip_meters
			)
			if lift > 0.0:
				_raise_ramp(goal, i, minf(lift, MAX_SEPARATION_LIFT_METERS), spacing)
	# On its way into the ground the body must not ride on another part, or it misses the hole.
	var beside := _beside_holes(path, floor_y, HOLE_CLEAR_LINKS)
	for i: int in range(count):
		var target := goal[i] * (1.0 - beside[i])
		var rate := CONTACT_RESPONSE if target > _contact[i] else release
		# Blend the rates, or neighboring joints would settle apart and leave a crease.
		rate = lerpf(rate, CONTACT_RELEASE_AT_HOLE, beside[i])
		_contact[i] = lerpf(_contact[i], target, 1.0 - exp(-rate * delta))
		path[i].y += _contact[i]


static func _beside_holes(
	path: PackedVector3Array, ground_y: float, reach: int
) -> PackedFloat32Array:
	## How close each point lies to a hole along the body: 1 at the edge, 0 from `reach` points on.
	var close := PackedFloat32Array()
	close.resize(path.size())
	for backwards: bool in [false, true]:
		var since_hole := reach
		for step: int in range(path.size()):
			var i := path.size() - 1 - step if backwards else step
			since_hole = 0 if path[i].y < ground_y else since_hole + 1
			if since_hole < reach:
				var near := 1.0 - smoothstep(0.0, 1.0, float(since_hole) / float(reach))
				close[i] = maxf(close[i], near)
	return close


func _slide_contact(head: Vector3, spacing: float, count: int) -> bool:
	## A crossing stays where it is on the ground while the body slides through it. Returns
	## whether the body moved.
	var known := _contact.size() == count and _contact_head.is_finite()
	var travel := _planar_squared(head, _contact_head) if known else 0.0
	_contact_head = head
	_contact.resize(count)
	var shift := sqrt(travel) / spacing
	if shift <= EPSILON:
		return false
	var before := _contact.duplicate()
	for i: int in range(count):
		var from := maxf(0.0, float(i) - shift)
		var index := int(from)
		_contact[i] = lerpf(before[index], before[mini(index + 1, count - 1)], from - float(index))
	return true


static func support_radii(
	pose: PackedVector3Array, radii: PackedFloat32Array, spacing: float, floor_y: float, joint: int
) -> PackedFloat32Array:
	## Radii for posing the front of the body: where it passes over the rest of the body, they
	## include the height of what lies below. Resting on them keeps the two from intersecting.
	var skip := ceili(CONTACT_NEIGHBOR_METERS / spacing)
	var lift := PackedFloat32Array()
	lift.resize(radii.size())
	var widest := _widest(radii)
	var skip_meters := spacing * CONTACT_STRIDE * CONTACT_SKIP_LINK_SHARE
	for i: int in range(joint - 1, -1, -CONTACT_STRIDE):
		var rest := Vector3(pose[i].x, floor_y + radii[i], pose[i].z)
		var needed := _lift_over_body(
			rest, radii[i], i + skip, pose, radii, lift, widest, skip_meters
		)
		if needed > 0.0:
			_raise_ramp(lift, i, minf(needed, MAX_SEPARATION_LIFT_METERS), spacing)
	var result := radii.duplicate()
	var base := maxf(0.0, pose[joint].y - floor_y - radii[joint])
	for i: int in range(joint):
		result[i] += minf(lift[i], base + SUPPORT_CLIMB_PER_LINK_METERS * float(joint - i))
	return result


static func _widest(radii: PackedFloat32Array) -> float:
	var widest := 0.0
	for radius: float in radii:
		widest = maxf(widest, radius)
	return widest


static func _lift_over_body(
	point: Vector3, radius: float, first: int, path: PackedVector3Array,
	radii: PackedFloat32Array, goal: PackedFloat32Array, widest: float, skip_meters: float
) -> float:
	var lift := 0.0
	var j := first
	while j < radii.size():
		var clearance := radius + radii[j] + CONTACT_GAP_METERS
		var horizontal := _planar_squared(point, path[j])
		if horizontal < clearance * clearance:
			var top := path[j].y + goal[j] + sqrt(clearance * clearance - horizontal)
			lift = maxf(lift, top - point.y)
			j += CONTACT_STRIDE
			continue
		# The body cannot come back sooner than its length allows, so the joints up to there are
		# skipped. `widest` keeps the skip safe where the body is thicker further on.
		var free := sqrt(horizontal) - (radius + widest + CONTACT_GAP_METERS)
		j += CONTACT_STRIDE * maxi(1, int(free / skip_meters))
	return lift


static func _raise_ramp(
	goal: PackedFloat32Array, center: int, lift: float, spacing: float
) -> void:
	# A higher crossing needs a longer ramp to stay within the bend limit.
	var width := CONTACT_RAMP_METERS * sqrt(lift) / spacing
	for k: int in range(maxi(0, center - int(width)), mini(goal.size(), center + int(width) + 1)):
		var weight := 1.0 - smoothstep(0.0, width, float(absi(k - center)))
		goal[k] = maxf(goal[k], lift * weight)
