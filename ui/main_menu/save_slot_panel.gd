class_name SaveSlotPanel
extends Control
## The save-file step of the main menu. Lists every slot for either Continue or New Game,
## confirms anything that discards progress, and reports the decision; MainMenu acts on it.

signal slot_chosen(index: int)
## The ready-made save was picked; `index` is the empty slot the run will save to.
signal prepared_chosen(index: int)
signal erase_confirmed(index: int)
signal back_requested

enum Mode { CONTINUE, NEW_GAME }
enum Question { NONE, OVERWRITE, ERASE }

const CANCEL_ACTION := &"ui_cancel"
const NOTHING := -1

var _mode: Mode = Mode.CONTINUE
var _saves: Array[SaveGameFile.ReadResult] = []
## Slots that parsed but could not be loaded during this visit.
var _unloadable: Array[int] = []
var _question: Question = Question.NONE
var _question_index: int = NOTHING
var _active: bool = false
## Whether this copy of the game comes with a ready-made save to continue from.
var _has_prepared: bool = false

@onready var _audio := get_node("/root/AudioManager")
@onready var _heading: Label = %Heading
@onready var _cards: Array[SaveSlotCard] = [%Slot1, %Slot2, %Slot3]
@onready var _prepared: Button = %Prepared
@onready var _prepared_detail: Label = %PreparedDetail
@onready var _footer: Control = %Footer
@onready var _status: Label = %Status
@onready var _back_button: Button = %BackButton
@onready var _confirm_box: Control = %ConfirmBox
@onready var _confirm_message: Label = %ConfirmMessage
@onready var _confirm_button: Button = %ConfirmButton
@onready var _cancel_button: Button = %CancelButton


func _ready() -> void:
	for index: int in _cards.size():
		_cards[index].chosen.connect(_on_card_chosen.bind(index))
		_cards[index].erase_requested.connect(_ask.bind(Question.ERASE, index))
	_prepared.pressed.connect(_on_prepared_pressed)
	_back_button.pressed.connect(back_requested.emit)
	_confirm_button.pressed.connect(_on_confirmed)
	_cancel_button.pressed.connect(_close_question)
	for button: Button in [_prepared, _back_button, _confirm_button, _cancel_button]:
		InventoryHoverFeedback.attach(button)
		_audio.bind_menu_focus(button)
	hide()


func _unhandled_input(event: InputEvent) -> void:
	if not _active or not event.is_action_pressed(CANCEL_ACTION) or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	if _question != Question.NONE:
		_close_question()
	else:
		back_requested.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_heading()
		if _question != Question.NONE:
			_refresh_question()
		_present()


func is_open() -> bool:
	return _active


func get_mode() -> Mode:
	return _mode


func get_card(index: int) -> SaveSlotCard:
	return _cards[index]


## Shows the slots and slides them in after `delay_seconds`.
func open(
	mode: Mode,
	saves: Array[SaveGameFile.ReadResult],
	delay_seconds: float,
	has_prepared: bool = false
) -> void:
	_mode = mode
	_has_prepared = has_prepared
	_unloadable.clear()
	_status.text = ""
	_refresh_heading()
	_active = true
	show()
	refresh(saves)
	var settle_seconds := MenuSlide.enter(_get_slide_controls(), delay_seconds)
	# Focus waits for the cards, so a quick second Enter cannot pick an unseen slot.
	var focus := create_tween().set_ignore_time_scale(true)
	focus.tween_callback(_focus_default).set_delay(settle_seconds)


## Slides the slots away and returns how long that takes.
func close() -> float:
	_active = false
	_question = Question.NONE
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null and is_ancestor_of(focused):
		focused.release_focus()
	var seconds := MenuSlide.leave(_get_slide_controls())
	var hide_after := create_tween().set_ignore_time_scale(true)
	hide_after.tween_callback(_hide_when_closed).set_delay(seconds)
	return seconds


func refresh(saves: Array[SaveGameFile.ReadResult]) -> void:
	_saves = saves
	_question = Question.NONE
	_question_index = NOTHING
	_present()


## Keeps the panel open and explains why this slot did not do what was asked. `NOTHING` stands
## for the ready-made save.
func show_failure(index: int, reason: String) -> void:
	if index != NOTHING and _mode == Mode.CONTINUE and not _unloadable.has(index):
		_unloadable.append(index)
	_status.text = reason
	_present()
	_focus_default()


## Locks every control while the chosen voyage starts.
func set_locked(locked: bool) -> void:
	_active = visible and not locked
	if not locked:
		_present()
		return
	for card: SaveSlotCard in _cards:
		card.select_button.disabled = true
		card.erase_button.disabled = true
	_prepared.disabled = true
	_back_button.disabled = true


func _present() -> void:
	if _saves.is_empty():
		return
	var empty_hint := (
		tr("MENU_NOTHING_SAVED") if _mode == Mode.CONTINUE else tr("MENU_FRESH_VOYAGE")
	)
	var asking := _question != Question.NONE
	for index: int in _cards.size():
		var card := _cards[index]
		var saved := _saves[index]
		var can_choose := (
			_mode == Mode.NEW_GAME or (saved.error == OK and not _unloadable.has(index))
		)
		card.present(saved, can_choose, empty_hint)
		card.select_button.disabled = card.select_button.disabled or asking
		card.erase_button.disabled = card.erase_button.disabled or asking
		card.set_dimmed(asking and _question_index != index)
	_present_prepared(asking)
	_back_button.disabled = false
	_back_button.visible = not asking
	_status.visible = not asking and not _status.text.is_empty()
	_confirm_box.visible = asking


## A question about a slot needs the room, so the ready-made save steps aside for it.
func _present_prepared(asking: bool) -> void:
	_prepared.visible = _has_prepared and _mode == Mode.CONTINUE and not asking
	var free_index := _find_empty_slot()
	_prepared.disabled = free_index == NOTHING
	_prepared_detail.text = (
		tr("MENU_PREPARED_NO_SLOT")
		if free_index == NOTHING
		else tr("MENU_PREPARED_DETAIL") % _saves[free_index].slot_number
	)


func _find_empty_slot() -> int:
	for index: int in _saves.size():
		if _saves[index].is_empty():
			return index
	return NOTHING


func _on_prepared_pressed() -> void:
	if _question == Question.NONE:
		prepared_chosen.emit(_find_empty_slot())


func _on_card_chosen(index: int) -> void:
	if _question != Question.NONE:
		return
	if _mode == Mode.NEW_GAME and not _saves[index].is_empty():
		_ask(Question.OVERWRITE, index)
		return
	if _mode == Mode.CONTINUE and _saves[index].error != OK:
		return
	slot_chosen.emit(index)


func _ask(question: Question, index: int) -> void:
	if _question != Question.NONE or _saves[index].is_empty():
		return
	_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
	_question = question
	_question_index = index
	_refresh_question()
	_present()
	# The safe answer holds focus.
	_cancel_button.grab_focus()


func _refresh_heading() -> void:
	_heading.text = tr("MENU_CONTINUE_WHICH") if _mode == Mode.CONTINUE else tr("MENU_NEW_WHERE")


func _refresh_question() -> void:
	var number := _saves[_question_index].slot_number
	if _question == Question.ERASE:
		_confirm_message.text = tr("MENU_ERASE_QUESTION") % number
		_confirm_button.text = tr("MENU_ERASE")
	else:
		_confirm_message.text = (tr("MENU_OVERWRITE_QUESTION") % number)
		_confirm_button.text = tr("MENU_START")


func _on_confirmed() -> void:
	var question := _question
	var index := _question_index
	if question == Question.NONE:
		return
	_question = Question.NONE
	_present()
	if question == Question.ERASE:
		_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
		erase_confirmed.emit(index)
		_focus_default()
	else:
		slot_chosen.emit(index)


func _close_question() -> void:
	if _question == Question.NONE:
		return
	_audio.play_menu_cue(_audio.MenuCue.BACK)
	var card := _cards[_question_index]
	_question = Question.NONE
	_question_index = NOTHING
	_present()
	if card.select_button.disabled:
		_back_button.grab_focus()
	else:
		card.select_button.grab_focus()


## Continue starts on the newest save; New Game on the first free slot.
func _focus_default() -> void:
	if not _active or _question != Question.NONE:
		return
	var best := NOTHING
	for index: int in _cards.size():
		if _cards[index].select_button.disabled:
			continue
		if _mode == Mode.NEW_GAME:
			if _saves[index].is_empty():
				best = index
				break
			if best == NOTHING:
				best = index
		elif best == NOTHING or _saves[index].saved_at_unix() > _saves[best].saved_at_unix():
			best = index
	if best == NOTHING and _prepared.visible and not _prepared.disabled:
		_prepared.grab_focus()
	elif best == NOTHING:
		_back_button.grab_focus()
	else:
		_cards[best].select_button.grab_focus()


func _hide_when_closed() -> void:
	if not _active:
		hide()


func _get_slide_controls() -> Array[Control]:
	var controls: Array[Control] = [_heading]
	controls.append_array(_cards)
	controls.append(_prepared)
	controls.append(_footer)
	return controls
