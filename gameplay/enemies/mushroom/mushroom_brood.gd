extends RefCounted
## Checks for a surviving egg, hatchling or egg-bearing spore in the current room.


static func has_live_brood(tree: SceneTree) -> bool:
	for group: StringName in [MushroomEgg.EGG_GROUP, MushroomEgg.HATCHLING_GROUP]:
		for node: Node in tree.get_nodes_in_group(group):
			var enemy := node as EnemyBase
			if enemy != null and not enemy.dead and not enemy.is_queued_for_deletion():
				return true
	for node: Node in tree.get_nodes_in_group(MushroomGreatSpore.GREAT_SPORE_GROUP):
		var spore := node as MushroomGreatSpore
		if (
			spore != null
			and spore.get_outcome() == MushroomGreatSpore.OutcomeKind.MUSHROOM_EGG
			and spore.get_flight_phase() != MushroomGreatSpore.FlightPhase.FADE
		):
			return true
	return false
