# gdlint: disable=max-public-methods
class_name CharmRegistry
extends Node
## Catalog, ownership và runtime lifecycle của Charm.

signal charm_registered(charm_id: StringName)
signal charm_unregistered(charm_id: StringName)
signal charm_owned(charm_id: StringName)
signal charm_ownership_removed(charm_id: StringName)
signal charm_equipped(charm_id: StringName, socket_id: int)
signal charm_unequipped(charm_id: StringName, socket_id: int)

const CHARM_AUDIO := preload("res://gameplay/charms/base/charm_audio.gd")

@export var definitions: Array[CharmData] = []

## True while a save or rollback is put back, so listeners can tell it from a new find.
var is_restoring := false

var _sounds := CHARM_AUDIO.new()
var _catalog: Dictionary[StringName, CharmData] = {}
var _owned_ids: Dictionary[StringName, bool] = {}
## Owned Charms the player has not looked at yet, oldest first.
var _new_ids: Dictionary[StringName, bool] = {}
var _equipped: Dictionary[int, CharmRuntime] = {}


func _ready() -> void:
	for definition: CharmData in definitions:
		if not register_definition(definition):
			push_error("CharmRegistry: failed to register a Charm definition")


func _physics_process(delta: float) -> void:
	advance(delta)


func register_definition(definition: CharmData) -> bool:
	if definition == null or CharmValidator.validate_data(definition).size() > 0:
		return false
	if _catalog.has(definition.charm_id):
		return false
	_catalog[definition.charm_id] = definition
	charm_registered.emit(definition.charm_id)
	return true


func unregister_definition(charm_id: StringName) -> bool:
	if not _catalog.has(charm_id) or _is_equipped(charm_id):
		return false
	_catalog.erase(charm_id)
	_owned_ids.erase(charm_id)
	_new_ids.erase(charm_id)
	charm_unregistered.emit(charm_id)
	return true


func get_definition(charm_id: StringName) -> CharmData:
	return _catalog.get(charm_id) as CharmData


func get_registered_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for charm_id: StringName in _catalog.keys():
		ids.append(charm_id)
	return ids


func validate_catalog() -> PackedStringArray:
	return CharmValidator.validate_catalog(definitions)


func set_owned(charm_id: StringName, owned: bool) -> bool:
	if not _catalog.has(charm_id):
		return false
	var definition := get_definition(charm_id)
	if definition == null or not definition.is_playable():
		return false
	if owned:
		if _owned_ids.has(charm_id):
			return true
		_add_owned(charm_id)
		return true
	_new_ids.erase(charm_id)
	if not _owned_ids.erase(charm_id):
		return false
	if _is_equipped(charm_id):
		unequip_charm(charm_id)
	charm_ownership_removed.emit(charm_id)
	return true


## Makes ownership match `owned_ids` exactly, e.g. when carrying progress into a new scene.
## Debug builds keep prototype Charms that could only have been granted by debug tools.
func restore_owned_ids(owned_ids: Array[StringName]) -> void:
	is_restoring = true
	for charm_id: StringName in get_registered_ids():
		var owned := owned_ids.has(charm_id)
		if OS.is_debug_build():
			_debug_set_owned(charm_id, owned)
		else:
			set_owned(charm_id, owned)
	is_restoring = false


func is_owned(charm_id: StringName) -> bool:
	return _owned_ids.has(charm_id)


func get_owned_ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for charm_id: StringName in _owned_ids:
		result.append(charm_id)
	result.sort()
	return result


func is_new(charm_id: StringName) -> bool:
	return _new_ids.has(charm_id)


func get_new_ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for charm_id: StringName in _new_ids:
		result.append(charm_id)
	return result


func mark_seen(charm_id: StringName) -> void:
	_new_ids.erase(charm_id)


## Puts back the unseen marks of a save or a previous scene; unowned IDs are ignored.
func restore_new_ids(new_ids: Array[StringName]) -> void:
	_new_ids.clear()
	for charm_id: StringName in new_ids:
		if is_owned(charm_id):
			_new_ids[charm_id] = true


func equip_charm(charm_id: StringName, socket_id: int, owner_actor: Node3D) -> bool:
	if not is_owned(charm_id):
		return false
	var definition := get_definition(charm_id)
	if definition == null or not definition.is_playable():
		return false
	return _equip_charm_runtime(charm_id, socket_id, owner_actor)


func _debug_equip_charm(charm_id: StringName, socket_id: int, owner_actor: Node3D) -> bool:
	if not OS.is_debug_build():
		return false
	return _equip_charm_runtime(charm_id, socket_id, owner_actor)


func _debug_set_owned(charm_id: StringName, owned: bool = true) -> bool:
	if not OS.is_debug_build() or not _catalog.has(charm_id):
		return false
	if owned:
		if _owned_ids.has(charm_id):
			return true
		_add_owned(charm_id)
		return true
	_new_ids.erase(charm_id)
	if not _owned_ids.erase(charm_id):
		return true
	if _is_equipped(charm_id):
		unequip_charm(charm_id)
	charm_ownership_removed.emit(charm_id)
	return true


func _add_owned(charm_id: StringName) -> void:
	_owned_ids[charm_id] = true
	if not is_restoring:
		_new_ids[charm_id] = true
	charm_owned.emit(charm_id)


func _equip_charm_runtime(charm_id: StringName, socket_id: int, owner_actor: Node3D) -> bool:
	if _equipped.has(socket_id):
		return false
	var definition := get_definition(charm_id)
	if definition == null or not is_instance_valid(owner_actor):
		return false
	var runtime := CharmRuntime.new()
	if not runtime.setup(definition, socket_id):
		return false
	var effect := _instantiate_effect(definition)
	if effect == null or not effect.setup(owner_actor, definition, runtime):
		if is_instance_valid(effect):
			effect.free()
		return false
	add_child(effect)
	runtime.effect = effect
	runtime.equipped = true
	_equipped[socket_id] = runtime
	effect.on_equipped()
	_sounds.listen(runtime, owner_actor)
	charm_equipped.emit(charm_id, socket_id)
	return true


func unequip_socket(socket_id: int) -> bool:
	var runtime := _equipped.get(socket_id) as CharmRuntime
	if runtime == null:
		return false
	if is_instance_valid(runtime.effect):
		runtime.effect.on_unequipped()
		runtime.effect.queue_free()
	runtime.equipped = false
	_equipped.erase(socket_id)
	charm_unequipped.emit(runtime.definition.charm_id, socket_id)
	return true


func unequip_charm(charm_id: StringName) -> bool:
	for socket_id: int in _equipped.keys():
		var runtime := _equipped[socket_id] as CharmRuntime
		if (
			runtime != null
			and runtime.definition != null
			and runtime.definition.charm_id == charm_id
		):
			return unequip_socket(socket_id)
	return false


func get_equipped(socket_id: int) -> CharmRuntime:
	return _equipped.get(socket_id) as CharmRuntime


func activate_socket(socket_id: int, context: CharmActivationContext) -> bool:
	return _activate_runtime(get_equipped(socket_id), context)


func input_pressed(socket_id: int, context: CharmActivationContext) -> bool:
	var runtime := get_equipped(socket_id)
	if runtime != null and runtime.can_receive_input() and runtime.effect.activates_on_release():
		if not _can_activate_runtime(runtime, context):
			return false
		return runtime.effect.on_input_pressed(context)
	return _activate_runtime(runtime, context)


func _can_activate_runtime(runtime: CharmRuntime, context: CharmActivationContext) -> bool:
	if runtime == null or context == null or not runtime.can_receive_input():
		return false
	if context.actor is Player and (context.actor as Player).is_charm_casting():
		return false
	if runtime.cooldown_remaining > 0.0 and not runtime.effect.can_bypass_cooldown(context):
		_reject(runtime, CharmRuntime.REJECTED_COOLDOWN)
		return false
	if runtime.effect.get_cooldown_policy() == &"on_activate" and not runtime.can_activate():
		return false
	if not runtime.effect.can_activate(context):
		return false
	var cost := maxf(0.0, runtime.effect.get_activation_cost(context))
	if cost > 0.0 and not _can_consume_resource(context.actor, cost):
		_reject(runtime, CharmRuntime.REJECTED_COST)
		var stamina := context.actor.get("stamina") as StaminaComponent
		if is_instance_valid(stamina):
			stamina.report_shortage()
		return false
	return true


func _activate_runtime(runtime: CharmRuntime, context: CharmActivationContext) -> bool:
	if not _can_activate_runtime(runtime, context):
		return false
	var cost := maxf(0.0, runtime.effect.get_activation_cost(context))
	runtime.effect.begin_cast()
	if not runtime.effect.activate(context):
		return false
	if cost > 0.0 and not _consume_resource(context.actor, cost):
		runtime.effect.cancel_active()
		return false
	if runtime.effect.get_cooldown_policy() == &"on_activate":
		runtime.start_cooldown()
	if runtime.definition.is_active():
		runtime.activated.emit()
	return true


## Tells the HUD why an Active Charm press did nothing; passives have nothing to cast.
func _reject(runtime: CharmRuntime, reason: StringName) -> void:
	if runtime.definition.is_active():
		runtime.activation_rejected.emit(reason)


func input_held(socket_id: int, context: CharmActivationContext, delta: float) -> bool:
	var runtime := get_equipped(socket_id)
	if runtime == null or context == null or not runtime.can_receive_input():
		return false
	return runtime.effect.on_input_held(context, maxf(0.0, delta))


func input_released(socket_id: int, context: CharmActivationContext) -> bool:
	var runtime := get_equipped(socket_id)
	if runtime == null or context == null or not runtime.can_receive_input():
		return false
	var ready := runtime.effect.on_input_released(context)
	if runtime.effect.activates_on_release() and ready:
		return _activate_runtime(runtime, context)
	return ready


func input_cancelled() -> void:
	for runtime: CharmRuntime in _get_equipped_runtime_snapshot():
		if _is_runtime_still_equipped(runtime):
			runtime.effect.on_input_cancelled()


func advance(delta: float) -> void:
	for runtime: CharmRuntime in _get_equipped_runtime_snapshot():
		if _is_runtime_still_equipped(runtime):
			runtime.advance(delta)


func modify_outgoing_damage(amount_hp: float, damage: DamageContext) -> float:
	var modified_amount := amount_hp
	if damage != null and damage.has_proc_result(&"__outgoing_pipeline_complete"):
		return modified_amount
	# Forge/attack-level modifiers đã được chốt trước; per-hit Charm stack theo Q -> Space -> E.
	for runtime: CharmRuntime in _get_equipped_runtime_snapshot():
		if _is_runtime_still_equipped(runtime):
			modified_amount = runtime.effect.modify_outgoing_damage(modified_amount, damage)
	if damage != null:
		damage.record_proc(&"__outgoing_pipeline_complete", true, &"pipeline")
	return maxf(0.0, modified_amount)


func modify_attack_damage(amount_hp: float, attack: AttackContext) -> float:
	var modified_amount := amount_hp
	for runtime: CharmRuntime in _get_equipped_runtime_snapshot():
		if _is_runtime_still_equipped(runtime):
			modified_amount = runtime.effect.modify_attack_damage(modified_amount, attack)
	return maxf(0.0, modified_amount)


func modify_incoming_damage(amount_hp: float, damage: DamageContext) -> float:
	var modified_amount := amount_hp
	for runtime: CharmRuntime in _get_equipped_runtime_snapshot():
		if _is_runtime_still_equipped(runtime):
			modified_amount = runtime.effect.modify_incoming_damage(modified_amount, damage)
	return maxf(0.0, modified_amount)


func modify_stats(stats: Dictionary[StringName, float]) -> void:
	for runtime: CharmRuntime in _get_equipped_runtime_snapshot():
		if _is_runtime_still_equipped(runtime):
			runtime.effect.modify_stats(stats)


func modify_material_drop_quantity(quantity: int) -> int:
	for runtime: CharmRuntime in _get_equipped_runtime_snapshot():
		if _is_runtime_still_equipped(runtime):
			quantity = runtime.effect.modify_material_drop_quantity(quantity)
	return quantity


## Resolve at death so each enemy keeps its own bonus when several drops spawn together.
func reward_enemy_defeat() -> float:
	var multiplier := 1.0
	for runtime: CharmRuntime in _get_equipped_runtime_snapshot():
		if _is_runtime_still_equipped(runtime):
			multiplier = runtime.effect.modify_enemy_gold_multiplier(multiplier)
	return multiplier


func dispatch_event(event_name: StringName, payload: Array) -> void:
	# Snapshot theo thứ tự socket; callback có thể unequip Charm khác giữa event.
	for runtime: CharmRuntime in _get_equipped_runtime_snapshot():
		if not _is_runtime_still_equipped(runtime):
			continue
		match event_name:
			&"damage_dealt":
				if payload.size() >= 3:
					runtime.effect.on_damage_dealt(payload[0], payload[1], payload[2])
			&"damage_received":
				if payload.size() >= 2:
					runtime.effect.on_damage_received(payload[0], payload[1])
			&"target_defeated":
				if payload.size() >= 2:
					runtime.effect.on_target_defeated(payload[0], payload[1])
			&"dash_started":
				runtime.effect.on_dash_started()
			&"dash_finished":
				if payload.size() >= 1:
					runtime.effect.on_dash_finished(payload[0])
			&"actor_died":
				runtime.effect.on_actor_died()


func reset_active_cooldowns() -> void:
	for runtime: CharmRuntime in _get_equipped_runtime_snapshot():
		if (
			_is_runtime_still_equipped(runtime)
			and runtime.definition != null
			and runtime.definition.is_active()
		):
			runtime.reset_cooldown()


func _can_consume_resource(actor: Node3D, amount: float) -> bool:
	if not is_instance_valid(actor) or amount <= 0.0:
		return true
	var stamina := actor.get("stamina") as StaminaComponent
	return is_instance_valid(stamina) and stamina.can_consume(amount)


func _consume_resource(actor: Node3D, amount: float) -> bool:
	if not is_instance_valid(actor) or amount <= 0.0:
		return true
	var stamina := actor.get("stamina") as StaminaComponent
	return is_instance_valid(stamina) and stamina.try_consume(amount)


func _instantiate_effect(definition: CharmData) -> CharmEffect:
	if definition.effect_scene == null:
		return CharmEffect.new()
	var node := definition.effect_scene.instantiate()
	var effect := node as CharmEffect
	if effect == null:
		node.free()
		return null
	return effect


func _is_equipped(charm_id: StringName) -> bool:
	for runtime: CharmRuntime in _equipped.values():
		if (
			runtime != null
			and runtime.definition != null
			and runtime.definition.charm_id == charm_id
		):
			return true
	return false


func _get_equipped_runtime_snapshot() -> Array[CharmRuntime]:
	var result: Array[CharmRuntime] = []
	var socket_ids: Array = _equipped.keys()
	socket_ids.sort()
	for socket_id: int in socket_ids:
		var runtime := _equipped.get(socket_id) as CharmRuntime
		if runtime != null:
			result.append(runtime)
	return result


func _is_runtime_still_equipped(runtime: CharmRuntime) -> bool:
	return (
		runtime != null
		and runtime.equipped
		and _equipped.get(runtime.socket_id) == runtime
		and is_instance_valid(runtime.effect)
	)
