extends ProcCharmEffect


func modify_stats(stats: Dictionary[StringName, float]) -> void:
	stats[&"item_drop_multiplier"] = (
		stats.get(&"item_drop_multiplier", 1.0) * definition.get_param_float(&"drop_multiplier")
	)


func modify_material_drop_quantity(quantity: int) -> int:
	if not _roll_proc():
		return quantity
	runtime.proc_triggered.emit("CHARM_FORTUNE_LEAF_PROC", Color.SPRING_GREEN)
	return quantity * 2
