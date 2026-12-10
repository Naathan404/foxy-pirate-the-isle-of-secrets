extends Button
## The legacy Back art contains English lettering. Render a key and text in Vietnamese.

const INPUT_ICONS := preload("res://ui/shared/input_icons.gd")
const BODY_FONT := preload("res://dialog/ui/dialogue_body_font.tres")

## Size of the Vietnamese label. The English art fills the button, so size that one with the rect.
@export_range(14, 40, 1) var font_size := 18
@export_range(16, 48, 1) var key_icon_width_pixels := 24
@export_range(16, 48, 1) var localized_font_size := 18

@onready var _art: TextureRect = $BackArt


func _ready() -> void:
	get_node("/root/GameSettings").bindings_changed.connect(_refresh)
	_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh()


func _refresh() -> void:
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
