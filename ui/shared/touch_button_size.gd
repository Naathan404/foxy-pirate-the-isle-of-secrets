extends Node
## Grows a menu button for fingers on touch devices and puts it back for mouse play.
## `attach` it once; it follows the player's choice of controls afterwards.

const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")
const SIZE_SCALE := 1.4
const FONT_SCALE := 1.2

var _button: Control
var _desktop_size := Vector2.ZERO
var _desktop_font_size := 0
var _had_font_override := false
var _desktop_grow := Vector2i.ZERO


static func attach(button: Control) -> void:
	var sizer := new()
	sizer._button = button
	button.add_child(sizer, false, Node.INTERNAL_MODE_BACK)


func _ready() -> void:
	_desktop_size = _button.custom_minimum_size
	_had_font_override = _button.has_theme_font_size_override(&"font_size")
	_desktop_font_size = _button.get_theme_font_size(&"font_size")
	_desktop_grow = Vector2i(_button.grow_horizontal, _button.grow_vertical)
	get_node("/root/GameSettings").bindings_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var touch := TOUCH_UI.enabled()
	# A hand-placed button grows around its own centre.
	var both := Control.GROW_DIRECTION_BOTH
	_button.grow_horizontal = both if touch else _desktop_grow.x as Control.GrowDirection
	_button.grow_vertical = both if touch else _desktop_grow.y as Control.GrowDirection
	_button.custom_minimum_size = _desktop_size * (SIZE_SCALE if touch else 1.0)
	if touch:
		var font_size := roundi(_desktop_font_size * FONT_SCALE)
		_button.add_theme_font_size_override(&"font_size", font_size)
	elif _had_font_override:
		_button.add_theme_font_size_override(&"font_size", _desktop_font_size)
	else:
		_button.remove_theme_font_size_override(&"font_size")
