class_name SeraphinaLocomotion
extends RefCounted
## Pure movement math for Seraphina's S-curve predator slither, clamping, and lunges.

const ARENA_MIN_X := -13.5
const ARENA_MAX_X := 13.5
const ARENA_MIN_Z := -13.0
const ARENA_MAX_Z := 13.5
const PREFERRED_MIN_DISTANCE_METERS := 5.5
const PREFERRED_MAX_DISTANCE_METERS := 8.5
const RADIAL_STEER_WEIGHT := 0.55
const SLITHER_WEAVE_FREQUENCY := 3.6
const SLITHER_WEAVE_AMPLITUDE := 0.28
const BOUNDARY_MARGIN_METERS := 2.2
const PHASE_SPEEDS := [5.4, 6.2, 7.0]


static func get_slither_speed(phase_index: int) -> float:
	var clamped := clampi(phase_index, 0, PHASE_SPEEDS.size() - 1)
	return float(PHASE_SPEEDS[clamped])


static func clamp_to_arena(world_pos: Vector3) -> Vector3:
	return Vector3(
		clampf(world_pos.x, ARENA_MIN_X, ARENA_MAX_X),
		world_pos.y,
		clampf(world_pos.z, ARENA_MIN_Z, ARENA_MAX_Z),
	)


static func compute_predator_slither_velocity(
	boss_pos: Vector3,
	target_pos: Vector3,
	phase_index: int,
	clock_seconds: float,
	orbit_sign: float,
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

	var weave := sin(clock_seconds * SLITHER_WEAVE_FREQUENCY) * SLITHER_WEAVE_AMPLITUDE
	var move_dir := tangent_dir + radial_dir * (radial_push * RADIAL_STEER_WEIGHT + weave)
	move_dir += _boundary_steer(boss_pos)
	move_dir.y = 0.0
	if move_dir.is_zero_approx():
		move_dir = tangent_dir
	return move_dir.normalized() * get_slither_speed(phase_index)


static func sample_s_curve_lunge(
	start_pos: Vector3,
	forward_dir: Vector3,
	lateral_sign: float,
	progress: float,
	length_meters: float,
	amplitude_meters: float,
) -> Vector3:
	var dir := Vector3(forward_dir.x, 0.0, forward_dir.z)
	if dir.is_zero_approx():
		dir = Vector3.BACK
	dir = dir.normalized()
	var side := Vector3(-dir.z, 0.0, dir.x) * (1.0 if lateral_sign >= 0.0 else -1.0)
	var t := clampf(progress, 0.0, 1.0)
	var forward_dist := t * length_meters
	var s_offset := sin(t * TAU) * amplitude_meters
	var raw_pos := start_pos + dir * forward_dist + side * s_offset
	return clamp_to_arena(raw_pos)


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
