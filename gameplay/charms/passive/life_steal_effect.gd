class_name LifeStealEffect
extends CharmEffect
## Mỗi hit normal attack hợp lệ thứ 12 hồi HP sau khi damage thực sự được áp dụng.


func setup(owner_actor: Node3D, charm_definition: CharmData, charm_runtime: CharmRuntime) -> bool:
	if not super.setup(owner_actor, charm_definition, charm_runtime):
		return false
	return is_instance_valid(_get_health_component()) and definition.get_param_float(&"heal_hp") > 0


func on_equipped() -> void:
	runtime.counter = 0


func on_damage_dealt(damage: DamageContext, _target: Node, applied_hp: float) -> void:
	if damage == null or applied_hp <= 0.0 or runtime.cooldown_remaining > 0.0:
		return
	if damage.source != actor or not damage.is_normal_attack():
		return
	if runtime.counter + 1 < definition.get_param_int(&"hit_threshold"):
		runtime.counter += 1
		return
	runtime.counter = 0
	runtime.start_cooldown()
	var healed := _get_health_component().heal(definition.get_param_float(&"heal_hp"))
	if healed > 0.0:
		var amount := str(int(healed)) if healed == roundf(healed) else String.num(healed, 2)
		runtime.proc_triggered.emit("+%s HP" % amount, Color(0.4, 1.0, 0.55))
		CharmBlastVfx.burst(
			actor.get_parent(),
			actor.global_position,
			CharmBlastVfx.Kind.SPARK,
			1.0,
			Color(0.4, 1.0, 0.55)
		)


func cancel_active() -> void:
	runtime.counter = 0


func _get_health_component() -> HealthComponent:
	return actor.get("hp") as HealthComponent if is_instance_valid(actor) else null
