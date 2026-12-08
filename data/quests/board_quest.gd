class_name BoardQuest
extends Resource
## A repeatable posting. Gather objectives count fresh pickups, even if later sold.

const TEXT := preload("res://ui/localization/game_text.gd")
@export var quest_id: StringName
@export var title: String
@export var objective: String
@export_range(1, 100) var target_amount := 1
@export var illustration: Texture2D
## Assign a material for gathering, or leave empty for a hunt.
@export var gather_item: BaseItem
## For hunts, an empty list accepts any enemy, including enemies without a journal entry.
@export var enemies: Array[MonsterNote] = []
@export_group("Reward")
@export_range(1, 1000) var gold := 25
@export var material: BaseItem
@export_range(1, 10) var material_count := 1


func get_objective_text() -> String:
	return tr(objective).format({"count": target_amount})


func get_reward_text() -> String:
	return TEXT.text("GAME_TEXT_0023") % [gold, material_count, TEXT.text(material.display_name)]


func get_illustration() -> Texture2D:
	if gather_item != null:
		return gather_item.icon
	if not enemies.is_empty():
		return enemies[0].portrait
	return illustration
