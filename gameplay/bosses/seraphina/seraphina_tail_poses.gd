@tool
extends RefCounted
## Poses made by turning links about a planted joint, so the rest of the body stays put
## and no link changes length.

const SPINE := preload("res://gameplay/bosses/seraphina/seraphina_spine.gd")
const LOCOMOTION := preload("res://gameplay/bosses/seraphina/seraphina_locomotion.gd")

# Stay just below the yaw limit of the spine so it can follow a pose that becomes the trail.
const MAX_LINK_TURN := 0.16
const ARENA_LAY_MARGIN_METERS := 1.2

# Just below the bend limit of the spine, and slopes that still read as lying down.
const MAX_SETTLE_BEND := 0.19
const MAX_SETTLE_RISE := 0.85
const SETTLE_DESCENT := 0.35

const STRIKE_PLANT_JOINT := 40
const STRIKE_COIL_RADIANS := 0.70
const STRIKE_MAX_AIM_RADIANS := 0.55
const STRIKE_AIM_START := 0.40


static func coil_strike(
	rest: PackedVector3Array, weight: float, side: float, aim: Vector3
) -> PackedVector3Array:
	## Folds the front of the body into an S. The head draws back because the chord shortens.
	var pose := rest.duplicate()
	var plant := STRIKE_PLANT_JOINT
	var aim_turn := clampf(
		wrapf(atan2(aim.x, aim.z) - yaw(rest[0] - rest[1]), -PI, PI),
		-STRIKE_MAX_AIM_RADIANS, STRIKE_MAX_AIM_RADIANS
	)
	var yaw := yaw(rest[plant] - rest[plant + 1])
	for i: int in range(plant - 1, -1, -1):
		var fraction := float(plant - i) / float(plant)
		var turn := side * STRIKE_COIL_RADIANS * sin(TAU * fraction)
		turn += aim_turn * smoothstep(STRIKE_AIM_START, 1.0, fraction)
		var link := rest[i] - rest[i + 1]
		yaw = limited_yaw(yaw, yaw(link) + turn * weight, yaw_step(rest, i, i + 1, i + 2))
		pose[i] = pose[i + 1] + with_yaw(link, yaw)
	return pose


static func settle_front(
	pose: PackedVector3Array, support: PackedFloat32Array, joint: int, floor_y: float
) -> PackedVector3Array:
	## Bends the front up over whatever lies below it, then back down to the pose. A pose that
	## is already clear comes back unchanged.
	var result := pose.duplicate()
	var last := (pose[joint] - pose[joint + 1]).normalized()
	var last_link := last
	for i: int in range(joint - 1, -1, -1):
		var link := pose[i] - pose[i + 1]
		var length := link.length()
		var direction := link / length
		var bend := clampf(
			direction.angle_to(last_link), MAX_SETTLE_BEND, SPINE.MAX_PLANTED_BEND
		)
		last_link = direction
		var raised := result[i + 1].y - pose[i + 1].y
		var rise := direction.y - clampf(raised / length, 0.0, SETTLE_DESCENT)
		rise = maxf(rise, (floor_y + support[i] - result[i + 1].y) / length)
		if not is_equal_approx(rise, direction.y):
			var flat := Vector3(direction.x, 0.0, direction.z).normalized()
			rise = clampf(rise, -MAX_SETTLE_RISE, MAX_SETTLE_RISE)
			direction = flat * sqrt(1.0 - rise * rise) + Vector3.UP * rise
		var turn := last.angle_to(direction)
		if turn > bend:
			direction = last.slerp(direction, bend / turn).normalized()
		result[i] = result[i + 1] + direction * length
		last = direction
	return result


static func lay_front(
	pose: PackedVector3Array, radii: PackedFloat32Array, joint: int, floor_y: float,
	clearance: float, clearance_length: float
) -> PackedVector3Array:
	## Finds where the raised neck comes to rest when it keeps its full length on the ground.
	var spacing := pose[joint].distance_to(pose[joint + 1])
	var route := PackedVector3Array()
	for i: int in range(joint, -1, -1):
		route.append(Vector3(pose[i].x, 0.0, pose[i].z))
	route = SPINE.sample(route, spacing, joint + 1)
	var goal := pose.duplicate()
	var yaw := yaw(pose[joint] - pose[joint + 1])
	var tilt := pitch(pose[joint] - pose[joint + 1])
	for i: int in range(joint - 1, -1, -1):
		var step := joint - i
		var desired := route[step] - route[step - 1]
		var ahead := goal[i + 1] + Vector3(sin(yaw), 0.0, cos(yaw)) * ARENA_LAY_MARGIN_METERS
		var inside := LOCOMOTION.clamp_to_arena(ahead)
		if not inside.is_equal_approx(ahead):
			desired = Vector3(-ahead.x, 0.0, -ahead.z)
		yaw = rotate_toward(yaw, yaw(desired), MAX_LINK_TURN)
		var front := 1.0 - smoothstep(0.0, clearance_length, float(i) * spacing)
		var height := floor_y + radii[i] + clearance * front
		var rise := clampf((height - goal[i + 1].y) / spacing, -0.5, 0.5)
		# The plant may lie on another part of the body, so the neck has to come down gently.
		var goal_tilt := maxf(
			asin(rise), SPINE.safe_descent_pitch(maxf(0.0, goal[i + 1].y - height), spacing)
		)
		tilt = move_toward(tilt, goal_tilt, SPINE.MAX_PITCH_PER_SAMPLE)
		goal[i] = goal[i + 1] + spacing * Vector3(
			sin(yaw) * cos(tilt), sin(tilt), cos(yaw) * cos(tilt)
		)
	return goal


static func blend_front(
	from: PackedVector3Array, goal: PackedVector3Array, radii: PackedFloat32Array,
	joint: int, floor_y: float, weight: float
) -> PackedVector3Array:
	## Turns each link from one pose to the other. Blending positions would shorten the neck.
	var result := from.duplicate()
	if weight <= 0.0:
		return result
	var spacing := from[joint].distance_to(from[joint + 1])
	var tangent := (from[joint] - from[joint + 1]).normalized()
	var yaw_change := 0.0
	for i: int in range(joint - 1, -1, -1):
		var start := from[i] - from[i + 1]
		var end := goal[i] - goal[i + 1]
		# Keep neighboring links on the same side of a half turn.
		yaw_change += wrapf(yaw(end) - yaw(start) - yaw_change, -PI, PI)
		var yaw := yaw(start) + yaw_change * weight
		var pitch := lerpf(pitch(start), pitch(end), weight)
		# Level out in time instead of folding where the neck meets the ground.
		var gap := maxf(0.0, result[i + 1].y - floor_y - radii[i])
		pitch = maxf(pitch, SPINE.safe_descent_pitch(gap, spacing))
		var direction := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
		result[i] = SPINE.fit_link(
			result[i + 1], result[i + 1] + direction, tangent, spacing, floor_y + radii[i]
		)
		tangent = (result[i] - result[i + 1]).normalized()
	return result


static func limited_yaw(previous: float, desired: float, rest_step: float) -> float:
	# A rest pose may already bend harder than the limit; never straighten it at zero weight.
	return rotate_toward(previous, desired, maxf(MAX_LINK_TURN, absf(rest_step)))


static func yaw_step(points: PackedVector3Array, to: int, middle: int, from: int) -> float:
	return wrapf(yaw(points[to] - points[middle]) - yaw(points[middle] - points[from]), -PI, PI)


static func with_yaw(link: Vector3, yaw: float) -> Vector3:
	var horizontal := Vector2(link.x, link.z).length()
	return Vector3(sin(yaw) * horizontal, link.y, cos(yaw) * horizontal)


static func yaw(link: Vector3) -> float:
	return atan2(link.x, link.z)


static func pitch(link: Vector3) -> float:
	return asin(clampf(link.normalized().y, -1.0, 1.0))
