class_name EliteBarrelIdle
extends BarrelIdle


## Both normal and charged turns wait for a target and respect the post-attack cooldown.
func _update(delta: float) -> void:
	enemy._set_horizontal_velocity(Vector3.ZERO)
	var barrel := enemy as EliteBarrel
	if barrel == null:
		return
	barrel.update_slam_cooldown(delta)
	var volley_ready := barrel.update_attack_cooldown(delta)
	# Melee pressure still respects the punish window after a volley.
	if not volley_ready:
		return
	if barrel.wants_to_slam():
		request_state(&"slam")
		return
	if not barrel.can_trigger_attack():
		return
	if barrel.should_aim_at_target() and enemy.has_target():
		barrel.aim_at_target()
	request_state(&"scattershot")
