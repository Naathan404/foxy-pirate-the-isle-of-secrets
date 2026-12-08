extends DestructibleProp
## Forest trees retain prop feedback but cannot be removed by attacks or impact skills.


func _apply_damage(amount_hp: float, _damage: DamageContext = null) -> float:
	# Impact skills bypass receive_damage(), so protect the shared damage entry point.
	if is_finite(amount_hp) and amount_hp > 0.0:
		_play_hit_feedback()
	return 0.0
