class_name QuestBoardMenu
extends CanvasLayer

signal closed
signal repair_requested

const TEXT := preload("res://ui/localization/game_text.gd")
const DEVELOPMENT_TOOLS := preload("res://core/debug/development_tools.gd")
const POSTING_ICON_PIXELS := 36

var _board: QuestBoardProgress
var _wallet: GoldWallet
var _inventory: Inventory
var _selected: BoardQuest
var _previous_mouse_mode: Input.MouseMode
var _posting_group: ButtonGroup

@onready var _audio := get_node("/root/AudioManager")
@onready var _heading: Label = %Heading
@onready var _postings: VBoxContainer = %Postings
@onready var _hint: Label = %Hint
@onready var _detail: QuestCard = %Detail
@onready var _back: Button = %Back
@onready var _advance_quest: Button = %AdvanceQuest


func _ready() -> void:
	_detail.action_requested.connect(_on_action_requested)
	_back.pressed.connect(close)
	_audio.bind_menu_focus(_back)
	InventoryHoverFeedback.attach(_back)
	_advance_quest.pressed.connect(_debug_advance)
	DEVELOPMENT_TOOLS.mount(
		self, TEXT.text("GAME_TEXT_0633"), _advance_quest, func() -> bool: return visible
	)


func _input(event: InputEvent) -> void:
	if not visible or event.is_echo():
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"inventory"):
		get_viewport().set_input_as_handled()
		close()


func _exit_tree() -> void:
	if _board == null:
		return
	Input.mouse_mode = _previous_mouse_mode
	var manager := get_node_or_null("/root/GameManager")
	if manager != null:
		manager.exit_facility_menu()


func open(board: QuestBoardProgress, wallet: GoldWallet, inventory: Inventory) -> void:
	if _board != null or not get_node("/root/GameManager").enter_facility_menu():
		return
	_board = board
	_wallet = wallet
	_inventory = inventory
	_previous_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
	show()
	_refresh()


func close() -> void:
	if _board == null:
		return
	hide()
	_board = null
	_wallet = null
	_inventory = null
	_selected = null
	_audio.play_menu_cue(_audio.MenuCue.BACK)
	Input.mouse_mode = _previous_mouse_mode
	get_node("/root/GameManager").exit_facility_menu()
	closed.emit()


func show_after_repair() -> void:
	show()
	_refresh(TEXT.text("BOARD_QUEST_REPAIR_UPDATED"))


func _refresh(feedback: String = "") -> void:
	for child: Node in _postings.get_children():
		_postings.remove_child(child)
		child.queue_free()
	_posting_group = ButtonGroup.new()
	_back.focus_neighbor_left = NodePath()

	_advance_quest.visible = (
		DEVELOPMENT_TOOLS.available() and _board.active != null and not _board.is_complete()
	)
	if not _board.is_repaired():
		_heading.text = TEXT.text("BOARD_QUEST_REPAIR_SECTION")
		_hint.text = TEXT.text("BOARD_QUEST_REPAIR_HINT")
		_selected = null
	elif _board.active != null:
		_heading.text = TEXT.text("GAME_TEXT_0279")
		_hint.text = TEXT.text("BOARD_QUEST_JOURNAL_HINT")
		_selected = _board.active
		_add_posting(_selected)
	else:
		_heading.text = TEXT.text("GAME_TEXT_0219")
		_hint.text = TEXT.text("BOARD_QUEST_ONE_AT_A_TIME")
		var offers := _board.get_offers()
		_selected = offers.front()
		for quest: BoardQuest in offers:
			_add_posting(quest)

	_show_selection()
	_detail.show_feedback(feedback)
	_update_focus_links().grab_focus()


func _add_posting(quest: BoardQuest) -> void:
	var posting := Button.new()
	posting.theme_type_variation = &"CardButton"
	posting.alignment = HORIZONTAL_ALIGNMENT_LEFT
	posting.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	posting.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	posting.text = TEXT.text(quest.title)
	posting.icon = quest.get_illustration()
	posting.add_theme_constant_override(&"icon_max_width", POSTING_ICON_PIXELS)
	posting.toggle_mode = true
	posting.button_group = _posting_group
	posting.set_pressed_no_signal(quest == _selected)
	_postings.add_child(posting)
	posting.pressed.connect(_select_posting.bind(quest))
	_audio.bind_menu_focus(posting)
	InventoryHoverFeedback.attach(posting)


func _select_posting(quest: BoardQuest) -> void:
	if _selected == quest:
		return
	_selected = quest
	_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
	_show_selection()
	_detail.show_feedback("")
	_update_focus_links()


func _update_focus_links() -> Button:
	var target := _detail.get_focus_target(_back)
	var selected_posting := _posting_group.get_pressed_button()
	target.focus_neighbor_left = NodePath()
	if selected_posting != null:
		target.focus_neighbor_left = target.get_path_to(selected_posting)
	for posting: Button in _postings.get_children():
		posting.focus_neighbor_right = posting.get_path_to(target)
	return target


func _show_selection() -> void:
	if _selected == null:
		_detail.show_repair(_board, _wallet, _inventory)
	else:
		_detail.show_posting(_selected, _board)


func _on_action_requested() -> void:
	if not visible:
		return
	if _selected == null:
		repair_requested.emit()
		return

	var feedback := ""
	if _selected == _board.active:
		var reward := _selected.get_reward_text()
		if _board.claim(_wallet, _inventory):
			feedback = TEXT.text("GAME_TEXT_0235") % reward
		else:
			feedback = TEXT.text("GAME_TEXT_0484")
	else:
		_board.accept(_selected)
	_refresh(feedback)


func _debug_advance() -> void:
	if not _advance_quest.is_visible_in_tree():
		return
	_board.debug_advance_one()
	_refresh()
	if _advance_quest.visible:
		_advance_quest.grab_focus()
