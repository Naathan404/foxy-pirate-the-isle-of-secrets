extends DestructibleProp
## The passage is a destruction lesson: only confirmed player damage clears these logs.


func break_from_impact() -> void:
	# Scripted scenery clearing and heavy-body impacts must not complete this lesson.
	pass


func receive_damage(damage: DamageContext) -> float:
	if damage == null or damage.source_team != CombatTeams.PLAYER:
		return 0.0
	return super.receive_damage(damage)
