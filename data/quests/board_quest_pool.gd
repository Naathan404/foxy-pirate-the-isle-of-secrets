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


## `is_available` filters postings by the player's progress; an invalid Callable allows all.
func draw(excluded: BoardQuest = null, is_available := Callable()) -> Array[BoardQuest]:
	var candidates: Array[BoardQuest] = quests.duplicate()
	candidates.erase(excluded)
	if is_available.is_valid():
		candidates = candidates.filter(is_available)
	candidates.shuffle()
	return candidates.slice(0, OFFER_COUNT)
