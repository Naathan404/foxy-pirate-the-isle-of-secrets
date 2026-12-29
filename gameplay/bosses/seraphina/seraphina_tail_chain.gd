@tool
class_name SeraphinaTailChain
extends Node3D
## The head drives one spine. Ground contact and lateral forces act along that spine.

enum TailMode {
	SLITHER,
	COILED_THRONE,
	COBRA_REAR_CHARGE,
	COBRA_OVERHEAD_SLAM,
	SPRING_COIL_CHARGE,
	SPRING_AIRBORNE,
	SPRING_LAND_SLAM,
	VENOM_REAR,
	GAZE_REAR,
	RING_ENCIRCLE,
	TAIL_WHIP,
	SERPENT_LUNGE,
	COIL_GUARD,
	REAR_REBOUND,
	REAR_LOWER,
	REST,
	LUNGE_WINDUP,
	CONSTRICT,
	COIL_STOMP,
}

const SPINE := preload("res://gameplay/bosses/seraphina/seraphina_spine.gd")
const POSES := preload("res://gameplay/bosses/seraphina/seraphina_tail_poses.gd")
const SPRING := preload("res://gameplay/bosses/seraphina/seraphina_spring_coil.gd")
const SWING_TRAIL := preload("res://gameplay/bosses/seraphina/seraphina_swing_trail.gd")
const LASH := preload("res://gameplay/bosses/seraphina/seraphina_tail_lash.gd")
const TAIL_MESH := preload("res://gameplay/bosses/seraphina/seraphina_tail_mesh.gd")
const PHASE_SKIN := preload("res://gameplay/bosses/seraphina/seraphina_phase_skin.gd")
const WAIST := preload("res://gameplay/bosses/seraphina/seraphina_waist.gd")
const TAIL_SHADOW := preload("res://gameplay/bosses/seraphina/seraphina_tail_shadow.gd")
const TAIL_COLLIDERS := preload("res://gameplay/bosses/seraphina/seraphina_tail_colliders.gd")
const LOCOMOTION := preload("res://gameplay/bosses/seraphina/seraphina_locomotion.gd")
const DEVELOPMENT_TOOLS := preload("res://core/debug/development_tools.gd")

const SEGMENT_COUNT := 143
const SEGMENT_SPACING_METERS := 0.3375
const BODY_LENGTH_METERS := SEGMENT_SPACING_METERS * (SEGMENT_COUNT - 1)
const BEAD_BASE_DIAMETER_METERS := 1.72
const TAIL_TAPER_START_FRACTION := 0.74
const TAIL_TIP_SCALE := 0.015
const GROUND_CLEARANCE_METERS := 0.08
const RAISE_HEIGHT_METERS := 7.2

const GUIDE_COUNT := SEGMENT_COUNT + 30
const NECK_SUPPORT_INDEX := 24
const WAIST_TAPER_AT_REST := 0.50
const NECK_HEADING_LINKS := 8
# How fast a posed front climbs onto a part of the body it comes to lie across.
const POSE_SUPPORT_PER_SECOND := 12.0
# A neck lying on high rings swings a long way down, so it may take longer than planned.
const MAX_LOWER_WEIGHT_PER_FRAME := 0.045
const MAX_LOWER_STEP_METERS := 1.1
const LOWER_ATTEMPTS := 4
const NECK_HANDLE_METERS := 2.4
const COBRA_PLANT_JOINT := 46
const COBRA_RISE_METERS := 5.15
const COBRA_TUCK_REACH_METERS := 3.5
const COBRA_CROWN_HANDLE_METERS := 1.85
const COBRA_BASE_HANDLE_METERS := 1.6
const COBRA_POSE_TURN_RADIANS_PER_SECOND := 7.5
const COBRA_SWING_ARC_METERS := 0.65
const COBRA_CONTACT_POSE_PROGRESS := 0.88
const POSE_BLEND_SECONDS := 0.24
const COIL_EXIT_OUTWARD_WEIGHT := 0.45
const COIL_EXIT_RING_JOINTS := 39
const POSE_PITCH_RESPONSE_PER_SECOND := 9.0
const COIL_READY_TIP_ANGLE_RAD := 0.48
const SLITHER_WAVE_LENGTH_METERS := 11.0
const SLITHER_WAVE_RADIANS_PER_SECOND := 3.4
const SLITHER_WAVE_IDLE_RATE := 0.75
const SLITHER_WAVE_FAST_RATE := 1.45
const IDLE_SWAY_AMPLITUDE_METERS := 0.08
const IDLE_SWAY_DELAY_SECONDS := 2.2
const IDLE_SWAY_RAMP_SECONDS := 1.2
const STILL_SPEED_THRESHOLD_METERS := 0.25
const WAVE_PHASE_METERS := 0.5
const WINDING_MODES := [TailMode.SPRING_COIL_CHARGE, TailMode.CONSTRICT]
# In these modes the body keeps the shape it has instead of following the ground route.
const HELD_COIL_MODES := [
	TailMode.COILED_THRONE, TailMode.SPRING_AIRBORNE, TailMode.SPRING_LAND_SLAM,
	TailMode.COIL_STOMP,
]
const PLANTED_MODES := [TailMode.TAIL_WHIP, TailMode.LUNGE_WINDUP]
const GUARD_RISE_METERS := 2.3
const GUARD_SHIELD_START := 8
const GUARD_SHIELD_END := 34
const GUARD_SHIELD_OFFSET_METERS := 1.05
const ARCH_HALF_WIDTH_SEGMENTS := 15
const ARCH_LIFT_METERS := 2.40
const ARCH_SINGLE_CENTER := 46
const ARCH_DUAL_FIRST_CENTER := 38
const ARCH_DUAL_SECOND_CENTER := 82
const ARCH_FADE_IN_START := 0.25
const ARCH_FADE_IN_END := 0.42
const ARCH_FADE_OUT_START := 0.88
const SIDE_FORCE_RADIUS_METERS := 4.5
const SIDE_FORCE_DECAY := 3.5
const SIDE_FORCE_LIMIT_METERS := 1.7
const SPRING_VISIBLE_CEILING_METERS := 19.5

const IDLE_BREATH_METERS := 0.11
# Raising the head takes this much of the body, with room to spare.
const FRONT_JOINTS := 62
const EPSILON_METERS := 0.001
const ROUTE_LAG_JOINTS := 6

# The first half of a whip only draws the tail back.
const WHIP_SWING_PROGRESS := 0.5
const BULGE_METERS_PER_SECOND := 34.0
const BULGE_SECONDS := 0.85
const COLLIDER_STEP := 4
const TAIL_OUTLINE_MARGIN_METERS := 0.12

var ring_arch_count := 0
var lash := LASH.new()
var body_hit_callback: Callable
var body_radii: PackedFloat32Array:
	get:
		return _radii
# A blow at this fraction of the body sends a bulge through the flesh in both directions.
var impact_at := 0.0:
	set(value):
		impact_at = value
		_impact_clock = _clock
# See SeraphinaVisualBridge.is_shrouded.
var is_shrouded := false:
	set(value):
		is_shrouded = value
		if value:
			_skin.shroud()
var coil_center := Vector3.ZERO
var skin_phase: int:
	get:
		return _skin.phase
# Rings still lie on each other, or a part of the body is still in a tunnel.
var body_tied_up: bool:
	get:
		return _stacked_height() > SPRING.LOOSE_HEIGHT_METERS or _is_underground(SEGMENT_COUNT)
var front_free: bool:
	get:
		return (
			_stacked_height() <= SPRING.LOOSE_HEIGHT_METERS and not _is_underground(FRONT_JOINTS)
		)
## Where the body in front of the raised neck points. Raising the neck must not twist it away.
var neck_heading: Vector3:
	get:
		var body := _points if _cobra_plant.is_empty() else _cobra_plant
		var link := body[NECK_SUPPORT_INDEX] - body[NECK_SUPPORT_INDEX + NECK_HEADING_LINKS]
		return Vector3(link.x, 0.0, link.z).normalized()
var uncoiling: bool:
	get:
		return _mode not in WINDING_MODES and _stacked_height() > SPRING.UNCOILED_HEIGHT_METERS

var _body_mesh: ArrayMesh
var _draw_pending := false
var _drawn_bulge := 0.0
var _body_material: ShaderMaterial
var _body_shadow: TAIL_SHADOW
var _head_marker: Node3D
var _swing_trail: SWING_TRAIL
var _debug_view: SeraphinaTailDebug
var _collider_bodies: Array[AnimatableBody3D] = []
var _collider_shapes: Array[CollisionShape3D] = []
var _body_hurtbox: HurtBox
var _body_hurtbox_shapes: Array[CollisionShape3D] = []
var _radii := PackedFloat32Array()
var _points := PackedVector3Array()
var _previous_points := PackedVector3Array()
var _spine := SPINE.new()

var _mode := TailMode.COILED_THRONE
var _last_mode := TailMode.COILED_THRONE
var _direction := Vector3.BACK
var _opening_outward := Vector3.BACK
var _progress := 0.0
var _anchor_ground_y := 0.0
var _mode_seconds := 0.0
var _clock := 0.0
var _impact_clock := -INF
var _wave_phase := 0.0
var _activity := 0.0
var _still_seconds := 0.0
var _entry_guide := PackedVector3Array()
var _last_guide := PackedVector3Array()
var _support := Vector3.ZERO
var _cobra_target := Vector3.ZERO
# Meters each joint of the posed front has already risen onto the body below it.
var _pose_lift := PackedFloat32Array()
var _digging := false
var _lower_weight := 0.0
var _cobra_pose_direction := Vector3.BACK
var _cobra_plant := PackedVector3Array()
var _cobra_lower_goal := PackedVector3Array()
var _pose_blend_left := 0.0
var _blend_height_only := false
var _pose_rest := PackedVector3Array()
var _neck_goal := PackedVector3Array()
var _strike_side := 1.0
var _launch := Vector3.ZERO
var _landing := Vector3.ZERO
var _spring_scale := 1.0
var _launch_scale := 1.0
var _head_stack := 0.0
var _wound_turns := 0.0
var _last_anchor := Vector3.ZERO
var _stack := PackedFloat32Array()
var _force_center := Vector3.ZERO
var _side_force := Vector3.ZERO

var _colliders_enabled := true
var _skin := PHASE_SKIN.new()


func _ready() -> void:
	var parent_node := get_parent() as Node3D
	var spawn := parent_node.global_position if is_instance_valid(parent_node) else global_position
	top_level = true
	global_transform = Transform3D.IDENTITY
	_radii.resize(SEGMENT_COUNT)
	for i: int in range(SEGMENT_COUNT):
		_radii[i] = BEAD_BASE_DIAMETER_METERS * 0.5 * _scale_for_index(i)
	_build_chain_visuals()
	if not Engine.is_editor_hint() and DEVELOPMENT_TOOLS.available():
		_debug_view = SeraphinaTailDebug.new()
		_debug_view.name = "TailDebug"
		add_child(_debug_view)
	reset_chain(spawn, Vector3.BACK)


func set_phase_visual(phase_index: int, animated: bool = false) -> void:
	_skin.wear(phase_index, animated)


func decay(pale: float, crumble: float) -> void:
	_skin.decay(pale, crumble)
	_body_shadow.fade(crumble)


func set_guard_sheen(strength: float) -> void:
	if is_instance_valid(_body_material):
		_body_material.set_shader_parameter(&"guard_sheen", clampf(strength, 0.0, 1.0))


func get_tail_combat_samples(mode_tag: StringName, spine_index: int = 0) -> Array[Vector3]:
	var samples: Array[Vector3] = []
	if _points.is_empty():
		return samples
	if mode_tag == &"strike_head":
		if _pose_rest.is_empty():
			_begin_planted_pose()
		var coiled := POSES.coil_strike(_planted_rest(1.0), 1.0, _strike_side, _direction)
		var link := coiled[0] - coiled[1]
		samples.append(coiled[0])
		samples.append(Vector3(link.x, 0.0, link.z).normalized())
	elif mode_tag == &"point":
		samples.append(_points[clampi(spine_index, 0, _points.size() - 1)])
	return samples


func plan_lash(target: Vector3) -> void:
	_begin_planted_pose()
	lash.plan(_planted_rest(1.0), target)


func set_colliders_enabled(enabled: bool) -> void:
	_colliders_enabled = enabled
	_sync_colliders()


func get_segment_world_positions() -> PackedVector3Array:
	return _points.duplicate()


func get_head_world_position() -> Vector3:
	return _points[0] if not _points.is_empty() else global_position


func coil_exit_heading() -> Vector3:
	# The head leaves along the top ring and a little outwards to clear the next one.
	var center := Vector3.ZERO
	for i: int in range(COIL_EXIT_RING_JOINTS):
		center += _points[i] / float(COIL_EXIT_RING_JOINTS)
	var link := _points[0] - _points[1]
	var outward := _points[0] - center
	outward.y = 0.0
	link.y = 0.0
	return (link.normalized() + outward.normalized() * COIL_EXIT_OUTWARD_WEIGHT).normalized()


func get_rear_support_position() -> Vector3:
	var point := _points[NECK_SUPPORT_INDEX]
	point.y = _anchor_ground_y
	return point


func get_cobra_support_position() -> Vector3:
	return Vector3(_support.x, _anchor_ground_y, _support.z)


func is_head_visible() -> bool:
	return get_head_world_position().y <= _anchor_ground_y + SPRING_VISIBLE_CEILING_METERS


func is_spring_coil_ready() -> bool:
	if _mode != TailMode.SPRING_COIL_CHARGE or _progress < 1.0 or _points.size() < 12:
		return false
	var reach := LOCOMOTION.LEAP_COIL_INNER_RADIUS_METERS + 0.75
	var near_center := LOCOMOTION.planar_distance(_points[0], coil_center) <= reach
	var tip_angle := (_points[-1] - _points[-2]).angle_to(_points[-11] - _points[-12])
	return (near_center and tip_angle >= COIL_READY_TIP_ANGLE_RAD
		and SPINE.rests_on_route(_points, _last_guide, SEGMENT_SPACING_METERS))


func is_rear_lowered() -> bool:
	return (
		_last_mode == TailMode.REAR_LOWER and _progress >= 1.0
		and (_cobra_lower_goal.is_empty() or _lower_weight >= 1.0)
	)


func set_mode(mode: TailMode, direction: Vector3, progress: float) -> void:
	_mode = mode
	_progress = clampf(progress, 0.0, 1.0)
	var planar := Vector3(direction.x, 0.0, direction.z)
	if not planar.is_zero_approx():
		_direction = planar.normalized()


func set_cobra_target(point: Vector3) -> void:
	_cobra_target = point


func set_spring_anchors(launch: Vector3, landing: Vector3, heading: Vector3) -> void:
	_launch = launch
	_landing = landing
	coil_center = LOCOMOTION.leap_coil_center(launch, heading)


func push_sideways(world_point: Vector3, displacement: Vector3) -> void:
	_force_center = world_point
	var planar := Vector3(displacement.x, 0.0, displacement.z)
	_side_force = (_side_force + planar).limit_length(SIDE_FORCE_LIMIT_METERS)


func reset_chain(anchor: Vector3, facing: Vector3) -> void:
	_clock = 0.0
	_mode_seconds = 0.0
	_activity = 0.0
	_still_seconds = 0.0
	_side_force = Vector3.ZERO
	_anchor_ground_y = anchor.y
	_last_mode = _mode
	var heading := facing.normalized() if not facing.is_zero_approx() else Vector3.BACK
	_direction = heading
	_cobra_pose_direction = heading
	_opening_outward = heading
	_cobra_plant.clear()
	_cobra_lower_goal.clear()
	_pose_rest.clear()
	_neck_goal.clear()
	_pose_blend_left = 0.0
	_spring_scale = 1.0
	_launch_scale = 1.0
	_last_anchor = anchor
	_wound_turns = 0.0
	var guide := _coiled_guide(anchor)
	_seed_coil(guide, anchor)
	if _mode not in [TailMode.COILED_THRONE, TailMode.SPRING_AIRBORNE, TailMode.SPRING_COIL_CHARGE]:
		guide = _ground_guide()
	_last_guide = guide
	_entry_guide = guide
	_points = _spine.solve(
		guide, _radii, SEGMENT_SPACING_METERS, 0.0, _anchor_ground_y + GROUND_CLEARANCE_METERS, true
	)
	_support = _points[NECK_SUPPORT_INDEX]
	if _mode == TailMode.COBRA_OVERHEAD_SLAM:
		_support = guide[NECK_SUPPORT_INDEX]
		_entry_guide = guide.duplicate()
		_cobra_windup(_entry_guide, 1.0)
	_previous_points = _points
	_present()


func update_chain(anchor: Vector3, velocity: Vector3, head_height: float, delta: float) -> void:
	## `head_height` is above the resting height of the head, and negative below the ground.
	_anchor_ground_y = anchor.y
	_clock += delta
	_skin.advance(delta)
	_previous_points = _points
	if _mode != _last_mode:
		_mode_seconds = 0.0
		_pose_lift.clear()
		var previous_guide := _last_guide
		if _last_mode == TailMode.SPRING_AIRBORNE:
			previous_guide = _flight_guide(1.0)
			_seed_coil(previous_guide, anchor)
		if _mode in WINDING_MODES:
			_wound_turns = 0.0
		_entry_guide = previous_guide
		if _mode == TailMode.SPRING_AIRBORNE:
			_launch_scale = _spring_scale
		if _mode == TailMode.COBRA_REAR_CHARGE and _last_mode != TailMode.REAR_REBOUND:
			# Match the anchor to the guide feeding the lower body, before it is resampled.
			_support = previous_guide[NECK_SUPPORT_INDEX]
			_cobra_pose_direction = _direction
			_cobra_plant = _points.duplicate()
			_cobra_lower_goal.clear()
		elif _mode == TailMode.REAR_LOWER and not _cobra_plant.is_empty():
			_entry_guide = _points.duplicate()
			_cobra_lower_goal = _lay_front(_points)
			_lower_weight = 0.0
		elif _mode in [TailMode.VENOM_REAR, TailMode.GAZE_REAR, TailMode.COIL_GUARD]:
			_support = _points[NECK_SUPPORT_INDEX]
		if not _cobra_plant.is_empty() and _mode not in [
			TailMode.COBRA_REAR_CHARGE, TailMode.COBRA_OVERHEAD_SLAM,
			TailMode.REAR_REBOUND, TailMode.REAR_LOWER,
		]:
			_continue_from_pose()
			_cobra_plant.clear()
			_cobra_lower_goal.clear()
		if _last_mode in PLANTED_MODES:
			_continue_from_pose()
			_pose_rest.clear()
			_neck_goal.clear()
		elif (_last_mode in [TailMode.VENOM_REAR, TailMode.GAZE_REAR, TailMode.COIL_GUARD]
				and _mode != TailMode.REAR_LOWER):
			_pose_blend_left = POSE_BLEND_SECONDS
			_blend_height_only = false
		if _mode in PLANTED_MODES and _pose_rest.is_empty():
			_begin_planted_pose()
		_last_mode = _mode
	_mode_seconds += delta
	_spring_scale = _current_spring_scale()
	if not is_zero_approx(head_height) and not _digging:
		_route_along_body()
	_digging = not is_zero_approx(head_height)
	_climb(anchor, head_height)
	if _is_underground(SEGMENT_COUNT):
		_spine.settle_humps(delta)
	if _mode != TailMode.SPRING_AIRBORNE:
		_spine.record(Vector3(anchor.x, _head_stack, anchor.z))

	_activity = lerpf(_activity, clampf(velocity.length() * WAVE_PHASE_METERS, 0.0, 1.0),
		1.0 - exp(-SIDE_FORCE_DECAY * delta))
	var wave_rate := lerpf(
		SLITHER_WAVE_RADIANS_PER_SECOND * SLITHER_WAVE_IDLE_RATE,
		SLITHER_WAVE_RADIANS_PER_SECOND * SLITHER_WAVE_FAST_RATE,
		_activity,
	)
	_wave_phase += delta * wave_rate
	if (
		velocity.length() < STILL_SPEED_THRESHOLD_METERS
		and _mode in [TailMode.SLITHER, TailMode.REST]
	):
		_still_seconds += delta
	else:
		_still_seconds = 0.0
	if _present_planted_pose(delta):
		return
	var guide: PackedVector3Array
	if _mode == TailMode.COILED_THRONE:
		guide = _coiled_guide(anchor)
	elif not _cobra_plant.is_empty():
		guide = _cobra_plant.duplicate()
	else:
		guide = _ground_guide()
	match _mode:
		TailMode.COBRA_REAR_CHARGE:
			_cobra_pose_direction = LOCOMOTION.steer_heading(
				_cobra_pose_direction, _direction, COBRA_POSE_TURN_RADIANS_PER_SECOND, delta
			)
			_cobra_windup(guide, smoothstep(0.0, 1.0, _progress))
		TailMode.VENOM_REAR, TailMode.GAZE_REAR:
			_raise(guide, smoothstep(0.0, 1.0, _progress), RAISE_HEIGHT_METERS)
		TailMode.COBRA_OVERHEAD_SLAM:
			_cobra_swing(guide)
		TailMode.COIL_GUARD:
			_apply_coil_guard(guide)
		TailMode.RING_ENCIRCLE:
			_apply_ring_arches(guide)
		TailMode.REAR_REBOUND:
			_cobra_windup(guide, 1.0)
			_blend_neck_from_entry(guide, smoothstep(0.0, 1.0, _progress))
		TailMode.REAR_LOWER:
			_blend_pose(guide, smoothstep(0.0, 1.0, _progress))
		TailMode.SPRING_AIRBORNE:
			guide = _flight_guide(_progress)
		TailMode.COIL_STOMP:
			for i: int in range(guide.size()):
				guide[i].y += SPRING.stomp_lift(_progress, float(i) / float(guide.size() - 1))
		TailMode.REST:
			_blend_pose(guide, smoothstep(0.0, POSE_BLEND_SECONDS, _mode_seconds))
	if not _cobra_plant.is_empty():
		_last_guide = guide
		# Solve only the changing front of the pose. The ground route stays parked until release.
		var pose := SPINE.sample(guide, SEGMENT_SPACING_METERS, SEGMENT_COUNT)
		_points = SPINE.plant_suffix(
			pose, _previous_points, _cobra_plant, _radii, SEGMENT_SPACING_METERS,
			_anchor_ground_y + GROUND_CLEARANCE_METERS, COBRA_PLANT_JOINT, delta
		)
		_side_force *= exp(-SIDE_FORCE_DECAY * delta)
		_present()
		return
	var keep_previous_pitch := 0.0
	if _pose_blend_left > 0.0:
		_pose_blend_left = maxf(0.0, _pose_blend_left - delta)
		var blend := 1.0 - _pose_blend_left / POSE_BLEND_SECONDS
		var blend_count := mini(guide.size(), _entry_guide.size())
		for i: int in range(blend_count):
			var blended := _entry_guide[i].lerp(guide[i], smoothstep(0.0, 1.0, blend))
			if _blend_height_only:
				guide[i].y = blended.y
			else:
				guide[i] = blended
		keep_previous_pitch = maxf(
			keep_previous_pitch, exp(-POSE_PITCH_RESPONSE_PER_SECOND * delta) * (1.0 - blend)
		)
	_last_guide = guide
	var separate_body := _mode not in HELD_COIL_MODES
	var floor_y := _anchor_ground_y + GROUND_CLEARANCE_METERS
	if _mode == TailMode.SPRING_AIRBORNE:
		_points = SPINE.hang(guide, _radii, SEGMENT_SPACING_METERS, floor_y)
	else:
		_points = _spine.solve(
			guide, _radii, SEGMENT_SPACING_METERS, delta, floor_y,
			separate_body, _previous_points, keep_previous_pitch, _digging or _is_underground(GUIDE_COUNT)
		)
	_side_force *= exp(-SIDE_FORCE_DECAY * delta)
	_present()


func _ground_guide() -> PackedVector3Array:
	var guide := _spine.trail(SEGMENT_SPACING_METERS, GUIDE_COUNT)
	_stack.resize(GUIDE_COUNT)
	for i: int in range(GUIDE_COUNT):
		_stack[i] = guide[i].y
	# The rings sink only as the tail slides out from under them.
	# An arch beside a hole stays, because it carries the bend into the ground.
	var tunneling := _digging or _is_underground(GUIDE_COUNT)
	var vacated := 0.0 if tunneling else _stack[SEGMENT_COUNT - 1]
	var amplitude := IDLE_SWAY_AMPLITUDE_METERS * smoothstep(
		IDLE_SWAY_DELAY_SECONDS, IDLE_SWAY_DELAY_SECONDS + IDLE_SWAY_RAMP_SECONDS, _still_seconds
	)
	if _mode in WINDING_MODES or _mode in HELD_COIL_MODES:
		amplitude = 0.0
	var pushed := _side_force.length_squared() > EPSILON_METERS * EPSILON_METERS
	for i: int in range(guide.size() - 1):
		var distance := SEGMENT_SPACING_METERS * float(i)
		var point := guide[i]
		var fade := smoothstep(0.0, SPRING.FRONT_CLEARANCE_LENGTH, distance)
		if amplitude > 0.0 or pushed:
			var outside := point - LOCOMOTION.clamp_to_arena(point)
			var tangent := guide[i + 1] - guide[maxi(i - 1, 0)]
			var side := Vector3(-tangent.z, 0.0, tangent.x).normalized()
			var phase := _wave_phase - TAU * distance / SLITHER_WAVE_LENGTH_METERS
			point += side * (sin(phase) * amplitude * fade)
			var force_weight := 1.0 - smoothstep(0.0, SIDE_FORCE_RADIUS_METERS,
				LOCOMOTION.planar_distance(point, _force_center))
			point += _side_force * force_weight * fade
			# A route that already lies outside stays there. Squeezing it in piles up the tail.
			point = LOCOMOTION.clamp_to_arena(point - outside) + outside
		var breathing := sin(_clock * 2.1 - distance * 0.32) * IDLE_BREATH_METERS
		breathing *= (1.0 - _activity) * (1.0 - fade)
		point.y = SPRING.rest_y(
			i, _anchor_ground_y, _radii, GROUND_CLEARANCE_METERS, SEGMENT_SPACING_METERS
		)
		point.y += breathing + maxf(0.0, _stack[i] - vacated) * _spring_scale + minf(0.0, _stack[i])
		guide[i] = point
	var end := guide.size() - 1
	guide[end] = guide[end - 1] + (guide[end - 1] - guide[end - 2])
	return guide


func _raise(guide: PackedVector3Array, weight: float, height: float) -> void:
	var head := guide[0] + Vector3.UP * height * weight
	_neck(guide, head, Vector3.DOWN, weight)


func _present_planted_pose(delta: float) -> bool:
	var weight := smoothstep(0.0, 1.0, _progress)
	match _mode:
		TailMode.TAIL_WHIP:
			_points = lash.pose(
				_climb_onto_body(_planted_rest(_progress * 2.0), delta), _progress
			)
		TailMode.LUNGE_WINDUP:
			_points = _climb_onto_body(
				POSES.coil_strike(_planted_rest(_progress), weight, _strike_side, _direction), delta
			)
		TailMode.REAR_LOWER:
			if _cobra_lower_goal.is_empty():
				return false
			_points = _lower_neck(weight, delta)
		_:
			return false
	_last_guide = SPINE.sample(_points, SEGMENT_SPACING_METERS, GUIDE_COUNT)
	_present()
	return true


func _begin_planted_pose() -> void:
	_pose_rest = _points.duplicate()
	_neck_goal = _lay_front(_points)
	_strike_side = -_strike_side


func _planted_rest(neck_progress: float) -> PackedVector3Array:
	# A strike can start from a raised guard, so the neck settles during the windup.
	return POSES.blend_front(
		_pose_rest, _neck_goal, _radii, COBRA_PLANT_JOINT,
		_anchor_ground_y + GROUND_CLEARANCE_METERS, smoothstep(0.0, 1.0, neck_progress)
	)


func _lay_front(pose: PackedVector3Array) -> PackedVector3Array:
	return _rest_on_body(POSES.lay_front(
		pose, _radii, COBRA_PLANT_JOINT, _anchor_ground_y + GROUND_CLEARANCE_METERS,
		SPRING.FRONT_CLEARANCE_METERS, SPRING.FRONT_CLEARANCE_LENGTH
	))


func _rest_on_body(pose: PackedVector3Array) -> PackedVector3Array:
	var ground := _anchor_ground_y + GROUND_CLEARANCE_METERS
	var support := SPINE.support_radii(
		pose, _radii, SEGMENT_SPACING_METERS, ground, COBRA_PLANT_JOINT
	)
	return POSES.settle_front(pose, support, COBRA_PLANT_JOINT, ground)


func _lower_neck(weight: float, delta: float) -> PackedVector3Array:
	var lift := _pose_lift
	var goal := minf(weight, _lower_weight + MAX_LOWER_WEIGHT_PER_FRAME)
	var pose := _points
	for attempt: int in range(LOWER_ATTEMPTS):
		_pose_lift = lift.duplicate()
		pose = _climb_onto_body(POSES.blend_front(
			_entry_guide, _cobra_lower_goal, _radii, COBRA_PLANT_JOINT,
			_anchor_ground_y + GROUND_CLEARANCE_METERS, goal
		), delta)
		if attempt == LOWER_ATTEMPTS - 1 or _farthest_step(pose) <= MAX_LOWER_STEP_METERS:
			break
		goal = lerpf(_lower_weight, goal, 0.5)
	_lower_weight = goal
	return pose


func _farthest_step(pose: PackedVector3Array) -> float:
	var farthest := 0.0
	for i: int in range(COBRA_PLANT_JOINT):
		farthest = maxf(farthest, pose[i].distance_squared_to(_points[i]))
	return sqrt(farthest)


func _climb_onto_body(pose: PackedVector3Array, delta: float) -> PackedVector3Array:
	## Like `_rest_on_body`, but over time. A neck that swings across a high ring meets it all
	## at once and would jump to the top within one frame.
	var ground := _anchor_ground_y + GROUND_CLEARANCE_METERS
	var support := SPINE.support_radii(
		pose, _radii, SEGMENT_SPACING_METERS, ground, COBRA_PLANT_JOINT
	)
	_pose_lift.resize(COBRA_PLANT_JOINT)
	var response := 1.0 - exp(-POSE_SUPPORT_PER_SECOND * delta)
	for i: int in range(COBRA_PLANT_JOINT):
		_pose_lift[i] = lerpf(_pose_lift[i], support[i] - _radii[i], response)
		support[i] = _radii[i] + _pose_lift[i]
	return POSES.settle_front(pose, support, COBRA_PLANT_JOINT, ground)


func _continue_from_pose() -> void:
	# The body moves on from where the pose left it instead of returning to the old route.
	var route := SPINE.sample(_points, SEGMENT_SPACING_METERS, GUIDE_COUNT)
	_entry_guide = SPINE.presharpen(route, SEGMENT_SPACING_METERS)
	# The front was laid on the ground. Rings behind the plant are still stacked.
	var stack := _stack.duplicate()
	for i: int in range(COBRA_PLANT_JOINT):
		stack[i] = 0.0
	_seed_trail(_entry_guide, stack, Vector3(route[0].x, _anchor_ground_y, route[0].z))
	_pose_blend_left = POSE_BLEND_SECONDS
	_blend_height_only = true


func _apply_coil_guard(guide: PackedVector3Array) -> void:
	var weight := smoothstep(0.0, 0.35, _progress)
	var head := guide[0] + Vector3.UP * (GUARD_RISE_METERS * weight)
	_neck(guide, head, Vector3.DOWN, weight)
	var span := float(GUARD_SHIELD_END - GUARD_SHIELD_START)
	var end_index := mini(GUARD_SHIELD_END + 1, guide.size())
	for i: int in range(GUARD_SHIELD_START, end_index):
		var frac := float(i - GUARD_SHIELD_START) / span
		var arch := sin(frac * PI)
		var shift := _direction * (GUARD_SHIELD_OFFSET_METERS * arch * weight)
		guide[i] = LOCOMOTION.clamp_to_arena(guide[i] + shift)


func _apply_ring_arches(guide: PackedVector3Array) -> void:
	var weight := _arch_weight()
	if weight <= 0.0:
		return
	var half_width := float(ARCH_HALF_WIDTH_SEGMENTS)
	for center_idx: int in _arch_centers():
		var start_idx := maxi(6, center_idx - ARCH_HALF_WIDTH_SEGMENTS)
		var end_idx := mini(guide.size() - 2, center_idx + ARCH_HALF_WIDTH_SEGMENTS)
		for i: int in range(start_idx, end_idx + 1):
			var dist := absf(float(i - center_idx))
			var cosine := 0.5 * (1.0 + cos(PI * dist / half_width))
			var lifted := _floor_y(i, _anchor_ground_y) + ARCH_LIFT_METERS * cosine * weight
			# The lift from a crossing is added later. Adding both up would throw the body upward.
			guide[i].y = maxf(guide[i].y, lifted - _spine.crossing_lift(i))


func _arch_weight() -> float:
	if ring_arch_count <= 0:
		return 0.0
	var fade_in := smoothstep(ARCH_FADE_IN_START, ARCH_FADE_IN_END, _progress)
	var fade_out := 1.0 - smoothstep(ARCH_FADE_OUT_START, 1.0, _progress)
	return fade_in * fade_out


func _arch_centers() -> Array[int]:
	if ring_arch_count == 1:
		return [ARCH_SINGLE_CENTER]
	if ring_arch_count >= 2:
		return [ARCH_DUAL_FIRST_CENTER, ARCH_DUAL_SECOND_CENTER]
	return []


func _cobra_windup(guide: PackedVector3Array, weight: float) -> void:
	var base := guide[NECK_SUPPORT_INDEX]
	var forward := _cobra_pose_direction
	# Flatten both ends of the raised curve so the middle arches without reversing the heading.
	var head := _support + forward * COBRA_TUCK_REACH_METERS
	head.y = _floor_y(NECK_SUPPORT_INDEX, _anchor_ground_y) + COBRA_RISE_METERS
	var crown_handle := -forward * COBRA_CROWN_HANDLE_METERS + Vector3.DOWN * 0.12
	var base_handle := forward * COBRA_BASE_HANDLE_METERS + Vector3.UP * 0.16
	_shape_neck(guide, head, base, crown_handle, base_handle, weight)


func _cobra_swing(guide: PackedVector3Array) -> void:
	var strike := _cobra_target
	strike.y = _floor_y(0, _anchor_ground_y)
	var base := guide[NECK_SUPPORT_INDEX]
	var continuation := (guide[NECK_SUPPORT_INDEX + 3] - base).normalized()
	var handle := minf(NECK_HANDLE_METERS, strike.distance_to(base) / 3.0)
	var tangent := (-_direction + Vector3.UP * 0.48).normalized()
	_shape_neck(guide, strike, base, tangent * handle, -continuation * handle, 1.0)
	# Where the neck comes down across the body, it lands on top of it.
	var support := SPINE.support_radii(
		guide, _radii, SEGMENT_SPACING_METERS, _anchor_ground_y + GROUND_CLEARANCE_METERS,
		NECK_SUPPORT_INDEX
	)
	for i: int in range(NECK_SUPPORT_INDEX):
		guide[i].y = maxf(guide[i].y, _anchor_ground_y + GROUND_CLEARANCE_METERS + support[i])
	# Let the planted joints settle into the contact pose before the damage frame.
	var travel := pow(minf(1.0, _progress / COBRA_CONTACT_POSE_PROGRESS), 1.65)
	for i: int in range(NECK_SUPPORT_INDEX + 1):
		var fraction := float(i) / float(NECK_SUPPORT_INDEX)
		var release := pow(travel, lerpf(1.0, 2.2, fraction))
		guide[i] = _entry_guide[i].lerp(guide[i], release)
		guide[i].y += sin(release * PI) * COBRA_SWING_ARC_METERS * (1.0 - fraction)


func _blend_neck_from_entry(guide: PackedVector3Array, blend: float) -> void:
	for i: int in range(NECK_SUPPORT_INDEX + 1):
		guide[i] = _entry_guide[i].lerp(guide[i], blend)


func _neck(guide: PackedVector3Array, head: Vector3, tangent: Vector3, weight: float) -> void:
	var base := _support
	base.y = guide[NECK_SUPPORT_INDEX].y
	var continuation := (guide[NECK_SUPPORT_INDEX + 3] - base).normalized()
	var handle := minf(NECK_HANDLE_METERS, head.distance_to(base) / 3.0)
	_shape_neck(guide, head, base, tangent * handle, -continuation * handle, weight)


func _shape_neck(
	guide: PackedVector3Array, head: Vector3, base: Vector3,
	head_handle: Vector3, base_handle: Vector3, weight: float
) -> void:
	var curve := Curve3D.new()
	curve.add_point(head, Vector3.ZERO, head_handle)
	curve.add_point(base, base_handle)
	for i: int in range(NECK_SUPPORT_INDEX + 1):
		var shape := curve.sample(0, float(i) / float(NECK_SUPPORT_INDEX))
		guide[i] = guide[i].lerp(shape, weight)


func _coiled_guide(head: Vector3) -> PackedVector3Array:
	return SPRING.wind(
		head, _opening_outward, _radii, GROUND_CLEARANCE_METERS, SEGMENT_SPACING_METERS, GUIDE_COUNT
	)


func _current_spring_scale() -> float:
	match _mode:
		TailMode.SPRING_COIL_CHARGE:
			return SPRING.charge_scale(_progress)
		TailMode.SPRING_LAND_SLAM:
			return SPRING.landing_scale(_mode_seconds)
		TailMode.COIL_STOMP:
			return SPRING.stomp_scale(_progress)
		TailMode.SPRING_AIRBORNE:
			return _spring_scale
	return 1.0


func _climb(anchor: Vector3, head_height: float) -> void:
	## Winding lifts the head onto the ring below. Leaving the coil slides it back to the ground.
	var travel := LOCOMOTION.planar_distance(anchor, _last_anchor)
	var goal := 0.0
	if _mode in WINDING_MODES:
		var before := _last_anchor - coil_center
		var after := anchor - coil_center
		var turn := wrapf(atan2(after.z, after.x) - atan2(before.z, before.x), -PI, PI)
		_wound_turns += absf(turn) / TAU
		goal = SPRING.stack_height(_wound_turns)
	_last_anchor = anchor
	if not is_zero_approx(head_height):
		_head_stack = head_height
	elif _mode not in HELD_COIL_MODES:
		_head_stack = move_toward(_head_stack, goal, travel * SPRING.CLIMB_SLOPE)


func _stacked_height() -> float:
	if _stack.is_empty():
		return 0.0
	var top := 0.0
	for i: int in range(SEGMENT_COUNT):
		top = maxf(top, _stack[i])
	return top - maxf(0.0, _stack[SEGMENT_COUNT - 1])


func _is_underground(joints: int) -> bool:
	# The smoothed body lags a little behind the route it is laid along.
	for i: int in range(mini(joints + ROUTE_LAG_JOINTS, _stack.size())):
		if _stack[i] < -EPSILON_METERS:
			return true
	return false


func _seed_coil(coil: PackedVector3Array, anchor: Vector3) -> void:
	var stack := PackedFloat32Array()
	for i: int in range(coil.size()):
		stack.append(maxf(0.0, coil[i].y - SPRING.rest_y(
			i, _anchor_ground_y, _radii, GROUND_CLEARANCE_METERS, SEGMENT_SPACING_METERS
		)))
	_seed_trail(coil, stack, anchor)


func _route_along_body() -> void:
	var route := SPINE.presharpen(
		SPINE.sample(_points, SEGMENT_SPACING_METERS, GUIDE_COUNT), SEGMENT_SPACING_METERS
	)
	var vacated := 0.0 if _is_underground(GUIDE_COUNT) else maxf(0.0, _stack[SEGMENT_COUNT - 1])
	for i: int in range(route.size()):
		route[i].y = maxf(0.0, _stack[i] - vacated) + minf(0.0, _stack[i])
	var count := ceili((BODY_LENGTH_METERS + SPINE.TRAIL_MARGIN_METERS) / SPINE.SAMPLE_STEP_METERS)
	_spine.reroute(SPINE.sample(route, SPINE.SAMPLE_STEP_METERS, count + 2))


func _seed_trail(guide: PackedVector3Array, stack: PackedFloat32Array, anchor: Vector3) -> void:
	## The route keeps the height of the coil in y, so the body can slide along its own rings.
	var offset := anchor - guide[0]
	var route := guide.duplicate()
	for i: int in range(route.size()):
		route[i] += offset
		route[i].y = stack[i]
	var count := ceili((BODY_LENGTH_METERS + SPINE.TRAIL_MARGIN_METERS) / SPINE.SAMPLE_STEP_METERS)
	_spine.reset(SPINE.sample(route, SPINE.SAMPLE_STEP_METERS, count + 2), BODY_LENGTH_METERS)
	_stack = stack
	_head_stack = stack[0]


func _flight_guide(progress: float) -> PackedVector3Array:
	return SPRING.fly(
		_entry_guide, _launch, _landing, progress, _radii, GROUND_CLEARANCE_METERS,
		SEGMENT_SPACING_METERS, _launch_scale
	)


func _blend_pose(guide: PackedVector3Array, blend: float) -> void:
	for i: int in range(guide.size()):
		guide[i] = _entry_guide[i].lerp(guide[i], blend)


func _build_chain_visuals() -> void:
	_head_marker = Node3D.new()
	_head_marker.name = "TailSeg00"
	add_child(_head_marker)

	_body_material = TAIL_MESH.create_material()
	_skin.bind(_body_material)
	_body_mesh = ArrayMesh.new()
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "TailBodyMesh"
	mesh_instance.mesh = _body_mesh
	mesh_instance.material_override = _body_material
	mesh_instance.extra_cull_margin = TAIL_OUTLINE_MARGIN_METERS
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh_instance)

	_body_shadow = TAIL_SHADOW.new()
	_body_shadow.name = "TailGroundShadow"
	add_child(_body_shadow)

	_swing_trail = SWING_TRAIL.new()
	_swing_trail.name = "TailSwingTrail"
	add_child(_swing_trail)

	_collider_bodies.clear()
	_collider_shapes.clear()
	_body_hurtbox_shapes.clear()
	if not Engine.is_editor_hint():
		for i: int in range(0, SEGMENT_COUNT, COLLIDER_STEP):
			TAIL_COLLIDERS.create(
				self, i, BEAD_BASE_DIAMETER_METERS * 0.5 * _scale_for_index(i),
				SEGMENT_SPACING_METERS, COLLIDER_STEP, _collider_bodies, _collider_shapes
			)
		_body_hurtbox = TAIL_COLLIDERS.create_body_hurtbox(
			self, _radii, SEGMENT_SPACING_METERS, _body_hurtbox_shapes
		)


func _scale_for_index(idx: int) -> float:
	var fraction := float(idx) / float(SEGMENT_COUNT - 1)
	return lerpf(1.0, TAIL_TIP_SCALE, smoothstep(TAIL_TAPER_START_FRACTION, 1.0, fraction))


func _floor_y(index: int, ground_y: float) -> float:
	return ground_y + GROUND_CLEARANCE_METERS + _radii[mini(index, _radii.size() - 1)]


func _present() -> void:
	lash.track(_points, _radii, _anchor_ground_y)
	_head_marker.global_position = _points[0]
	_draw_pending = true
	var swinging := _mode == TailMode.TAIL_WHIP and _progress >= WHIP_SWING_PROGRESS
	var swept: Array[PackedVector3Array] = []
	if swinging:
		swept = lash.swing_steps(_progress, SWING_TRAIL.STEPS_PER_FRAME)
	_swing_trail.advance(swept)
	_sync_colliders()
	if is_instance_valid(_debug_view) and _debug_view.visible:
		var zones := PackedVector4Array()
		if swinging:
			zones = lash.strike_zones()
		_debug_view.update_joints(_points, _radii, SEGMENT_SPACING_METERS, zones)


func _process(_delta: float) -> void:
	# On a slow computer several physics steps share one picture. Only the last one is drawn.
	if _draw_pending:
		_draw_pending = false
		_draw_body()


func _draw_body() -> void:
	# Keep the first ring inside the tunic hem, including when the neck extends sideways.
	var coil_taper := smoothstep(0.0, SPRING.FULL_HEIGHT_METERS * 0.5, _head_stack)
	var waist_taper := lerpf(WAIST_TAPER_AT_REST, 1.0, coil_taper)
	TAIL_MESH.update(_body_mesh, _points, _radii,
		_anchor_ground_y + SPRING_VISIBLE_CEILING_METERS, false, _body_material, waist_taper,
		WAIST.rings(_points))
	_draw_bulge()
	_body_shadow.update_projection(_points, _radii, _anchor_ground_y)


func _draw_bulge() -> void:
	var age := _clock - _impact_clock
	var strength := maxf(0.0, 1.0 - age / BULGE_SECONDS) if age >= 0.0 else 0.0
	if is_zero_approx(strength) and is_zero_approx(_drawn_bulge):
		return
	_drawn_bulge = strength
	# The outline has its own shader and must swell with the body, or it cuts through it.
	for material: ShaderMaterial in [_body_material, _body_material.next_pass]:
		material.set_shader_parameter(&"bulge_strength", strength)
		material.set_shader_parameter(&"bulge_origin", impact_at * BODY_LENGTH_METERS)
		material.set_shader_parameter(&"bulge_reach", age * BULGE_METERS_PER_SECOND)


func _sync_colliders() -> void:
	if _points.is_empty():
		return
	TAIL_COLLIDERS.sync(
		_collider_bodies, _collider_shapes, _points, _radii, _anchor_ground_y, _direction,
		_colliders_enabled, _mode == TailMode.SPRING_AIRBORNE, COLLIDER_STEP
	)
	TAIL_COLLIDERS.sync_body_hurtbox(
		_body_hurtbox, _body_hurtbox_shapes, _points, _anchor_ground_y, _direction,
		_colliders_enabled, _mode == TailMode.SPRING_AIRBORNE
	)
