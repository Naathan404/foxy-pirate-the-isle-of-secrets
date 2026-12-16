extends RefCounted
## One price line shared by the menus that charge materials: icon, name and "held / needed",
## the count turning red while Foxy is short. Pass the name already translated.

const ICON_SIZE := Vector2(28, 28)
const MISSING_COLOR := Color("#f59183")


static func create(label: String, held: int, required: int, icon: Texture2D) -> HBoxContainer:
	var row := HBoxContainer.new()
	var image := TextureRect.new()
	image.texture = icon
	image.custom_minimum_size = ICON_SIZE
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var name_label := Label.new()
	name_label.text = label
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var counts := Label.new()
	counts.text = "%d / %d" % [held, required]
	if held < required:
		counts.modulate = MISSING_COLOR
	row.add_child(image)
	row.add_child(name_label)
	row.add_child(counts)
	return row
