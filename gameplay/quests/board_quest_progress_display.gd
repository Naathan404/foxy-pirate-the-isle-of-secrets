class_name BoardQuestProgressDisplay
extends VBoxContainer
## Read-only objective tally shared by the Quest Board and the Voyage Log.

const TEXT := preload("res://ui/localization/game_text.gd")

@onready var _status: Label = %Status
@onready var _count: Label = %Count
@onready var _bar: ProgressBar = %Bar


func refresh(board: QuestBoardProgress) -> void:
	_status.text = TEXT.text("GAME_TEXT_0678" if board.is_complete() else "GAME_TEXT_0436")
	_count.text = "%d / %d" % [board.progress, board.active.target_amount]
	_bar.max_value = board.active.target_amount
	_bar.value = board.progress
