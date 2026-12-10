class_name QuestCard
extends Control
## Details and available action for the selected board posting or restoration.

signal action_requested

const TEXT := preload("res://ui/localization/game_text.gd")
const BOARD_PROGRESS_SCRIPT := preload("res://gameplay/quests/board_quest_progress_display.gd")

@onready var _audio := get_node("/root/AudioManager")
@onready var _art: TextureRect = %Illustration
@onready var _title: Label = %Name
@onready var _category: Label = %Category
@onready var _description: Label = %Objective
@onready var _reward_heading: Label = %RewardHeading
@onready var _reward: Label = %Reward
@onready var _progress: BOARD_PROGRESS_SCRIPT = %Progress
@onready var _feedback: Label = %Feedback
@onready var _action: Button = %Action


func _ready() -> void:
	_action.pressed.connect(_audio.play_menu_cue.bind(_audio.MenuCue.CONFIRM))
	_action.pressed.connect(action_requested.emit)
	_audio.bind_menu_focus(_action)
	_audio.bind_blocked_press(_action)
	InventoryHoverFeedback.attach(_action)


func show_repair(board: QuestBoardProgress, wallet: GoldWallet, inventory: Inventory) -> void:
	var pool := board.POOL
	_art.texture = pool.repair_item.icon
	_title.text = TEXT.text("GAME_TEXT_0644")
	_category.text = TEXT.text("BOARD_QUEST_REPAIR_CATEGORY")
	_description.text = TEXT.text("GAME_TEXT_0572")
	_reward_heading.text = TEXT.text("BOARD_QUEST_REPAIR_COST")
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
	_action.show()
	_action.text = TEXT.text("GAME_TEXT_0656")
	_action.disabled = not board.can_repair(wallet, inventory)


func show_posting(quest: BoardQuest, board: QuestBoardProgress) -> void:
	_art.texture = quest.get_illustration()
	_title.text = TEXT.text(quest.title)
	_category.text = TEXT.text(
		"BOARD_QUEST_GATHER_CATEGORY" if quest.gather_item != null else "BOARD_QUEST_HUNT_CATEGORY"
	)
	_description.text = quest.get_objective_text()
	_reward_heading.text = TEXT.text("Reward")
	_reward.text = quest.get_reward_text()
	var accepted := quest == board.active
	_progress.visible = accepted
	if accepted:
		_progress.refresh(board)

	_action.visible = not accepted or board.is_complete()
	_action.disabled = false
	_action.text = TEXT.text("GAME_TEXT_0225" if accepted else "GAME_TEXT_0111")


func show_feedback(message: String) -> void:
	_feedback.text = message
	_feedback.visible = not message.is_empty()


func get_focus_target(fallback: Button) -> Button:
	if _action.visible and not _action.disabled:
		return _action
	return fallback
