class_name RestMenu
extends CanvasLayer
## Campfire choice shown while the tree is paused. It only presents state and reports the
## player's choice; CampfireRestPoint decides what resting and saving do. The sheet sits on
## the right so Foxy and the fire stay in view.

signal rest_requested
signal rest_and_save_requested
signal close_requested

const TEXT := preload("res://ui/localization/game_text.gd")
const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")
const CANCEL_ACTION := &"ui_cancel"
const SLIDE_PIXELS := 90.0
const TOAST_SLIDE_PIXELS := 12.0

@export_range(1.0, 1.3, 0.01) var button_lift: float = 1.03
@export_group("Sheet")
@export_range(0.05, 1.0, 0.01, "suffix:s") var open_seconds: float = 0.32
@export_range(0.05, 1.0, 0.01, "suffix:s") var close_seconds: float = 0.18
@export_group("Rest fade")
## Show the hearth igniting before the restorative fade.
@export_range(0.0, 2.0, 0.05, "suffix:s") var kindling_seconds: float = 1.1
@export_range(0.05, 2.0, 0.05, "suffix:s") var fade_out_seconds: float = 0.6
## How long the screen stays black while the island resets.
@export_range(0.0, 2.0, 0.05, "suffix:s") var dark_hold_seconds: float = 0.4
@export_range(0.05, 2.0, 0.05, "suffix:s") var fade_in_seconds: float = 0.6
@export_group("Toast")
@export_range(0.5, 6.0, 0.1, "suffix:s") var toast_hold_seconds: float = 1.8
@export_range(0.05, 1.0, 0.01, "suffix:s") var toast_fade_seconds: float = 0.35

var _open: bool = false
var _previous_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var _fade_tween: Tween
var _sheet_tween: Tween
var _toast_tween: Tween

@onready var _root: Control = %Root
@onready var _sheet: Control = %Sheet
@onready var _place: Label = %Place
@onready var _message: Label = %Message
@onready var _vitals: Control = %Vitals
@onready var _health: RestVitalRow = %Health
@onready var _stamina: RestVitalRow = %Stamina
@onready var _slot_card: Control = %SlotCard
@onready var _slot: Label = %Slot
@onready var _rest_button: Button = %RestButton
@onready var _rest_and_save_button: Button = %RestAndSaveButton
@onready var _save_detail: Label = %SaveDetail
@onready var _quit_button: Button = %QuitButton
@onready var _quit_title: Label = %QuitTitle
@onready var _fade: ColorRect = %Fade
@onready var _caption: Label = %Caption
@onready var _glow: ColorRect = %RestGlow
@onready var _toast: Control = %Toast
@onready var _toast_label: Label = %ToastLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root.hide()
	get_node("/root/GameSettings").bindings_changed.connect(_refresh_key_hint)
	_refresh_key_hint()
	_fade.hide()
	_glow.hide()
	_toast.hide()
	_toast.offset_transform_enabled = true
	_sheet.offset_transform_enabled = true
	_rest_button.pressed.connect(rest_requested.emit)
	_rest_and_save_button.pressed.connect(rest_and_save_requested.emit)
	_quit_button.pressed.connect(close_requested.emit)
	for button: Button in [_rest_button, _rest_and_save_button, _quit_button]:
		InventoryHoverFeedback.attach(button, null, button_lift)


# Handled here so one Escape press closes this menu and never also opens the pause menu.
# While the rest fade runs, Escape is swallowed so the rest cannot be left half done.
## Touch has no keys to name.
func _refresh_key_hint() -> void:
	($Root/Sheet/Content/Hint as CanvasItem).visibility_layer = 0 if TOUCH_UI.enabled() else 1


func _unhandled_input(event: InputEvent) -> void:
	if not is_open() or not event.is_action_pressed(CANCEL_ACTION) or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	if not is_fading():
		close_requested.emit()


func _exit_tree() -> void:
	if is_open():
		Input.mouse_mode = _previous_mouse_mode


func is_open() -> bool:
	return is_node_ready() and _open


func is_fading() -> bool:
	return _fade_tween != null and _fade_tween.is_valid()


## Middle of the screen area left of the sheet, as a 0..1 share of the screen.
func get_stage_anchor() -> Vector2:
	var screen_width := get_viewport().get_visible_rect().size.x
	return Vector2((screen_width + _sheet.offset_left) * 0.5 / screen_width, 0.5)


## Fills the header and vitals; the pale part of each bar is what resting gives back.
func present_traveller(place: String, slot_number: int, player: Player) -> void:
	_place.text = place
	_save_detail.text = TEXT.text("GAME_TEXT_0663") % slot_number
	if is_instance_valid(player):
		_health.present(player.hp.get_current_hp(), player.hp.get_max_hp())
		_stamina.present(player.stamina.get_current_sp(), player.stamina.get_max_sp())


## Hides the choices, darkens the screen, calls `on_dark` while it is fully black,
## brightens it again, then calls `on_finished`. The tree stays paused by the caller, so
## this runs on real time.
func play_rest_fade(on_dark: Callable, on_finished: Callable, caption: String = "") -> void:
	if is_fading():
		_fade_tween.kill()
	_sheet.hide()
	_caption.text = caption
	_glow.modulate.a = 0.0
	_glow.show()
	_fade.modulate.a = 0.0
	_fade.show()
	_fade_tween = create_tween()
	_fade_tween.set_ignore_time_scale(true)
	_fade_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_fade_tween.tween_property(_glow, "modulate:a", 1.0, kindling_seconds)
	_fade_tween.tween_property(_fade, "modulate:a", 1.0, fade_out_seconds)
	_fade_tween.tween_callback(on_dark)
	_fade_tween.tween_interval(dark_hold_seconds)
	_fade_tween.tween_property(_fade, "modulate:a", 0.0, fade_in_seconds)
	_fade_tween.parallel().tween_property(_glow, "modulate:a", 0.0, fade_in_seconds)
	_fade_tween.tween_callback(_finish_fade.bind(on_finished))


## The three choices. `slot_text` names the save that Rest and save will overwrite.
func open_choices(message: String, slot_text: String) -> void:
	_show(message, TEXT.text("GAME_TEXT_0462"))
	_show_slot(slot_text)
	_vitals.show()
	_show_choices(true)
	_rest_button.grab_focus()


## A campfire that cannot be used offers only Leave.
func open_unavailable(message: String) -> void:
	_show(message, TEXT.text("GAME_TEXT_0462"))
	_slot_card.hide()
	_vitals.hide()
	_show_choices(false)
	_quit_button.grab_focus()


## Shown after a rest that included a save; the player then leaves.
func show_save_result(message: String, slot_text: String) -> void:
	_show(message, TEXT.text("GAME_TEXT_0144"))
	_show_slot(slot_text)
	_vitals.show()
	_show_choices(false)
	_quit_button.grab_focus()
	InventoryMenuFx.pop(_slot_card)


## A short confirmation that outlives the menu.
func show_toast(text: String) -> void:
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_label.text = text
	_toast.modulate.a = 0.0
	_toast.offset_transform_position.y = TOAST_SLIDE_PIXELS
	_toast.show()
	_toast_tween = create_tween().set_ignore_time_scale(true)
	_toast_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_toast_tween.tween_property(_toast, "modulate:a", 1.0, toast_fade_seconds)
	_toast_tween.parallel().tween_property(
		_toast, "offset_transform_position:y", 0.0, toast_fade_seconds
	)
	_toast_tween.tween_interval(toast_hold_seconds)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, toast_fade_seconds)
	_toast_tween.tween_callback(_toast.hide)


## Closes at once for gameplay; only the sheet's slide away is still on screen afterwards.
func close() -> void:
	_glow.hide()
	if is_fading():
		_fade_tween.kill()
		_fade_tween = null
		_fade.hide()
	if not is_open():
		return
	_open = false
	Input.mouse_mode = _previous_mouse_mode
	# A campfire removed with its menu open closes it from outside the tree.
	if not is_inside_tree():
		return
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null and _root.is_ancestor_of(focused):
		focused.release_focus()
	_restart_sheet_tween(Tween.EASE_IN)
	_sheet_tween.tween_property(_sheet, "offset_transform_position:x", SLIDE_PIXELS, close_seconds)
	_sheet_tween.tween_property(_root, "modulate:a", 0.0, close_seconds)
	_sheet_tween.chain().tween_callback(_root.hide)


func get_message() -> String:
	return _message.text


func are_rest_choices_available() -> bool:
	return is_open() and _rest_button.visible


func _finish_fade(on_finished: Callable) -> void:
	_fade.hide()
	_glow.hide()
	_fade_tween = null
	on_finished.call()


func _show(message: String, quit_title: String) -> void:
	var arriving := not is_open() or not _sheet.visible
	if not is_open():
		_previous_mouse_mode = Input.mouse_mode
	_open = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_message.text = message
	_quit_title.text = quit_title
	_sheet.show()
	_root.show()
	if not arriving:
		return
	_root.modulate.a = 0.0
	_sheet.offset_transform_position.x = SLIDE_PIXELS
	_restart_sheet_tween(Tween.EASE_OUT)
	_sheet_tween.tween_property(_sheet, "offset_transform_position:x", 0.0, open_seconds)
	_sheet_tween.tween_property(_root, "modulate:a", 1.0, open_seconds)


func _restart_sheet_tween(easing: Tween.EaseType) -> void:
	if _sheet_tween != null and _sheet_tween.is_valid():
		_sheet_tween.kill()
	_sheet_tween = create_tween().set_parallel().set_ignore_time_scale(true)
	_sheet_tween.set_trans(Tween.TRANS_CUBIC).set_ease(easing)


func _show_slot(slot_text: String) -> void:
	_slot.text = slot_text
	_slot_card.show()


func _show_choices(rest_available: bool) -> void:
	_rest_button.visible = rest_available
	_rest_and_save_button.visible = rest_available
