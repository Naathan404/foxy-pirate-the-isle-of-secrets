class_name QuestCard
extends PanelContainer

signal action_requested(quest: BoardQuest)

var _quest: BoardQuest

@onready var _art: TextureRect = %Illustration
@onready var _title: Label = %Name
@onready var _description: Label = %Objective
@onready var _reward: Label = %Reward
@onready var _progress: ProgressBar = %Progress
@onready var _action: Button = %Action


func _ready() -> void:
	_action.pressed.connect(func() -> void: action_requested.emit(_quest))


func show_repair(board: QuestBoardProgress, wallet: GoldWallet, inventory: Inventory) -> void:
	var pool := board.POOL
	_quest = null
	_art.texture = pool.repair_item.icon
	_title.text = "Rebuild the board"
	_description.text = "Open treasure chests to find Cursed Stone."
	_reward.text = (
		"%d / %d gold   ·   %d / %d %s"
		% [
			wallet.get_balance(),
			pool.repair_gold,
			inventory.count_item(pool.repair_item.item_id),
			pool.repair_item_count,
			pool.repair_item.display_name,
		]
	)
	_progress.hide()
	_action.text = "Repair"
	_action.disabled = not board.can_repair(wallet, inventory)


func show_posting(quest: BoardQuest, board: QuestBoardProgress) -> void:
	_quest = quest
	_art.texture = quest.get_illustration()
	_title.text = quest.title
	_description.text = quest.get_objective_text()
	_reward.text = quest.get_reward_text()
	var accepted := board.active == quest
	_progress.visible = accepted
	_action.disabled = accepted and not board.is_complete()
	if accepted:
		_progress.max_value = quest.target_amount
		_progress.value = board.progress
		_description.text += "  (%d / %d)" % [board.progress, quest.target_amount]
		_action.text = "Claim reward" if board.is_complete() else "In progress"
	else:
		_action.text = "Accept quest"


func focus_action(fallback: Button) -> void:
	if _action.disabled:
		fallback.grab_focus()
	else:
		_action.grab_focus()
