class_name BoardQuestProgressDisplay
extends VBoxContainer
## Read-only objective tally shared by the Quest Board and the Voyage Log.

const TEXT := preload("res://ui/localization/game_text.gd")

@onready var _status: Label = %Status
@onready var _count: Label = %Count
@onready var _bar: ProgressBar = %Bar


func refresh(board: QuestBoardProgress, inventory: Inventory) -> void:
	var step := board.get_current_step()
	var shown := board.get_shown_count(inventory)
	_status.text = TEXT.text("GAME_TEXT_0678" if board.is_complete() else "GAME_TEXT_0436")
	if board.active.steps.size() > 1 and not board.is_complete():
		_status.text = (
			TEXT.text("BOARD_QUEST_STEP") % [board.step_index + 1, board.active.steps.size()]
		)
	_count.text = "%d / %d" % [shown, step.amount]
	_bar.max_value = step.amount
	_bar.value = shown
