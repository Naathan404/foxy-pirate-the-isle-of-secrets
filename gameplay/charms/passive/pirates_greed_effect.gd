extends CharmEffect

var _remaining_seconds := 0.0


func _physics_process(delta: float) -> void:
	if _remaining_seconds <= 0.0:
		return
	_remaining_seconds = maxf(0.0, _remaining_seconds - delta)
	if _remaining_seconds <= 0.0:
		runtime.counter = 0


func on_equipped() -> void:
	runtime.counter = 0


func modify_enemy_gold_multiplier(multiplier: float) -> float:
	_remaining_seconds = definition.get_param_float(&"chain_seconds")
	runtime.counter = mini(runtime.counter + 1, definition.get_param_int(&"max_stacks"))
	return multiplier * (1.0 + runtime.counter * definition.get_param_float(&"gold_per_stack"))


func cancel_active() -> void:
	_remaining_seconds = 0.0
	runtime.counter = 0
