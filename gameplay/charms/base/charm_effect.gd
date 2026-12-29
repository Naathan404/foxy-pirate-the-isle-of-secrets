# gdlint: disable=max-public-methods
class_name CharmEffect
extends Node
## Hook contract cho hiệu ứng Active và Passive Charm.

## Last use number handed out; shared by every Charm so two uses never share one.
static var _last_cast_id: int = 0

var actor: Node3D
var definition: CharmData
var runtime: CharmRuntime
## Marks every hit of the current use, for rules that count uses rather than hits.
var cast_id: int = 0


## A use number no other Charm use has had.
static func next_cast_id() -> int:
	_last_cast_id += 1
	return _last_cast_id


func _exit_tree() -> void:
	cancel_active()
	_end_cast_lock()


func setup(owner_actor: Node3D, charm_definition: CharmData, charm_runtime: CharmRuntime) -> bool:
	if not is_instance_valid(owner_actor) or charm_definition == null or charm_runtime == null:
		return false
	actor = owner_actor
	definition = charm_definition
	runtime = charm_runtime
	return true


func on_equipped() -> void:
	pass


func on_unequipped() -> void:
	cancel_active()


func cancel_active() -> void:
	pass


func on_damage_dealt(_damage: DamageContext, _target: Node, _applied_hp: float) -> void:
	pass


func on_damage_received(_damage: DamageContext, _applied_hp: float) -> void:
	pass


func on_target_defeated(_target: Node, _damage: DamageContext) -> void:
	pass


func on_actor_died() -> void:
	cancel_active()
	if definition.is_passive() and runtime.cooldown_remaining > 0.0:
		runtime.reset_cooldown()


func on_dash_started() -> void:
	pass


func on_dash_finished(_interrupted: bool) -> void:
	pass


func modify_outgoing_damage(amount_hp: float, _damage: DamageContext) -> float:
	return amount_hp


func modify_attack_damage(amount_hp: float, _attack: AttackContext) -> float:
	return amount_hp


func modify_incoming_damage(amount_hp: float, _damage: DamageContext) -> float:
	return amount_hp


func modify_stats(_stats: Dictionary[StringName, float]) -> void:
	pass


func modify_material_drop_quantity(quantity: int) -> int:
	return quantity


func modify_enemy_gold_multiplier(multiplier: float) -> float:
	return multiplier


## The registry calls this right before `activate`: hits from here on belong to a new use.
func begin_cast() -> void:
	cast_id = next_cast_id()


func can_activate(_context: CharmActivationContext) -> bool:
	return definition != null and definition.is_active()


func activate(_context: CharmActivationContext) -> bool:
	return false


func activates_on_release() -> bool:
	return false


func on_input_pressed(_context: CharmActivationContext) -> bool:
	return false


func on_input_held(_context: CharmActivationContext, _delta: float) -> bool:
	return false


func on_input_released(_context: CharmActivationContext) -> bool:
	return false


func on_input_cancelled() -> void:
	if definition != null and definition.is_active():
		cancel_active()


func get_activation_cost(_context: CharmActivationContext) -> float:
	return definition.resource_cost if definition != null else 0.0


func get_cooldown_policy() -> StringName:
	return &"on_activate"


func _play_cast_animation(
	phase: StringName,
	direction: Vector3 = Vector3.ZERO,
	duration_seconds: float = 0.0,
	continue_only: bool = false
) -> void:
	if is_instance_valid(actor) and actor.has_method("play_charm_cast"):
		actor.call(
			"play_charm_cast",
			definition.charm_id,
			phase,
			direction,
			duration_seconds,
			continue_only
		)


func _get_base_damage() -> float:
	var controller := actor.get("weapon_controller") as WeaponController
	var base := 1.0
	if is_instance_valid(controller) and controller.equipped != null:
		var attack := controller.equipped.get_attack(&"normal")
		if attack != null:
			base = attack.damage_hp
	if actor is Player:
		var stats: Dictionary[StringName, float] = {}
		(actor as Player).charm_registry.modify_stats(stats)
		base *= stats.get(&"charm_damage_multiplier", 1.0)
	return base


func _damage_target(
	target: Node3D, amount: float, origin: Vector3, push: float = 0.0, tag: StringName = &""
) -> float:
	if not is_instance_valid(target) or not target.has_method("receive_damage"):
		return 0.0
	var damage := DamageContext.new()
	damage.source = actor
	damage.source_team = actor.get("team")
	damage.tag = definition.charm_id if tag.is_empty() else tag
	damage.charm_cast_id = _current_cast_id()
	damage.amount_hp = amount
	damage.base_amount_hp = amount
	damage.origin = origin
	damage.direction = origin.direction_to(target.global_position)
	damage.charm_push = push > 0.0
	damage.knockback_multiplier = push
	var gimmick := GimmickHurtBox.of(target) if target.is_in_group(GimmickHurtBox.GROUP) else null
	if gimmick != null:
		return gimmick.take_damage(damage)
	return target.call("receive_damage", damage)


## The use these hits belong to. Passive Charms never go through `begin_cast`, so each of
## their hits counts as a use of its own.
func _current_cast_id() -> int:
	return cast_id if cast_id != 0 else next_cast_id()


func _combat_target_candidates() -> Array[Node]:
	var tree := actor.get_tree()
	var candidates := tree.get_nodes_in_group(&"enemy")
	for dummy in tree.get_nodes_in_group(&"training_dummy"):
		if not dummy.is_in_group(&"enemy"):
			candidates.append(dummy)
	return candidates


func _targets_in_radius(
	center: Vector3, radius: float, additional_group: StringName = &""
) -> Array[Node3D]:
	var candidates := _combat_target_candidates()
	if not additional_group.is_empty():
		for candidate in actor.get_tree().get_nodes_in_group(additional_group):
			if not candidate.is_in_group(&"enemy") and not candidate.is_in_group(&"training_dummy"):
				candidates.append(candidate)
	var targets: Array[Node3D] = []
	var radius_squared := radius * radius
	for candidate in candidates:
		var target := candidate as Node3D
		if target != null and target.global_position.distance_squared_to(center) <= radius_squared:
			targets.append(target)
	return targets


func _begin_cast_lock() -> bool:
	return not actor is Player or (actor as Player).begin_charm_cast(self)


func _end_cast_lock() -> void:
	if is_instance_valid(actor) and actor is Player:
		(actor as Player).end_charm_cast(self)


func _stop_cast_animation() -> void:
	_end_cast_lock()
	if is_instance_valid(actor) and actor.has_method("cancel_charm_cast"):
		actor.call("cancel_charm_cast", definition.charm_id)


func can_bypass_cooldown(_context: CharmActivationContext) -> bool:
	return false
