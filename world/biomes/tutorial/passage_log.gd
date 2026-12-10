extends DestructibleProp
## The passage is a destruction lesson: only confirmed player damage clears these logs.

## The player hit a log before its lesson started.
signal refused

## Stays true until Pico asks for the logs, so combat practice cannot skip that lesson.
var locked := true


func break_from_impact() -> void:
	# Scripted scenery clearing and heavy-body impacts must not complete this lesson.
	pass


func receive_damage(damage: DamageContext) -> float:
	if damage == null or damage.source_team != CombatTeams.PLAYER:
		return 0.0
	if locked:
		refused.emit()
		return 0.0
	return super.receive_damage(damage)
