extends RefCounted
## Shared gameplay catalogs and font selection. Authored resources keep their source text.

const TRANSLATIONS: Array[Translation] = [
	preload("res://ui/localization/gameplay_en.tres"),
	preload("res://ui/localization/gameplay_vi.tres"),
]
const THEME := preload("res://gameplay/inventory/menu/inventory_menu_theme.tres")
const BODY := preload("res://dialog/ui/dialogue_body_font.tres")
const TITLE := preload("res://dialog/ui/dialogue_title_font.tres")
## The English display fonts lack Vietnamese glyphs; these keep their hand-drawn character.
const TITLE_VIETNAMESE := preload("res://assets/fonts/Mansalva-Regular.ttf")
const NOTE_VIETNAMESE := preload("res://assets/fonts/Mynerve-Regular.ttf")
const NOTE_HEADING_TYPE := &"HeadingLabel"

static var _english_fonts: Dictionary[StringName, Font] = {}
static var _english_title: Font


static func register() -> void:
	for translation in TRANSLATIONS:
		TranslationServer.add_translation(translation)


static func apply_fonts(locale: String) -> void:
	if _english_fonts.is_empty():
		_english_title = TITLE.base_font
		for type: StringName in THEME.get_font_type_list():
			if THEME.has_font(&"font", type):
				_english_fonts[type] = THEME.get_font(&"font", type)
	var vietnamese := locale.get_slice("_", 0) == "vi"
	var title_font: FontVariation = TITLE
	title_font.base_font = TITLE_VIETNAMESE if vietnamese else _english_title
	for type: StringName in _english_fonts:
		var replacement: Font = NOTE_VIETNAMESE if type == NOTE_HEADING_TYPE else BODY
		THEME.set_font(&"font", type, replacement if vietnamese else _english_fonts[type])
