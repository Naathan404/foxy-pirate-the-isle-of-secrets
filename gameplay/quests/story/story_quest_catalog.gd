class_name StoryQuestCatalog
extends Resource
## Every quest of the run, in the order lists show them.

@export var quests: Array[StoryQuest] = []


func find(id: StringName) -> StoryQuest:
	for quest: StoryQuest in quests:
		if quest.id == id:
			return quest
	return null
