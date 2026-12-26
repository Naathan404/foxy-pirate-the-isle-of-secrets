extends Button
## The legacy Back art contains English lettering. Render a key and text in Vietnamese.

const INPUT_ICONS := preload("res://ui/shared/input_icons.gd")
const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")
const BODY_FONT := preload("res://dialog/ui/dialogue_body_font.tres")

const TOUCH_SIZE_PIXELS := Vector2(150.0, 56.0)
const TOUCH_FONT_SIZE := 24

## Size of the Vietnamese label. The English art fills the button, so size that one with the rect.
@export_range(14, 40, 1) var font_size := 18
@export_range(16, 48, 1) var key_icon_width_pixels := 24
@export_range(16, 48, 1) var localized_font_size := 18

var _desktop_offsets := Vector2.ZERO
var _desktop_mouse_filter := Control.MOUSE_FILTER_STOP

@onready var _art: TextureRect = $BackArt


func _ready() -> void:
	_desktop_offsets = Vector2(offset_left, offset_top)
	_desktop_mouse_filter = mouse_filter
	get_node("/root/GameSettings").bindings_changed.connect(_refresh)
	_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh()


func _refresh() -> void:
	if TOUCH_UI.enabled():
		_refresh_touch()
		return
	mouse_filter = _desktop_mouse_filter
	offset_left = _desktop_offsets.x
	offset_top = _desktop_offsets.y
	var vietnamese := TranslationServer.get_locale().begins_with("vi")
	_art.visible = not vietnamese
	text = tr("Back") if vietnamese else ""
	icon = (
		INPUT_ICONS.binding_image(InventoryMenuFormat.action_key(&"ui_cancel"))
		if vietnamese
		else null
	)
	if vietnamese:
		add_theme_font_override(&"font", BODY_FONT)
		add_theme_font_size_override(&"font_size", font_size)
		add_theme_font_size_override(&"font_size", localized_font_size)
		add_theme_constant_override(&"icon_max_width", key_icon_width_pixels)
	else:
		remove_theme_font_override(&"font")
		remove_theme_font_size_override(&"font_size")


func _refresh_touch() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	if not get_parent() is Container:
		# Grow from the authored corner so the button stays on its page.
		offset_left = offset_right - maxf(offset_right - _desktop_offsets.x, TOUCH_SIZE_PIXELS.x)
		offset_top = offset_bottom - maxf(offset_bottom - _desktop_offsets.y, TOUCH_SIZE_PIXELS.y)
	_art.visible = false
	text = tr("Back")
	icon = TOUCH_UI.BACK_ICON
	add_theme_font_override(&"font", BODY_FONT)
	add_theme_font_size_override(&"font_size", TOUCH_FONT_SIZE)
	add_theme_constant_override(&"icon_max_width", key_icon_width_pixels)
