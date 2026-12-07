extends CharmEffect

const TEXT := preload("res://ui/localization/game_text.gd")

var _health: HealthComponent
var _stamina: StaminaComponent
var _remaining_seconds := 0.0


func _physics_process(delta: float) -> void:
	if _remaining_seconds <= 0.0:
		return
	_remaining_seconds = maxf(0.0, _remaining_seconds - delta)
	if _remaining_seconds <= 0.0:
		runtime.counter = 0


func setup(owner_actor: Node3D, charm_definition: CharmData, charm_runtime: CharmRuntime) -> bool:
	if not super.setup(owner_actor, charm_definition, charm_runtime):
		return false
	_health = actor.get("hp") as HealthComponent
	_stamina = actor.get("stamina") as StaminaComponent
	return is_instance_valid(_health) and is_instance_valid(_stamina)


func on_equipped() -> void:
	runtime.counter = 0
	_health.damaged.connect(_on_health_damaged)


func on_unequipped() -> void:
	if is_instance_valid(_health):
		_health.damaged.disconnect(_on_health_damaged)
	super.on_unequipped()


func modify_outgoing_damage(amount_hp: float, damage: DamageContext) -> float:
	if (
		amount_hp <= 0.0
		or not _is_normal_hit(damage)
		or runtime.counter < definition.get_param_int(&"max_focus")
	):
		return amount_hp
	var multiplier := definition.get_param_float(&"damage_multiplier")
	damage.record_proc(definition.charm_id, true, &"focus", multiplier)
	return amount_hp * multiplier


func on_damage_dealt(damage: DamageContext, _target: Node, applied_hp: float) -> void:
	if applied_hp <= 0.0 or not _is_normal_hit(damage):
		return
	if damage.has_proc_result(definition.charm_id):
		cancel_active()
		_stamina.restore(definition.get_param_float(&"restore_sp"))
		runtime.proc_triggered.emit(TEXT.text("CHARM_FLAWLESS_PROWESS_PROC"), CharmVfx.TIDE)
	elif _health.current_hp > _health.get_max_hp() * definition.get_param_float(&"hp_fraction"):
		runtime.counter = mini(runtime.counter + 1, definition.get_param_int(&"max_focus"))
		_remaining_seconds = definition.get_param_float(&"focus_seconds")


func cancel_active() -> void:
	_remaining_seconds = 0.0
	runtime.counter = 0


func _is_normal_hit(damage: DamageContext) -> bool:
	return damage != null and damage.source == actor and damage.is_normal_attack()


func _on_health_damaged(_applied_hp: float) -> void:
	cancel_active()
