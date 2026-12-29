class_name LostSailor
extends LostSpirit
## One of the lost crew. The sailor drifts off to the skiff in room 11, where LastBoat shows them.

@export var member: LostCrew.Member


func _is_found() -> bool:
	return LostCrew.is_found(_session, member)


func _is_place_known() -> bool:
	return LostCrew.is_place_known(_session)


func _get_found_flag() -> StringName:
	return LostCrew.FOUND_FLAGS[member]


func _announce_found() -> void:
	if LostCrew.has_all(_session):
		_cue.announce("MISTY_CREW_ALL")
	else:
		var count := LostCrew.count_found(_session)
		_cue.announce("MISTY_CREW_PROGRESS", [count, LostCrew.FOUND_FLAGS.size()])
