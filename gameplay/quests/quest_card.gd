class_name QuestCard
extends PanelContainer

signal action_requested(quest: BoardQuest)

const TEXT := preload("res://ui/localization/game_text.gd")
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
	_title.text = TEXT.text("GAME_TEXT_0644")
	_description.text = TEXT.text("GAME_TEXT_0572")
	_reward.text = (
		TEXT.text("GAME_TEXT_0019")
		% [
			wallet.get_balance(),
			pool.repair_gold,
			inventory.count_item(pool.repair_item.item_id),
			pool.repair_item_count,
			TEXT.text(pool.repair_item.display_name),
		]
	)
	_progress.hide()
	_action.text = TEXT.text("GAME_TEXT_0656")
	_action.disabled = not board.can_repair(wallet, inventory)


func show_posting(quest: BoardQuest, board: QuestBoardProgress) -> void:
	_quest = quest
	_art.texture = quest.get_illustration()
	_title.text = TEXT.text(quest.title)
	_description.text = quest.get_objective_text()
	_reward.text = quest.get_reward_text()
	var accepted := board.active == quest
	_progress.visible = accepted
	_action.disabled = accepted and not board.is_complete()
	if accepted:
		_progress.max_value = quest.target_amount
		_progress.value = board.progress
		_description.text += "  (%d / %d)" % [board.progress, quest.target_amount]
		_action.text = (
			TEXT.text("GAME_TEXT_0225") if board.is_complete() else TEXT.text("GAME_TEXT_0436")
		)
	else:
		_action.text = TEXT.text("GAME_TEXT_0111")


func focus_action(fallback: Button) -> void:
	if _action.disabled:
		fallback.grab_focus()
	else:
		_action.grab_focus()
