class_name QuestCondition
extends Resource
## One testable fact about the run, or a combination of facts. Quests derive their progress
## from state the game already keeps, so a save needs nothing beyond its story flags.

enum Kind {
	## Every story flag in `ids` is set.
	FLAGS,
	## Any room scene in `ids` has been entered.
	VISITED,
	## The boss encounter `ids[0]` is defeated.
	BOSS_DEFEATED,
	## Foxy owns the Charm `ids[0]`.
	CHARM_OWNED,
	## Foxy holds the blueprint of a weapon not yet owned.
	BLUEPRINT_WAITING,
	## Foxy has met Silas.
	MET_SILAS,
	## The chest at room path `ids[1]` of room scene `ids[0]` has been opened.
	CHEST_OPENED,
	ALL,
	ANY,
	NOT,
	## The quest `ids[0]` has been revealed (or already finished).
	QUEST_SEEN,
	## The quest `ids[0]` is finished.
	QUEST_DONE,
	## Foxy carries at least `ids[1]` of the item `ids[0]`.
	ITEM_CARRIED,
}

@export var kind: Kind = Kind.FLAGS
@export var ids: Array[String] = []
## QuestCondition resources for ALL, ANY and NOT (which negates its first child).
## A self-typed default array retains its owning script in Godot 4.7.2.
@export var children: Array[Resource] = []


## `session` is GameManager; `merchant` is Silas's progress store.
func is_met(session: Node, merchant: SilasProgressStore) -> bool:
	match kind:
		Kind.FLAGS:
			return (
				not ids.is_empty()
				and ids.all(func(id: String) -> bool: return session.has_story_flag(StringName(id)))
			)
		Kind.VISITED:
			return ids.any(
				func(path: String) -> bool: return session.map_progress.has_visited(path)
			)
		Kind.BOSS_DEFEATED:
			var state: Dictionary = session.boss_encounters.get(StringName(ids[0]), {})
			return bool(state.get("defeated", false))
		Kind.CHARM_OWNED:
			var player := session.player as Player
			return (
				is_instance_valid(player)
				and is_instance_valid(player.charm_registry)
				and player.charm_registry.is_owned(StringName(ids[0]))
			)
		Kind.BLUEPRINT_WAITING:
			return _has_waiting_blueprint(session.player as Player)
		Kind.MET_SILAS:
			return merchant != null and merchant.has_met_silas()
		Kind.CHEST_OPENED:
			return session.room_states.is_permanent(ids[0], ids[1])
		Kind.ITEM_CARRIED:
			return _is_carrying(session.player as Player)
	return _is_combination_met(session, merchant)


## The kinds built on other conditions or on other quests.
func _is_combination_met(session: Node, merchant: SilasProgressStore) -> bool:
	match kind:
		Kind.ALL:
			return children.all(
				func(child: QuestCondition) -> bool: return child.is_met(session, merchant)
			)
		Kind.ANY:
			return children.any(
				func(child: QuestCondition) -> bool: return child.is_met(session, merchant)
			)
		Kind.NOT:
			return not children.is_empty() and not children[0].is_met(session, merchant)
		Kind.QUEST_SEEN:
			var quests: Node = session.story_quests
			return quests.get_status_of(StringName(ids[0])) != quests.Status.HIDDEN
		Kind.QUEST_DONE:
			var quests: Node = session.story_quests
			return quests.get_status_of(StringName(ids[0])) == quests.Status.COMPLETED
	return false


func _is_carrying(player: Player) -> bool:
	if not is_instance_valid(player):
		return false
	var bag := player.get_node_or_null("Inventory") as Inventory
	return bag != null and bag.has_item(StringName(ids[0]), int(ids[1]))


func _has_waiting_blueprint(player: Player) -> bool:
	if not is_instance_valid(player) or not is_instance_valid(player.weapon_controller):
		return false
	var controller := player.weapon_controller
	for entry: WeaponCollectionEntry in controller.collection:
		if entry == null or entry.definition == null:
			continue
		var id := entry.definition.weapon_id
		if controller.is_blueprint_unlocked(id) and not controller.is_weapon_owned(id):
			return true
	return false
