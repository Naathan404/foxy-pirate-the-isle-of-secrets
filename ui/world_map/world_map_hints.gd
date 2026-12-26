extends HFlowContainer
## Icon legends wrap as complete groups, so a key never separates from its action.

const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")
const TEXT := preload("res://ui/localization/game_text.gd")
const INPUT_ICONS := preload("res://ui/shared/input_icons.gd")
const ICON_HEIGHT_PIXELS := 38.0
const GROUP_GAP_PIXELS := 24
const CONTENT_GAP_PIXELS := 5
const FONT_SIZE := 22
const MAP_ACTION := &"open_world_map"


func _ready() -> void:
	alignment = FlowContainer.ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("h_separation", GROUP_GAP_PIXELS)
	add_theme_constant_override("v_separation", CONTENT_GAP_PIXELS)
	show_world()


func show_world() -> void:
	_clear()
	if TOUCH_UI.enabled():
		_add_hint([], TEXT.text("MAP_HINT_TOUCH_WORLD"))
		return
	_add_hint([INPUT_ICONS.KEY_ARROWS], TEXT.text("GAME_TEXT_0702"))
	_add_hint([INPUT_ICONS.MOUSE_LEFT, INPUT_ICONS.KEY_SPACE], TEXT.text("GAME_TEXT_0352"))
	_add_hint([_map_binding(), INPUT_ICONS.MOUSE_RIGHT], TEXT.text("GAME_TEXT_0230"))


func show_biome() -> void:
	_clear()
	if TOUCH_UI.enabled():
		_add_hint([], TEXT.text("MAP_HINT_TOUCH_ROOMS"))
		return
	_add_hint([INPUT_ICONS.MOUSE_LEFT], TEXT.text("MAP_TOGGLE_PIN"))
	_add_hint([INPUT_ICONS.MOUSE_WHEEL], TEXT.text("GAME_TEXT_0945"))
	_add_hint([INPUT_ICONS.MOUSE_DRAG], TEXT.text("GAME_TEXT_0587"))
	_add_hint([INPUT_ICONS.MOUSE_RIGHT], TEXT.text("GAME_TEXT_0143"))
	_add_hint([_map_binding()], TEXT.text("GAME_TEXT_0230"))


func show_waystones() -> void:
	_clear()
	if TOUCH_UI.enabled():
		_add_hint([], TEXT.text("MAP_HINT_TOUCH_TRAVEL"))
		return
	_add_hint([INPUT_ICONS.KEY_ARROWS], TEXT.text("GAME_TEXT_0702"))
	_add_hint([INPUT_ICONS.MOUSE_LEFT, INPUT_ICONS.KEY_ENTER], TEXT.text("Open area"))
	_add_hint([INPUT_ICONS.MOUSE_RIGHT], TEXT.text("Back"))
	_add_hint([INPUT_ICONS.KEY_SPACE], TEXT.text("GAME_TEXT_0230"))


func show_waystone_biome() -> void:
	_clear()
	if TOUCH_UI.enabled():
		_add_hint([], TEXT.text("MAP_HINT_TOUCH_TRAVEL"))
		return
	_add_hint([INPUT_ICONS.MOUSE_WHEEL], TEXT.text("GAME_TEXT_0945"))
	_add_hint([INPUT_ICONS.MOUSE_DRAG], TEXT.text("GAME_TEXT_0587"))
	_add_hint([INPUT_ICONS.MOUSE_LEFT, INPUT_ICONS.KEY_ENTER], TEXT.text("Teleport"))
	_add_hint([INPUT_ICONS.MOUSE_RIGHT], TEXT.text("Back"))
	_add_hint([INPUT_ICONS.KEY_SPACE], TEXT.text("GAME_TEXT_0230"))


func _map_binding() -> Variant:
	var key := InventoryMenuFormat.action_key(MAP_ACTION)
	var icon := INPUT_ICONS.binding_image(key)
	return icon if icon != null else key


func _clear() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()


func _add_hint(bindings: Array, action: String) -> void:
	var group := HBoxContainer.new()
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_theme_constant_override("separation", CONTENT_GAP_PIXELS)
	add_child(group)
	for index in bindings.size():
		if index > 0:
			_add_label(group, "/")
		if bindings[index] is String:
			_add_label(group, bindings[index])
			continue
		var texture: Texture2D = bindings[index]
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
