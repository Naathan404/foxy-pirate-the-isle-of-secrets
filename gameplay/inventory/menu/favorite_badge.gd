class_name InventoryFavoriteBadge
extends Node2D
## Shows a content lock. Right-click toggles it, unless the cell opens its own menu instead.
## The overlay ignores input; its cell owns the click.

const NODE_NAME := "FavoriteBadge"
const TEXT := preload("res://ui/localization/game_text.gd")
const BADGE_SIZE_PIXELS := 24.0
const BADGE_MARGIN_PIXELS := 7.0
const LOCK_COLOR := Color("ffdc89")
const BACKGROUND_COLOR := Color("302737")

var _inventory: Inventory
var _key := ""
var _cell: Control
var _opens_menu := false


static func present(
	cell: Control, bag: Inventory, key: String, opens_menu: bool = false
) -> void:
	var badge := cell.get_node_or_null(NodePath(NODE_NAME)) as InventoryFavoriteBadge
	if badge == null:
		badge = InventoryFavoriteBadge.new()
		badge.name = NODE_NAME
		badge.z_index = 2
		cell.add_child(badge)
		badge._cell = cell
		cell.gui_input.connect(badge._on_cell_input)
		cell.resized.connect(badge._position_badge)
	badge._inventory = bag
	badge._key = key
	badge._opens_menu = opens_menu
	badge._position_badge()
	badge.visible = is_instance_valid(bag) and not key.is_empty() and bag.is_favorite(key)
	if opens_menu:
		if badge.visible:
			cell.tooltip_text += "\n" + TEXT.text("ITEM_FAVORITE_MARKED")
	elif not key.is_empty() and is_instance_valid(bag):
		cell.tooltip_text += (
			"\n" + TEXT.text("ITEM_FAVORITE_UNLOCK" if badge.visible else "ITEM_FAVORITE_LOCK")
		)
	badge.queue_redraw()


func _position_badge() -> void:
	position = Vector2(BADGE_MARGIN_PIXELS, _cell.size.y - BADGE_SIZE_PIXELS - BADGE_MARGIN_PIXELS)


func _on_cell_input(event: InputEvent) -> void:
	if (
		event is InputEventMouseButton
		and event.button_index == MOUSE_BUTTON_RIGHT
		and event.pressed
		and not _opens_menu
		and not _key.is_empty()
		and is_instance_valid(_inventory)
	):
		_inventory.toggle_favorite(_key)
		_cell.accept_event()


func _draw() -> void:
	# A drawn padlock stays crisp and needs no new texture or font glyph.
	draw_circle(Vector2.ONE * BADGE_SIZE_PIXELS * 0.5, BADGE_SIZE_PIXELS * 0.5, BACKGROUND_COLOR)
	draw_arc(Vector2(12, 10), 5.0, PI, TAU, 16, LOCK_COLOR, 2.0, true)
	draw_style_box(_body_style(), Rect2(5, 10, 14, 11))
	draw_line(Vector2(12, 14), Vector2(12, 17), BACKGROUND_COLOR, 2.0, true)


func _body_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = LOCK_COLOR
	style.set_corner_radius_all(2)
	return style
