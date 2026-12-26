class_name InventoryItemsTab
extends Control
## Inventory page: category filters, the real bag grid, item details and the two potion loadout
## slots. Inventory owns slots and stacks; PotionComponent owns the Main/Secondary assignment.

enum Filter { ALL, CONSUMABLE, AMMUNITION, MATERIAL, QUEST }

const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")
const TEXT := preload("res://ui/localization/game_text.gd")
const DISCARD_RULES := preload("res://gameplay/inventory/discard_rules.gd")
const SLOT_SCENE: PackedScene = preload("res://gameplay/inventory/inventory_slot_ui.tscn")
const PLACEHOLDER_SCENE: PackedScene = preload("res://gameplay/inventory/menu/catalog_slot.tscn")
const GRID_COLUMNS := 5
const MIN_VISIBLE_ROWS := 4
const MAIN_TAG := "MAIN"
const SECONDARY_TAG := "2ND"
const EMPTY_LOADOUT_NAME := "empty"
const POTION_LIMIT_FULL_COLOR := Color("d98b86")
const POTION_LIMIT_COUNT_WIDTH := 62.0
const POTION_LIMIT_FONT_SIZE := 22
const POTION_LIMIT_MIN_FONT_SIZE := 12
const POTION_KIND_NAMES := {
	Potion.Kind.HEALTH: "POTION_KIND_HP",
	Potion.Kind.STAMINA: "POTION_KIND_SP",
	Potion.Kind.DUAL_ESSENCE: "POTION_KIND_DUAL",
	Potion.Kind.IRONSKIN: "POTION_KIND_IRONSKIN",
	Potion.Kind.HASTE: "POTION_KIND_HASTE",
	Potion.Kind.FRUGALITY: "POTION_KIND_FRUGALITY",
	Potion.Kind.REJUVENATION: "POTION_KIND_REJUVENATION",
}
const EMPTY_FILTER_MESSAGES := {
	Filter.ALL: "INVENTORY_EMPTY_ALL",
	Filter.CONSUMABLE: "INVENTORY_EMPTY_CONSUMABLES",
	Filter.AMMUNITION: "INVENTORY_EMPTY_AMMUNITION",
	Filter.MATERIAL: "INVENTORY_EMPTY_MATERIALS",
	Filter.QUEST: "INVENTORY_EMPTY_QUEST",
}

@export_range(1.0, 1.3, 0.01) var loadout_slot_lift: float = 1.08
@export var potion_action: StringName = &"potion"
@export var swap_action: StringName = &"swap_potion"
@export_range(0.01, 0.5, 0.01, "suffix:s") var info_fade_seconds: float = 0.12
@export_range(0.0, 1.0, 0.01) var info_fade_from_alpha: float = 0.55
## Assigned potions with no bottles left stay visible like the HUD, but dimmed.
@export_range(0.0, 1.0, 0.01) var depleted_loadout_alpha: float = 0.45

var inventory: Inventory
var potion_component: PotionComponent
var weapons: WeaponController
var slot_uis: Array[InventorySlotUI] = []
var selected_slot_index: int = -1

var _filter: Filter = Filter.ALL
var _ammo_ids: Dictionary[String, bool] = {}
var _placeholders: Array[InventoryCatalogSlot] = []
var _info_tween: Tween
var _dirty: bool = true
var _discard_index: int = -1
var _discard_item: BaseItem

var _menu_hint_icon: Texture2D

@onready var _audio := get_node("/root/AudioManager")
@onready var _grid: GridContainer = %Grid
@onready var _empty_label: Label = %EmptyLabel
@onready var _counter_label: Label = %CounterLabel
@onready var _detail: Control = %Detail
@onready var _big_icon: TextureRect = %BigIcon
@onready var _item_name: Label = %ItemName
@onready var _type_banner: Label = %TypeBanner
@onready var _stack_banner: Label = %StackBanner
@onready var _description: Label = %Description
@onready var _description_scroll: ScrollContainer = %DescriptionScroll
@onready var _carry_info: Label = %CarryInfo
@onready var _main_button: Button = %MainButton
@onready var _secondary_button: Button = %SecondaryButton
@onready var _action_hint: Label = %ActionHint
@onready var _action_menu: InventoryItemActionMenu = %ActionMenu
@onready var _menu_hint: Button = %MenuHint
@onready var _discard_dialog: InventoryDiscardDialog = %DiscardDialog
@onready var _main_loadout: Button = %MainLoadout
@onready var _main_loadout_icon: TextureRect = %MainLoadoutIcon
@onready var _main_loadout_count: Label = %MainLoadoutCount
@onready var _secondary_loadout: Button = %SecondaryLoadout
@onready var _secondary_loadout_icon: TextureRect = %SecondaryLoadoutIcon
@onready var _secondary_loadout_count: Label = %SecondaryLoadoutCount
@onready var _main_caption: Label = %MainCaption
@onready var _secondary_caption: Label = %SecondaryCaption
@onready var _potion_limits: Control = $PotionLimits
@onready var _potion_limit_cells: Dictionary[Potion.Kind, Control] = {
	Potion.Kind.HEALTH: $PotionLimits/Health,
	Potion.Kind.STAMINA: $PotionLimits/Stamina,
	Potion.Kind.DUAL_ESSENCE: $PotionLimits/DualEssence,
}
@onready var _potion_limit_counts: Dictionary[Potion.Kind, Label] = {
	Potion.Kind.HEALTH: $PotionLimits/Health/Count,
	Potion.Kind.STAMINA: $PotionLimits/Stamina/Count,
	Potion.Kind.DUAL_ESSENCE: $PotionLimits/DualEssence/Count,
}
@onready var _filter_chips: Dictionary[Filter, InventoryFilterChip] = {
	Filter.ALL: %FilterAll,
	Filter.CONSUMABLE: %FilterConsumable,
	Filter.AMMUNITION: %FilterAmmunition,
	Filter.MATERIAL: %FilterMaterial,
	Filter.QUEST: %FilterQuest,
}


func _ready() -> void:
	for filter: Filter in _filter_chips:
		_filter_chips[filter].pressed.connect(set_filter.bind(filter))
	_main_button.pressed.connect(_on_main_button_pressed)
	_secondary_button.pressed.connect(_on_secondary_button_pressed)
	_main_loadout.pressed.connect(_select_loadout_potion.bind(true))
	_secondary_loadout.pressed.connect(_select_loadout_potion.bind(false))
	_action_menu.favorite_chosen.connect(_on_favorite_chosen)
	_action_menu.discard_chosen.connect(_ask_discard)
	_action_menu.cancelled.connect(focus_default)
	_discard_dialog.confirmed.connect(_on_discard_confirmed)
	_discard_dialog.cancelled.connect(focus_default)
	visibility_changed.connect(_on_visibility_changed)
	for button: Button in [_main_button, _secondary_button]:
		InventoryHoverFeedback.attach(button)
	for button: Button in [_main_loadout, _secondary_loadout]:
		InventoryHoverFeedback.attach(button, null, loadout_slot_lift)
	_menu_hint_icon = _menu_hint.icon
	get_node("/root/GameSettings").bindings_changed.connect(_refresh_binding_captions)
	_refresh_binding_captions()
	_update_filter_chips()


func _refresh_binding_captions() -> void:
	_menu_hint.text = TEXT.text("ITEM_MENU_HINT")
	if TOUCH_UI.enabled():
		_menu_hint.icon = TOUCH_UI.TAP_ICON
		_main_caption.text = TEXT.text("ITEM_SLOT_MAIN")
		_secondary_caption.text = TEXT.text("ITEM_SLOT_BACKUP")
		return
	_menu_hint.icon = _menu_hint_icon
	_main_caption.text = (
		TEXT.text("GAME_TEXT_0479") % InventoryMenuFormat.action_key(potion_action)
	)
	_secondary_caption.text = (
		TEXT.text("GAME_TEXT_0701") % InventoryMenuFormat.action_key(swap_action)
	)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_binding_captions()
		_request_refresh()


## Binds the live data owners once. Slot UIs map 1:1 to real inventory indices.
func setup(bag: Inventory, potions: PotionComponent, weapon_controller: WeaponController) -> void:
	if is_instance_valid(inventory):
		return
	inventory = bag
	potion_component = potions
	weapons = weapon_controller
	if not is_instance_valid(inventory):
		push_error("InventoryItemsTab: inventory is not assigned")
		return

	for index in range(inventory.slots.size()):
		var slot_ui := SLOT_SCENE.instantiate() as InventorySlotUI
		slot_ui.inventory = inventory
		slot_ui.slot_index = index
		_grid.add_child(slot_ui)
		slot_ui.clicked.connect(_on_slot_clicked.bind(index))
		slot_ui.item_dropped.connect(_on_item_dropped)
		slot_ui.menu_requested.connect(_on_menu_requested.bind(index))
		slot_uis.append(slot_ui)

	inventory.changed.connect(_request_refresh)
	if is_instance_valid(potion_component):
		potion_component.equipped_potion_changed.connect(_on_potion_assignment_changed)
		potion_component.secondary_potion_changed.connect(_on_potion_assignment_changed)
	if is_instance_valid(weapons):
		weapons.collection_changed.connect(_on_weapon_collection_changed)
	_collect_ammo_ids()
	_request_refresh()


func refresh() -> void:
	_dirty = false
	_refresh_potion_limits()
	if not is_instance_valid(inventory):
		_show_unavailable()
		return

	var visible_count: int = 0
	for index in range(slot_uis.size()):
		var slot: InventorySlot = inventory.slots[index]
		var shown := _filter == Filter.ALL or (not slot.is_empty() and _matches(slot.item))
		slot_uis[index].visible = shown
		slot_uis[index].refresh(slot)
		_apply_assignment_tag(slot_uis[index], slot)
		if shown:
			visible_count += 1
	_order_favorite_slots()
	_update_placeholders(visible_count)
	_empty_label.visible = visible_count == 0
	_empty_label.text = TEXT.text(EMPTY_FILTER_MESSAGES[_filter])

	if not _is_selectable(selected_slot_index):
		selected_slot_index = -1
	_update_slot_selection()
	var used: int = inventory.slots.size() - inventory.get_empty_slot_count()
	_counter_label.text = "%d/%d" % [used, inventory.slots.size()]
	_refresh_details()
	_refresh_loadout()


## Reorder the view only: slot indices still address the real bag for selection and dragging.
func _order_favorite_slots() -> void:
	var insert_at := 0
	for favorite: bool in [true, false]:
		for index in range(slot_uis.size()):
			var slot := inventory.slots[index]
			var locked := not slot.is_empty() and inventory.is_favorite("item:" + slot.item.item_id)
			if locked == favorite:
				_grid.move_child(slot_uis[index], insert_at)
				insert_at += 1


## Always visible, independently of the selected item or active bag filter.
func _refresh_potion_limits() -> void:
	_potion_limits.visible = is_instance_valid(inventory)
	if not is_instance_valid(inventory):
		return
	for kind: Potion.Kind in _potion_limit_cells:
		var cell := _potion_limit_cells[kind]
		var count := _potion_limit_counts[kind]
		var carried := inventory.count_potions(kind)
		var limit := inventory.get_potion_capacity(kind)
		var full := carried >= limit
		count.text = "%d/%d" % [carried, limit]
		if full:
			count.add_theme_color_override("font_color", POTION_LIMIT_FULL_COLOR)
		else:
			count.remove_theme_color_override("font_color")
		InventoryMenuFormat.fit_font_size(
			count, POTION_LIMIT_COUNT_WIDTH, POTION_LIMIT_FONT_SIZE, POTION_LIMIT_MIN_FONT_SIZE
		)
		cell.tooltip_text = (
			TEXT.text("GAME_TEXT_0042")
			% [
				String(TEXT.text(POTION_KIND_NAMES[kind])).capitalize(),
				carried,
				limit,
				(
					TEXT.text("GAME_TEXT_0193")
					if full
					else TEXT.text("GAME_TEXT_0682") % (limit - carried)
				),
			]
		)


func set_filter(filter: Filter) -> void:
	cancel_drag()
	var changed := filter != _filter
	_filter = filter
	_update_filter_chips()
	refresh()
	if changed:
		InventoryMenuFx.stagger_in(_grid.get_children())


## Entrance animation played by the menu when this page appears.
func play_intro() -> void:
	InventoryMenuFx.stagger_in(_grid.get_children())
	InventoryMenuFx.pop(_big_icon, InventoryMenuFx.ICON_POP_FROM_SCALE)
	InventoryMenuFx.stagger_in([_main_loadout, _secondary_loadout])


## Moves keyboard focus into the page when the menu opens or this tab is chosen.
func focus_default() -> void:
	var target: Control = _filter_chips[_filter]
	if _is_selectable(selected_slot_index):
		target = slot_uis[selected_slot_index]
	target.grab_focus.call_deferred()


## Called whenever the menu hides this page or closes, so an in-flight drag cannot land later.
func cancel_drag() -> void:
	_action_menu.dismiss()
	_discard_dialog.dismiss()
	var viewport := get_viewport()
	if viewport == null or not viewport.gui_is_dragging():
		return
	var data: Variant = viewport.gui_get_drag_data()
	if data is Dictionary and data.get("inventory") == inventory:
		viewport.gui_cancel_drag()


func _request_refresh() -> void:
	if is_visible_in_tree():
		refresh()
	else:
		_dirty = true


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		cancel_drag()
	elif _dirty:
		refresh()


func _on_potion_assignment_changed(_potion: Potion) -> void:
	_request_refresh()


func _on_weapon_collection_changed() -> void:
	_collect_ammo_ids()
	_request_refresh()


## Ammunition has no ItemType of its own; an item counts as ammo when a known weapon attack
## consumes it through AttackData.ammo_id.
func _collect_ammo_ids() -> void:
	_ammo_ids.clear()
	if not is_instance_valid(weapons):
		return
	var definitions: Array[WeaponData] = []
	for entry: WeaponCollectionEntry in weapons.collection:
		if entry != null and entry.definition != null:
			definitions.append(entry.definition)
	for weapon: WeaponInstance in weapons.get_owned_weapons():
		if weapon.definition != null:
			definitions.append(weapon.definition)
	for definition: WeaponData in definitions:
		for attack: AttackData in [definition.normal_attack, definition.secondary_attack]:
			if attack != null and not attack.ammo_id.is_empty():
				_ammo_ids[String(attack.ammo_id)] = true


func _category(item: BaseItem) -> int:
	if _ammo_ids.has(item.item_id):
		return Filter.AMMUNITION
	match item.type:
		GlobalConstants.ItemType.CONSUMABLE:
			return Filter.CONSUMABLE
		GlobalConstants.ItemType.MATERIAL:
			return Filter.MATERIAL
		GlobalConstants.ItemType.QUEST:
			return Filter.QUEST
	# Equipment items have no dedicated filter and only appear under All.
	return -1


func _category_name(item: BaseItem) -> String:
	match _category(item):
		Filter.AMMUNITION:
			return TEXT.text("GAME_TEXT_0122")
		Filter.CONSUMABLE:
			return TEXT.text("GAME_TEXT_0241")
		Filter.MATERIAL:
			return TEXT.text("GAME_TEXT_0487")
		Filter.QUEST:
			return TEXT.text("GAME_TEXT_0632")
	return TEXT.text("GAME_TEXT_0342")


func _matches(item: BaseItem) -> bool:
	return item != null and _category(item) == _filter


func _is_selectable(index: int) -> bool:
	if index < 0 or index >= slot_uis.size() or not slot_uis[index].visible:
		return false
	var slot := inventory.get_slot(index)
	return slot != null and not slot.is_empty()


func _update_filter_chips() -> void:
	for filter: Filter in _filter_chips:
		_filter_chips[filter].set_active(filter == _filter)


func _update_placeholders(visible_count: int) -> void:
	var rows: int = maxi(MIN_VISIBLE_ROWS, ceili(float(visible_count) / GRID_COLUMNS))
	var needed: int = rows * GRID_COLUMNS - visible_count
	while _placeholders.size() < needed:
		var placeholder := PLACEHOLDER_SCENE.instantiate() as InventoryCatalogSlot
		_grid.add_child(placeholder)
		placeholder.present_placeholder()
		_placeholders.append(placeholder)
	for index in range(_placeholders.size()):
		_placeholders[index].visible = index < needed


func _apply_assignment_tag(slot_ui: InventorySlotUI, slot: InventorySlot) -> void:
	if not is_instance_valid(potion_component) or slot.is_empty() or slot.item is not Potion:
		slot_ui.set_potion_assignment("")
		return
	var potion := slot.item as Potion
	if potion_component.is_equipped(potion):
		slot_ui.set_potion_assignment(TEXT.text(MAIN_TAG), true)
	elif potion_component.is_secondary_equipped(potion):
		slot_ui.set_potion_assignment(TEXT.text(SECONDARY_TAG), false)
	else:
		slot_ui.set_potion_assignment("")


func _on_slot_clicked(index: int) -> void:
	if not _is_selectable(index):
		return
	_audio.play_bag_selection()
	var changed := index != selected_slot_index
	selected_slot_index = index
	_update_slot_selection()
	_refresh_details()
	if changed:
		_play_info_fade()


func _on_item_dropped(from_index: int, to_index: int) -> void:
	# Indices come from the slot UIs themselves, so filtered views still address real slots.
	if inventory.move_item(from_index, to_index):
		_audio.play_bag_selection()
		selected_slot_index = to_index
		refresh()
		slot_uis[to_index].play_drop_feedback()


func _update_slot_selection() -> void:
	for index in range(slot_uis.size()):
		slot_uis[index].set_selected(index == selected_slot_index)


func _play_info_fade() -> void:
	if _info_tween != null and _info_tween.is_valid():
		_info_tween.kill()
	_detail.modulate.a = info_fade_from_alpha
	_info_tween = create_tween()
	_info_tween.tween_property(_detail, "modulate:a", 1.0, info_fade_seconds)
	InventoryMenuFx.pop(_big_icon, InventoryMenuFx.ICON_POP_FROM_SCALE)


func _refresh_details() -> void:
	_action_hint.text = ""
	_action_hint.tooltip_text = ""
	_description_scroll.scroll_vertical = 0
	var slot := inventory.get_slot(selected_slot_index)
	if slot == null or slot.is_empty():
		_big_icon.texture = null
		_item_name.text = TEXT.text("GAME_TEXT_0540")
		_item_name.tooltip_text = ""
		_type_banner.text = ""
		_stack_banner.text = ""
		_description.text = TEXT.text("GAME_TEXT_0704")
		_carry_info.text = ""
		_main_button.hide()
		_secondary_button.hide()
		return

	var item := slot.item
	_big_icon.texture = item.icon
	_item_name.text = (
		TEXT.text(item.display_name)
		if not TEXT.text(item.display_name).is_empty()
		else item.item_id
	)
	_item_name.tooltip_text = _item_name.text
	_type_banner.text = _category_name(item)
	_stack_banner.text = "x%d/%d" % [slot.quantity, item.max_stack]
	_stack_banner.tooltip_text = (TEXT.text("GAME_TEXT_0826") % [slot.quantity, item.max_stack])
	_description.text = (
		TEXT.text(item.description).strip_edges()
		if not TEXT.text(item.description).strip_edges().is_empty()
		else TEXT.text("GAME_TEXT_0535")
	)
	if item is Potion:
		_show_potion_details(item as Potion)
	else:
		_carry_info.text = (TEXT.text("GAME_TEXT_0849") % inventory.count_item(item.item_id))
		_main_button.hide()
		_secondary_button.hide()
		_action_hint.text = TEXT.text("GAME_TEXT_0569")


func _on_menu_requested(at_global: Vector2, index: int) -> void:
	if not _is_selectable(index):
		return
	_on_slot_clicked(index)
	var item := inventory.get_slot(index).item
	_action_menu.open(
		at_global, inventory.is_favorite("item:" + item.item_id), DISCARD_RULES.is_discardable(item)
	)


func _on_favorite_chosen() -> void:
	var slot := inventory.get_slot(selected_slot_index)
	if slot != null and not slot.is_empty():
		inventory.toggle_favorite("item:" + slot.item.item_id)
	focus_default()


func _ask_discard() -> void:
	if not DISCARD_RULES.can_discard(inventory, selected_slot_index):
		return
	var slot := inventory.get_slot(selected_slot_index)
	_discard_index = selected_slot_index
	_discard_item = slot.item
	_discard_dialog.open(slot.item, slot.quantity)


func _on_discard_confirmed(quantity: int) -> void:
	var slot := inventory.get_slot(_discard_index)
	if DISCARD_RULES.can_discard(inventory, _discard_index) and slot.item == _discard_item:
		inventory.remove_from_slot(_discard_index, quantity)
	focus_default()


func _show_potion_details(potion: Potion) -> void:
	if is_instance_valid(potion_component):
		_description.text = PotionText.description(potion, potion_component.recovery_multiplier)
	var kind_name := TEXT.text(POTION_KIND_NAMES.get(potion.potion_kind, ""))
	# Small and large bottles share one carrying limit per kind.
	_carry_info.text = (
		TEXT.text("GAME_TEXT_0194")
		% [
			inventory.count_potions(potion.potion_kind),
			inventory.get_potion_capacity(potion.potion_kind),
			kind_name,
		]
	)
	if potion is BuffPotion:
		_show_buff_details(potion as BuffPotion)
		return
	_main_button.show()
	_secondary_button.show()
	if not is_instance_valid(potion_component):
		_main_button.disabled = true
		_secondary_button.disabled = true
		_action_hint.text = TEXT.text("GAME_TEXT_0614")
		return

	var is_main := potion_component.is_equipped(potion)
	var is_secondary := potion_component.is_secondary_equipped(potion)
	var main := potion_component.equipped_potion
	var secondary := potion_component.secondary_potion
	_main_button.disabled = false
	_secondary_button.disabled = false
	_main_button.text = (TEXT.text("GAME_TEXT_0655") if is_main else TEXT.text("GAME_TEXT_0711"))
	_secondary_button.text = (
		TEXT.text("GAME_TEXT_0654") if is_secondary else TEXT.text("GAME_TEXT_0710")
	)
	if is_main:
		_main_button.tooltip_text = (
			TEXT.text("GAME_TEXT_0226") % _potion_name(secondary)
			if secondary != null
			else TEXT.text("GAME_TEXT_0227")
		)
		_secondary_button.tooltip_text = TEXT.text("GAME_TEXT_0789")
	elif is_secondary:
		_main_button.tooltip_text = TEXT.text("GAME_TEXT_0789")
		_secondary_button.tooltip_text = TEXT.text("GAME_TEXT_0228")
	else:
		_main_button.tooltip_text = (
			TEXT.text("GAME_TEXT_0907") % _potion_name(main)
			if main != null
			else TEXT.text("GAME_TEXT_0906")
		)
		_secondary_button.tooltip_text = (
			TEXT.text("GAME_TEXT_0658") % _potion_name(secondary)
			if secondary != null
			else TEXT.text("GAME_TEXT_0908")
		)
	_action_hint.text = _loadout_summary()


func _on_main_button_pressed() -> void:
	var potion := _selected_potion()
	if potion == null or not is_instance_valid(potion_component):
		return
	if potion is BuffPotion:
		var used := potion_component.use_inventory_potion(potion as BuffPotion)
		refresh()
		_action_hint.text = (
			TEXT.text("BUFF_USED") % TEXT.text(potion.display_name)
			if used
			else (TEXT.text("BUFF_WEAKER"))
		)
		if used:
			InventoryMenuFx.pop(_big_icon, InventoryMenuFx.ICON_POP_FROM_SCALE)
		else:
			InventoryMenuFx.shake(_main_button)
		return
	var before := _loadout_state()
	var applied := (
		potion_component.unequip_potion()
		if potion_component.is_equipped(potion)
		else potion_component.equip_potion(potion)
	)
	_show_action_result(applied, _main_button, before)


func _on_secondary_button_pressed() -> void:
	var potion := _selected_potion()
	if potion == null or not is_instance_valid(potion_component):
		return
	var before := _loadout_state()
	var applied := (
		potion_component.unequip_secondary_potion()
		if potion_component.is_secondary_equipped(potion)
		else potion_component.equip_secondary_potion(potion)
	)
	_show_action_result(applied, _secondary_button, before)


func _show_buff_details(potion: BuffPotion) -> void:
	_description.text = PotionText.buff_effect(potion)
	_main_button.show()
	_secondary_button.hide()
	_main_button.text = TEXT.text("BUFF_USE")
	_main_button.tooltip_text = (
		TEXT.text("BUFF_INVENTORY_ONLY") + "\n" + (TEXT.text("BUFF_REFRESH_RULE"))
	)
	var usable := is_instance_valid(potion_component) and potion_component.buffs.can_apply(potion)
	_main_button.disabled = not usable
	_action_hint.text = TEXT.text("BUFF_REFRESH_HINT" if usable else "BUFF_WEAKER")


func _show_action_result(applied: bool, source: Button, before: Array[Potion]) -> void:
	refresh()
	if not applied:
		_audio.play_menu_cue(_audio.MenuCue.ERROR)
		_action_hint.text = TEXT.text("GAME_TEXT_0825")
		InventoryMenuFx.shake(source)
		return
	_action_hint.text = _loadout_summary()
	var after := _loadout_state()
	if after.count(null) > before.count(null):
		_audio.play_bag_selection()
	_celebrate_loadout(_main_loadout, _main_loadout_icon, before[0] != after[0])
	_celebrate_loadout(_secondary_loadout, _secondary_loadout_icon, before[1] != after[1])


func _loadout_state() -> Array[Potion]:
	return [potion_component.equipped_potion, potion_component.secondary_potion]


## Draws the eye to a loadout slot whose assignment just changed.
func _celebrate_loadout(button: Button, icon: TextureRect, changed: bool) -> void:
	if not changed:
		return
	InventoryMenuFx.pop(icon, InventoryMenuFx.BADGE_POP_FROM_SCALE)
	if icon.texture != null:
		InventoryMenuFx.burst(button)


func _loadout_summary() -> String:
	return (
		TEXT.text("GAME_TEXT_0483")
		% [
			_potion_name(potion_component.equipped_potion),
			_potion_name(potion_component.secondary_potion),
		]
	)


func _selected_potion() -> Potion:
	var slot := inventory.get_slot(selected_slot_index)
	if slot == null or slot.is_empty():
		return null
	return slot.item as Potion


func _potion_name(potion: Potion) -> String:
	return TEXT.text(potion.display_name) if potion != null else TEXT.text(EMPTY_LOADOUT_NAME)


func _refresh_loadout() -> void:
	var main: Potion = null
	var secondary: Potion = null
	if is_instance_valid(potion_component):
		main = potion_component.equipped_potion
		secondary = potion_component.secondary_potion
	_present_loadout_slot(
		_main_loadout, _main_loadout_icon, _main_loadout_count, main, TEXT.text("GAME_TEXT_0478")
	)
	_present_loadout_slot(
		_secondary_loadout,
		_secondary_loadout_icon,
		_secondary_loadout_count,
		secondary,
		TEXT.text("2nd")
	)


func _present_loadout_slot(
	button: Button, icon: TextureRect, count_label: Label, potion: Potion, slot_name: String
) -> void:
	if potion == null:
		icon.texture = null
		count_label.hide()
		button.tooltip_text = (TEXT.text("GAME_TEXT_0044") % [slot_name, slot_name])
		return
	var count: int = inventory.count_item(potion.item_id)
	icon.texture = potion.icon
	icon.modulate.a = 1.0 if count > 0 else depleted_loadout_alpha
	count_label.text = str(count)
	count_label.show()
	button.tooltip_text = (
		TEXT.text("GAME_TEXT_0052") % [slot_name, TEXT.text(potion.display_name), count]
	)


func _select_loadout_potion(main: bool) -> void:
	if not is_instance_valid(potion_component):
		return
	var potion := potion_component.equipped_potion if main else potion_component.secondary_potion
	if potion == null:
		return
	for index in range(inventory.slots.size()):
		var slot := inventory.slots[index]
		if slot.is_empty() or slot.item.item_id != potion.item_id:
			continue
		if not slot_uis[index].visible:
			set_filter(Filter.ALL)
		_on_slot_clicked(index)
		return
	_action_hint.text = (TEXT.text("GAME_TEXT_0527") % TEXT.text(potion.display_name))


func _show_unavailable() -> void:
	_potion_limits.hide()
	_counter_label.text = ""
	_empty_label.visible = true
	_empty_label.text = TEXT.text("GAME_TEXT_0442")
	_refresh_details_unbound()


func _refresh_details_unbound() -> void:
	_big_icon.texture = null
	_item_name.text = TEXT.text("GAME_TEXT_0540")
	_type_banner.text = ""
	_stack_banner.text = ""
	_description.text = ""
	_carry_info.text = ""
	_main_button.hide()
	_secondary_button.hide()
