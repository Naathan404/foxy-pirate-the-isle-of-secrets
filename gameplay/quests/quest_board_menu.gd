class_name QuestBoardMenu
extends CanvasLayer

signal closed
signal repair_requested

const TEXT := preload("res://ui/localization/game_text.gd")
const DEVELOPMENT_TOOLS = preload("res://core/debug/development_tools.gd")

var _board: QuestBoardProgress
var _wallet: GoldWallet
var _inventory: Inventory
var _previous_mouse_mode: Input.MouseMode

@onready var _subtitle: Label = %Subtitle
@onready var _first: QuestCard = %First
@onready var _second: QuestCard = %Second
@onready var _back: Button = %Back
@onready var _advance_quest: Button = %AdvanceQuest


func _ready() -> void:
	_first.action_requested.connect(_choose)
	_second.action_requested.connect(_choose)
	_back.pressed.connect(close)
	_advance_quest.pressed.connect(_debug_advance)
	DEVELOPMENT_TOOLS.mount(
		self, TEXT.text("GAME_TEXT_0633"), _advance_quest, func() -> bool: return visible
	)


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		close()


func _exit_tree() -> void:
	if _board != null:
		Input.mouse_mode = _previous_mouse_mode
		get_node("/root/GameManager").exit_facility_menu()


func open(board: QuestBoardProgress, wallet: GoldWallet, inventory: Inventory) -> void:
	if visible or not get_node("/root/GameManager").enter_facility_menu():
		return
	_board = board
	_wallet = wallet
	_inventory = inventory
	_previous_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()
	_refresh()


func close() -> void:
	hide()
	_board = null
	Input.mouse_mode = _previous_mouse_mode
	get_node("/root/GameManager").exit_facility_menu()
	closed.emit()


func show_after_repair() -> void:
	show()
	_refresh()


func _refresh() -> void:
	var offers := _board.get_offers()
	_second.visible = not offers.is_empty()
	_advance_quest.visible = (
		DEVELOPMENT_TOOLS.available() and _board.active != null and not _board.is_complete()
	)
	if not _board.is_repaired():
		_subtitle.text = TEXT.text("GAME_TEXT_0816")
		_first.show_repair(_board, _wallet, _inventory)
	elif _board.active != null:
		_subtitle.text = (
			TEXT.text("GAME_TEXT_0678") if _board.is_complete() else TEXT.text("GAME_TEXT_0279")
		)
		_first.show_posting(_board.active, _board)
	else:
		_subtitle.text = TEXT.text("GAME_TEXT_0219")
		_first.show_posting(offers[0], _board)
		_second.show_posting(offers[1], _board)
	_first.focus_action(_back)


func _choose(quest: BoardQuest) -> void:
	if not visible:
		return
	var feedback := ""
	if quest == null:
		repair_requested.emit()
		return
	if quest == _board.active:
		if _board.claim(_wallet, _inventory):
			feedback = TEXT.text("GAME_TEXT_0235") % quest.get_reward_text()
		else:
			feedback = TEXT.text("GAME_TEXT_0484")
	else:
		_board.accept(quest)
	_refresh()
	if not feedback.is_empty():
		_subtitle.text = feedback


func _debug_advance() -> void:
	if not _advance_quest.is_visible_in_tree():
		return
	_board.debug_advance_one()
	_refresh()
	if _advance_quest.visible:
		_advance_quest.grab_focus()
