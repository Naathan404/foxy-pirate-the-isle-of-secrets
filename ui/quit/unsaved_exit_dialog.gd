extends Window
## An exclusive game-styled modal keeps input away from menus behind it.

signal confirmed
signal canceled

const TEXT := preload("res://ui/localization/game_text.gd")

var _previous_focus: Control

@onready var _heading: Label = %Heading
@onready var _message: Label = %Message
@onready var _stay: Button = %Stay
@onready var _leave: Button = %Leave
@onready var _audio: Node = get_node("/root/AudioManager")


func _ready() -> void:
	close_requested.connect(_cancel)
	_stay.pressed.connect(_cancel)
	_leave.pressed.connect(_confirm)
	for button: Button in [_stay, _leave]:
		_audio.bind_menu_focus(button)
	_refresh_text()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_text()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		set_input_as_handled()
		_cancel()


func open() -> void:
	_previous_focus = get_parent().get_viewport().gui_get_focus_owner()
	popup_centered(Vector2i(get_parent().get_viewport().get_visible_rect().size))
	_stay.grab_focus()


func set_message(message: String) -> void:
	_message.text = message


func _refresh_text() -> void:
	_heading.text = TEXT.text("EXIT_GAME_TITLE")
	_stay.text = TEXT.text("EXIT_KEEP_PLAYING")
	_leave.text = TEXT.text("EXIT_WITHOUT_SAVING")


func _cancel() -> void:
	hide()
	_audio.play_menu_cue(_audio.MenuCue.BACK)
	canceled.emit()
	if is_instance_valid(_previous_focus) and _previous_focus.is_visible_in_tree():
		_previous_focus.grab_focus()


func _confirm() -> void:
	_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
	confirmed.emit()
