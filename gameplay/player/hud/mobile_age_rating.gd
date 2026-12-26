extends PanelContainer
## Age rating and play-time warning stamp that Vietnamese game releases keep on screen.

const UI_FONTS := preload("res://ui/shared/ui_fonts.gd")
## Change together with the rating granted to the release.
const AGE_RATING := "18+"
const WARNING_KEY := "MOBILE_PLAYTIME_WARNING"
const RATING_WIDTH_PIXELS := 66.0
const RATING_FONT_SIZE := 30
const WARNING_FONT_SIZE := 15
const TEXT_MARGIN_PIXELS := 12.0
const PAPER := Color("#ffe9c0")
const BACKGROUND := Color(0.08, 0.05, 0.08, 0.72)
const BORDER := Color(0.74, 0.58, 0.38, 0.9)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = BACKGROUND
	box.border_color = BORDER
	box.set_border_width_all(2)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(4)
	box.content_margin_right = TEXT_MARGIN_PIXELS
	add_theme_stylebox_override(&"panel", box)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 8)
	add_child(row)
	var rating := _label(RATING_FONT_SIZE)
	rating.text = AGE_RATING
	rating.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	rating.custom_minimum_size.x = RATING_WIDTH_PIXELS
	rating.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(rating)
	row.add_child(VSeparator.new())
	var warning := _label(WARNING_FONT_SIZE)
	warning.text = WARNING_KEY
	row.add_child(warning)


## The two languages differ in width, so the stamp follows its text.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_inside_tree():
		reset_size.call_deferred()


func _label(font_size: int) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override(&"font", UI_FONTS.HANDWRITING)
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", PAPER)
	label.add_theme_constant_override(&"line_spacing", -2)
	return label
