class_name MistyMonsters
extends RefCounted
## What still has to be beaten in the current Misty room.

const MUSHROOM_BROOD := preload("res://gameplay/enemies/mushroom/mushroom_brood.gd")


static func find_living(tree: SceneTree) -> Array[EnemyBase]:
	var found: Array[EnemyBase] = []
	for node: Node in tree.get_nodes_in_group(MistyRhythmZone.ENEMY_GROUP):
		var enemy := node as EnemyBase
		if enemy != null and not enemy.dead and not enemy.is_queued_for_deletion():
			found.append(enemy)
	return found


## Mushroom eggs and the spores that carry them count too.
static func are_left(tree: SceneTree) -> bool:
	return not find_living(tree).is_empty() or MUSHROOM_BROOD.has_live_brood(tree)


## No monster around, and none about to rise: a raid not yet won still counts as danger.
static func is_room_quiet(tree: SceneTree) -> bool:
	var room := tree.current_scene as BaseRoom
	if room == null or room.are_exits_locked() or are_left(tree):
		return false
	for node: Node in room.find_children("*", "RaidStage", true, false):
		if not (node as RaidStage).is_cleared():
			return false
	return true
