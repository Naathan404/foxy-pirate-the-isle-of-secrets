extends CharmEffect
## Echo Step: a dash leaves an echo at its start. The next normal attack is repeated from the
## echo, aimed at the same spot Foxy strikes, for a share of the weapon's own damage.

const SHADE := preload("res://gameplay/charms/passive/echo_step_shade.gd")
const WAIT_PARAM := &"echo_wait_seconds"
const DAMAGE_PARAM := &"echo_damage_multiplier"
const DEFAULT_WAIT_SECONDS := 2.0
const DEFAULT_DAMAGE_MULTIPLIER := 0.4
## A melee swing has no landing point, so the echo aims this far along it.
const MELEE_FOCUS_RANGE_RATIO := 0.5
## An area blast lands on the same spot as Foxy's, so the echo's falls a beat later to be seen.
const AREA_ECHO_DELAY_SECONDS := 0.35
const GROUND_PROBE_UP_UNITS := 0.5
const GROUND_PROBE_DOWN_UNITS := 1.0

var _dash_start := Vector3.ZERO
var _has_dash_start := false
var _waiting: EchoStepShade
var _reserved: AttackContext
var _wait_remaining := 0.0
var _shades: Array[EchoStepShade] = []
## The echo still being posed by Foxy's aimed attack.
var _posing: EchoStepShade


func _physics_process(delta: float) -> void:
	if not is_instance_valid(actor):
		return
	if bool(actor.get("dead")) or bool(actor.get("blocked")):
		cancel_active()
		return
	_pose_echo()
	if not is_instance_valid(_waiting) or _reserved != null:
		return
	if get_node("/root/HitstopController").is_frozen(actor):
		return
	_wait_remaining -= delta
	if _wait_remaining <= 0.0:
		_discard_waiting()
	else:
		_waiting.show_time_left(_wait_remaining / _wait_seconds())


func on_equipped() -> void:
	var controller := _controller()
	if controller == null:
		return
	controller.attack_started.connect(_on_attack_started)
	controller.attack_released.connect(_on_attack_released)
	controller.attack_finished.connect(_on_attack_finished)


func on_unequipped() -> void:
	var controller := _controller()
	if controller != null and controller.attack_started.is_connected(_on_attack_started):
		controller.attack_started.disconnect(_on_attack_started)
		controller.attack_released.disconnect(_on_attack_released)
		controller.attack_finished.disconnect(_on_attack_finished)
	cancel_active()


func on_dash_started() -> void:
	_discard_waiting()
	_dash_start = actor.global_position
	_has_dash_start = true


func on_dash_finished(interrupted: bool) -> void:
	var planted := _has_dash_start
	_has_dash_start = false
	if interrupted or not planted or not _has_ground(_dash_start):
		return
	_discard_waiting()
	_waiting = SHADE.new()
	var art := actor.get("visual") as PlayerVisual
	if art != null:
		_waiting.visual = art.duplicate_art()
	_waiting.foot_drop_units = _foot_drop()
	actor.get_parent().add_child(_waiting)
	_waiting.global_position = _dash_start
	_waiting.face(actor.global_position - _dash_start)
	_wait_remaining = _wait_seconds()


func cancel_active() -> void:
	_has_dash_start = false
	_posing = null
	_discard_waiting()
	for shade: EchoStepShade in _shades:
		if is_instance_valid(shade):
			shade.dismiss()
	_shades.clear()


func _on_attack_started(context: AttackContext) -> void:
	if is_instance_valid(_waiting) and _reserved == null and context.action == &"normal":
		_reserved = context
		_show_attack(context)


func _on_attack_released(context: AttackContext) -> void:
	if context != _reserved or not is_instance_valid(_waiting):
		return
	var shade := _waiting
	_waiting = null
	_reserved = null
	_shades = _shades.filter(func(old: Variant) -> bool: return is_instance_valid(old))
	_shades.append(shade)
	# Deferred: a point attack only settles its landing spot while Foxy's own copy activates.
	_strike_from_echo.call_deferred(shade, context)


func _strike_from_echo(shade: Variant, context: AttackContext) -> void:
	# Death or unequipping in between has already dismissed the echo.
	if not is_instance_valid(shade) or shade.is_queued_for_deletion():
		return
	var attack := context.weapon.get_attack(context.action)
	if attack == null:
		shade.queue_free()
		return
	var controller := _controller()
	var pose_seconds := 0.0
	if controller != null:
		pose_seconds = maxf(
			0.0, controller.get_attack_duration() - controller.get_attack_windup_duration()
		)
	var delay_seconds := 0.0
	if context.delivery_type == AttackData.DeliveryType.AREA:
		delay_seconds = AREA_ECHO_DELAY_SECONDS
	var echo := _make_echo_context(shade, context, attack)
	shade.strike(echo, attack.attack_scene, pose_seconds, delay_seconds)


## Fires only when the reserved attack ended before it was ever released.
func _on_attack_finished() -> void:
	_posing = null
	if _reserved != null:
		_discard_waiting()


## The echo raises the same weapon as Foxy, facing the spot she is attacking.
func _show_attack(context: AttackContext) -> void:
	var controller := _controller()
	if controller == null:
		return
	_waiting.face(_aim_from(_waiting, context))
	_waiting.mimic_attack(
		context, controller.get_attack_animation_prefix(), controller.get_attack_duration()
	)
	var attack := context.weapon.get_attack(context.action)
	if controller.is_aiming() or attack.phase_driven_animation:
		_posing = _waiting


func _pose_echo() -> void:
	var controller := _controller()
	if not is_instance_valid(_posing) or controller == null or not controller.busy:
		return
	_posing.mimic_pose(controller.get_attack_phase_name(), controller.get_attack_phase_progress())


func _aim_from(shade: EchoStepShade, source: AttackContext) -> Vector3:
	var aim := _focus_point(source) - shade.global_position
	aim.y = 0.0
	return source.direction if aim.is_zero_approx() else aim.normalized()


func _discard_waiting() -> void:
	_reserved = null
	if is_instance_valid(_waiting):
		_waiting.queue_free()
	_waiting = null


func _make_echo_context(
	shade: EchoStepShade, source: AttackContext, attack: AttackData
) -> AttackContext:
	var echo := AttackContext.new()
	echo.actor = shade
	echo.team = source.team
	echo.action = source.action
	echo.attack_id = source.attack_id
	echo.weapon = source.weapon
	echo.weapon_category = source.weapon_category
	echo.delivery_type = source.delivery_type
	echo.origin = shade.global_position
	echo.range_units = source.range_units
	echo.hitbox_multiplier = source.hitbox_multiplier
	echo.projectile_speed_multiplier = source.projectile_speed_multiplier
	echo.projectile_count = source.projectile_count
	echo.combo_index = source.combo_index
	echo.combo_step = source.combo_step
	echo.active_seconds = source.active_seconds
	echo.knockback_multiplier = 0.0
	echo.damage_hp = _echo_damage(source, attack)

	echo.direction = _aim_from(shade, source)
	echo.target_position = _focus_point(source)
	echo.has_target = true
	echo.damage_prepared.connect(_on_echo_damage_prepared)
	return echo


## The weapon's own hit after forging. Other Charms' bonuses and criticals stay with Foxy.
func _echo_damage(source: AttackContext, attack: AttackData) -> float:
	var damage := attack.damage_hp
	if source.combo_step != null:
		damage *= source.combo_step.damage_multiplier
	if source.weapon.forge != null:
		damage = source.weapon.get_forged_damage(damage, attack)
	return damage * definition.get_param_float(DAMAGE_PARAM, DEFAULT_DAMAGE_MULTIPLIER)


## Where Foxy's own attack is heading.
func _focus_point(source: AttackContext) -> Vector3:
	var origin := actor.global_position
	var offset := Vector3.ZERO
	if source.has_target:
		offset = source.target_position - origin
		offset.y = 0.0
	var is_melee := source.delivery_type == AttackData.DeliveryType.MELEE
	var reach := source.range_units * (MELEE_FOCUS_RANGE_RATIO if is_melee else 1.0)
	if offset.is_zero_approx() or (is_melee and offset.length() > source.range_units):
		return origin + source.direction * reach
	if source.delivery_type == AttackData.DeliveryType.PROJECTILE:
		offset = offset.limit_length(source.range_units)
	return origin + offset


## Echo hits count as Foxy's for kills and aggro, but never as her attack: nothing here
## reaches the WeaponController, so no Charm, CP or on-hit effect can answer them.
func _on_echo_damage_prepared(damage: DamageContext, target: Node) -> void:
	damage.source = actor
	damage.tag = DamageContext.ECHO_TAG
	damage.grants_chaos = false
	damage.stagger_damage = 0.0
	var is_foe := target is EnemyBase or target is BossBase
	if (
		not is_foe
		and not target.is_in_group(&"enemy")
		and not target.is_in_group(&"training_dummy")
	):
		damage.amount_hp = 0.0


## Distance from Foxy's body origin down to her feet.
func _foot_drop() -> float:
	var collider := actor.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collider == null or not collider.shape is CapsuleShape3D:
		return 0.0
	var capsule := collider.shape as CapsuleShape3D
	var half_height := capsule.height * collider.global_basis.y.length() * 0.5
	return half_height - (collider.global_position.y - actor.global_position.y)


func _has_ground(at: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(
		at + Vector3.UP * GROUND_PROBE_UP_UNITS,
		at + Vector3.DOWN * GROUND_PROBE_DOWN_UNITS,
		CombatLayers.WORLD
	)
	return not actor.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _wait_seconds() -> float:
	return definition.get_param_float(WAIT_PARAM, DEFAULT_WAIT_SECONDS)


func _controller() -> WeaponController:
	if not is_instance_valid(actor):
		return null
	return actor.get("weapon_controller") as WeaponController
