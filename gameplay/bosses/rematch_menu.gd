class_name RematchMenu
extends CanvasLayer
## The price of calling a beaten boss back, styled like the building repair menu. It only asks:
## the owner pauses the game, takes the materials and starts the fight.

signal fight_requested
signal close_requested

const TEXT := preload("res://ui/localization/game_text.gd")
const COST_ROW := preload("res://ui/shared/cost_row.gd")
const ROW_WIDTH_PIXELS := 300.0

@onready var _costs: GridContainer = %Costs
@onready var _rewards_note: Label = %RewardsNote
@onready var _fight: Button = %Fight
@onready var _back: Button = %Back


func _ready() -> void:
	_fight.pressed.connect(fight_requested.emit)
	_back.pressed.connect(close_requested.emit)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		close_requested.emit()


## `rewards_waiting` holds the fight back until the last chest has been emptied.
func present(cost: Dictionary[BaseItem, int], inventory: Inventory, rewards_waiting: bool) -> void:
	for row in _costs.get_children():
		_costs.remove_child(row)
		row.queue_free()
	var affordable := true
	for item: BaseItem in cost:
		var held := inventory.count_item(item.item_id)
		affordable = affordable and held >= cost[item]
		var row := COST_ROW.create(TEXT.text(item.display_name), held, cost[item], item.icon)
		row.custom_minimum_size.x = ROW_WIDTH_PIXELS
		_costs.add_child(row)
	_rewards_note.visible = rewards_waiting
	_fight.disabled = rewards_waiting or not affordable
	# Back holds the focus, so a repeated key press never spends the materials by accident.
	_back.grab_focus()
