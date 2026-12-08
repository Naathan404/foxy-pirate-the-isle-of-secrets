extends TextureRect
## Inventory-style silhouettes shared by the selector, save cards and pause menu.

const UI_ICONS := preload("res://ui/shared/ui_icons.gd")
const TEXTURES := {
	&"relaxed": UI_ICONS.DIFFICULTY_RELAXED,
	&"adventure": UI_ICONS.DIFFICULTY_ADVENTURE,
	&"challenge": UI_ICONS.DIFFICULTY_CHALLENGE,
}

var difficulty_id: StringName = DifficultyCatalog.DEFAULT_ID:
	set(value):
		difficulty_id = value
		texture = TEXTURES[value]


func _init() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture = TEXTURES[difficulty_id]
