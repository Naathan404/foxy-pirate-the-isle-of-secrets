extends RefCounted

const HARPOON_AIM_HALF_ANGLE_DEGREES := 35.0
const TOUCH_FACING_TARGET_DISTANCE_UNITS := 4.0


## `limit_to_weapon_cone` keeps the Thunderpike thrust inside its animation cone; charms aim
## freely, so they pass false.
static func build(
	actor: Player, camera: Camera3D, limit_to_weapon_cone: bool = true
) -> AttackContext:
	var context := AttackContext.new()
	context.actor = actor
	context.team = actor.team
	context.action = actor.pending_attack_action
	context.origin = actor.global_position
	context.direction = actor.last_facing_direction.slide(Vector3.UP)
	if actor.mobile_controls_active and not actor.move_direction.is_zero_approx():
		context.direction = actor.move_direction.slide(Vector3.UP)
	if context.direction.is_zero_approx():
		context.direction = Vector3.BACK
	context.direction = context.direction.normalized()
	var aim_point := _aim_screen_position(actor, camera, context.direction)
	var target: Variant = _screen_target(actor, camera, aim_point)
	if target is Vector3:
		context.target_position = target
		context.has_target = true
		var direction: Vector3 = (target - context.origin).slide(Vector3.UP)
		if not direction.is_zero_approx():
			context.direction = direction.normalized()
	var controller := actor.weapon_controller
	if (
		limit_to_weapon_cone
		and is_instance_valid(controller)
		and controller.equipped != null
		and controller.equipped.definition.weapon_id == &"harpoon"
	):
		var offset := Vector2(context.direction.x, -context.direction.z)
		if is_instance_valid(camera):
			var pointer := aim_point - camera.unproject_position(actor.global_position)
			offset = Vector2(pointer.x, -pointer.y)
		context.direction = harpoon_direction(camera, offset, actor.last_facing_direction)
		if context.has_target:
			var distance := context.origin.distance_to(context.target_position)
			context.target_position = context.origin + context.direction * distance
	return context


static func harpoon_direction(camera: Camera3D, offset: Vector2, fallback: Vector3) -> Vector3:
	if not is_instance_valid(camera):
		var clamped := _clamp_harpoon_cone(offset, fallback.x)
		return Vector3(clamped.x, 0.0, -clamped.y)
	var right := camera.global_basis.x
	var up := camera.global_basis.y
	var projection := Transform2D(Vector2(right.x, up.x), Vector2(right.z, up.z), Vector2.ZERO)
	var screen_direction := _clamp_harpoon_cone(offset, fallback.dot(right))
	var ground_direction: Vector2 = projection.affine_inverse() * screen_direction
	return Vector3(ground_direction.x, 0.0, ground_direction.y).normalized()


static func _clamp_harpoon_cone(offset: Vector2, fallback_side: float) -> Vector2:
	var side := offset.x if not is_zero_approx(offset.x) else fallback_side
	var half_angle := deg_to_rad(HARPOON_AIM_HALF_ANGLE_DEGREES)
	var angle := clampf(atan2(offset.y, absf(offset.x)), -half_angle, half_angle)
	return Vector2((-1.0 if side < 0.0 else 1.0) * cos(angle), sin(angle))


static func _screen_target(actor: Player, camera: Camera3D, point: Vector2) -> Variant:
	if not is_instance_valid(camera):
		return null
	var ray_start := camera.project_ray_origin(point)
	var ray_direction := camera.project_ray_normal(point)
	var ground_plane := Plane(Vector3.UP, actor.global_position.y)
	return ground_plane.intersects_ray(ray_start, ray_direction)


static func _aim_screen_position(actor: Player, camera: Camera3D, facing: Vector3) -> Vector2:
	if not actor.mobile_controls_active or not is_instance_valid(camera):
		return actor.get_viewport().get_mouse_position()
	if actor.mobile_aim_offset_pixels.is_zero_approx():
		var target := actor.global_position + facing * TOUCH_FACING_TARGET_DISTANCE_UNITS
		return camera.unproject_position(target)
	return camera.unproject_position(actor.global_position) + actor.mobile_aim_offset_pixels
