class_name QuestCard
extends Control
## Details and available action for the selected board posting or restoration.

signal action_requested
signal abandon_requested

const TEXT := preload("res://ui/localization/game_text.gd")
const BOARD_PROGRESS_SCRIPT := preload("res://gameplay/quests/board_quest_progress_display.gd")
const OBJECTIVE_FONT_SIZE := 24
const OUTLINE_FONT_SIZE := 20

var _confirming_abandon := false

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
@onready var _abandon: Button = %Abandon


func _ready() -> void:
	_action.pressed.connect(_audio.play_menu_cue.bind(_audio.MenuCue.CONFIRM))
	_action.pressed.connect(action_requested.emit)
	_audio.bind_menu_focus(_action)
	_audio.bind_blocked_press(_action)
	InventoryHoverFeedback.attach(_action)
	_abandon.pressed.connect(_on_abandon_pressed)
	_audio.bind_menu_focus(_abandon)
	_abandon.focus_exited.connect(_reset_abandon)
	InventoryHoverFeedback.attach(_abandon)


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
	_description.add_theme_font_size_override(&"font_size", OBJECTIVE_FONT_SIZE)
	_progress.hide()
	_abandon.hide()
	_action.show()
	_action.text = TEXT.text("GAME_TEXT_0656")
	_action.disabled = not board.can_repair(wallet, inventory)


func show_posting(quest: BoardQuest, board: QuestBoardProgress, inventory: Inventory) -> void:
	var accepted := quest == board.active
	_art.texture = quest.get_illustration()
	_title.text = TEXT.text(quest.title)
	_category.text = TEXT.text(quest.get_category_key())
	_description.text = (
		board.get_current_step().get_text() if accepted else quest.get_outline_text()
	)
	var outline := not accepted and quest.steps.size() > 1
	_description.add_theme_font_size_override(
		&"font_size", OUTLINE_FONT_SIZE if outline else OBJECTIVE_FONT_SIZE
	)
	_reward_heading.text = TEXT.text("Reward")
	_reward.text = quest.get_reward_text()
	_progress.visible = accepted
	_reset_abandon()
	_abandon.visible = accepted and not board.is_complete()
	_action.visible = not accepted
	_action.disabled = false
	_action.text = TEXT.text("GAME_TEXT_0111")
	if not accepted:
		return
	_progress.refresh(board, inventory)
	if board.is_complete():
		_action.show()
		_action.text = TEXT.text("GAME_TEXT_0225")
	elif board.get_current_step().kind == BoardQuestStep.Kind.DELIVER:
		_action.show()
		_action.text = TEXT.text("BOARD_QUEST_HAND_IN")
		_action.disabled = not board.can_hand_in(inventory)


func show_feedback(message: String) -> void:
	_feedback.text = message
	_feedback.visible = not message.is_empty()


func get_focus_target(fallback: Button) -> Button:
	if _action.visible and not _action.disabled:
		return _action
	if _abandon.visible:
		return _abandon
	return fallback


## Dropping a quest loses progress, so it takes a second press.
func _on_abandon_pressed() -> void:
	_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
	if _confirming_abandon:
		abandon_requested.emit()
		return
	_confirming_abandon = true
	_abandon.text = TEXT.text("BOARD_QUEST_ABANDON_CONFIRM")
	show_feedback(TEXT.text("BOARD_QUEST_ABANDON_WARNING"))


func _reset_abandon() -> void:
	if _confirming_abandon:
		show_feedback("")
	_confirming_abandon = false
	_abandon.text = TEXT.text("BOARD_QUEST_ABANDON")
