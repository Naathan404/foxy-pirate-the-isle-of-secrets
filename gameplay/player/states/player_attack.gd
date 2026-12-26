extends PlayerState

## Share of a slam's wind-up spent crouching, before the clip leaves the ground.
const LEAP_START_SHARE := 0.55

@export_group("Forward Step")
@export_range(0.0, 1.0, 0.01) var step_distance: float = 0.28
@export_range(0.03, 0.4, 0.01) var step_duration: float = 0.12

var accepted: bool = false
var finished: bool = false

var controller: Node
var animation_prefix: String
var _step_direction: Vector3 = Vector3.ZERO
var _step_elapsed: float = 0.0
var _combo_step: MeleeComboStep
var _step_time_scale: float = 1.0
var _held_action: StringName = &"normal"
var _uses_aim_pose: bool = false
var _lock_input_during_cast: bool = false
var _movement_speed_multiplier := 0.0


# Controller nhận đòn rồi mới phát animation
func _enter() -> void:
	accepted = false
	finished = false
	_step_direction = Vector3.ZERO
	_step_elapsed = 0.0
	controller = player.weapon_controller
	animation_prefix = player.attack_animation_prefix
	if player.dead:
		return
	if (
		not is_instance_valid(controller)
		or not controller.has_method("try_attack")
		or not controller.has_method("cancel")
		or not controller.has_signal("attack_finished")
	):
		player.action_rejected.emit(&"normal_attack")
		return_to_locomotion()
		return

	if not controller is WeaponController and not player.has_attack_animation(animation_prefix):
		push_warning("PlayerAttack: mất hướng animation: " + animation_prefix)
		player.action_rejected.emit(&"normal_attack")
		return_to_locomotion()
		return

	controller.connect("attack_finished", _on_attack_finished)
	if controller is WeaponController:
		controller.attack_started.connect(_on_attack_started)
		controller.charge_released.connect(_on_charge_released)
	player.update_facing()
	var context := player.build_attack_context()
	player._consume_attack_input()
	accepted = bool(controller.call("try_attack", context))

	if not accepted:
		player.action_rejected.emit(&"normal_attack")
		return_to_locomotion()
		return

	if player.dead or finished or not is_instance_valid(controller):
		return

	player.last_facing_direction = context.direction

	if controller is WeaponController and controller.is_aiming():
		var held := (
			player.attack_held if _held_action == &"normal" else player.secondary_attack_held
		)
		if not held:
			controller.release_aim()

	if not controller is WeaponController:
		player.play_directional_animation(animation_prefix, true)
	if (
		not controller is WeaponController
		and context.action == &"normal"
		and context.weapon_category == WeaponData.WeaponCategory.MELEE
		and player.is_on_floor()
	):
		_step_direction = Vector3(context.direction.x, 0.0, context.direction.z).normalized()


func _update(delta: float) -> void:
	if _movement_speed_multiplier > 0.0:
		player.update_movement(
			delta, not player.move_direction.is_zero_approx(), _movement_speed_multiplier
		)
	else:
		player.set_horizontal_velocity(Vector3.ZERO)
	if player.dead:
		return
	if accepted and (finished or not is_instance_valid(controller)):
		return_to_locomotion()
		return
	if accepted and controller is WeaponController:
		if not player.is_on_floor():
			# Lệnh dash giữ trong đòn đánh không được nổ muộn sau khi rơi.
			player.dash_buffer_remaining = minf(
				player.dash_buffer_remaining, player.data.dash_buffer_duration
			)
			controller.cancel()
			return_to_locomotion()
			return
		if controller.is_aiming():
			_update_aiming()
			return
		if _uses_aim_pose:
			_sync_aim_pose()
		if controller.can_dash_cancel() and _try_dash_cancel():
			return
		if player.attack_requested:
			if not _lock_input_during_cast:
				var request := player.build_attack_context()
				controller.queue_attack(request)
			player._consume_attack_input()
	if accepted and player.is_on_floor():
		_apply_forward_step(delta)
	else:
		_step_direction = Vector3.ZERO


# Thoát state thì trả tốc độ animation và hủy đòn còn lại
func _exit() -> void:
	accepted = false
	_step_direction = Vector3.ZERO
	_step_elapsed = 0.0
	_combo_step = null
	_uses_aim_pose = false
	_lock_input_during_cast = false
	if _movement_speed_multiplier <= 0.0:
		player.set_horizontal_velocity(Vector3.ZERO)
	_movement_speed_multiplier = 0.0
	if is_instance_valid(player.visual):
		player.visual.set_attack_weapon_id(&"")
		player.visual.set_attack_spine_override("")
		player.visual.reset_animation_speed()
	#player.end_hitbox_attack()
	if is_instance_valid(controller):
		if (
			controller is WeaponController
			and controller.charge_released.is_connected(_on_charge_released)
		):
			controller.charge_released.disconnect(_on_charge_released)
		if (
			controller is WeaponController
			and controller.attack_started.is_connected(_on_attack_started)
		):
			controller.attack_started.disconnect(_on_attack_started)
		if controller.is_connected("attack_finished", _on_attack_finished):
			controller.disconnect("attack_finished", _on_attack_finished)
		if (
			controller.has_method("cancel")
			and (not controller is WeaponController or controller.busy)
		):
			controller.call("cancel")
	controller = null


func _update_aiming() -> void:
	if _try_dash_cancel():
		return
	var aim := player.build_attack_context()
	aim.action = _held_action
	controller.aim_charge(aim)
	player.last_facing_direction = aim.direction
	player.play_directional_animation(animation_prefix)
	_sync_aim_pose()
	player._consume_attack_input()
	var held := player.attack_held if _held_action == &"normal" else player.secondary_attack_held
	if not held:
		controller.release_aim()


# Trả true khi lệnh dash đang chờ ngắt được đòn đánh
func _try_dash_cancel() -> bool:
	if player.dash_buffer_remaining <= 0.0:
		return false
	if (
		player.is_dash_blocked()
		or not is_instance_valid(player.stamina)
		or not player.stamina.can_consume(player.data.dash_cost)
	):
		player.dash_buffer_remaining = 0.0
		player.action_rejected.emit(&"dash")
		if not player.is_dash_blocked() and is_instance_valid(player.stamina):
			player.stamina.report_shortage()
		return false
	player.update_facing()
	return request_state("dash", 10)


func _on_attack_finished(_attack_id: int = 0, _interrupted: bool = false) -> void:
	finished = true


func _on_attack_started(context: AttackContext) -> void:
	finished = false
	player.visual.set_attack_weapon_id(context.weapon.definition.weapon_id, context.action)
	_uses_aim_pose = controller.is_aiming()
	var attack: AttackData = context.weapon.get_attack(context.action)
	player.visual.set_attack_spine_override(attack.spine_animation, attack.spine_skin)
	_uses_aim_pose = _uses_aim_pose or attack.phase_driven_animation
	_lock_input_during_cast = attack.lock_input_during_cast
	_movement_speed_multiplier = attack.movement_speed_multiplier
	if _movement_speed_multiplier <= 0.0:
		player.set_horizontal_velocity(Vector3.ZERO)
	_held_action = context.action
	_combo_step = context.combo_step
	_step_time_scale = 1.0
	if _combo_step != null:
		var authored_duration := _combo_step.windup_seconds + _combo_step.active_seconds
		authored_duration += _combo_step.recovery_seconds
		_step_time_scale = controller.get_attack_duration() / authored_duration
	_step_elapsed = 0.0
	_step_direction = Vector3.ZERO
	if (
		context.action == &"normal"
		and context.weapon_category == WeaponData.WeaponCategory.MELEE
		and attack.forward_step_enabled
	):
		_step_direction = context.direction
	player.last_facing_direction = context.direction
	animation_prefix = controller.get_attack_animation_prefix()
	if animation_prefix == "attack_dagger":
		player.visual.set_dagger_combo_index(
			context.combo_index if context.action == &"normal" else -1
		)
	player.visual.set_combo_step(
		_combo_step, context.range_units * context.hitbox_multiplier / attack.range_units
	)
	player.play_directional_animation(animation_prefix, true)
	if _uses_aim_pose:
		_sync_aim_pose()
		return
	if not player.visual.fit_animation_duration(controller.get_attack_duration()):
		controller.cancel()


func _on_charge_released(context: AttackContext) -> void:
	player.last_facing_direction = context.direction
	player.visual.reset_animation_speed()
	player.play_directional_animation(animation_prefix, true)
	_sync_aim_pose()


func _sync_aim_pose() -> void:
	player.visual.pose_attack_phase(
		controller.get_attack_phase_name(), controller.get_attack_phase_progress()
	)


## A slam first crouches on the spot; Foxy travels only while the clip has her in the air.
func _is_gathering_to_leap() -> bool:
	return (
		_combo_step != null
		and _combo_step.ground_slam
		and controller is WeaponController
		and controller.get_attack_phase_name() == &"windup"
		and controller.get_attack_phase_progress() < LEAP_START_SHARE
	)


func _apply_forward_step(delta: float) -> void:
	if (
		_combo_step != null
		and _combo_step.straight_thrust
		and controller is WeaponController
		and controller.get_attack_phase_name() != &"active"
	):
		return
	if _is_gathering_to_leap():
		return
	var distance := _combo_step.step_distance if _combo_step != null else step_distance
	var duration := (
		_combo_step.step_duration * _step_time_scale if _combo_step != null else step_duration
	)
	if (
		delta <= 0.0
		or duration <= 0.0
		or distance <= 0.0
		or _step_elapsed >= duration
		or _step_direction.is_zero_approx()
	):
		return
	var before := clampf(_step_elapsed / duration, 0.0, 1.0)
	_step_elapsed = minf(_step_elapsed + delta, duration)
	var after := _step_elapsed / duration
	# Ease out, integrating only the remaining distance even on a long physics frame.
	var fraction := (1.0 - before) * (1.0 - before) - (1.0 - after) * (1.0 - after)
	var movement := Vector3(player.velocity.x, 0.0, player.velocity.z)
	player.set_horizontal_velocity(movement + _step_direction * distance * fraction / delta)
