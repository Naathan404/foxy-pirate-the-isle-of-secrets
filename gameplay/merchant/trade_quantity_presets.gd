class_name TradeQuantityPresets
extends HBoxContainer
## Quick selection only; the shop owns limits, prices and the actual trade.

signal quantity_selected(quantity: int)

const TOUCH_SIZE := preload("res://ui/shared/touch_button_size.gd")
const TEXT := preload("res://ui/localization/game_text.gd")
const PRESET_QUANTITIES: Array[int] = [1, 10, 50]
const BUTTON_STATES: Array[StringName] = [&"normal", &"hover", &"pressed", &"disabled", &"focus"]
const FONT_SIZE := 21
const BUTTON_HEIGHT := 32

@export var button_template: Button

var _maximum: int = 0
var _presets: Dictionary[int, Button] = {}
var _max_button: Button


func _ready() -> void:
	var label := Label.new()
	label.text = "Quick:"
	label.theme_type_variation = &"MutedLabel"
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	add_child(label)
	for quantity in PRESET_QUANTITIES:
		var button := _make_button(str(quantity))
		button.tooltip_text = TEXT.text("GAME_TEXT_0706") % quantity
		button.pressed.connect(_select_quantity.bind(quantity))
		_presets[quantity] = button
	_max_button = _make_button(TEXT.text("GAME_TEXT_0477"))
	_max_button.pressed.connect(_select_maximum)
	set_maximum(0)


func set_maximum(maximum: int) -> void:
	_maximum = maxi(0, maximum)
	for quantity: int in _presets:
		_presets[quantity].disabled = quantity > _maximum
	_max_button.disabled = _maximum <= 1
	_max_button.tooltip_text = TEXT.text("GAME_TEXT_0707") % _maximum


func _make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = BUTTON_HEIGHT
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", FONT_SIZE)
	button.add_theme_font_override("font", get_theme_font("font", &"Label"))
	button.add_theme_color_override("font_color", get_theme_color("font_color", &"BodyLabel"))
	if is_instance_valid(button_template):
		for state in BUTTON_STATES:
			button.add_theme_stylebox_override(state, button_template.get_theme_stylebox(state))
	add_child(button)
	TOUCH_SIZE.attach(button)
	get_node("/root/AudioManager").bind_blocked_press(button)
	var feedback := InventoryHoverFeedback.attach(button, null, 1.04)
	feedback.release_scale = 1.06
	return button


func _select_quantity(quantity: int) -> void:
	if quantity > 0 and quantity <= _maximum:
		quantity_selected.emit(quantity)


func _select_maximum() -> void:
	_select_quantity(_maximum)
