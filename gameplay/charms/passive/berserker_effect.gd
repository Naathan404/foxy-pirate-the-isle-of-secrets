extends CharmEffect

var _decay_remaining := 0.0


func _physics_process(delta: float) -> void:
	if runtime.counter <= 0:
		return
	_decay_remaining -= delta
	while runtime.counter > 0 and _decay_remaining <= 0.0:
		runtime.counter -= 1
		_decay_remaining += definition.get_param_float(&"decay_interval_seconds")


func on_equipped() -> void:
	runtime.counter = 0


func on_damage_dealt(damage: DamageContext, target: Node, applied_hp: float) -> void:
	if (
		damage == null
		or damage.source != actor
		or not damage.is_normal_attack()
		or applied_hp <= 0
		or not is_instance_valid(target)
		or not (target is EnemyBase or target is BossBase or target is TrainingDummy)
	):
		return
	runtime.counter = mini(runtime.counter + 1, definition.get_param_int(&"max_stacks"))
	_decay_remaining = definition.get_param_float(&"decay_interval_seconds")
	_decay_remaining += definition.get_param_float(&"decay_delay_seconds")


func on_dash_started() -> void:
	runtime.counter = maxi(0, runtime.counter - definition.get_param_int(&"dash_stack_cost"))


func modify_stats(stats: Dictionary[StringName, float]) -> void:
	var key := CharmConstants.ATTACK_SPEED_MULTIPLIER
	var bonus := runtime.counter * definition.get_param_float(&"attack_speed_per_stack")
	stats[key] = stats.get(key, 1.0) * (1.0 + bonus)


func cancel_active() -> void:
	_decay_remaining = 0.0
	runtime.counter = 0
