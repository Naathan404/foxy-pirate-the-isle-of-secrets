class_name BoundedFollowCamera3D
extends Camera3D

const SCREEN_CENTER := Vector2(0.5, 0.5)

@export_group("Movement Bob")
@export var movement_bob_enabled: bool = true
@export_range(0.0, 0.5, 0.005) var bob_horizontal_amplitude: float = 0.035
@export_range(0.0, 0.5, 0.005) var bob_vertical_amplitude: float = 0.06
@export_range(0.1, 8.0, 0.1) var bob_cycles_per_second: float = 2.4
@export_range(0.1, 30.0, 0.1) var bob_blend_speed: float = 9.0
@export_range(0.0, 5.0, 0.1) var bob_minimum_speed: float = 0.5

@export_group("Dash Follow")
@export var dash_follow_enabled: bool = true
@export_range(0.0, 0.3, 0.01, "suffix:s") var dash_hold_duration: float = 0.08
@export_range(1.0, 30.0, 0.5) var dash_catch_up_speed: float = 10.0
@export_range(0.1, 10.0, 0.1) var dash_max_lag_distance: float = 3.0
@export_range(0.001, 0.5, 0.001) var dash_settle_distance: float = 0.02

## Temporary world-space framing offset; still clamped by camera bounds.
var combat_focus_offset: Vector3 = Vector3.ZERO
## How far the camera sits from Foxy along its follow offset (1 = normal). Zooming by distance
## keeps the field of view, so the 2.5D look of sprites and ground does not change.
var follow_distance_scale: float = 1.0
var _follow_offset: Vector3
var _bounds: CameraBounds3D
var _player: Player
var _dialogue_override := false
var _dialogue_clamp_to_room := true
var _bob_phase: float = 0.0
var _bob_weight: float = 0.0
var _dash_follow_active := false
var _dash_hold_remaining := 0.0
var _dash_camera_position := Vector3.ZERO
var _cinematic_tween: Tween
var _distance_tween: Tween
var _skill_framing_owner: WeakRef
var _skill_framing_point := Vector3.ZERO
var _area_framing_owner: WeakRef
var _area_framing_point := Vector3.ZERO
var _area_distance_scale := 1.0
var _area_screen_anchor := SCREEN_CENTER
var _area_distance_tween: Tween
var _area_blend := 0.0
var _area_blend_seconds := 0.0


func _ready() -> void:
	_follow_offset = position
	process_priority = 100
	# Foxy moves on physics ticks and is drawn interpolated between them. The camera follows
	# that drawn position every frame instead, so it must neither inherit Foxy's transform nor
	# be interpolated itself: either would make it lag a tick behind and judder.
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_player = get_parent() as Player
	if is_instance_valid(_player):
		_player.dash_started.connect(_on_dash_started)
	if is_instance_valid(_player) and is_instance_valid(_player.get_parent()):
		_bounds = _player.get_parent().get_node_or_null("CameraBounds") as CameraBounds3D


func _process(delta: float) -> void:
	if not _dialogue_override:
		if _skill_framing_owner != null:
			if is_instance_valid(_skill_framing_owner.get_ref()):
				# Keep world framing independent of player follow, dash lag, bob and focus offsets.
				set_bounded_global_position(
					_skill_framing_point + _follow_offset * follow_distance_scale
				)
				return
			_skill_framing_owner = null
		# Rebuilt every frame from Foxy's drawn position, so a boundary clamp never sticks.
		var desired := _follow_point(
			_follow_offset * follow_distance_scale + _get_movement_bob(delta)
		)
		var follow_position := _update_dash_follow(desired, delta)
		set_bounded_global_position(follow_position + combat_focus_offset)
		# After the clamp: an authored overview may see past the room's follow bounds, which
		# would otherwise drag it off centre.
		global_position = _apply_area_framing(global_position, delta)
		return
	set_bounded_global_position(global_position)


## Area framing leaves follow zoom/FOV intact and yields to dialogue and skill shots.
func begin_area_framing(
	owner_node: Node, world_point: Vector3, distance_scale: float, blend_seconds: float
) -> void:
	if _area_distance_tween != null and _area_distance_tween.is_valid():
		_area_distance_tween.kill()
	_area_framing_owner = weakref(owner_node)
	_area_framing_point = world_point
	_area_distance_scale = maxf(1.0, distance_scale)
	_area_screen_anchor = SCREEN_CENTER
	_area_blend_seconds = maxf(0.0, blend_seconds)
	if _area_blend_seconds <= 0.0:
		_area_blend = 1.0
	_reset_dash_follow()


## An area framing that moves in: `distance_scale` may go below 1, and `world_point` lands on
## `screen_anchor` (0..1 across the screen), so a menu can cover the other side. End it with
## end_area_framing().
func begin_close_up(
	owner_node: Node,
	world_point: Vector3,
	distance_scale: float,
	screen_anchor: Vector2,
	blend_seconds: float
) -> void:
	begin_area_framing(owner_node, world_point, distance_scale, blend_seconds)
	_area_distance_scale = distance_scale
	_area_screen_anchor = screen_anchor


## Moves an active close-up nearer or farther without restarting its blend.
func lean_close_up(owner_node: Node, distance_scale: float, duration_seconds: float) -> void:
	if _area_framing_owner == null or _area_framing_owner.get_ref() != owner_node:
		return
	if _area_distance_tween != null and _area_distance_tween.is_valid():
		_area_distance_tween.kill()
	_area_distance_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_area_distance_tween.tween_property(
		self, "_area_distance_scale", distance_scale, duration_seconds
	)


## Reframe an active area without restarting its blend or dash camera state.
func update_area_framing(owner_node: Node, world_point: Vector3, distance_scale: float) -> void:
	if _area_framing_owner == null or _area_framing_owner.get_ref() != owner_node:
		return
	_area_framing_point = world_point
	_area_distance_scale = maxf(1.0, distance_scale)


func end_area_framing(owner_node: Node, blend_seconds: float) -> void:
	if _area_framing_owner == null or _area_framing_owner.get_ref() != owner_node:
		return
	_area_framing_owner = null
	_area_blend_seconds = maxf(0.0, blend_seconds)
	if _area_blend_seconds <= 0.0:
		_area_blend = 0.0
	_reset_dash_follow()


## A new skill takes ownership once; fading effects may only update their own framing.
func begin_skill_framing(owner_node: Node) -> Vector3:
	_skill_framing_owner = weakref(owner_node)
	_skill_framing_point = global_position - _follow_offset * follow_distance_scale
	_reset_dash_follow()
	_bob_weight = 0.0
	return _skill_framing_point


func update_skill_framing(owner_node: Node, world_point: Vector3) -> bool:
	if _skill_framing_owner == null or _skill_framing_owner.get_ref() != owner_node:
		return false
	_skill_framing_point = world_point
	return true


func end_skill_framing(owner_node: Node) -> void:
	if _skill_framing_owner == null or _skill_framing_owner.get_ref() != owner_node:
		return
	_skill_framing_owner = null
	_reset_dash_follow()


func _on_dash_started() -> void:
	if not dash_follow_enabled or _dialogue_override:
		return
	# Capture the displayed camera position before dash movement; combat focus is
	# applied separately so cinematic framing can continue during the delay.
	_dash_camera_position = global_position - combat_focus_offset
	_dash_hold_remaining = dash_hold_duration
	_dash_follow_active = true


func _update_dash_follow(target: Vector3, delta: float) -> Vector3:
	if not dash_follow_enabled or not _dash_follow_active:
		_dash_follow_active = false
		return target
	var horizontal_lag := (
		Vector3(_dash_camera_position.x - target.x, 0.0, _dash_camera_position.z - target.z)
		. limit_length(dash_max_lag_distance)
	)
	_dash_camera_position = target + horizontal_lag
	var catch_up_delta := maxf(0.0, delta - _dash_hold_remaining)
	_dash_hold_remaining = maxf(0.0, _dash_hold_remaining - delta)
	if catch_up_delta > 0.0:
		var blend := 1.0 - exp(-dash_catch_up_speed * catch_up_delta)
		_dash_camera_position = _dash_camera_position.lerp(target, blend)
	if (
		_dash_hold_remaining <= 0.0
		and _dash_camera_position.distance_to(target) <= dash_settle_distance
	):
		_dash_follow_active = false
		return target
	return _dash_camera_position


func _reset_dash_follow() -> void:
	_dash_follow_active = false
	_dash_hold_remaining = 0.0


func _get_movement_bob(delta: float) -> Vector3:
	var speed := 0.0
	if (
		movement_bob_enabled
		and is_instance_valid(_player)
		and is_instance_valid(_player.fsm)
		and _player.data != null
		and not _player.dead
		and not _player.is_gameplay_input_blocked()
		and not _player.environment_is_water
		and _player.is_on_floor()
		and _player.fsm.current_state == _player.fsm.states.get("run")
		and not _player.move_direction.is_zero_approx()
	):
		var movement := _player.get_real_velocity()
		movement.y = 0.0
		speed = movement.length()

	var speed_ratio := 0.0
	if speed > bob_minimum_speed and _player.data.move_speed > 0.0:
		speed_ratio = clampf(speed / _player.data.move_speed, 0.0, 1.0)
		_bob_phase = fposmod(_bob_phase + TAU * bob_cycles_per_second * speed_ratio * delta, TAU)
	var blend := 1.0 - exp(-bob_blend_speed * delta)
	_bob_weight = lerpf(_bob_weight, speed_ratio, blend)
	return (
		Vector3(
			sin(_bob_phase) * bob_horizontal_amplitude,
			cos(_bob_phase * 2.0) * bob_vertical_amplitude,
			0.0
		)
		* _bob_weight
	)


func snap_to_follow() -> void:
	_dialogue_override = false
	_reset_dash_follow()
	_bob_weight = 0.0
	set_bounded_global_position(get_follow_world_position())
	reset_physics_interpolation()


func begin_dialogue_override(clamp_to_room: bool = true) -> void:
	_dialogue_override = true
	_dialogue_clamp_to_room = clamp_to_room
	_reset_dash_follow()
	_bob_weight = 0.0


func end_dialogue_override() -> void:
	_dialogue_override = false
	_reset_dash_follow()
	_bob_weight = 0.0
	set_bounded_global_position(get_follow_world_position())


## Moves the camera to `scale` times its normal follow distance over `duration_seconds`.
func zoom_follow_distance(scale: float, duration_seconds: float = 0.0) -> void:
	if _distance_tween != null and _distance_tween.is_valid():
		_distance_tween.kill()
	if duration_seconds <= 0.0 or not is_inside_tree():
		follow_distance_scale = scale
		return
	_distance_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_distance_tween.tween_property(self, "follow_distance_scale", scale, duration_seconds)


## The focus shot always frames from the normal follow distance; a distance zoom is dropped.
func play_focus_cinematic(
	world_target: Vector3,
	target_fov: float,
	restore_fov: float,
	in_seconds: float,
	hold_seconds: float,
	out_seconds: float
) -> void:
	if _cinematic_tween != null and _cinematic_tween.is_valid():
		_cinematic_tween.kill()
	begin_dialogue_override()
	zoom_follow_distance(1.0, in_seconds)
	_cinematic_tween = create_tween()
	_cinematic_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_cinematic_tween.tween_property(self, "fov", target_fov, maxf(0.05, in_seconds))
	_cinematic_tween.parallel().tween_method(
		set_bounded_global_position,
		global_position,
		get_target_follow_position(world_target),
		maxf(0.05, in_seconds)
	)
	_cinematic_tween.tween_interval(maxf(0.0, hold_seconds))
	_cinematic_tween.tween_callback(restore_cinematic.bind(restore_fov, out_seconds))


## Returns to the normal follow: `restore_fov` and the normal follow distance.
func restore_cinematic(restore_fov: float, duration_seconds: float = 0.0) -> void:
	if _cinematic_tween != null and _cinematic_tween.is_valid():
		_cinematic_tween.kill()
	zoom_follow_distance(1.0, duration_seconds)
	if duration_seconds <= 0.0 or not is_inside_tree():
		fov = restore_fov
		end_dialogue_override()
		return
	var return_from := global_position
	_cinematic_tween = create_tween().set_parallel(true)
	_cinematic_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_cinematic_tween.tween_property(self, "fov", restore_fov, duration_seconds)
	_cinematic_tween.tween_method(
		func(progress: float) -> void:
			var dest := get_follow_world_position()
			set_bounded_global_position(return_from.lerp(dest, progress)),
		0.0,
		1.0,
		duration_seconds
	)
	_cinematic_tween.set_parallel(false)
	_cinematic_tween.tween_callback(end_dialogue_override)


func get_follow_world_position() -> Vector3:
	return _follow_point(_follow_offset * follow_distance_scale)


## `offset` (in Foxy's space) from where Foxy is drawn this frame.
func _follow_point(offset: Vector3) -> Vector3:
	var anchor := get_parent() as Node3D
	if anchor == null:
		return offset
	return anchor.get_global_transform_interpolated() * offset


func get_target_follow_position(world_target: Vector3) -> Vector3:
	return world_target + _follow_offset


func set_bounded_global_position(desired_position: Vector3) -> void:
	if is_instance_valid(_bounds) and not (_dialogue_override and not _dialogue_clamp_to_room):
		global_position = _bounds.clamp_camera_position(self, desired_position)
	else:
		global_position = desired_position


func _apply_area_framing(follow_position: Vector3, delta: float) -> Vector3:
	var active := _area_framing_owner != null and is_instance_valid(_area_framing_owner.get_ref())
	var target_weight := 1.0 if active else 0.0
	_area_blend = (
		move_toward(_area_blend, target_weight, delta / _area_blend_seconds)
		if _area_blend_seconds > 0.0
		else target_weight
	)
	var weight := smoothstep(0.0, 1.0, _area_blend)
	# Backing off along the view axis puts the point in mid screen; the follow offset aims
	# above Foxy, which at this range would push the whole area into the top half.
	var distance := _follow_offset.length() * _area_distance_scale
	var overview := _area_framing_point + global_basis.z.normalized() * distance
	if not _area_screen_anchor.is_equal_approx(SCREEN_CENTER):
		overview += _get_anchor_shift(distance)
	return follow_position.lerp(overview, weight)


## Slides the camera in its own plane so a point `distance` ahead leaves mid screen for the anchor.
func _get_anchor_shift(distance: float) -> Vector3:
	var viewport_size := get_viewport().get_visible_rect().size
	var view_height := 2.0 * distance * tan(deg_to_rad(fov) * 0.5)
	var view_width := view_height * viewport_size.x / viewport_size.y
	var from_center := _area_screen_anchor - SCREEN_CENTER
	return (
		global_basis.y.normalized() * from_center.y * view_height
		- global_basis.x.normalized() * from_center.x * view_width
	)
