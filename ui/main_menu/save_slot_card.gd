class_name SaveSlotCard
extends HBoxContainer
## One save slot in the main menu: a large button describing the slot and a button that
## asks to erase it. It only presents a ReadResult; the panel decides what a press means.

signal chosen
signal erase_requested

const EMPTY_TINT := Color(0.72, 0.66, 0.66)
const DAMAGED_TINT := Color(1.0, 0.55, 0.5)
const DIMMED_ALPHA := 0.35

@export_range(1.0, 1.2, 0.01) var hover_lift: float = 1.03

@onready var select_button: Button = %Select
@onready var erase_button: Button = %Erase
@onready var _audio := get_node("/root/AudioManager")
@onready var _content: Control = $Select/Content
@onready var _number: Label = %Number
@onready var _title: Label = %Title
@onready var _detail: Label = %Detail
@onready var _progress: Label = %Progress
@onready var _difficulty: DifficultyBadge = %Difficulty


func _ready() -> void:
	select_button.pressed.connect(chosen.emit)
	erase_button.pressed.connect(erase_requested.emit)
	InventoryHoverFeedback.attach(select_button, null, hover_lift)
	InventoryHoverFeedback.attach(erase_button, null, hover_lift)
	_audio.bind_menu_focus(select_button)
	_audio.bind_menu_focus(erase_button)


## `can_choose` says whether pressing the card does anything in the current mode.
func present(saved: SaveGameFile.ReadResult, can_choose: bool, empty_hint: String) -> void:
	_number.text = str(saved.slot_number)
	select_button.disabled = not can_choose
	# An empty slot keeps the erase column so all three cards stay the same width.
	erase_button.disabled = saved.is_empty()
	erase_button.modulate.a = 0.0 if saved.is_empty() else 1.0
	erase_button.focus_mode = Control.FOCUS_NONE if saved.is_empty() else Control.FOCUS_ALL
	_title.self_modulate = Color.WHITE
	_progress.text = ""
	_difficulty.visible = saved.error == OK
	if saved.is_empty():
		_title.text = "MENU_EMPTY"
		_title.self_modulate = EMPTY_TINT
		_detail.text = empty_hint
	elif saved.error != OK:
		_title.text = "MENU_DAMAGED"
		_title.self_modulate = DAMAGED_TINT
		_detail.text = tr("MENU_READ_ERROR") % error_string(saved.error)
	else:
		_difficulty.show_difficulty(StringName(saved.payload.difficulty))
		_title.text = saved.place_name()
		_detail.text = tr("MENU_SAVED_AT") % saved.local_time()
		_progress.text = (
			tr("MENU_SAVE_PROGRESS")
			% [
				InventoryMenuFormat.number(float(saved.payload.player.hp)),
				int(saved.payload.world.gold),
				(saved.payload.world.visited_rooms as Array).size(),
			]
		)
	_progress.visible = not _progress.text.is_empty()


## Fades this card back while a question is about another slot.
func set_dimmed(dimmed: bool) -> void:
	var alpha := DIMMED_ALPHA if dimmed else 1.0
	_content.modulate.a = alpha
	select_button.self_modulate.a = alpha
