class_name CroakSkillTree
extends Control
## Independent branches grouped into body and alchemy. Locked nodes can still be inspected.

signal node_selected(branch_index: int, rank: int)

const TEXT := preload("res://ui/localization/game_text.gd")
const ICONS := preload("res://ui/shared/ui_icons.gd")
const STYLES := preload("res://ui/shared/ui_styles.gd")
const SELECTED_FRAME := preload("res://assets/ui/HUD_Fox/Weapons/Picked_Slot.png")
const LOCK_ICON := preload("res://assets/ui/HUD_Fox/Charms/Charm_Lock_Icon.png")
const COLUMN_PIXELS := 112.0
const ROW_PIXELS := 80.0
const HEADER_PIXELS := 96.0
const NODE_PIXELS := 64.0
const LEARNED := Color(0.65, 0.95, 0.65)
const AVAILABLE := Color(1.0, 0.84, 0.55)
const LOCKED := Color(0.5, 0.44, 0.59)

var accent_material: Material

var _catalog: CroakCatalog
var _service: CroakService
var _buttons: Array[Button] = []
var _headers: Array[Label] = []
var _selection := Vector2i.ZERO
var _branches: Array[int] = []
var _group: CroakUpgrade.Group = CroakUpgrade.Group.BODY


func present(
	catalog: CroakCatalog, service: CroakService, selected_branch: int, selected_rank: int
) -> void:
	_service = service
	_selection = Vector2i(selected_branch, selected_rank)
	var selected_group := catalog.upgrades[selected_branch].group
	if _catalog != catalog or _group != selected_group:
		_catalog = catalog
		_group = selected_group
		_build()
	for column in _branches.size():
		var upgrade := catalog.upgrades[_branches[column]]
		_headers[column].text = (
			"%s\n%d/%d"
			% [
				TEXT.text(upgrade.branch_title),
				service.level(upgrade),
				upgrade.steps.size(),
			]
		)
	for button: Button in _buttons:
		var branch: int = button.get_meta(&"branch")
		var rank: int = button.get_meta(&"rank")
		var upgrade := catalog.upgrades[branch]
		var reached := service.level(upgrade)
		var learned := rank <= reached
		var available := rank == reached + 1
		button.modulate = LEARNED if learned else (AVAILABLE if available else LOCKED)
		var icon := button.get_node("Icon") as TextureRect
		icon.material = null if learned or available else STYLES.SILHOUETTE_MATERIAL
		button.get_node("Lock").visible = not learned and not available
		button.tooltip_text = TEXT.text("CROAK_TREE_NODE") % [TEXT.text(upgrade.title), rank]
		var selected := _selection == Vector2i(branch, rank)
		button.get_node("Selection").visible = selected
		button.get_node("Learned").visible = learned
	queue_redraw()


func focus_selected() -> void:
	for button: Button in _buttons:
		if _selection == Vector2i(button.get_meta(&"branch"), button.get_meta(&"rank")):
			button.grab_focus.call_deferred()
			return


func _draw() -> void:
	if _catalog == null or _service == null:
		return
	var root_y := HEADER_PIXELS - 4.0
	draw_line(
		Vector2(COLUMN_PIXELS * 0.5, root_y),
		Vector2(COLUMN_PIXELS * (_branches.size() - 0.5), root_y),
		LOCKED,
		2.0
	)
	for column in _branches.size():
		var upgrade := _catalog.upgrades[_branches[column]]
		var x := COLUMN_PIXELS * (column + 0.5)
		draw_line(Vector2(x, root_y), Vector2(x, HEADER_PIXELS), AVAILABLE, 2.0)
		for rank in range(1, upgrade.steps.size()):
			var color := LEARNED if rank < _service.level(upgrade) else LOCKED
			var y := HEADER_PIXELS + (rank - 1) * ROW_PIXELS
			draw_line(Vector2(x, y + NODE_PIXELS), Vector2(x, y + ROW_PIXELS), color, 3.0)


func _build() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_buttons.clear()
	_headers.clear()
	_branches.clear()
	for branch in _catalog.upgrades.size():
		if _catalog.upgrades[branch].group == _group:
			_branches.append(branch)
	var max_ranks := 0
	for column in _branches.size():
		var branch := _branches[column]
		var upgrade := _catalog.upgrades[branch]
		max_ranks = maxi(max_ranks, upgrade.steps.size())
		var header := Label.new()
		header.position = Vector2(column * COLUMN_PIXELS + 4, 0)
		header.size = Vector2(COLUMN_PIXELS - 8, HEADER_PIXELS - 8)
		header.add_theme_font_size_override("font_size", 18)
		header.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		header.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(header)
		_headers.append(header)
		for rank in range(1, upgrade.steps.size() + 1):
			_add_node(column, branch, rank, upgrade.icon)
	custom_minimum_size = Vector2(
		_branches.size() * COLUMN_PIXELS, HEADER_PIXELS + max_ranks * ROW_PIXELS
	)


func _add_node(column: int, branch: int, rank: int, texture: Texture2D) -> void:
	var button := Button.new()
	button.position = Vector2(
		column * COLUMN_PIXELS + (COLUMN_PIXELS - NODE_PIXELS) * 0.5,
		HEADER_PIXELS + (rank - 1) * ROW_PIXELS
	)
	button.size = Vector2.ONE * NODE_PIXELS
	button.material = accent_material
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.set_meta(&"branch", branch)
	button.set_meta(&"rank", rank)
	var frame := StyleBoxTexture.new()
	frame.texture = ICONS.SLOT_FILLED
	for state in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, frame)
	add_child(button)
	_buttons.append(button)
	_add_texture(button, "Icon", texture, Vector2(5, 5), Vector2(54, 54))
	_add_texture(button, "Selection", SELECTED_FRAME, Vector2(-4, -4), Vector2(72, 72))
	_add_texture(button, "Lock", LOCK_ICON, Vector2(-4, 44), Vector2(22, 22))
	_add_texture(button, "Learned", ICONS.EQUIPPED_BADGE, Vector2(-4, 44), Vector2(22, 22))
	var number := Label.new()
	number.text = str(rank)
	number.position = Vector2(46, 43)
	number.add_theme_font_size_override("font_size", 18)
	number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(number)
	button.pressed.connect(node_selected.emit.bind(branch, rank))
	get_node("/root/AudioManager").bind_menu_focus(button)
	InventoryHoverFeedback.attach(button)


func _add_texture(
	button: Button, node_name: String, texture: Texture2D, origin: Vector2, extent: Vector2
) -> void:
	var art := TextureRect.new()
	art.name = node_name
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.texture = texture
	art.position = origin
	art.size = extent
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(art)
