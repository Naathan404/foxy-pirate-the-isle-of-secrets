class_name BoardQuest
extends Resource
## A repeatable posting made of one or more steps.

const TEXT := preload("res://ui/localization/game_text.gd")
@export var quest_id: StringName
@export var title: String
@export var steps: Array[BoardQuestStep] = []
## Overrides the category line, for postings written by an NPC.
@export var category: String
@export var illustration: Texture2D
@export_group("Availability")
@export var required_flags: Array[StringName] = []
## Rooms Foxy must have visited, on top of the rooms the steps name.
@export var required_rooms: PackedStringArray = []
@export_group("Reward")
@export_range(1, 1000) var gold := 25
@export var material: BaseItem
@export_range(1, 10) var material_count := 1


func is_available(session: Node) -> bool:
	for flag in required_flags:
		if not session.has_story_flag(flag):
			return false
	var rooms := Array(required_rooms)
	for step in steps:
		if not step.room.is_empty():
			rooms.append(step.room)
	return rooms.all(session.map_progress.has_visited)


func get_category_key() -> String:
	if not category.is_empty():
		return category
	if steps.size() > 1:
		return "BOARD_QUEST_LONG_CATEGORY"
	if steps[0].kind == BoardQuestStep.Kind.GATHER:
		return "BOARD_QUEST_GATHER_CATEGORY"
	return "BOARD_QUEST_HUNT_CATEGORY"


## Every step of a posting that has not been accepted yet, so its length is known up front.
func get_outline_text() -> String:
	if steps.size() == 1:
		return steps[0].get_text()
	var lines := PackedStringArray()
	for index in steps.size():
		lines.append("%d. %s" % [index + 1, steps[index].get_text()])
	return "\n".join(lines)


func get_reward_text() -> String:
	return TEXT.text("GAME_TEXT_0023") % [gold, material_count, TEXT.text(material.display_name)]


func get_illustration() -> Texture2D:
	if illustration != null:
		return illustration
	var step := steps[0]
	if step.item != null:
		return step.item.icon
	return step.enemies[0].portrait
