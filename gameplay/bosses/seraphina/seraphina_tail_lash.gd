@tool
extends RefCounted
## Swings the end of the tail about a planted joint. The pose, the warning and the damage
## all read the same swing, so what hits Foxy is what the player sees.

const POSES := preload("res://gameplay/bosses/seraphina/seraphina_tail_poses.gd")
const LOCOMOTION := preload("res://gameplay/bosses/seraphina/seraphina_locomotion.gd")

const ANCHORS := [114, 106, 96, 86]
const WINDUP_RADIANS := 1.20
# The tail is fully drawn back a moment before it swings, so the eye can catch the blow.
const DRAWN_BACK_PROGRESS := 0.41
const MIN_SWING_RADIANS := 0.45
const MAX_SWING_RADIANS := 2.25
const SWING_STEP_RADIANS := 0.15
const FOLLOW_THROUGH_RADIANS := 0.60
const BEND_SPAN := 0.55
# The root turns first and the tip arrives last, which is what cracks a whip.
const TIP_DELAY := 0.42
const SNAP_EXPONENT := 1.5
const FIRST_STRIKING_LINK := 6
const MIN_HIT_RADIUS_METERS := 0.35
const TARGET_RADIUS_METERS := 0.45
const OVERHEAD_METERS := 1.6
const CONTACT_SUBSTEPS := 9
const CROSSING_GAP_METERS := 0.08
const CROSSING_STRIDE := 3
# Neighboring joints are never further apart than this share of a link.
const SKIP_LINK_SHARE := 1.3
const POSE_KEYS := 100000.0
const MAX_PLANNED_POSES := 48
const CROSSING_NEIGHBORS := 8
const LIFT_PER_LINK_METERS := 0.07
const LIFT_BLUR_LINKS := 5
const LIFT_BEND_PER_LINK_METERS := 0.03
# Bending up and sideways at the same joint shares one limit, just below that of the spine.
const MAX_JOINT_BEND := 0.205
const LIFT_FORM_PROGRESS := 0.40
const LIFT_STEPS := 18
const MAX_OUTSIDE_ARENA_METERS := 1.5
const LIFT_PER_STEP_METERS := 0.40
const WARNING_STEPS := 30

var _body := PackedVector3Array()
var _last_tip := Vector3.ZERO
var _rest := PackedVector3Array()
var _rest_links := PackedVector4Array()
var _radii := PackedFloat32Array()
var _ground_y := 0.0
var _swing := {}
var _checked := {}
var _drawn_until := 0.5
var _planned_poses: Dictionary[int, PackedVector3Array] = {}
var _checked_target := Vector3.INF


func track(body: PackedVector3Array, radii: PackedFloat32Array, ground_y: float) -> void:
	_last_tip = _body[-1] if not _body.is_empty() else body[-1]
	_body = body
	_checked_target = Vector3.INF
	_radii = radii
	_ground_y = ground_y


func can_reach(target: Vector3) -> bool:
	for i: int in range(ANCHORS[-1], _body.size(), CROSSING_STRIDE):
		if _body[i].y < _ground_y:
			return false
	_checked = _find_swing(_body, _radii, target)
	_checked_target = target
	return bool(_checked["reaches"])


func plan(rest: PackedVector3Array, target: Vector3) -> void:
	_rest = rest
	_rest_links = _measure(rest)
	_planned_poses.clear()
	# The attack is usually chosen by the same check in the same frame.
	_swing = _checked if target == _checked_target else _find_swing(rest, _radii, target)
	_swing["lift"] = _plan_lift(rest, _radii, _swing)
	_drawn_until = 0.5


func _planned_pose(progress: float) -> PackedVector3Array:
	## The damage check, the streak and the warning ask for the same moments of the swing.
	var key := roundi(progress * POSE_KEYS)
	if not _planned_poses.has(key):
		if _planned_poses.size() >= MAX_PLANNED_POSES:
			_planned_poses.clear()
		_planned_poses[key] = pose(_rest, progress)
	return _planned_poses[key]


func pose(rest: PackedVector3Array, progress: float) -> PackedVector3Array:
	## The first half of progress draws the tail back. The second half swings it, root first.
	if _swing.is_empty():
		return rest
	var anchor := int(_swing["anchor"])
	var links := _rest_links if rest == _rest else _measure(rest)
	var turned := _turn_tail(rest, links, anchor, float(_swing["swing"]), progress)
	var steps: Array[PackedFloat32Array] = _swing["lift"]
	if steps.is_empty():
		return turned
	var step := clampf(progress, 0.0, 1.0) * float(LIFT_STEPS)
	var index := mini(int(step), LIFT_STEPS - 1)
	var lift := steps[index].duplicate()
	for i: int in range(anchor + 1, lift.size()):
		lift[i] = lerpf(lift[i], steps[index + 1][i], step - float(index))
	return _apply_lift(turned, lift, anchor, smoothstep(0.0, LIFT_FORM_PROGRESS, progress))


func swing_steps(progress: float, count: int) -> Array[PackedVector3Array]:
	## The striking joints since the last call, with steps between the frames for a round streak.
	var steps: Array[PackedVector3Array] = []
	if _swing.is_empty():
		return steps
	var from := int(_swing["anchor"]) + FIRST_STRIKING_LINK
	for step: int in range(1, count + 1):
		var between := lerpf(_drawn_until, progress, float(step) / float(count))
		steps.append(_planned_pose(between).slice(from) if step < count else _body.slice(from))
	_drawn_until = progress
	return steps


func sweep_lines() -> Array[PackedVector2Array]:
	var lines: Array[PackedVector2Array] = []
	for step: int in range(WARNING_STEPS + 1):
		var swept := pose(_rest, lerpf(0.5, 1.0, float(step) / float(WARNING_STEPS)))
		var line := PackedVector2Array()
		for i: int in range(int(_swing["anchor"]) + FIRST_STRIKING_LINK, swept.size()):
			line.append(Vector2(swept[i].x, swept[i].z))
		lines.append(line)
	return lines


func contact(target: Vector3, from_progress: float, to_progress: float) -> Dictionary:
	## Samples between frames so the fast tip cannot skip over the target.
	for step: int in range(1, CONTACT_SUBSTEPS + 1):
		var weight := float(step) / float(CONTACT_SUBSTEPS)
		var nearest := _nearest_contact(
			_planned_pose(lerpf(from_progress, to_progress, weight)), _radii,
			int(_swing["anchor"]), target, _ground_y + OVERHEAD_METERS
		)
		if float(nearest["gap"]) <= 0.0:
			return nearest
	return {}


func tip() -> Vector3:
	return _body[-1]


func tip_travel() -> Vector3:
	var step := _body[-1] - _last_tip
	return Vector3(step.x, 0.0, step.z).normalized()


func striking_joints() -> PackedVector3Array:
	## The part of the tail that can hurt Foxy right now, from the root of the swing to the tip.
	if _swing.is_empty():
		return PackedVector3Array()
	return _body.slice(int(_swing["anchor"]) + FIRST_STRIKING_LINK)


func strike_zones() -> PackedVector4Array:
	## Center and radius of every circle that the damage check tests, for the debug view.
	var zones := PackedVector4Array()
	if _swing.is_empty():
		return zones
	for i: int in range(int(_swing["anchor"]) + FIRST_STRIKING_LINK, _body.size()):
		if _body[i].y - _radii[i] <= _ground_y + OVERHEAD_METERS:
			var radius := maxf(_radii[i], MIN_HIT_RADIUS_METERS)
			zones.append(Vector4(_body[i].x, _ground_y, _body[i].z, radius))
	return zones


static func _find_swing(
	rest: PackedVector3Array, radii: PackedFloat32Array, target: Vector3
) -> Dictionary:
	## Finds the shortest free length of tail and the smallest swing that pass over the target.
	var best := {"anchor": ANCHORS[0], "swing": MIN_SWING_RADIANS, "reaches": false}
	var best_gap := INF
	var free_from := _first_free_joint(rest, radii)
	var links := _measure(rest)
	for anchor: int in ANCHORS:
		# The first links behind the anchor hardly move, so they may still lie under the body.
		if anchor + FIRST_STRIKING_LINK < free_from:
			continue
		var length := float(rest.size() - 1 - anchor) * rest[0].distance_to(rest[1])
		var out_of_range := LOCOMOTION.planar_distance(rest[anchor], target) - length
		if out_of_range > TARGET_RADIUS_METERS:
			if out_of_range < best_gap:
				best_gap = out_of_range
				best["anchor"] = anchor
			continue
		var swing := MIN_SWING_RADIANS
		while swing <= MAX_SWING_RADIANS:
			for turn: float in [swing, -swing]:
				var pose := _turn_tail(rest, links, anchor, turn, 1.0)
				var gap := _nearest_contact(pose, radii, anchor, target, INF)["gap"] as float
				if gap < best_gap:
					best_gap = gap
					best = {"anchor": anchor, "swing": turn, "reaches": gap <= 0.0}
				if gap <= 0.0 and _strikes_at_body_height(pose, radii, anchor, target):
					var full_swing := turn + signf(turn) * FOLLOW_THROUGH_RADIANS
					if _stays_inside(rest, links, anchor, full_swing):
						return {"anchor": anchor, "swing": full_swing, "reaches": true}
			swing += SWING_STEP_RADIANS
	best["reaches"] = false
	return best


static func _stays_inside(
	rest: PackedVector3Array, links: PackedVector4Array, anchor: int, swing: float
) -> bool:
	## Both ends of the swing. A tail that leaves the arena takes long to slide back in.
	for progress: float in [0.5, 1.0]:
		for point: Vector3 in _turn_tail(rest, links, anchor, swing, progress).slice(anchor):
			var outside := LOCOMOTION.planar_distance(point, LOCOMOTION.clamp_to_arena(point))
			if outside > MAX_OUTSIDE_ARENA_METERS:
				return false
	return true


static func _first_free_joint(rest: PackedVector3Array, radii: PackedFloat32Array) -> int:
	## The body lies across the tail up to here. The tail behind it can swing.
	for i: int in range(rest.size() - 1, ANCHORS[-1], -CROSSING_STRIDE):
		for j: int in range(0, i - CROSSING_NEIGHBORS, CROSSING_STRIDE):
			var clearance := radii[i] + radii[j]
			if (rest[j].y > rest[i].y + clearance * 0.5
					and LOCOMOTION.planar_distance(rest[i], rest[j]) < clearance):
				return i
	return 0


static func _measure(rest: PackedVector3Array) -> PackedVector4Array:
	## Heading, level length, rise and bend of the link in front of every joint. One swing is
	## drawn many times from the same resting tail.
	var links := PackedVector4Array()
	links.resize(rest.size())
	for i: int in range(ANCHORS[-1], rest.size() - 1):
		var link := rest[i + 1] - rest[i]
		links[i] = Vector4(
			POSES.yaw(link), Vector2(link.x, link.z).length(), link.y,
			POSES.yaw_step(rest, i + 1, i, i - 1)
		)
	return links


static func _turn_tail(
	rest: PackedVector3Array, links: PackedVector4Array, anchor: int, swing: float, progress: float
) -> PackedVector3Array:
	var pose := rest.duplicate()
	var last := rest.size() - 1
	var windup := -signf(swing) * WINDUP_RADIANS
	var charge := smoothstep(0.0, DRAWN_BACK_PROGRESS, progress)
	var sweep := clampf(progress * 2.0 - 1.0, 0.0, 1.0)
	var yaw := POSES.yaw(rest[anchor] - rest[anchor - 1])
	for i: int in range(anchor, last):
		var fraction := float(i + 1 - anchor) / float(last - anchor)
		var share := smoothstep(0.0, BEND_SPAN, fraction)
		var arrival := (sweep - TIP_DELAY * fraction) / (1.0 - TIP_DELAY)
		var turn := windup * charge
		if progress > 0.5:
			turn = lerpf(windup, swing, smoothstep(0.0, 1.0, pow(maxf(arrival, 0.0), SNAP_EXPONENT)))
		var link := links[i]
		yaw = POSES.limited_yaw(yaw, link.x + turn * share, link.w)
		pose[i + 1] = pose[i] + Vector3(sin(yaw) * link.y, link.z, cos(yaw) * link.y)
	return pose


static func _plan_lift(
	rest: PackedVector3Array, radii: PackedFloat32Array, plan: Dictionary
) -> Array[PackedFloat32Array]:
	## Raises the tail before it meets the body and lowers it after, instead of on contact.
	var anchor := int(plan["anchor"])
	var links := _measure(rest)
	var steps: Array[PackedFloat32Array] = []
	var crosses := false
	for step: int in range(LIFT_STEPS + 1):
		var progress := float(step) / float(LIFT_STEPS)
		var lift := _crossing_lift(
			_turn_tail(rest, links, anchor, float(plan["swing"]), progress), radii, anchor
		)
		crosses = crosses or not lift.is_empty()
		if lift.is_empty():
			lift.resize(rest.size())
		steps.append(lift)
	if not crosses:
		return []
	for step: int in range(1, steps.size()):
		_spread_lift(steps, step, step - 1, anchor)
	for step: int in range(steps.size() - 2, -1, -1):
		_spread_lift(steps, step, step + 1, anchor)
	return steps


static func _spread_lift(
	steps: Array[PackedFloat32Array], step: int, neighbor: int, anchor: int
) -> void:
	var lift := steps[step]
	for i: int in range(anchor + 1, lift.size()):
		lift[i] = maxf(lift[i], steps[neighbor][i] - LIFT_PER_STEP_METERS)
	steps[step] = lift


static func _crossing_lift(
	pose: PackedVector3Array, radii: PackedFloat32Array, anchor: int
) -> PackedFloat32Array:
	## Returns how far each joint must rise to clear the body, or nothing without a crossing.
	var count := pose.size()
	var lift := PackedFloat32Array()
	lift.resize(count)
	var crosses := false
	var widest := 0.0
	for radius: float in radii:
		widest = maxf(widest, radius)
	var skip_meters := pose[0].distance_to(pose[1]) * float(CROSSING_STRIDE) * SKIP_LINK_SHARE
	for i: int in range(anchor + 1, count):
		var point := pose[i]
		var j := 0
		while j < anchor - CROSSING_NEIGHBORS:
			var clearance := radii[i] + radii[j] + CROSSING_GAP_METERS
			var dx := point.x - pose[j].x
			var dz := point.z - pose[j].z
			var horizontal := dx * dx + dz * dz
			if horizontal >= clearance * clearance:
				# The body cannot come back sooner than its length allows.
				var free := sqrt(horizontal) - (radii[i] + widest + CROSSING_GAP_METERS)
				j += CROSSING_STRIDE * maxi(1, int(free / skip_meters))
				continue
			var needed := pose[j].y - point.y + sqrt(clearance * clearance - horizontal)
			lift[i] = maxf(lift[i], needed)
			crosses = crosses or needed > 0.0
			j += CROSSING_STRIDE
	if not crosses:
		return PackedFloat32Array()
	for i: int in range(anchor + 1, count):
		lift[i] = maxf(lift[i], lift[i - 1] - LIFT_PER_LINK_METERS)
	for i: int in range(count - 2, anchor, -1):
		lift[i] = maxf(lift[i], lift[i + 1] - LIFT_PER_LINK_METERS)
	return lift


static func _apply_lift(
	pose: PackedVector3Array, lift: PackedFloat32Array, anchor: int, weight: float
) -> PackedVector3Array:
	var count := pose.size()
	var result := pose.duplicate()
	var height_before := 0.0
	var slope := 0.0
	var last_yaw := POSES.yaw(pose[anchor] - pose[anchor - 1])
	var last_pitch := POSES.pitch(pose[anchor] - pose[anchor - 1])
	for i: int in range(anchor + 1, count):
		var total := 0.0
		for offset: int in range(-LIFT_BLUR_LINKS, LIFT_BLUR_LINKS + 1):
			total += lift[clampi(i + offset, anchor, count - 1)]
		var smooth := total / float(LIFT_BLUR_LINKS * 2 + 1)
		# Limit how fast the slope changes so the lift bends the tail instead of folding it.
		slope = clampf(
			clampf(smooth * weight - height_before, -LIFT_PER_LINK_METERS, LIFT_PER_LINK_METERS),
			slope - LIFT_BEND_PER_LINK_METERS, slope + LIFT_BEND_PER_LINK_METERS
		)
		var height := maxf(0.0, height_before + slope)
		var link := pose[i] - pose[i - 1]
		var length := link.length()
		var rise := link.y + height - height_before
		var pitch := clampf(
			asin(clampf(rise / length, -1.0, 1.0)),
			last_pitch - MAX_JOINT_BEND, last_pitch + MAX_JOINT_BEND
		)
		height += sin(pitch) * length - rise
		rise = sin(pitch) * length
		var horizontal := cos(pitch) * length
		var spare := MAX_JOINT_BEND * MAX_JOINT_BEND - (pitch - last_pitch) * (pitch - last_pitch)
		var yaw := rotate_toward(last_yaw, POSES.yaw(link), sqrt(maxf(0.0, spare)))
		last_yaw = yaw
		last_pitch = pitch
		result[i] = result[i - 1] + Vector3(sin(yaw) * horizontal, rise, cos(yaw) * horizontal)
		height_before = height
	return result


static func _strikes_at_body_height(
	pose: PackedVector3Array, radii: PackedFloat32Array, anchor: int, target: Vector3
) -> bool:
	var lift := _crossing_lift(pose, radii, anchor)
	if lift.is_empty():
		return true
	var lifted := _apply_lift(pose, lift, anchor, 1.0)
	var floor_y := pose[anchor].y - radii[anchor]
	return float(_nearest_contact(
		lifted, radii, anchor, target, floor_y + OVERHEAD_METERS
	)["gap"]) <= 0.0


static func _nearest_contact(
	pose: PackedVector3Array, radii: PackedFloat32Array, anchor: int, target: Vector3,
	max_belly_y: float
) -> Dictionary:
	var nearest := {"gap": INF, "point": pose[anchor], "radius": MIN_HIT_RADIUS_METERS}
	for i: int in range(anchor + FIRST_STRIKING_LINK, pose.size()):
		if pose[i].y - radii[i] > max_belly_y:
			continue
		var radius := maxf(radii[i], MIN_HIT_RADIUS_METERS)
		var gap := LOCOMOTION.planar_distance(pose[i], target) - radius - TARGET_RADIUS_METERS
		if gap < float(nearest["gap"]):
			nearest = {"gap": gap, "point": pose[i], "radius": radius}
	return nearest
