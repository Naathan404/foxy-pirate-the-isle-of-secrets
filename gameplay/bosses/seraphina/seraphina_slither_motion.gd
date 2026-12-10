class_name SeraphinaSlitherMotion
extends RefCounted
## Advances each body section along its own tangent with bounded curvature.

const TAIL_BEND := preload("res://gameplay/bosses/seraphina/seraphina_tail_bend.gd")
const START_JOINT := 5
const BODY_DRIVE_RATIO := 1.1
const LATERAL_DRIVE_METERS_PER_SECOND := 0.55
const LATERAL_CYCLE_RADIANS_PER_SECOND := 1.3
const LATERAL_BODY_CYCLES := 0.45
const LATERAL_FRONT_FADE_JOINTS := 16
const LATERAL_FRONT_MIN_RATIO := 0.3
const LATERAL_TIP_DRIVE_RATIO := 1.2
const SUPPORT_SWAY_SPEED_METERS_PER_SECOND := 0.5
const SUPPORT_SWAY_RADIANS_PER_SECOND := 0.9
const SUPPORT_SWAY_CYCLES := 0.5
const SUPPORT_SWAY_FADE_JOINTS := 16
const SUPPORT_SWAY_MAX_STRETCH_RATIO := 1.4
const TANGENT_SAMPLE_JOINTS := 8
const BEND_WAVE_MIN_RATIO := 0.15
const TENSION_DRIVE_METERS_PER_SECOND := 2.8
const TENSION_START_RATIO := 1.04
const TENSION_FULL_RATIO := 1.3
const SELF_DRIVE_METERS_PER_SECOND := 0.5
const SELF_DRIVE_COMPACT_RATIO := 0.9
const SELF_DRIVE_FREE_RATIO := 1.0
const SELF_DRIVE_FRONT_RATIO := 0.45
const FRONT_GROUND_SETTLE_RATIO := 0.2
const MAX_STEP_SECONDS := 0.05
const SPACING_MIN_RATIO := 0.88
const SPACING_MAX_RATIO := 1.12
const CONSTRAINT_PASSES := 4
const SUPPORT_CONSTRAINT_PASSES := 2
const CONSTRAINT_SPEED_METERS_PER_SECOND := 4.2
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
	var result := points.duplicate()
	result[0] = head
	for i: int in range(START_JOINT, points.size()):
		var before := points[maxi(0, i - TANGENT_SAMPLE_JOINTS)]
		var after := points[mini(points.size() - 1, i + TANGENT_SAMPLE_JOINTS)]
		var forward := before - after
		forward.y = 0.0
		if forward.length_squared() < EPSILON_SQUARED:
			forward = points[i - 1] - points[i]
			forward.y = 0.0
		if forward.length_squared() < EPSILON_SQUARED and i + 1 < points.size():
			forward = points[i] - points[i + 1]
			forward.y = 0.0
		if forward.length_squared() < EPSILON_SQUARED:
			coordinator.smooth_body_drive(i, Vector3.ZERO, step)
			continue
		forward = forward.normalized()
		var drive := forward * head_speed * BODY_DRIVE_RATIO
		var side := Vector3(-forward.z, 0.0, forward.x)
		var body_fraction := float(i) / float(points.size() - 1)
		var link := points[i - 1] - points[i]
		var link_ratio := coordinator.neighbor_link_ratio(points, i, spacing)
		var free_motion := smoothstep(SELF_DRIVE_COMPACT_RATIO, SELF_DRIVE_FREE_RATIO, link_ratio)
		var self_weight := lerpf(SELF_DRIVE_FRONT_RATIO, 1.0, body_fraction)
		drive += forward * (SELF_DRIVE_METERS_PER_SECOND * free_motion * self_weight)
		link.y = 0.0
		if link.length_squared() > EPSILON_SQUARED:
			var tension := smoothstep(TENSION_START_RATIO, TENSION_FULL_RATIO, link_ratio)
			drive += forward * (TENSION_DRIVE_METERS_PER_SECOND * tension)
		var front_blend := smoothstep(
			float(START_JOINT), float(LATERAL_FRONT_FADE_JOINTS), float(i)
		)
		var front_weight := lerpf(LATERAL_FRONT_MIN_RATIO, 1.0, front_blend)
		var body_drive := lerpf(1.0, LATERAL_TIP_DRIVE_RATIO, body_fraction)
		var phase := clock_seconds * LATERAL_CYCLE_RADIANS_PER_SECOND
		phase -= body_fraction * TAU * LATERAL_BODY_CYCLES
		var lateral := side * (
			sin(phase) * LATERAL_DRIVE_METERS_PER_SECOND * front_weight * body_drive
		)
		var incoming := before - points[i]
		var outgoing := points[i] - after
		incoming.y = 0.0
		outgoing.y = 0.0
		if (
			incoming.length_squared() > EPSILON_SQUARED
			and outgoing.length_squared() > EPSILON_SQUARED
		):
			var bend_alignment := incoming.normalized().dot(outgoing.normalized())
			lateral *= lerpf(BEND_WAVE_MIN_RATIO, 1.0, smoothstep(-0.3, 0.7, bend_alignment))
		drive += lateral
		result[i] += coordinator.smooth_body_drive(i, drive, step) * step
	for pass_index: int in range(CONSTRAINT_PASSES):
		for offset_index: int in range(result.size() - START_JOINT):
			var i := (
				START_JOINT + offset_index if pass_index % 2 == 0
				else result.size() - 1 - offset_index
			)
			var offset := result[i] - result[i - 1]
			var distance := offset.length()
			if distance < 0.0001:
				continue
			var target := clampf(distance, spacing * SPACING_MIN_RATIO, spacing * SPACING_MAX_RATIO)
			var correction := offset / distance * (distance - target)
			correction = correction.limit_length(
				CONSTRAINT_SPEED_METERS_PER_SECOND * step / float(CONSTRAINT_PASSES)
			)
			if i == START_JOINT:
				result[i] -= correction
			else:
				result[i - 1] += correction * 0.5
				result[i] -= correction * 0.5
		result = TAIL_BEND.relax(result, radii, ground_y, step / float(CONSTRAINT_PASSES))
		_relax_stretch(result, START_JOINT, spacing, step / float(CONSTRAINT_PASSES))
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


static func advance_support(
	points: PackedVector3Array, base_index: int, spacing: float, delta: float, clock_seconds: float
) -> PackedVector3Array:
	if base_index < 0 or points.size() <= base_index + 1 or delta <= 0.0:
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


