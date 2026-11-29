class_name BoardQuestPool
extends Resource

const OFFER_COUNT := 2

@export var quests: Array[BoardQuest] = []
@export_group("Repair")
@export_range(1, 1000) var repair_gold := 100
@export var repair_item: BaseItem
@export_range(1, 99) var repair_item_count := 5


func find_quest(quest_id: StringName) -> BoardQuest:
	for quest in quests:
		if quest.quest_id == quest_id:
			return quest
	return null


func draw(excluded: BoardQuest = null) -> Array[BoardQuest]:
	var candidates: Array[BoardQuest] = quests.duplicate()
	candidates.erase(excluded)
	candidates.shuffle()
	return candidates.slice(0, OFFER_COUNT)
