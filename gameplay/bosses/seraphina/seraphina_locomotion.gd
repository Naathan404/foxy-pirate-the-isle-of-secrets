class_name SeraphinaLocomotion
extends RefCounted
## Pure movement math for Seraphina's 2/3-perimeter Z/S patrol, encircle, and vector leap aim.

const ARENA_MIN_X := -13.5
const ARENA_MAX_X := 13.5
const ARENA_MIN_Z := -13.0
const ARENA_MAX_Z := 13.5
const PREFERRED_MIN_DISTANCE_METERS := 3.2
const PREFERRED_MAX_DISTANCE_METERS := 6.0
const RADIAL_STEER_WEIGHT := 0.55
const SLITHER_WEAVE_FREQUENCY := 2.3
const SLITHER_WEAVE_AMPLITUDE := 0.90
const ENCIRCLE_WEAVE_RADIANS_PER_SECOND := 1.8
const EVADE_WEAVE_RADIANS_PER_SECOND := 1.8
const BOUNDARY_MARGIN_METERS := 2.2
const PHASE_SPEEDS := [4.2, 4.8, 5.4]

const PATROL_RING_RADIUS_METERS := 9.4
const PATROL_SPEED_MULTIPLIER := 1.3
const PATROL_RADIAL_CORRECTION := 0.55
const ENCIRCLE_SPEED_MULTIPLIER := 2.4
const PATROL_MIN_TURN_RADIUS_METERS := 5.0
const PATROL_TAIL_ALIGNMENT_DOT := 0.70
const PATROL_MIN_SPEED_RATIO := 0.4
const PATROL_BODY_SAMPLE_START := 18
const PATROL_BODY_SAMPLE_END := 60
const PATROL_BODY_SAMPLE_STEP := 6
const PATROL_LOOKAHEAD_METERS := 2.0
const PATROL_BODY_CLEARANCE_METERS := 1.5
const PATROL_STRETCH_WARNING_RATIO := 1.08
const PATROL_STRETCH_CRITICAL_RATIO := 1.55
const PATROL_STRETCH_MIN_SPEED_RATIO := 0.3
const PATROL_FOCUS_TARGET_RATIO := 0.3
const PATROL_FOCUS_DRIFT_METERS := 1.5
const PATROL_FOCUS_DRIFT_RADIANS_PER_SECOND := 0.12
const ESCAPE_BODY_SAMPLE_JOINTS := 8
const ESCAPE_NEIGHBOR_EXCLUSION := 24
const ESCAPE_CROWD_DISTANCE_METERS := 1.25
const ESCAPE_STEER_WEIGHT := 1.4


static func get_slither_speed(phase_index: int) -> float:
	var clamped := clampi(phase_index, 0, PHASE_SPEEDS.size() - 1)
	return float(PHASE_SPEEDS[clamped])


static func clamp_to_arena(world_pos: Vector3) -> Vector3:
	return Vector3(
		clampf(world_pos.x, ARENA_MIN_X, ARENA_MAX_X),
		world_pos.y,
		clampf(world_pos.z, ARENA_MIN_Z, ARENA_MAX_Z),
	)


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
	var trap_r := PATROL_RING_RADIUS_METERS
	var radial := Vector3(boss_pos.x - focus.x, 0.0, boss_pos.z - focus.z)
	var dist := radial.length()
	var outward := radial / dist if dist > 0.05 else Vector3.BACK
	var sign_dir := 1.0 if orbit_sign >= 0.0 else -1.0
	var tangent := Vector3(-outward.z, 0.0, outward.x) * sign_dir
	var ring_err := clampf((trap_r - dist) * 0.30, -1.0, 1.0)
	var goal_dir := (
		tangent + outward * (ring_err * PATROL_RADIAL_CORRECTION) + _boundary_steer(boss_pos)
	)
	goal_dir.y = 0.0
	goal_dir = tangent if goal_dir.is_zero_approx() else goal_dir.normalized()

	return goal_dir * (get_slither_speed(phase_index) * PATROL_SPEED_MULTIPLIER)


static func steer_away_from_crowded_tail(
	boss_pos: Vector3, desired_velocity: Vector3, points: PackedVector3Array
) -> Vector3:
	var crowd := Vector3.ZERO
	var total_weight := 0.0
	for i: int in range(PATROL_BODY_SAMPLE_START, points.size(), ESCAPE_BODY_SAMPLE_JOINTS):
		for j: int in range(
			i + ESCAPE_NEIGHBOR_EXCLUSION, points.size(), ESCAPE_BODY_SAMPLE_JOINTS
		):
			var offset := points[i] - points[j]
			offset.y = 0.0
			var weight := 1.0 - smoothstep(0.0, ESCAPE_CROWD_DISTANCE_METERS, offset.length())
			if weight <= 0.0:
				continue
			crowd += (points[i] + points[j]) * (0.5 * weight)
			total_weight += weight
	if total_weight <= 0.0 or desired_velocity.is_zero_approx():
		return desired_velocity
	var away := boss_pos - crowd / total_weight
	away.y = 0.0
	if away.is_zero_approx():
		return desired_velocity
	var direction := (
		desired_velocity.normalized() + away.normalized() * ESCAPE_STEER_WEIGHT
		+ _boundary_steer(boss_pos)
	)
	if direction.is_zero_approx():
		return desired_velocity
	return direction.normalized() * desired_velocity.length()


static func steer_patrol_heading(
	current_dir: Vector3, desired_dir: Vector3, tail_dir: Vector3, speed: float, delta: float
) -> Vector3:
	var desired := desired_dir
	var tail := Vector3(tail_dir.x, 0.0, tail_dir.z)
	var current := Vector3(current_dir.x, 0.0, current_dir.z)
	if not tail.is_zero_approx() and not current.is_zero_approx():
		tail = tail.normalized()
		var alignment := current.normalized().dot(tail)
		var weight := 1.0 - smoothstep(0.0, PATROL_TAIL_ALIGNMENT_DOT, alignment)
		var blended := desired_dir.normalized().lerp(tail, weight * 0.7)
		if not blended.is_zero_approx():
			desired = blended
	var turn_rate := maxf(speed, 0.0) / PATROL_MIN_TURN_RADIUS_METERS
	return steer_heading(current_dir, desired, turn_rate, delta)


static func patrol_body_speed_ratio(
	points: PackedVector3Array, current_dir: Vector3, desired_dir: Vector3, spacing: float
) -> float:
	if points.size() <= PATROL_BODY_SAMPLE_START + PATROL_BODY_SAMPLE_STEP * 2:
		return 1.0
	var pressure := 0.0
	var stretch_pressure := 0.0
	if spacing > 0.0:
		for i: int in range(PATROL_BODY_SAMPLE_START, points.size()):
			var stretch := points[i].distance_to(points[i - 1]) / spacing
			stretch_pressure = maxf(stretch_pressure, smoothstep(
				PATROL_STRETCH_WARNING_RATIO, PATROL_STRETCH_CRITICAL_RATIO, stretch
			))
	var end := mini(points.size() - PATROL_BODY_SAMPLE_STEP, PATROL_BODY_SAMPLE_END)
	for i: int in range(PATROL_BODY_SAMPLE_START, end, PATROL_BODY_SAMPLE_STEP):
		var incoming := points[i - PATROL_BODY_SAMPLE_STEP] - points[i]
		var outgoing := points[i] - points[i + PATROL_BODY_SAMPLE_STEP]
		incoming.y = 0.0
		outgoing.y = 0.0
		if incoming.is_zero_approx() or outgoing.is_zero_approx():
			continue
		var alignment := incoming.normalized().dot(outgoing.normalized())
		pressure = maxf(pressure, 1.0 - smoothstep(-0.1, 0.75, alignment))
	var current := Vector3(current_dir.x, 0.0, current_dir.z).normalized()
	var desired := Vector3(desired_dir.x, 0.0, desired_dir.z).normalized()
	if not current.is_zero_approx() and not desired.is_zero_approx():
		var turn_pressure := 1.0 - smoothstep(-0.5, 0.5, current.dot(desired))
		pressure = maxf(pressure, turn_pressure * 0.65)
		var probe := points[0] + current * PATROL_LOOKAHEAD_METERS
		for i: int in range(
			PATROL_BODY_SAMPLE_START + PATROL_BODY_SAMPLE_STEP, points.size(), PATROL_BODY_SAMPLE_STEP
		):
			var offset := Vector2(points[i].x - probe.x, points[i].z - probe.z)
			var proximity := 1.0 - smoothstep(0.0, PATROL_BODY_CLEARANCE_METERS, offset.length())
			pressure = maxf(pressure, proximity * 0.5)
	var turn_speed := lerpf(1.0, PATROL_MIN_SPEED_RATIO, clampf(pressure, 0.0, 1.0))
	var stretch_speed := lerpf(1.0, PATROL_STRETCH_MIN_SPEED_RATIO, stretch_pressure)
	return minf(turn_speed, stretch_speed)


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

	var goal_dir := (
		tangent_dir * 0.72
		+ radial_dir * (radial_push * RADIAL_STEER_WEIGHT)
		+ _boundary_steer(boss_pos)
	)
	goal_dir.y = 0.0
	goal_dir = tangent_dir if goal_dir.is_zero_approx() else goal_dir.normalized()

	var perp_dir := Vector3(-goal_dir.z, 0.0, goal_dir.x)
	var zigzag := sin(clock_seconds * SLITHER_WEAVE_FREQUENCY) * SLITHER_WEAVE_AMPLITUDE
	var move_dir := (goal_dir + perp_dir * zigzag).normalized()
	return move_dir * get_slither_speed(phase_index)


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
