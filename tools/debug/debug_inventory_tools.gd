extends VBoxContainer
## Direct bag editing, using the same stack and potion limits as normal inventory changes.

const MAX_GRANT_QUANTITY := 9999
const INPUT_HEIGHT := 32.0
const ITEM_ICON_WIDTH := 24
const TIDE_PEARL := preload("res://data/items/quest/tide_pearl.tres")
const TIDE_PEARL_TARGET := 5
const FONTS := preload("res://ui/shared/ui_fonts.gd")

var _inventory: Inventory
var _weapons: WeaponController
var _items: Array[BaseItem] = []
var _filtered: Array[BaseItem] = []
var _search: LineEdit
var _picker: OptionButton
var _quantity: SpinBox
var _add: Button
var _clear: Button
var _fill_pearls: Button
var _blueprints: Button
var _details: Label
var _feedback: Label


func setup(player: Player) -> void:
	name = "InventoryTools"
	_inventory = player.get_node("Inventory") as Inventory
	_weapons = player.weapon_controller
	_items = SaveContentCatalog.get_items()
	_items.sort_custom(
		func(a: BaseItem, b: BaseItem) -> bool:
			return (a.display_name + a.item_id).naturalnocasecmp_to(b.display_name + b.item_id) < 0
	)
	add_theme_constant_override("separation", 8)
	var title := Label.new()
	title.text = "Inventory"
	add_child(title)
	_search = LineEdit.new()
	_search.placeholder_text = "Search item name or ID..."
	_search.custom_minimum_size.y = INPUT_HEIGHT
	_search.text_changed.connect(_filter_items)
	add_child(_search)
	_picker = OptionButton.new()
	_picker.fit_to_longest_item = false
	_picker.clip_text = true
	_picker.custom_minimum_size.y = INPUT_HEIGHT
	_picker.add_theme_constant_override("icon_max_width", ITEM_ICON_WIDTH)
	_picker.get_popup().add_theme_constant_override("icon_max_width", ITEM_ICON_WIDTH)
	_picker.item_selected.connect(_refresh.unbind(1))
	add_child(_picker)
	_details = Label.new()
	_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details.add_theme_font_size_override("font_size", 14)
	add_child(_details)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	_quantity = SpinBox.new()
	_quantity.min_value = 1
	_quantity.max_value = MAX_GRANT_QUANTITY
	_quantity.step = 1
	_quantity.value = 1
	_quantity.custom_minimum_size = Vector2(100, INPUT_HEIGHT)
	row.add_child(_quantity)
	_add = Button.new()
	_add.text = "Add Item"
	_add.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add.pressed.connect(_add_item)
	row.add_child(_add)
	_fill_pearls = Button.new()
	_fill_pearls.name = "FillTidePearls"
	_fill_pearls.text = "DEBUG_FILL_TIDE_PEARLS"
	_fill_pearls.tooltip_text = "DEBUG_FILL_TIDE_PEARLS_HINT"
	_fill_pearls.custom_minimum_size.y = INPUT_HEIGHT
	_fill_pearls.pressed.connect(_fill_tide_pearls)
	add_child(_fill_pearls)
	_blueprints = Button.new()
	_blueprints.name = "GrantAllBlueprints"
	_blueprints.text = "DEBUG_GRANT_ALL_BLUEPRINTS"
	_blueprints.tooltip_text = "DEBUG_GRANT_ALL_BLUEPRINTS_HINT"
	_blueprints.add_theme_font_override("font", FONTS.BODY)
	_blueprints.custom_minimum_size.y = INPUT_HEIGHT
	_blueprints.pressed.connect(_grant_all_blueprints)
	add_child(_blueprints)
	_clear = Button.new()
	_clear.text = "Clear Inventory"
	_clear.custom_minimum_size.y = INPUT_HEIGHT
	_clear.pressed.connect(_clear_inventory)
	add_child(_clear)
	_feedback = Label.new()
	_feedback.add_theme_font_override("font", FONTS.BODY)
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback.add_theme_font_size_override("font_size", 14)
	add_child(_feedback)
	_inventory.changed.connect(_refresh)
	_weapons.collection_changed.connect(_refresh)
	_filter_items("")


func _filter_items(query: String) -> void:
	var previous := _selected_item()
	_filtered.clear()
	_picker.clear()
	var search := query.strip_edges().to_lower()
	for item: BaseItem in _items:
		if (
			not search.is_empty()
			and not (
				item.display_name.to_lower().contains(search)
				or item.item_id.to_lower().contains(search)
			)
		):
			continue
		_filtered.append(item)
		_picker.add_icon_item(item.icon, item.display_name)
		_picker.set_item_tooltip(_filtered.size() - 1, item.item_id)
	if previous != null and _filtered.has(previous):
		_picker.select(_filtered.find(previous))
	elif not _filtered.is_empty():
		_picker.select(0)
	_refresh()


func _selected_item() -> BaseItem:
	if _picker == null or _picker.selected < 0 or _picker.selected >= _filtered.size():
		return null
	return _filtered[_picker.selected]


func _refresh() -> void:
	var item := _selected_item()
	_picker.disabled = _filtered.is_empty()
	_add.disabled = item == null
	_clear.disabled = _inventory.get_empty_slot_count() == _inventory.slots.size()
	_fill_pearls.disabled = _inventory.count_item(TIDE_PEARL.item_id) >= TIDE_PEARL_TARGET
	_blueprints.disabled = not _has_locked_blueprints()
	if item == null:
		_details.text = "No matching items."
	else:
		_details.text = (
			"ID: %s | Have: %d | Can add: %d"
			% [
				item.item_id,
				_inventory.count_item(item.item_id),
				_inventory.get_available_space(item),
			]
		)


func _add_item() -> void:
	if not OS.has_feature("editor") or not OS.is_debug_build():
		return
	var item := _selected_item()
	if item == null:
		return
	_quantity.apply()
	var requested := int(_quantity.value)
	var leftover := _inventory.add_item(item, requested)
	_feedback.text = "Added %d/%d %s." % [requested - leftover, requested, item.display_name]
	if leftover > 0:
		_feedback.text += " Bag space or potion limit reached."
	_refresh()


func _fill_tide_pearls() -> void:
	if not OS.has_feature("editor") or not OS.is_debug_build():
		return
	var missing := maxi(0, TIDE_PEARL_TARGET - _inventory.count_item(TIDE_PEARL.item_id))
	if missing == 0:
		return
	var leftover := _inventory.add_item(TIDE_PEARL, missing)
	_feedback.text = "DEBUG_TIDE_PEARLS_READY" if leftover == 0 else "DEBUG_TIDE_PEARLS_NO_SPACE"
	_refresh()


func _has_locked_blueprints() -> bool:
	for entry: WeaponCollectionEntry in _weapons.collection:
		if entry != null and entry.definition != null and not entry.blueprint_unlocked:
			return true
	return false


func _grant_all_blueprints() -> void:
	if not OS.has_feature("editor") or not OS.is_debug_build():
		return
	for entry: WeaponCollectionEntry in _weapons.collection:
		if entry == null or entry.definition == null or entry.blueprint_unlocked:
			continue
		_weapons.set_blueprint_unlocked(entry.definition.weapon_id, true)
	_feedback.text = "DEBUG_BLUEPRINTS_GRANTED"
	_refresh()


func _clear_inventory() -> void:
	if not OS.has_feature("editor") or not OS.is_debug_build():
		return
	_inventory.clear()
	_feedback.text = "Inventory cleared."
	_refresh()
