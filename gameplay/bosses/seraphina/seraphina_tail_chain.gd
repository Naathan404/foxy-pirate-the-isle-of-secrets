@tool
class_name SeraphinaTailChain
extends Node3D
## Distance-constrained tail joints drive the continuous body and its colliders.

enum TailMode {
	SLITHER,
	COILED_THRONE,
	COBRA_REAR_CHARGE,
	COBRA_OVERHEAD_SLAM,
	SPRING_COIL_CHARGE,
	SPRING_AIRBORNE,
	SPRING_LAND_SLAM,
	VENOM_REAR,
	WHIP_PILLAR_WINDUP,
	WHIP_SWEEP_LASH,
	GAZE_REAR,
	RING_ENCIRCLE,
}

const BODY_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_body_scale.gdshader")
const OUTLINE_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_tail_outline.gdshader")
const TAIL_MESH := preload("res://gameplay/bosses/seraphina/seraphina_tail_mesh.gd")
const TAIL_CURVE := preload("res://gameplay/bosses/seraphina/seraphina_tail_curve.gd")
const RING_BODY := preload("res://gameplay/bosses/seraphina/seraphina_ring_body.gd")
const TAIL_SPACING := preload("res://gameplay/bosses/seraphina/seraphina_tail_spacing.gd")
const TAIL_CROSSING := preload("res://gameplay/bosses/seraphina/seraphina_tail_crossing.gd")
const TAIL_BEND := preload("res://gameplay/bosses/seraphina/seraphina_tail_bend.gd")
const TAIL_ELASTIC := preload("res://gameplay/bosses/seraphina/seraphina_tail_elastic.gd")
const SLITHER_MOTION := preload("res://gameplay/bosses/seraphina/seraphina_slither_motion.gd")
const MOTION_COORDINATOR := preload(
	"res://gameplay/bosses/seraphina/seraphina_motion_coordinator.gd"
)
const TAIL_TRANSITION := preload("res://gameplay/bosses/seraphina/seraphina_tail_transition.gd")
const TAIL_DEBUG := preload("res://gameplay/bosses/seraphina/seraphina_tail_debug.gd")
const DEVELOPMENT_TOOLS := preload("res://core/debug/development_tools.gd")
const TAIL_OUTLINE_MARGIN_METERS := 0.12
const TAIL_FACING_TURN_RATE := 5.0
const NECK_BASE_JOINT_INDEX := 16
const SLITHER_HEAD_OVERPASS_MAX_METERS := 0.5
const SLITHER_FRONT_ALIGN_SPEED_METERS_PER_SECOND := 2.5

const SEGMENT_COUNT := 143
const SEGMENT_SPACING_METERS := 0.225
const BEAD_BASE_DIAMETER_METERS := 1.72
const TAIL_TAPER_START_FRACTION := 0.74
const TAIL_TIP_SCALE := 0.015
const GROUND_CLEARANCE_METERS := 0.08
const PERIMETER_SEED_RADIUS_METERS := 9.4
const PERIMETER_SEED_WAVE_CYCLES := 0.85
const PERIMETER_SEED_WAVE_AMPLITUDE_METERS := 0.55

const SPRING_AIRBORNE_HEIGHT_METERS := 26.0
const SPRING_AIRBORNE_TAIL_DELAY := 0.16
const SPRING_GLIDE_START := 0.15
const SPRING_GLIDE_END := 0.78
const SPRING_VISIBLE_CEILING_METERS := 19.5
const SPRING_COIL_RADIUS_METERS := 1.45
const SPRING_COIL_STACK_LIFT_METERS := 0.42
const SPRING_COIL_READY_DISTANCE_METERS := 0.55
const SPRING_COIL_READY_MAX_STRETCH_RATIO := 1.25
const SPRING_COIL_JOINT_SPEED_METERS_PER_SECOND := 4.0
const LANDING_WIDE_RADIUS_METERS := 1.85
const LANDING_WIDE_RING_GAP_METERS := 1.85
const LANDING_TURN_RADIUS_METERS := 1.60
const LANDING_TURN_YAW_RADIANS := PI * 0.35
const LANDING_VARIANT_COUNT := 3

const THRONE_MIN_RADIUS := 1.45
const THRONE_RING_GAP_METERS := 1.65
const THRONE_STEP_METERS := 0.44
const THRONE_STACK_LIFT := 0.52
const THRONE_TIP_LIFT := 0.55
const THRONE_SWAY_SPEED := 2.2

const COBRA_NECK_SEGMENTS := 48
const SPRING_SUPPORT_SEGMENTS := 48
const REAR_SUPPORT_CHECK_JOINTS := 8
const REAR_SUPPORT_MAX_STRETCH_RATIO := 1.4
const REAR_FEED_MAX_STRETCH_RATIO := 1.15
const REAR_READY_MIN_RISE_METERS := 2.0
const REAR_READY_UP_DOT := 0.85
const REAR_VERTICAL_PITCH_RADIANS := PI * 0.49
const REAR_PITCH_SPEED_RADIANS_PER_SECOND := 1.1
const REAR_LINK_ADJUST_METERS_PER_SECOND := 0.9
const REAR_FEED_SPEED_METERS_PER_SECOND := 15
const REAR_STRAIGHT_SECTION_FRACTION := 0.25
const REAR_RAISE_DELAY_FRACTION := 0.6
const REAR_LOWER_SUPPORT_JOINTS := 16
const REAR_LOWER_SUPPORT_MIN_RISE_METERS := 0.15
const REAR_LOWER_SUPPORT_FULL_RISE_METERS := 0.65
const COBRA_APEX_HEIGHT_METERS := 4.85
const COBRA_SLAM_ARC_RADIUS := 5.4
const VENOM_NECK_SEGMENTS := 20
const GAZE_NECK_SEGMENTS := 22

const WHIP_NECK_SEGMENTS := 20
const WHIP_PILLAR_END_SEG := 68
const WHIP_START_ANGLE_DEG := -115.0
const WHIP_END_ANGLE_DEG := 105.0
const WHIP_DEFAULT_REACH_METERS := 7.2
const WHIP_SWEEP_WAVE_CYCLES := 0.65
const WHIP_REACH_WAVE_CYCLES := 0.7

const COLLIDER_START_INDEX := 0
const COLLIDER_STEP := 4
const COLLIDER_EXTRA_RADIUS_METERS := 0.10
const COLLIDER_CENTER_HEIGHT_METERS := 0.55
const COLLIDER_MAX_LIFT := 1.85

var _body_mesh: ArrayMesh
var _body_material: ShaderMaterial
var _head_marker: Node3D
var _debug_view: SeraphinaTailDebug
var _collider_bodies: Array[AnimatableBody3D] = []
var _collider_shapes: Array[CollisionShape3D] = []
var _world_points: PackedVector3Array = PackedVector3Array()
var _display_points: PackedVector3Array = PackedVector3Array()
var _front_elastic := TAIL_ELASTIC.new()
var _motion_coordinator := MOTION_COORDINATOR.new()
var _pose_transition := TAIL_TRANSITION.new()
var _crossing := TAIL_CROSSING.new()
var _ring_body := RING_BODY.new()

var _mode: TailMode = TailMode.COILED_THRONE
var _prev_mode: TailMode = TailMode.COILED_THRONE
var _mode_dir: Vector3 = Vector3.BACK
var _mode_progress: float = 0.0
var _anchor_pos: Vector3 = Vector3.ZERO
var _anchor_ground_y: float = 0.0
var _facing_dir: Vector3 = Vector3.BACK
var _time_seconds: float = 0.0
var _last_delta: float = 0.016

var _cobra_pivot_pos: Vector3 = Vector3.ZERO
var _cobra_dir: Vector3 = Vector3.BACK
var _cobra_arc_radius: float = COBRA_SLAM_ARC_RADIUS

var _spring_launch_pos: Vector3 = Vector3.ZERO
var _spring_target_pos: Vector3 = Vector3.ZERO
var _spring_takeoff_points: PackedVector3Array = PackedVector3Array()
var _spring_landing_points: PackedVector3Array = PackedVector3Array()
var _spring_landing_yaw: float = 0.0
var _spring_landing_variant: int = -1
var _spring_coil_targets: PackedVector3Array = PackedVector3Array()
var _spring_coil_yaw: float = 0.0
var _spring_low_coil: bool = false
var _whip_start_points: PackedVector3Array = PackedVector3Array()

var _whip_active: bool = false
var _whip_origin: Vector3 = Vector3.ZERO
var _whip_dir: Vector3 = Vector3.BACK
var _whip_reach: float = WHIP_DEFAULT_REACH_METERS
var _whip_side_sign: float = 1.0

var _colliders_enabled: bool = true
var _vein_color: Color = Color(0.24, 0.95, 0.40, 1.0)
var _vein_strength: float = 0.0
var _vein_pulse_speed: float = 2.0


func _ready() -> void:
	top_level = true
	var parent_node := get_parent() as Node3D
	var spawn_pos := (
		parent_node.global_position if is_instance_valid(parent_node) else global_position
	)
	global_transform = Transform3D.IDENTITY
	_build_chain_visuals()
	if not Engine.is_editor_hint() and DEVELOPMENT_TOOLS.available():
		_debug_view = TAIL_DEBUG.new()
		_debug_view.name = "TailDebug"
		add_child(_debug_view)
	reset_chain(spawn_pos, Vector3.BACK)


func set_phase_visual(phase_index: int) -> void:
	var corrupt := Color(1.0, 1.0, 1.0, 1.0)
	var contrast := 1.15
	if phase_index <= 0:
		_vein_strength = 0.0
		_vein_color = Color(0.24, 0.95, 0.40, 1.0)
		_vein_pulse_speed = 2.0
	elif phase_index == 1:
		_vein_strength = 0.85
		_vein_color = Color(0.28, 0.98, 0.42, 1.0)
		_vein_pulse_speed = 2.8
		corrupt = Color(0.92, 0.96, 0.90, 1.0)
		contrast = 1.24
	else:
		_vein_strength = 1.20
		_vein_color = Color(0.98, 0.20, 0.25, 1.0)
		_vein_pulse_speed = 4.2
		corrupt = Color(0.84, 0.78, 0.82, 1.0)
		contrast = 1.38
	if is_instance_valid(_body_material):
		_body_material.set_shader_parameter(&"vein_color", _vein_color)
		_body_material.set_shader_parameter(&"phase_glow_strength", _vein_strength)
		_body_material.set_shader_parameter(&"pulse_speed", _vein_pulse_speed)
		_body_material.set_shader_parameter(&"corrupt_tint", corrupt)
		_body_material.set_shader_parameter(&"shadow_contrast", contrast)


func set_hit_flash(strength: float) -> void:
	if is_instance_valid(_body_material):
		_body_material.set_shader_parameter(&"hit_flash", strength)


func set_colliders_enabled(enabled: bool) -> void:
	_colliders_enabled = enabled
	_sync_colliders()


func get_active_tail_collider_count() -> int:
	var count := 0
	for shape: CollisionShape3D in _collider_shapes:
		if is_instance_valid(shape) and not shape.disabled:
			count += 1
	return count


func get_segment_world_positions() -> PackedVector3Array:
	return _world_points.duplicate()


func coordinate_patrol(
	boss_pos: Vector3, desired_velocity: Vector3, heading: Vector3, tail_direction: Vector3,
	delta: float
) -> Vector3:
	return _motion_coordinator.coordinate_head(
		boss_pos, desired_velocity, heading, tail_direction, _world_points,
		SEGMENT_SPACING_METERS, delta
	)


func is_spring_coil_ready() -> bool:
	if _mode != TailMode.SPRING_COIL_CHARGE or _mode_progress < 1.0:
		return false
	if _world_points.size() != SEGMENT_COUNT or _spring_coil_targets.size() != SEGMENT_COUNT:
		return false
	if not _spring_low_coil and not _rear_pose_ready(SPRING_SUPPORT_SEGMENTS):
		return false
	var first_body_joint := 0 if _spring_low_coil else SPRING_SUPPORT_SEGMENTS + 1
	for i: int in range(first_body_joint, SEGMENT_COUNT):
		if _world_points[i].distance_to(_spring_coil_targets[i]) > SPRING_COIL_READY_DISTANCE_METERS:
			return false
		if i > first_body_joint and _world_points[i].distance_to(_world_points[i - 1]) > (
			SEGMENT_SPACING_METERS * SPRING_COIL_READY_MAX_STRETCH_RATIO
		):
			return false
	return true


func is_cobra_rear_ready() -> bool:
	return _mode == TailMode.COBRA_REAR_CHARGE and _rear_pose_ready(COBRA_NECK_SEGMENTS)


func _rear_pose_ready(base_index: int) -> bool:
	if not _rear_support_available(base_index):
		return false
	if _world_points[0].y - _world_points[base_index].y < REAR_READY_MIN_RISE_METERS:
		return false
	var head_axis := _world_points[0] - _world_points[1]
	if head_axis.length_squared() < 0.000001 or head_axis.normalized().y < REAR_READY_UP_DOT:
		return false
	for i: int in range(1, base_index + 1):
		if _world_points[i].distance_to(_world_points[i - 1]) > (
			SEGMENT_SPACING_METERS * REAR_SUPPORT_MAX_STRETCH_RATIO
		):
			return false
	return true


func _rear_support_available(base_index: int) -> bool:
	if _world_points.size() <= base_index + REAR_SUPPORT_CHECK_JOINTS:
		return false
	for i: int in range(base_index + 1, base_index + REAR_SUPPORT_CHECK_JOINTS + 1):
		if _world_points[i].distance_to(_world_points[i - 1]) > (
			SEGMENT_SPACING_METERS * REAR_SUPPORT_MAX_STRETCH_RATIO
		):
			return false
	return true


func is_head_visible() -> bool:
	if _world_points.is_empty():
		return true
	return _world_points[0].y <= _anchor_ground_y + SPRING_VISIBLE_CEILING_METERS


func get_head_world_position() -> Vector3:
	return _anchor_pos if _world_points.is_empty() else _world_points[0]


func get_front_axis() -> Vector3:
	if _world_points.size() <= TAIL_SPACING.FRONT_STRAIGHT_JOINTS:
		return Vector3.UP
	var axis := _world_points[0] - _world_points[TAIL_SPACING.FRONT_STRAIGHT_JOINTS]
	return Vector3.UP if axis.is_zero_approx() else axis.normalized()


func get_neck_base_world_position() -> Vector3:
	if _world_points.is_empty():
		return _anchor_pos
	return _world_points[mini(NECK_BASE_JOINT_INDEX, _world_points.size() - 1)]


func get_total_curve_length() -> float:
	if _world_points.size() < 2:
		return 0.0
	var total := 0.0
	for i: int in range(_world_points.size() - 1):
		var a := _world_points[i]
		var b := _world_points[i + 1]
		total += Vector2(b.x - a.x, b.z - a.z).length()
	return total


func get_tail_tip_height() -> float:
	if _world_points.is_empty():
		return 0.0
	var max_lift := 0.0
	for i: int in range(_world_points.size()):
		max_lift = maxf(max_lift, _world_points[i].y - _anchor_ground_y)
	return max_lift


func get_coil_angular_sweep() -> float:
	if _world_points.size() < 4:
		return 0.0
	var sweep := 0.0
	var prev_ang := atan2(_world_points[1].x - _anchor_pos.x, _world_points[1].z - _anchor_pos.z)
	for i: int in range(2, _world_points.size()):
		var dx := _world_points[i].x - _anchor_pos.x
		var dz := _world_points[i].z - _anchor_pos.z
		if dx * dx + dz * dz < 0.01:
			continue
		var ang := atan2(dx, dz)
		sweep += absf(wrapf(ang - prev_ang, -PI, PI))
		prev_ang = ang
	return sweep


func seed_perimeter_trail(anchor_pos: Vector3, orbit_sign: float) -> void:
	_anchor_pos = anchor_pos
	_anchor_ground_y = anchor_pos.y
	_world_points.resize(SEGMENT_COUNT)
	var sign_dir := 1.0 if orbit_sign >= 0.0 else -1.0
	var start_ang := atan2(anchor_pos.x, anchor_pos.z)
	var total_arc := TAU * 0.66
	var start_r := Vector2(anchor_pos.x, anchor_pos.z).length()
	for i: int in range(SEGMENT_COUNT):
		var frac := float(i) / float(SEGMENT_COUNT - 1)
		var ang := start_ang - frac * total_arc * sign_dir
		var base_r := lerpf(start_r, PERIMETER_SEED_RADIUS_METERS, minf(frac * 5.0, 1.0))
		var weave := (
			sin(frac * TAU * PERIMETER_SEED_WAVE_CYCLES)
			* PERIMETER_SEED_WAVE_AMPLITUDE_METERS * sin(frac * PI)
		)
		var r := base_r + weave
		var min_y := _segment_min_center_y(i, anchor_pos.y)
		_world_points[i] = Vector3(sin(ang) * r, min_y, cos(ang) * r)
	_solve_distance_chain(1, SEGMENT_COUNT - 1, SEGMENT_SPACING_METERS, anchor_pos.y, 0.0)
	_mode = TailMode.SLITHER
	_prev_mode = TailMode.SLITHER
	_apply_transforms()


func set_mode(mode: TailMode, dir: Vector3 = Vector3.BACK, progress: float = 0.0) -> void:
	_mode = mode
	if not dir.is_zero_approx():
		_mode_dir = Vector3(dir.x, 0.0, dir.z).normalized()
	_mode_progress = clampf(progress, 0.0, 1.0)


func set_visual_facing(dir: Vector3, delta: float) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.is_zero_approx():
		return
	var current_yaw := atan2(_facing_dir.x, _facing_dir.z)
	var target_yaw := atan2(flat.x, flat.z)
	var yaw := lerp_angle(current_yaw, target_yaw, clampf(delta * TAIL_FACING_TURN_RATE, 0.0, 1.0))
	_facing_dir = Vector3(sin(yaw), 0.0, cos(yaw))


func set_cobra_pose(
	pivot_pos: Vector3,
	dir: Vector3,
	is_slam: bool,
	progress: float,
	arc_radius: float = COBRA_SLAM_ARC_RADIUS,
) -> void:
	_cobra_pivot_pos = pivot_pos
	_cobra_arc_radius = clampf(arc_radius, 3.8, 6.0)
	if not dir.is_zero_approx():
		_cobra_dir = Vector3(dir.x, 0.0, dir.z).normalized()
	_mode_progress = clampf(progress, 0.0, 1.0)
	_mode = TailMode.COBRA_OVERHEAD_SLAM if is_slam else TailMode.COBRA_REAR_CHARGE


func set_spring_leap_anchors(launch_pos: Vector3, target_pos: Vector3) -> void:
	_spring_launch_pos = launch_pos
	_spring_target_pos = target_pos


func set_spring_low_coil(enabled: bool) -> void:
	_spring_low_coil = enabled


func begin_ring_encircle(center: Vector3, radius: float, direction: float) -> void:
	_ring_body.begin(_world_points, center, radius, direction)


func set_tail_lash_pose(
	active: bool,
	origin: Vector3,
	forward_dir: Vector3,
	reach_meters: float,
	side_sign: float,
	is_lash: bool,
	progress: float,
) -> void:
	var was_whip := _whip_active
	_whip_active = active
	_whip_origin = origin
	if not forward_dir.is_zero_approx():
		_whip_dir = Vector3(forward_dir.x, 0.0, forward_dir.z).normalized()
	_whip_reach = maxf(reach_meters, 2.5)
	_whip_side_sign = 1.0 if side_sign >= 0.0 else -1.0
	_mode_progress = clampf(progress, 0.0, 1.0)
	if active:
		_mode = TailMode.WHIP_SWEEP_LASH if is_lash else TailMode.WHIP_PILLAR_WINDUP
	elif was_whip or _mode == TailMode.WHIP_PILLAR_WINDUP or _mode == TailMode.WHIP_SWEEP_LASH:
		_mode = TailMode.SLITHER


func set_whip_override(
	active: bool, origin: Vector3, angle_rad: float, reach_meters: float
) -> void:
	var dir := Vector3(sin(angle_rad), 0.0, cos(angle_rad))
	set_tail_lash_pose(active, origin, dir, reach_meters, _whip_side_sign, true, 1.0)


func reset_chain(anchor_pos: Vector3, facing_dir: Vector3) -> void:
	_front_elastic.reset()
	_pose_transition.reset()
	_crossing.reset()
	_motion_coordinator.reset()
	_spring_landing_variant = -1
	_anchor_pos = anchor_pos
	_anchor_ground_y = anchor_pos.y
	if not facing_dir.is_zero_approx():
		_facing_dir = Vector3(facing_dir.x, 0.0, facing_dir.z).normalized()
	_cobra_pivot_pos = anchor_pos
	_cobra_dir = _facing_dir
	_world_points.resize(SEGMENT_COUNT)
	if _mode == TailMode.COILED_THRONE:
		_compute_coiled_throne_points(anchor_pos)
	else:
		seed_perimeter_trail(anchor_pos, 1.0)
	_apply_transforms()


func update_chain(
	anchor_pos: Vector3, velocity: Vector3, submerge_ratio: float, delta: float
) -> void:
	_last_delta = clampf(delta, 0.001, 0.05)
	_time_seconds += delta
	_anchor_pos = anchor_pos
	_anchor_ground_y = anchor_pos.y
	var flat_vel := Vector3(velocity.x, 0.0, velocity.z)

	if _prev_mode != _mode:
		_front_elastic.reset()
		if _mode == TailMode.SLITHER:
			_motion_coordinator.reset_body()
		if _mode == TailMode.COILED_THRONE:
			_pose_transition.begin(_world_points)
		else:
			_pose_transition.reset()
		if _mode == TailMode.SPRING_COIL_CHARGE:
			_spring_coil_yaw = atan2(_facing_dir.x, _facing_dir.z)
			_spring_coil_targets.clear()
		elif _mode == TailMode.SPRING_AIRBORNE:
			_spring_takeoff_points = _world_points.duplicate()
		elif _mode == TailMode.SPRING_LAND_SLAM:
			if _prev_mode == TailMode.SPRING_AIRBORNE:
				var landing_progress := _mode_progress
				_mode_progress = 1.0
				_compute_spring_airborne_points(anchor_pos)
				_mode_progress = landing_progress
			_spring_landing_points = _world_points.duplicate()
			_spring_landing_yaw = atan2(_facing_dir.x, _facing_dir.z)
			_spring_landing_variant = (_spring_landing_variant + 1) % LANDING_VARIANT_COUNT
		elif _mode == TailMode.WHIP_PILLAR_WINDUP:
			_whip_start_points = _world_points.duplicate()
		_prev_mode = _mode

	match _mode:
		TailMode.COILED_THRONE:
			_compute_coiled_throne_points(anchor_pos)
		TailMode.COBRA_REAR_CHARGE:
			_compute_cobra_rear_points(delta)
		TailMode.COBRA_OVERHEAD_SLAM:
			_compute_cobra_slam_points(delta)
		TailMode.SPRING_COIL_CHARGE:
			_compute_spring_coil_points(anchor_pos, delta)
		TailMode.SPRING_AIRBORNE:
			_compute_spring_airborne_points(anchor_pos)
		TailMode.SPRING_LAND_SLAM:
			_compute_spring_land_points(anchor_pos)
		TailMode.RING_ENCIRCLE:
			_world_points = _ring_body.advance(_world_points, anchor_pos, _mode_progress, delta)
		TailMode.VENOM_REAR:
			_compute_neck_rear_points(
				anchor_pos, VENOM_NECK_SEGMENTS, 2.85, 1.05, 0.45, 1.15, delta
			)
		TailMode.GAZE_REAR:
			_compute_neck_rear_points(anchor_pos, GAZE_NECK_SEGMENTS, 3.45, 1.20, 0.55, 1.25, delta)
		TailMode.WHIP_PILLAR_WINDUP:
			_compute_whip_windup_points()
		TailMode.WHIP_SWEEP_LASH:
			_compute_whip_lash_points()
		_:
			_compute_slither_points(anchor_pos, flat_vel.length(), delta)

	if _mode == TailMode.COBRA_REAR_CHARGE or _mode == TailMode.SPRING_COIL_CHARGE:
		var support_index := (
			COBRA_NECK_SEGMENTS if _mode == TailMode.COBRA_REAR_CHARGE else SPRING_SUPPORT_SEGMENTS
		)
		var support_radii := PackedFloat32Array()
		for i: int in range(SEGMENT_COUNT):
			support_radii.append(BEAD_BASE_DIAMETER_METERS * _scale_for_index(i) * 0.5)
		_world_points = SLITHER_MOTION.advance_support(
			_world_points, support_radii, support_index, SEGMENT_SPACING_METERS, delta,
			_time_seconds, anchor_pos.y, 0.0 if _spring_low_coil else _mode_progress
		)
	_world_points = _pose_transition.apply(_world_points, delta)
	_apply_transforms(submerge_ratio)


func _compute_slither_points(anchor_pos: Vector3, speed: float, delta: float) -> void:
	var cur_p0 := _world_points[0]
	var xz_blend := 1.0 if speed >= 0.1 else clampf(delta * 8.0, 0.0, 1.0)
	var next_x := lerpf(cur_p0.x, anchor_pos.x, xz_blend)
	var next_z := lerpf(cur_p0.z, anchor_pos.z, xz_blend)
	_world_points[0] = Vector3(next_x, cur_p0.y, next_z)
	var min_y0 := minf(
		_segment_min_center_y(0, anchor_pos.y),
		_segment_min_center_y(0, anchor_pos.y) + SLITHER_HEAD_OVERPASS_MAX_METERS,
	)
	var next_y0 := lerpf(
		move_toward(cur_p0.y, min_y0, delta * 7.2), min_y0, clampf(delta * 4.5, 0.0, 1.0)
	)
	_world_points[0] = Vector3(next_x, next_y0, next_z)
	var head_shift := _world_points[0] - cur_p0
	for i: int in range(1, TAIL_SPACING.FRONT_STRAIGHT_JOINTS + 1):
		_world_points[i] += head_shift
	var radii := PackedFloat32Array()
	for i: int in range(SEGMENT_COUNT):
		radii.append(BEAD_BASE_DIAMETER_METERS * _scale_for_index(i) * 0.5)
	_world_points = TAIL_SPACING.lift_tail_front(_world_points, radii, anchor_pos.y)
	var aligned := TAIL_SPACING.align_tail_front(
		_world_points, radii, anchor_pos.y, _facing_dir, 0.0, true
	)
	var max_align_step := SLITHER_FRONT_ALIGN_SPEED_METERS_PER_SECOND * maxf(delta, 0.0)
	var align_end := mini(
		SEGMENT_COUNT, TAIL_SPACING.FRONT_STRAIGHT_JOINTS + TAIL_SPACING.FRONT_STRAIGHT_BLEND_JOINTS + 1
	)
	var max_alignment_distance := 0.0
	for i: int in range(TAIL_SPACING.FRONT_STRAIGHT_JOINTS + 1):
		max_alignment_distance = maxf(max_alignment_distance, _world_points[i].distance_to(aligned[i]))
	var align_weight := minf(1.0, max_align_step / maxf(max_alignment_distance, 0.0001))
	for i: int in range(align_end):
		_world_points[i] = _world_points[i].lerp(aligned[i], align_weight)
	_world_points = SLITHER_MOTION.advance(
		_world_points, radii, _world_points[0], speed, SEGMENT_SPACING_METERS,
		delta, anchor_pos.y, _time_seconds, _motion_coordinator,
	)


func _compute_coiled_throne_points(anchor_pos: Vector3) -> void:
	var base_yaw := atan2(_facing_dir.x, _facing_dir.z) + PI * 0.55
	var coil := _build_open_coil_points(
		anchor_pos,
		base_yaw,
		SEGMENT_COUNT,
		THRONE_STEP_METERS,
		THRONE_MIN_RADIUS,
		THRONE_RING_GAP_METERS,
		THRONE_STACK_LIFT,
	)
	for i: int in range(SEGMENT_COUNT):
		var t := float(i) / float(SEGMENT_COUNT - 1)
		var pt := coil[i]
		var out_dir := Vector3(pt.x - anchor_pos.x, 0.0, pt.z - anchor_pos.z).normalized()
		if t > 0.06:
			var breath := sin(_time_seconds * 2.2) * 0.06 * sin(t * PI)
			pt += out_dir * breath
			pt.y += sin(_time_seconds * 2.5) * 0.04 * sin(t * PI)
		if t > 0.72:
			var tip_u := (t - 0.72) / 0.28
			var sway := sin(_time_seconds * 2.3)
			pt += out_dir * (sway * 0.22 * tip_u)
			pt.y += 0.42 * pow(tip_u, 1.3) + sway * 0.07 * tip_u
		pt.y = minf(pt.y, anchor_pos.y + 1.85)
		_world_points[i] = pt


func _compute_cobra_rear_points(delta: float) -> void:
	var ease_up := sin(_mode_progress * PI * 0.5)
	_apply_bezier_cobra_neck(
		_cobra_pivot_pos,
		_cobra_dir,
		COBRA_NECK_SEGMENTS,
		COBRA_APEX_HEIGHT_METERS,
		1.65,
		0.65,
		1.35,
		ease_up,
		delta
	)


func _compute_cobra_slam_points(delta: float) -> void:
	var snap := pow(clampf(_mode_progress * 1.18, 0.0, 1.0), 0.72)
	var phi := lerpf(deg_to_rad(106.0), 0.0, snap)
	var dir := _cobra_dir
	var side := Vector3(-dir.z, 0.0, dir.x)
	var hinge := _cobra_pivot_pos
	var apex_y := sin(phi) * _cobra_arc_radius
	var fwd_reach := cos(phi) * _cobra_arc_radius
	var surge_p0 := hinge + dir * (fwd_reach * 0.28 - 0.65)
	surge_p0.y = _segment_min_center_y(COBRA_NECK_SEGMENTS, hinge.y) + sin(snap * PI) * 0.75
	var p0 := _world_points[COBRA_NECK_SEGMENTS].lerp(surge_p0, clampf(delta * 9.0, 0.0, 1.0))
	_world_points[COBRA_NECK_SEGMENTS] = p0
	var t_ground := _grounded_tangent(COBRA_NECK_SEGMENTS, dir)

	var arch_mid := sin(clampf(_mode_progress * PI, 0.0, PI)) * 0.55
	var p1 := p0 + t_ground * 1.6 + Vector3.UP * (apex_y * 0.36 + arch_mid * 0.45) + side * 1.15
	var p2 := (
		hinge
		+ dir * (fwd_reach * 0.48 - 0.85 * (1.0 - snap))
		+ Vector3.UP * (apex_y * 0.94 + arch_mid)
		+ side * (-1.25)
	)
	var min_y0 := _segment_min_center_y(0, hinge.y)
	var p3 := Vector3(
		hinge.x + dir.x * fwd_reach + side.x * (0.20 * (1.0 - snap)),
		maxf(min_y0, hinge.y + apex_y),
		hinge.z + dir.z * fwd_reach + side.z * (0.20 * (1.0 - snap)),
	)
	_sample_cubic_bezier_to_neck(COBRA_NECK_SEGMENTS, p0, p1, p2, p3, hinge.y)
	_solve_distance_chain(
		COBRA_NECK_SEGMENTS, SEGMENT_COUNT - 1, SEGMENT_SPACING_METERS, hinge.y, delta * 4.5
	)


func _compute_neck_rear_points(
	anchor_pos: Vector3,
	neck_count: int,
	apex_height: float,
	back_bow: float,
	hook_fwd: float,
	side_amp: float,
	delta: float,
) -> void:
	var ease_up := sin(clampf(_mode_progress, 0.0, 1.0) * PI * 0.5)
	var dir := _mode_dir if not _mode_dir.is_zero_approx() else _facing_dir
	_apply_bezier_cobra_neck(
		anchor_pos, dir, neck_count, apex_height, back_bow, hook_fwd, side_amp, ease_up, delta
	)


func _compute_spring_coil_points(anchor_pos: Vector3, delta: float) -> void:
	var coil := _build_open_coil_points(
		anchor_pos, _spring_coil_yaw, SEGMENT_COUNT, THRONE_STEP_METERS,
		SPRING_COIL_RADIUS_METERS, THRONE_RING_GAP_METERS, SPRING_COIL_STACK_LIFT_METERS,
	)
	var base_fraction := float(SPRING_SUPPORT_SEGMENTS) / float(SEGMENT_COUNT - 1)
	var coil_base := coil[SPRING_SUPPORT_SEGMENTS]
	coil_base.y += (1.0 - base_fraction * 0.65) * 0.55 * _mode_progress
	var coil_shift := _world_points[SPRING_SUPPORT_SEGMENTS] - coil_base
	_spring_coil_targets = coil.duplicate()
	var first_joint := 0 if _spring_low_coil else SPRING_SUPPORT_SEGMENTS + 1
	for i: int in range(first_joint, SEGMENT_COUNT):
		var frac := float(i) / float(SEGMENT_COUNT - 1)
		var goal := coil[i] + coil_shift
		goal.y += (1.0 - frac * 0.65) * 0.55 * _mode_progress
		_spring_coil_targets[i] = goal
		var wave := clampf(_mode_progress * 1.35 - frac * 0.35, 0.0, 1.0)
		var rate := clampf(delta * lerpf(11.0, 5.5, frac) * (0.03 + wave * 1.35), 0.0, 0.35)
		var desired_step := (_world_points[i].lerp(goal, rate) - _world_points[i]).limit_length(
			SPRING_COIL_JOINT_SPEED_METERS_PER_SECOND * maxf(delta, 0.0)
		)
		_world_points[i] += desired_step
	SLITHER_MOTION.relax_coil_stretch(
		_world_points,
		maxi(1, first_joint),
		SEGMENT_SPACING_METERS,
		delta,
	)
	if not _spring_low_coil:
		_apply_bezier_cobra_neck(
			anchor_pos, _facing_dir, SPRING_SUPPORT_SEGMENTS, COBRA_APEX_HEIGHT_METERS,
			0.0, 0.0, 0.0, sin(_mode_progress * PI * 0.5), delta
		)


func _compute_spring_airborne_points(_flight_anchor: Vector3) -> void:
	var start_head := (
		_spring_takeoff_points[0] if not _spring_takeoff_points.is_empty() else _spring_launch_pos
	)
	var travel := Vector3(
		_spring_target_pos.x - start_head.x, 0.0,
		_spring_target_pos.z - start_head.z
	)
	for i: int in range(SEGMENT_COUNT):
		var fraction := float(i) / float(SEGMENT_COUNT - 1)
		var delay := fraction * SPRING_AIRBORNE_TAIL_DELAY
		var flight := clampf((_mode_progress - delay) / (1.0 - delay), 0.0, 1.0)
		var glide := smoothstep(SPRING_GLIDE_START, SPRING_GLIDE_END, flight)
		var height := sin(flight * PI) * SPRING_AIRBORNE_HEIGHT_METERS
		var start := (
			_spring_takeoff_points[i] if i < _spring_takeoff_points.size() else _world_points[i]
		)
		var ground_y := _segment_min_center_y(i, _spring_target_pos.y)
		var ground_blend := smoothstep(SPRING_GLIDE_END, 1.0, flight)
		var settle := lerpf(0.0, ground_y - start.y, ground_blend)
		_world_points[i] = start + travel * glide + Vector3.UP * (height + settle)


func _compute_spring_land_points(anchor_pos: Vector3) -> void:
	var radius := SPRING_COIL_RADIUS_METERS
	var ring_gap := THRONE_RING_GAP_METERS
	var yaw := _spring_landing_yaw
	var direction := 1.0
	if _spring_landing_variant == 1:
		radius = LANDING_WIDE_RADIUS_METERS
		ring_gap = LANDING_WIDE_RING_GAP_METERS
		direction = -1.0
	elif _spring_landing_variant == 2:
		radius = LANDING_TURN_RADIUS_METERS
		yaw += LANDING_TURN_YAW_RADIANS
	var coil := _build_open_coil_points(
		anchor_pos, yaw, SEGMENT_COUNT, THRONE_STEP_METERS,
		radius, ring_gap, SPRING_COIL_STACK_LIFT_METERS, direction,
	)
	var coil_shift := Vector3(anchor_pos.x - coil[0].x, 0.0, anchor_pos.z - coil[0].z)
	for i: int in range(coil.size()):
		coil[i] += coil_shift
	var eased_drop := smoothstep(0.0, 1.0, _mode_progress)
	for i: int in range(SEGMENT_COUNT):
		var frac := float(i) / float(SEGMENT_COUNT - 1)
		var landing_start := (
			_spring_landing_points[i] if i < _spring_landing_points.size() else _world_points[i]
		)
		var air_arc := sin(eased_drop * PI) * 0.35 * sin(frac * PI)
		_world_points[i] = landing_start.lerp(coil[i], eased_drop) + Vector3.UP * air_arc


func _compute_whip_windup_points() -> void:
	var base := _whip_origin
	var base_yaw := atan2(_whip_dir.x, _whip_dir.z)
	var flank_ang := base_yaw + deg_to_rad(WHIP_START_ANGLE_DEG) * _whip_side_sign
	var flank_dir := Vector3(sin(flank_ang), 0.0, cos(flank_ang))
	var flank_side := Vector3(-flank_dir.z, 0.0, flank_dir.x) * _whip_side_sign
	var ease_up := sin(_mode_progress * PI * 0.5)
	var pillar_count := WHIP_PILLAR_END_SEG - WHIP_NECK_SEGMENTS + 1
	var pillar := _build_open_coil_points(
		base, flank_ang, pillar_count, 0.44, 1.35, 1.55, 0.45, -_whip_side_sign, WHIP_NECK_SEGMENTS
	)
	var r_join := (
		Vector2(pillar[pillar_count - 1].x - base.x, pillar[pillar_count - 1].z - base.z).length()
	)
	for i: int in range(SEGMENT_COUNT):
		var frac := float(i) / float(SEGMENT_COUNT - 1)
		var seg_u := sin(clampf(_mode_progress * 1.45 - frac * 0.45, 0.0, 1.0) * PI * 0.5)
		var goal := Vector3.ZERO
		if i < WHIP_NECK_SEGMENTS:
			var up_u := float(WHIP_NECK_SEGMENTS - i) / float(WHIP_NECK_SEGMENTS)
			var curve_off := _serpent_neck_curve_offset(up_u, _whip_dir, ease_up, 0.85, 0.45, 0.85)
			var pos_xz := pillar[0].lerp(base, up_u) + curve_off
			goal = Vector3(
				pos_xz.x,
				_segment_min_center_y(i, base.y) + 2.2 * ease_up * sin(up_u * PI * 0.5),
				pos_xz.z
			)
		elif i <= WHIP_PILLAR_END_SEG:
			goal = pillar[i - WHIP_NECK_SEGMENTS]
		else:
			var outer_u := (
				float(i - WHIP_PILLAR_END_SEG) / float(SEGMENT_COUNT - 1 - WHIP_PILLAR_END_SEG)
			)
			var reach := lerpf(r_join, _whip_reach * 0.96, outer_u)
			var planar := (
				flank_dir * reach + flank_side * (sin(outer_u * PI * 1.35) * 2.1 * ease_up)
			)
			var arch := sin(outer_u * PI * 0.75 + 0.2) * 3.8 * ease_up
			goal = Vector3(
				base.x + planar.x, _segment_min_center_y(i, base.y) + arch, base.z + planar.z
			)
		var start_p := _whip_start_points[i] if i < _whip_start_points.size() else goal
		_world_points[i] = start_p.lerp(goal, seg_u)


func _compute_whip_lash_points() -> void:
	var base := _whip_origin
	var base_yaw := atan2(_whip_dir.x, _whip_dir.z)
	var start_ang := base_yaw + deg_to_rad(WHIP_START_ANGLE_DEG) * _whip_side_sign
	var end_ang := base_yaw + deg_to_rad(WHIP_END_ANGLE_DEG) * _whip_side_sign
	var pillar_count := WHIP_PILLAR_END_SEG - WHIP_NECK_SEGMENTS + 1
	var pillar := _build_open_coil_points(
		base,
		base_yaw + _mode_progress * PI * _whip_side_sign,
		pillar_count,
		0.44,
		1.35,
		1.55,
		0.45,
		_whip_side_sign,
		WHIP_NECK_SEGMENTS,
	)
	var r_join := (
		Vector2(pillar[pillar_count - 1].x - base.x, pillar[pillar_count - 1].z - base.z).length()
	)
	for i: int in range(WHIP_NECK_SEGMENTS):
		var up_u := float(WHIP_NECK_SEGMENTS - i) / float(WHIP_NECK_SEGMENTS)
		var curve_off := _serpent_neck_curve_offset(up_u, _whip_dir, 1.0, 0.85, 0.45, 0.85)
		var pos_xz := pillar[0].lerp(base, up_u) + curve_off
		_world_points[i] = Vector3(
			pos_xz.x, _segment_min_center_y(i, base.y) + 1.45 * sin(up_u * PI * 0.5), pos_xz.z
		)
	for i: int in range(WHIP_NECK_SEGMENTS, WHIP_PILLAR_END_SEG + 1):
		_world_points[i] = (
			pillar[i - WHIP_NECK_SEGMENTS] + Vector3.UP * (0.45 * sin(_mode_progress * PI))
		)
	for i: int in range(WHIP_PILLAR_END_SEG + 1, SEGMENT_COUNT):
		var outer_u := (
			float(i - WHIP_PILLAR_END_SEG) / float(SEGMENT_COUNT - 1 - WHIP_PILLAR_END_SEG)
		)
		var seg_u := clampf(_mode_progress * 1.38 - outer_u * 0.34, 0.0, 1.0)
		var sweep_ang := lerpf(start_ang, end_ang, pow(seg_u, 0.65))
		sweep_ang += (
			deg_to_rad(30.0)
			* sin(outer_u * TAU * WHIP_SWEEP_WAVE_CYCLES - _mode_progress * 2.4)
			* (-_whip_side_sign)
			* sin(outer_u * PI)
		)
		var reach := (
			lerpf(r_join, _whip_reach, outer_u)
			+ sin(outer_u * TAU * WHIP_REACH_WAVE_CYCLES) * 0.70 * sin(outer_u * PI)
		)
		var min_y := _segment_min_center_y(i, base.y)
		var start_arch := sin(outer_u * PI * 0.75 + 0.2) * 3.8
		var lash_arc := 0.85 + sin(outer_u * PI) * 1.45 + sin(seg_u * PI) * 1.10
		var y_pos := lerpf(min_y + start_arch, min_y + lash_arc, clampf(seg_u * 1.8, 0.0, 1.0))
		_world_points[i] = Vector3(
			base.x + sin(sweep_ang) * reach, y_pos, base.z + cos(sweep_ang) * reach
		)


func _apply_bezier_cobra_neck(
	hinge: Vector3,
	forward_dir: Vector3,
	neck_segs: int,
	target_lift: float,
	_back_bow: float,
	_hook_fwd: float,
	_side_amp: float,
	ease_up: float,
	delta: float,
) -> void:
	var dir := (
		Vector3(forward_dir.x, 0.0, forward_dir.z).normalized()
		if not forward_dir.is_zero_approx()
		else _facing_dir
	)
	var source := _world_points.duplicate()
	var base := source[neck_segs]
	base.y = maxf(base.y, _segment_min_center_y(neck_segs, hinge.y))
	_world_points[neck_segs] = base
	var available_lift := minf(target_lift, float(neck_segs) * SEGMENT_SPACING_METERS)
	var maximum_pitch := REAR_VERTICAL_PITCH_RADIANS * clampf(
		available_lift / COBRA_APEX_HEIGHT_METERS, 0.0, 1.0
	)
	var supported := _rear_support_available(neck_segs)
	var lower_end := maxi(0, neck_segs - REAR_LOWER_SUPPORT_JOINTS)
	var lower_rise := source[lower_end].y - base.y
	var upper_release := smoothstep(
		REAR_LOWER_SUPPORT_MIN_RISE_METERS, REAR_LOWER_SUPPORT_FULL_RISE_METERS, lower_rise
	)
	for i: int in range(neck_segs - 1, -1, -1):
		var progress := float(neck_segs - i) / float(neck_segs)
		var bend_progress := clampf(progress / (1.0 - REAR_STRAIGHT_SECTION_FRACTION), 0.0, 1.0)
		var desired_pitch := maximum_pitch * bend_progress
		var current := source[i] - source[i + 1]
		var current_length := current.length()
		var flat := Vector3(current.x, 0.0, current.z)
		var planar_dir := flat.normalized() if flat.length_squared() > 0.000001 else dir
		var pitch := atan2(current.y, flat.length())
		var activation := clampf(
			ease_up * (1.0 + REAR_RAISE_DELAY_FRACTION) - progress * REAR_RAISE_DELAY_FRACTION,
			0.0, 1.0
		) if supported else 0.0
		activation *= lerpf(1.0, upper_release, smoothstep(0.35, 0.8, progress))
		pitch = move_toward(
			pitch, desired_pitch, REAR_PITCH_SPEED_RADIANS_PER_SECOND * maxf(delta, 0.0) * activation
		)
		var axis := planar_dir * cos(pitch) + Vector3.UP * sin(pitch)
		var length := move_toward(
			current_length, SEGMENT_SPACING_METERS,
			REAR_LINK_ADJUST_METERS_PER_SECOND * maxf(delta, 0.0) * activation
		)
		var point := _world_points[i + 1] + axis * length
		point.y = maxf(point.y, _segment_min_center_y(i, hinge.y))
		_world_points[i] = point
	if supported and ease_up > 0.0:
		var feed := source[0] - _world_points[0]
		feed.y = 0.0
		feed = feed.limit_length(REAR_FEED_SPEED_METERS_PER_SECOND * maxf(delta, 0.0))
		var back_joint := _world_points[neck_segs + 1]
		var current_gap := _world_points[neck_segs].distance_to(back_joint)
		var next_gap := (_world_points[neck_segs] + feed).distance_to(back_joint)
		if (
			next_gap <= SEGMENT_SPACING_METERS * REAR_FEED_MAX_STRETCH_RATIO
			or next_gap < current_gap
		):
			for i: int in range(neck_segs + 1):
				_world_points[i] += feed
	if _mode != TailMode.SPRING_COIL_CHARGE:
		_solve_distance_chain(
			neck_segs, SEGMENT_COUNT - 1, SEGMENT_SPACING_METERS, hinge.y, delta * 4.5
		)


func _sample_cubic_bezier_to_neck(
	neck_segs: int, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, ground_y: float
) -> void:
	for i: int in range(neck_segs):
		var u := float(neck_segs - i) / float(neck_segs)
		var omt := 1.0 - u
		var pt := (
			p0 * (omt * omt * omt)
			+ p1 * (3.0 * omt * omt * u)
			+ p2 * (3.0 * omt * u * u)
			+ p3 * (u * u * u)
		)
		pt.y = maxf(_segment_min_center_y(i, ground_y), pt.y)
		_world_points[i] = pt


func _grounded_tangent(join_idx: int, fallback: Vector3) -> Vector3:
	var back_idx := mini(join_idx + 8, SEGMENT_COUNT - 1)
	var tan := _world_points[join_idx] - _world_points[back_idx]
	tan.y = 0.0
	return tan.normalized() if tan.length_squared() > 0.001 else fallback


func _serpent_neck_curve_offset(
	up_u: float,
	forward_dir: Vector3,
	ease_up: float,
	back_amp: float,
	hook_amp: float,
	side_amp: float
) -> Vector3:
	var dir := (
		Vector3(forward_dir.x, 0.0, forward_dir.z).normalized()
		if not forward_dir.is_zero_approx()
		else _facing_dir
	)
	var side := Vector3(-dir.z, 0.0, dir.x)
	return (
		- dir * (sin(up_u * PI) * back_amp * ease_up)
		+ dir * (sin(up_u * TAU) * hook_amp * ease_up)
		+ (
			side
			* (sin(up_u * TAU * 0.85 + _time_seconds * 2.5) * side_amp * sin(up_u * PI) * ease_up)
		)
	)


func _solve_distance_chain(
	start_idx: int, end_idx: int, spacing: float, ground_y: float, gravity_drop: float
) -> void:
	var first_idx := maxi(1, start_idx + (1 if gravity_drop > 0.0 else 0))
	for i: int in range(first_idx, mini(end_idx, SEGMENT_COUNT - 1) + 1):
		var prev := _world_points[i - 1]
		var cur := _world_points[i]
		var min_y := _segment_min_center_y(i, ground_y)
		if gravity_drop > 0.0 and cur.y > min_y:
			cur.y = maxf(min_y, lerpf(cur.y, min_y, clampf(gravity_drop, 0.0, 0.85)))
		var diff := cur - prev
		if diff.length_squared() < 0.0001:
			diff = - _facing_dir * spacing
		var next_p := prev + diff.normalized() * spacing
		if next_p.y < min_y:
			var dy := min_y - prev.y
			var planar := Vector2(diff.x, diff.z)
			planar = (
				Vector2(-_facing_dir.x, -_facing_dir.z)
				if planar.length_squared() < 0.0001
				else planar.normalized()
			)
			var planar_len := sqrt(maxf(0.01, spacing * spacing - dy * dy))
			next_p = Vector3(prev.x + planar.x * planar_len, min_y, prev.z + planar.y * planar_len)
		var correction_weight := 1.0 if gravity_drop <= 0.0 else clampf(gravity_drop, 0.0, 1.0)
		_world_points[i] = cur.lerp(next_p, correction_weight)


func _build_open_coil_points(
	center: Vector3,
	base_yaw: float,
	count: int,
	step_meters: float,
	min_r: float,
	ring_gap_meters: float,
	stack_lift: float,
	direction_sign: float = 1.0,
	seg_offset: int = 0,
) -> PackedVector3Array:
	var sparse_count := ceili(float(count + 1) * 0.5)
	var sparse_points := PackedVector3Array()
	sparse_points.resize(sparse_count)
	var b := ring_gap_meters / TAU
	var theta := 0.0
	var denom := float(maxi(sparse_count - 1, 1))
	for k: int in range(sparse_count):
		var t := float(k) / denom
		var lift := stack_lift * (1.0 - clampf(t * 2.0, 0.0, 1.0))
		var min_y := _segment_min_center_y(
			clampi(seg_offset + k * 2, 0, SEGMENT_COUNT - 1), center.y
		)
		if seg_offset == 0 and k == 0:
			sparse_points[k] = Vector3(
				center.x + sin(base_yaw) * 0.25, min_y + lift, center.z + cos(base_yaw) * 0.25
			)
		elif seg_offset == 0 and k == 1:
			var ang1 := base_yaw + 0.68 * direction_sign
			sparse_points[k] = Vector3(
				center.x + sin(ang1) * 0.85, min_y + lift, center.z + cos(ang1) * 0.85
			)
			theta = 0.95
		else:
			var r := min_r + b * (theta - (0.95 if seg_offset == 0 else 0.0))
			var ang := base_yaw + theta * direction_sign
			sparse_points[k] = Vector3(
				center.x + sin(ang) * r, min_y + lift, center.z + cos(ang) * r
			)
			theta += step_meters / maxf(r, min_r)
	return TAIL_CURVE.sample_path(sparse_points, count, SEGMENT_SPACING_METERS)


func _build_chain_visuals() -> void:
	_head_marker = Node3D.new()
	_head_marker.name = "TailSeg00"
	add_child(_head_marker)

	_body_material = _create_body_material()
	_body_mesh = ArrayMesh.new()
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "TailBodyMesh"
	mesh_instance.mesh = _body_mesh
	mesh_instance.material_override = _body_material
	mesh_instance.extra_cull_margin = TAIL_OUTLINE_MARGIN_METERS
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh_instance)

	_collider_bodies.clear()
	_collider_shapes.clear()
	if not Engine.is_editor_hint():
		for i: int in range(COLLIDER_START_INDEX, SEGMENT_COUNT, COLLIDER_STEP):
			_create_segment_collider(i)


func _create_body_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = BODY_SHADER
	var outline := ShaderMaterial.new()
	outline.shader = OUTLINE_SHADER
	mat.next_pass = outline
	mat.set_shader_parameter(&"phase_glow_strength", _vein_strength)
	mat.set_shader_parameter(&"vein_color", _vein_color)
	mat.set_shader_parameter(&"pulse_speed", _vein_pulse_speed)
	return mat


func _create_segment_collider(seg_idx: int) -> void:
	var body := AnimatableBody3D.new()
	body.name = "TailCollider%03d" % seg_idx
	body.sync_to_physics = false
	body.collision_layer = CombatLayers.ENEMY_BODY
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	var seg_scale := _scale_for_index(seg_idx)
	cap.radius = BEAD_BASE_DIAMETER_METERS * 0.5 * seg_scale + COLLIDER_EXTRA_RADIUS_METERS
	cap.height = SEGMENT_SPACING_METERS * COLLIDER_STEP + cap.radius * 2.0
	shape.shape = cap
	shape.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	body.add_child(shape)
	add_child(body)
	_collider_bodies.append(body)
	_collider_shapes.append(shape)


func _scale_for_index(idx: int) -> float:
	var frac := float(idx) / float(SEGMENT_COUNT - 1)
	if frac < TAIL_TAPER_START_FRACTION:
		return lerpf(1.10, 0.90, frac / TAIL_TAPER_START_FRACTION)
	var taper := (frac - TAIL_TAPER_START_FRACTION) / (1.0 - TAIL_TAPER_START_FRACTION)
	return lerpf(0.90, TAIL_TIP_SCALE, taper)


func _segment_min_center_y(idx: int, ground_y: float) -> float:
	return (
		ground_y
		+ BEAD_BASE_DIAMETER_METERS * _scale_for_index(idx) * 0.44
		+ GROUND_CLEARANCE_METERS
	)


func _apply_transforms(submerge_ratio: float = 0.0) -> void:
	if not global_position.is_zero_approx():
		global_transform = Transform3D.IDENTITY
	var radii := PackedFloat32Array()
	for i: int in range(SEGMENT_COUNT):
		radii.append(BEAD_BASE_DIAMETER_METERS * _scale_for_index(i) * 0.5)
	if _mode == TailMode.COILED_THRONE:
		_world_points = TAIL_SPACING.lift_tail_front(_world_points, radii, _anchor_ground_y)
	if _mode not in [
		TailMode.SLITHER, TailMode.COBRA_REAR_CHARGE, TailMode.COBRA_OVERHEAD_SLAM,
		TailMode.SPRING_COIL_CHARGE, TailMode.SPRING_AIRBORNE, TailMode.SPRING_LAND_SLAM,
		TailMode.VENOM_REAR, TailMode.GAZE_REAR, TailMode.RING_ENCIRCLE,
	]:
		var landing_progress := _mode_progress if _mode == TailMode.SPRING_LAND_SLAM else 0.0
		_world_points = TAIL_SPACING.align_tail_front(
			_world_points, radii, _anchor_ground_y, _facing_dir, landing_progress
		)
		_world_points = _front_elastic.apply(_world_points, radii, _anchor_ground_y, _last_delta)
	if _mode != TailMode.SLITHER and _mode != TailMode.RING_ENCIRCLE:
		_world_points = TAIL_BEND.relax(_world_points, radii, _anchor_ground_y, _last_delta)
	var separate_crossings := _mode != TailMode.SPRING_AIRBORNE and _mode != TailMode.SLITHER
	_display_points = _crossing.apply(
		_world_points, radii, _anchor_ground_y, _last_delta, separate_crossings
	)
	if is_instance_valid(_debug_view):
		_debug_view.update_joints(_world_points, _display_points, radii, SEGMENT_SPACING_METERS)
	if is_instance_valid(_head_marker) and not _world_points.is_empty():
		_head_marker.global_position = _world_points[0]
	(
		TAIL_MESH
		.update(
			_body_mesh,
			_display_points,
			radii,
			_anchor_ground_y + SPRING_VISIBLE_CEILING_METERS,
			submerge_ratio > 0.92,
			_body_material,
		)
	)
	_sync_colliders()


func _sync_colliders() -> void:
	var airborne := _mode == TailMode.SPRING_AIRBORNE
	var points := _display_points if _display_points.size() == _world_points.size() else _world_points
	for c_idx: int in range(_collider_bodies.size()):
		var seg_idx := COLLIDER_START_INDEX + c_idx * COLLIDER_STEP
		var body := _collider_bodies[c_idx]
		var shape := _collider_shapes[c_idx]
		if not is_instance_valid(body) or not is_instance_valid(shape):
			continue
		var pos := points[seg_idx]
		var min_y := _segment_min_center_y(seg_idx, _anchor_ground_y)
		var on_ground := (not airborne) and pos.y <= min_y + COLLIDER_MAX_LIFT
		shape.disabled = (not _colliders_enabled) or (not on_ground)
		if shape.disabled:
			continue
		var tangent := points[seg_idx - 1] - pos if seg_idx > 0 else _facing_dir
		tangent.y = 0.0
		if tangent.length_squared() < 0.001:
			tangent = _facing_dir
		body.global_position = Vector3(
			pos.x, _anchor_ground_y + COLLIDER_CENTER_HEIGHT_METERS, pos.z
		)
		body.global_basis = (
			Basis(tangent.normalized(), Vector3.UP, tangent.normalized().cross(Vector3.UP))
			.orthonormalized()
		)
