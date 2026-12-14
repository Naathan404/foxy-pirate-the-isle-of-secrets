class_name QuestBoardMenu
extends CanvasLayer

signal closed
signal repair_requested

const TEXT := preload("res://ui/localization/game_text.gd")
const DEVELOPMENT_TOOLS := preload("res://core/debug/development_tools.gd")
const POSTING_ICON_PIXELS := 36
const INK_PROGRESS_PARAM := &"progress"
const INK_HIDDEN := 0.0
const INK_SHOWN := 1.0
const CENTER_RATIO := 0.5
const EMBER_SIDE_MARGIN_PIXELS := 20.0

@export_group("Interaction Feedback")
@export_range(0.05, 0.6, 0.01, "suffix:s") var open_duration_seconds := 0.3
@export_range(0.05, 0.5, 0.01, "suffix:s") var close_duration_seconds := 0.22
@export_range(0.5, 1.0, 0.01) var closed_frame_scale := 0.94
@export_range(0.1, 1.5, 0.01, "suffix:s") var ink_open_seconds := 0.8
@export_range(0.05, 1.0, 0.01, "suffix:s") var ink_close_seconds := 0.5
@export_range(0.0, 0.4, 0.01, "suffix:s") var frame_open_delay_seconds := 0.16

var _board: QuestBoardProgress
var _wallet: GoldWallet
var _inventory: Inventory
var _selected: BoardQuest
var _previous_mouse_mode: Input.MouseMode
var _posting_group: ButtonGroup
var _is_closing := false
var _transition_tween: Tween

@onready var _audio := get_node("/root/AudioManager")
@onready var _backdrop: TextureRect = %Backdrop
@onready var _ink_material := _backdrop.material as ShaderMaterial
@onready var _frame: Control = %Frame
@onready var _embers: CPUParticles2D = %Embers
@onready var _heading: Label = %Heading
@onready var _postings: VBoxContainer = %Postings
@onready var _hint: Label = %Hint
@onready var _detail: QuestCard = %Detail
@onready var _back: Button = %Back
@onready var _advance_quest: Button = %AdvanceQuest


func _ready() -> void:
	_detail.action_requested.connect(_on_action_requested)
	_detail.abandon_requested.connect(_on_abandon_requested)
	_back.pressed.connect(close)
	_audio.bind_menu_focus(_back)
	InventoryHoverFeedback.attach(_back)
	_advance_quest.pressed.connect(_debug_advance)
	DEVELOPMENT_TOOLS.mount(
		self, TEXT.text("GAME_TEXT_0633"), _advance_quest, func() -> bool: return visible
	)
	_frame.resized.connect(_update_frame_geometry)
	_update_frame_geometry()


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
	_set_frame_input(false)
	show()
	_refresh()
	_play_open()


func close() -> void:
	if _board == null or _is_closing:
		return
	_audio.play_menu_cue(_audio.MenuCue.BACK)
	_stop_transition()
	if not visible:
		_finish_close()
		return

	_is_closing = true
	_set_frame_input(false)
	_embers.emitting = false
	_transition_tween = create_tween().set_parallel().set_ignore_time_scale(true)
	_transition_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_transition_tween.tween_property(_frame, "modulate:a", 0.0, close_duration_seconds)
	_transition_tween.tween_property(
		_frame, "scale", Vector2.ONE * closed_frame_scale, close_duration_seconds
	)
	var progress: float = _ink_material.get_shader_parameter(INK_PROGRESS_PARAM)
	_transition_tween.tween_method(_set_ink_progress, progress, INK_HIDDEN, ink_close_seconds)
	_transition_tween.chain().tween_callback(_finish_close)


## The restoration effect owns the camera and needs an unobstructed view of the board.
func hide_for_repair() -> void:
	_stop_transition()
	_embers.emitting = false
	hide()


func show_after_repair() -> void:
	show()
	_refresh(TEXT.text("BOARD_QUEST_REPAIR_UPDATED"))


func _play_open() -> void:
	_set_ink_progress(INK_HIDDEN)
	_frame.modulate.a = 0.0
	_frame.scale = Vector2.ONE * closed_frame_scale
	_embers.emitting = true
	_embers.restart()
	_transition_tween = create_tween().set_parallel().set_ignore_time_scale(true)
	_transition_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_transition_tween.tween_method(_set_ink_progress, INK_HIDDEN, INK_SHOWN, ink_open_seconds)
	var fade := _transition_tween.tween_property(_frame, "modulate:a", 1.0, open_duration_seconds)
	fade.set_delay(frame_open_delay_seconds)
	var grow := _transition_tween.tween_property(
		_frame, "scale", Vector2.ONE, open_duration_seconds
	)
	grow.set_delay(frame_open_delay_seconds).set_trans(Tween.TRANS_BACK)
	var enable_input := _transition_tween.tween_callback(_finish_open)
	enable_input.set_delay(frame_open_delay_seconds + open_duration_seconds)


func _finish_open() -> void:
	_set_frame_input(true)
	_detail.get_focus_target(_back).grab_focus()


func _finish_close() -> void:
	_transition_tween = null
	_is_closing = false
	hide()
	_board = null
	_wallet = null
	_inventory = null
	_selected = null
	Input.mouse_mode = _previous_mouse_mode
	get_node("/root/GameManager").exit_facility_menu()
	closed.emit()


func _stop_transition() -> void:
	if _transition_tween != null and _transition_tween.is_valid():
		_transition_tween.kill()
	_transition_tween = null


func _set_ink_progress(progress: float) -> void:
	_ink_material.set_shader_parameter(INK_PROGRESS_PARAM, progress)


func _set_frame_input(enabled: bool) -> void:
	_frame.mouse_behavior_recursive = (
		Control.MOUSE_BEHAVIOR_INHERITED if enabled else Control.MOUSE_BEHAVIOR_DISABLED
	)
	_frame.focus_behavior_recursive = (
		Control.FOCUS_BEHAVIOR_INHERITED if enabled else Control.FOCUS_BEHAVIOR_DISABLED
	)


func _update_frame_geometry() -> void:
	_frame.pivot_offset = _frame.size * CENTER_RATIO
	_embers.emission_rect_extents.x = _frame.pivot_offset.x + EMBER_SIDE_MARGIN_PIXELS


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
	var focus_target := _update_focus_links()
	if _frame.focus_behavior_recursive != Control.FOCUS_BEHAVIOR_DISABLED:
		focus_target.grab_focus()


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
		_detail.show_posting(_selected, _board, _inventory)


func _on_action_requested() -> void:
	if not visible or _is_closing:
		return
	if _selected == null:
		repair_requested.emit()
		return

	var feedback := ""
	if _selected == _board.active and not _board.is_complete():
		_board.hand_in(_inventory)
	elif _selected == _board.active:
		var reward := _selected.get_reward_text()
		if _board.claim(_wallet, _inventory):
			feedback = TEXT.text("GAME_TEXT_0235") % reward
		else:
			feedback = TEXT.text("GAME_TEXT_0484")
	else:
		_board.accept(_selected)
	_refresh(feedback)


func _on_abandon_requested() -> void:
	if not visible or _is_closing:
		return
	if _board.abandon():
		_refresh(TEXT.text("BOARD_QUEST_ABANDONED"))


func _debug_advance() -> void:
	if not visible or _is_closing or not _advance_quest.is_visible_in_tree():
		return
	_board.debug_advance_one()
	_refresh()
	if _advance_quest.visible:
		_advance_quest.grab_focus()
