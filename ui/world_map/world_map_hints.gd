extends HFlowContainer
## Icon legends wrap as complete groups, so a key never separates from its action.

const INPUT_ICONS := preload("res://ui/shared/input_icons.gd")
const ICON_HEIGHT_PIXELS := 38.0
const GROUP_GAP_PIXELS := 24
const CONTENT_GAP_PIXELS := 5
const FONT_SIZE := 22


func _ready() -> void:
	alignment = FlowContainer.ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("h_separation", GROUP_GAP_PIXELS)
	add_theme_constant_override("v_separation", CONTENT_GAP_PIXELS)
	show_world()


func show_world() -> void:
	_clear()
	_add_hint([INPUT_ICONS.KEY_ARROWS], "Select")
	_add_hint([INPUT_ICONS.MOUSE_LEFT, INPUT_ICONS.KEY_SPACE], "Explore")
	_add_hint([INPUT_ICONS.KEY_M, INPUT_ICONS.MOUSE_RIGHT], "Close")


func show_biome() -> void:
	_clear()
	_add_hint([INPUT_ICONS.MOUSE_WHEEL], "Zoom")
	_add_hint([INPUT_ICONS.MOUSE_DRAG], "Pan")
	_add_hint([INPUT_ICONS.MOUSE_RIGHT], "Back")
	_add_hint([INPUT_ICONS.KEY_M], "Close")


func _clear() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()


func _add_hint(icons: Array[Texture2D], action: String) -> void:
	var group := HBoxContainer.new()
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_theme_constant_override("separation", CONTENT_GAP_PIXELS)
	add_child(group)
	for index in icons.size():
		if index > 0:
			_add_label(group, "/")
		var texture := icons[index]
		var icon := TextureRect.new()
		icon.texture = texture
		icon.custom_minimum_size = Vector2(
			ICON_HEIGHT_PIXELS * texture.get_width() / texture.get_height(), ICON_HEIGHT_PIXELS
		)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		group.add_child(icon)
	_add_label(group, action)


func _add_label(group: HBoxContainer, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"BodyLabel"
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_child(label)
