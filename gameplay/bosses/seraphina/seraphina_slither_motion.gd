class_name SeraphinaSlitherMotion
extends RefCounted
## Advances each body section along its own tangent with bounded curvature.

const TAIL_BEND := preload("res://gameplay/bosses/seraphina/seraphina_tail_bend.gd")
const START_JOINT := 5
const BODY_DRIVE_RATIO := 1.1
const LATERAL_DRIVE_METERS_PER_SECOND := 0.9
const LATERAL_CYCLE_RADIANS_PER_SECOND := 1.3
const LATERAL_BODY_CYCLES := 0.75
const LATERAL_FRONT_FADE_JOINTS := 16
const SUPPORT_SWAY_SPEED_METERS_PER_SECOND := 0.5
const SUPPORT_SWAY_RADIANS_PER_SECOND := 0.9
const SUPPORT_SWAY_CYCLES := 0.5
const SUPPORT_SWAY_FADE_JOINTS := 16
const SUPPORT_SWAY_MAX_STRETCH_RATIO := 1.4
const SUPPORT_LIFT_METERS := 0.32
const SUPPORT_LIFT_SPEED_METERS_PER_SECOND := 1.5
const TANGENT_SAMPLE_JOINTS := 8
const SELF_DRIVE_METERS_PER_SECOND := 0.9
const REAR_ACTIVE_DRIVE_MULTIPLIER := 1.7
const REAR_HEAD_DRIVE_RATIO := 0.45
const FRONT_GROUND_SETTLE_RATIO := 0.2
const MAX_STEP_SECONDS := 0.05
const SPACING_MIN_RATIO := 0.96
const SPACING_MAX_RATIO := 1.04
const CONSTRAINT_PASSES := 16
const BEND_PASSES := 4
const BEND_PASS_INTERVAL := 4
const SUPPORT_CONSTRAINT_PASSES := 2
const CONSTRAINT_SPEED_METERS_PER_SECOND := 4.2
const LOCAL_BEND_LIMIT_RADIANS := 0.28
const WIDE_BEND_LIMIT_RADIANS := 0.8
const BEND_GROWTH_RADIANS_PER_SECOND := 0.5
const MIN_BODY_MOTION_RATIO := 0.6
const MOTION_BLEND_RADIUS_JOINTS := 12
const CURVE_SAMPLE_JOINTS := 16
const CURVE_RESPONSE_PER_SECOND := 0.9
const CURVE_MAX_SPEED_METERS_PER_SECOND := 0.8
const STRAIGHT_MOTION_MULTIPLIER := 1.4
const RECOVERY_WAVE_RATIO := 0.02
const RECOVERY_CURVE_FORCE_RATIO := 0.02
const RECOVERY_UNWIND_RATE_PER_SECOND := 0.8
const RECOVERY_UNWIND_SPEED_METERS_PER_SECOND := 1.5
const RECOVERY_DRIVE_RATIO := 0.02
const GROUND_CLEARANCE_METERS := 0.08
const GROUND_SETTLE_SPEED_METERS_PER_SECOND := 1.5
const EPSILON_SQUARED := 0.000001


static func advance(
	points: PackedVector3Array, radii: PackedFloat32Array, head: Vector3,
	head_speed: float, spacing: float, delta: float, ground_y: float, clock_seconds: float,
	coordinator: SeraphinaMotionCoordinator,
) -> PackedVector3Array:
	if points.size() < START_JOINT + 2 or points.size() != radii.size() or delta <= 0.0:
		return points
	var step := minf(delta, MAX_STEP_SECONDS)
	coordinator.prepare_body(points.size())
	coordinator.prepare_straight_wave(points, step)
	coordinator.prepare_recovery(points, spacing, step)
	var result := points.duplicate()
	result[0] = head
	var motions := PackedVector3Array()
	motions.resize(points.size())
	var straight_strength := coordinator.straight_motion_strength()
	var recovery := coordinator.recovery_strength()
	for i: int in range(START_JOINT, points.size()):
		var before := points[maxi(0, i - TANGENT_SAMPLE_JOINTS)]
		var after := points[mini(points.size() - 1, i + TANGENT_SAMPLE_JOINTS)]
		var forward := before - after
		forward.y = 0.0
		if forward.length_squared() < EPSILON_SQUARED:
			forward = points[i - 1] - points[i]
			forward.y = 0.0
		if forward.length_squared() < EPSILON_SQUARED:
			continue
		forward = forward.normalized()
		var fraction := float(i) / float(points.size() - 1)
		var side := Vector3(-forward.z, 0.0, forward.x)
		var head_drive := head_speed * BODY_DRIVE_RATIO * lerpf(1.0, REAR_HEAD_DRIVE_RATIO, fraction)
		var self_drive := SELF_DRIVE_METERS_PER_SECOND * lerpf(
			1.0, REAR_ACTIVE_DRIVE_MULTIPLIER, fraction
		)
		self_drive *= lerpf(1.0, RECOVERY_DRIVE_RATIO, recovery)
		var drive := forward * (head_drive + self_drive)
		var phase := clock_seconds * LATERAL_CYCLE_RADIANS_PER_SECOND
		phase -= fraction * TAU * LATERAL_BODY_CYCLES
		var amplitude := LATERAL_DRIVE_METERS_PER_SECOND * lerpf(0.6, 1.0, fraction)
		amplitude *= lerpf(1.0, STRAIGHT_MOTION_MULTIPLIER, straight_strength)
		amplitude *= lerpf(1.0, RECOVERY_WAVE_RATIO, recovery)
		drive += side * sin(phase) * amplitude
		var first := maxi(START_JOINT, i - CURVE_SAMPLE_JOINTS)
		var last := mini(points.size() - 1, i + CURVE_SAMPLE_JOINTS)
		if first < i and last > i:
			var chord_position := points[first].lerp(
				points[last], float(i - first) / float(last - first)
			)
			var curve_correction := chord_position - points[i]
			curve_correction.y = 0.0
			var incoming := points[i] - points[first]
			var outgoing := points[last] - points[i]
			var alignment := incoming.normalized().dot(outgoing.normalized())
			var bend_pressure := 1.0 - smoothstep(0.35, 0.95, alignment)
			var response := CURVE_RESPONSE_PER_SECOND * lerpf(1.0, RECOVERY_CURVE_FORCE_RATIO, recovery)
			drive += (curve_correction * response * bend_pressure).limit_length(
				CURVE_MAX_SPEED_METERS_PER_SECOND
			)
		motions[i] = coordinator.smooth_body_drive(i, drive, step)
	for i: int in range(START_JOINT, points.size()):
		var total := Vector3.ZERO
		var total_weight := 0.0
		for j: int in range(
			maxi(START_JOINT, i - MOTION_BLEND_RADIUS_JOINTS),
			mini(points.size(), i + MOTION_BLEND_RADIUS_JOINTS + 1)
		):
			var weight := float(MOTION_BLEND_RADIUS_JOINTS + 1 - absi(i - j))
			total += motions[j] * weight
			total_weight += weight
		result[i] += total / total_weight * step
	result = _unwind_body_curvature(result, recovery, step)
	result = coordinator.lift_crossed_loop(result, step)
	result = _limit_bend_growth(points, result, step)
	for pass_index: int in range(CONSTRAINT_PASSES):
		for offset_index: int in range(result.size() - START_JOINT):
			var i := (
				START_JOINT + offset_index if pass_index % 2 == 0
				else result.size() - 1 - offset_index
			)
			var offset := result[i] - result[i - 1]
			var distance := offset.length()
			if distance < 0.0001:
				var direction := result[i - 1] - result[maxi(0, i - 2)]
				if direction.length_squared() < EPSILON_SQUARED and i + 1 < result.size():
					direction = result[i + 1] - result[i]
				if direction.length_squared() < EPSILON_SQUARED:
					direction = Vector3.BACK
				offset = direction.normalized() * 0.0001
				distance = offset.length()
			var target := clampf(distance, spacing * SPACING_MIN_RATIO, spacing * SPACING_MAX_RATIO)
			var correction := offset / distance * (distance - target)
			correction = correction.limit_length(CONSTRAINT_SPEED_METERS_PER_SECOND * step * 0.5)
			if i == START_JOINT:
				result[i] -= correction
			else:
				result[i - 1] += correction * 0.5
				result[i] -= correction * 0.5
		if (pass_index + 1) % BEND_PASS_INTERVAL == 0:
			result = TAIL_BEND.relax(result, radii, ground_y, step / float(BEND_PASSES))
		_relax_stretch(result, START_JOINT, spacing, step * 0.5)
	for i: int in range(START_JOINT, result.size()):
		var min_y := ground_y + radii[i] * 0.88 + GROUND_CLEARANCE_METERS
		var neck_blend := smoothstep(
			float(START_JOINT), float(LATERAL_FRONT_FADE_JOINTS), float(i)
		)
		var settle_ratio := lerpf(FRONT_GROUND_SETTLE_RATIO, 1.0, neck_blend)
		result[i].y = move_toward(
			result[i].y, min_y, GROUND_SETTLE_SPEED_METERS_PER_SECOND * settle_ratio * step
		)
		result[i].y = maxf(result[i].y, min_y)
	return result


static func _unwind_body_curvature(
	points: PackedVector3Array, strength: float, step: float
) -> PackedVector3Array:
	if strength <= 0.0 or points.size() <= START_JOINT + 2:
		return points
	var first := points[START_JOINT + 1] - points[START_JOINT]
	if Vector2(first.x, first.z).length_squared() < EPSILON_SQUARED:
		return points
	var result := points.duplicate()
	var old_angle := atan2(first.z, first.x)
	var new_angle := old_angle
	var damping := clampf(RECOVERY_UNWIND_RATE_PER_SECOND * strength * step, 0.0, 0.05)
	var max_shift := 0.0
	for i: int in range(START_JOINT + 2, points.size()):
		var link := points[i] - points[i - 1]
		var planar_length := Vector2(link.x, link.z).length()
		if planar_length < 0.0001:
			result[i] = result[i - 1] + link
			continue
		var angle := atan2(link.z, link.x)
		new_angle += wrapf(angle - old_angle, -PI, PI) * (1.0 - damping)
		result[i] = result[i - 1] + Vector3(
			cos(new_angle) * planar_length, link.y, sin(new_angle) * planar_length
		)
		old_angle = angle
		max_shift = maxf(max_shift, result[i].distance_to(points[i]))
	var ratio := minf(1.0, RECOVERY_UNWIND_SPEED_METERS_PER_SECOND * step / maxf(max_shift, 0.0001))
	for i: int in range(START_JOINT + 2, points.size()):
		result[i] = points[i].lerp(result[i], ratio)
	return result


static func _limit_bend_growth(
	previous: PackedVector3Array, proposed: PackedVector3Array, step: float
) -> PackedVector3Array:
	var motion_ratio := 1.0
	for stride: int in [1, TANGENT_SAMPLE_JOINTS]:
		var limit := LOCAL_BEND_LIMIT_RADIANS if stride == 1 else WIDE_BEND_LIMIT_RADIANS
		for i: int in range(START_JOINT + stride, previous.size() - stride):
			var before_a := previous[i] - previous[i - stride]
			var before_b := previous[i + stride] - previous[i]
			var after_a := proposed[i] - proposed[i - stride]
			var after_b := proposed[i + stride] - proposed[i]
			if minf(before_a.length_squared(), before_b.length_squared()) < EPSILON_SQUARED:
				continue
			if minf(after_a.length_squared(), after_b.length_squared()) < EPSILON_SQUARED:
				continue
			var previous_angle := before_a.angle_to(before_b)
			var proposed_angle := after_a.angle_to(after_b)
			var permitted := maxf(limit, previous_angle) + BEND_GROWTH_RADIANS_PER_SECOND * step
			if proposed_angle > permitted and proposed_angle > previous_angle:
				var ratio := (permitted - previous_angle) / (proposed_angle - previous_angle)
				motion_ratio = minf(motion_ratio, ratio)
	motion_ratio = clampf(motion_ratio, MIN_BODY_MOTION_RATIO, 1.0)
	if motion_ratio < 1.0:
		for i: int in range(START_JOINT, proposed.size()):
			proposed[i] = previous[i].lerp(proposed[i], motion_ratio)
	return proposed


static func advance_support(
	points: PackedVector3Array, radii: PackedFloat32Array, base_index: int, spacing: float,
	delta: float, clock_seconds: float, ground_y: float, raise_progress: float
) -> PackedVector3Array:
	if (
		base_index < 0 or points.size() <= base_index + 1
		or points.size() != radii.size() or delta <= 0.0
	):
		return points
	var step := minf(delta, MAX_STEP_SECONDS)
	var result := points.duplicate()
	var body_joints := points.size() - 1 - base_index
	for i: int in range(base_index + 1, points.size()):
		var before := points[maxi(base_index, i - TANGENT_SAMPLE_JOINTS)]
		var after := points[mini(points.size() - 1, i + TANGENT_SAMPLE_JOINTS)]
		var forward := before - after
		forward.y = 0.0
		if forward.length_squared() < EPSILON_SQUARED:
			continue
		forward = forward.normalized()
		var side := Vector3(-forward.z, 0.0, forward.x)
		var progress := float(i - base_index) / float(body_joints)
		var root_fade := smoothstep(0.0, float(SUPPORT_SWAY_FADE_JOINTS), float(i - base_index))
		var link_stretch := points[i].distance_to(points[i - 1]) / maxf(spacing, 0.001)
		var slack := 1.0 - smoothstep(SPACING_MAX_RATIO, SUPPORT_SWAY_MAX_STRETCH_RATIO, link_stretch)
		var phase := clock_seconds * SUPPORT_SWAY_RADIANS_PER_SECOND
		phase -= progress * TAU * SUPPORT_SWAY_CYCLES
		result[i] += side * (
			sin(phase) * SUPPORT_SWAY_SPEED_METERS_PER_SECOND * root_fade * slack * step
		)
		var rest_y := ground_y + radii[i] * 0.88 + GROUND_CLEARANCE_METERS
		var lifted_y := rest_y + SUPPORT_LIFT_METERS * sin(progress * PI) * raise_progress
		if result[i].y < lifted_y:
			result[i].y = move_toward(result[i].y, lifted_y, SUPPORT_LIFT_SPEED_METERS_PER_SECOND * step)
	for _pass_index: int in range(SUPPORT_CONSTRAINT_PASSES):
		_relax_stretch(result, base_index + 1, spacing, step)
	return result


static func relax_coil_stretch(
	points: PackedVector3Array, first_free_joint: int, spacing: float, delta: float
) -> void:
	var step := minf(maxf(delta, 0.0), MAX_STEP_SECONDS)
	for _pass_index: int in range(SUPPORT_CONSTRAINT_PASSES):
		_relax_stretch(points, first_free_joint, spacing, step)


static func _relax_stretch(
	points: PackedVector3Array, first_free_joint: int, spacing: float, step: float
) -> void:
	for i: int in range(maxi(first_free_joint, 1), points.size()):
		var offset := points[i] - points[i - 1]
		var distance := offset.length()
		var excess := distance - spacing * SPACING_MAX_RATIO
		if excess <= 0.0:
			continue
		var correction := (offset / distance * excess).limit_length(
			CONSTRAINT_SPEED_METERS_PER_SECOND * step
		)
		if i == first_free_joint:
			points[i] -= correction
		else:
			points[i - 1] += correction * 0.5
			points[i] -= correction * 0.5
