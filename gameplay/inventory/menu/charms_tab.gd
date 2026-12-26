class_name InventoryCharmsTab
extends Control
## Charms page: the three sockets, the charm catalog and the selected charm. The button, a double
## click, a drag or a socket key all end in the same request to CharmSocketManager, which owns
## ownership, safe-location and socket rules.

enum Filter { ALL, ACTIVE, PASSIVE }

const TEXT := preload("res://ui/localization/game_text.gd")
const UI_STYLES := preload("res://ui/shared/ui_styles.gd")
const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")
const UI_ICONS := preload("res://ui/shared/ui_icons.gd")
const SLOT_SCENE: PackedScene = preload("res://gameplay/inventory/menu/catalog_slot.tscn")
const CHARM_AUDIO := preload("res://gameplay/charms/base/charm_audio.gd")
const EQUIP_SOUND: AudioStream = preload("res://assets/audio/ui/charm_equip.wav")
const EQUIP_VOLUME_DB := -14.0
const GRID_COLUMNS := 4
const MIN_VISIBLE_ROWS := 3
const CHARM_NAME_FONT_SIZE := 29
const CHARM_NAME_MIN_FONT_SIZE := 18
const ACTION_FONT_SIZE := 25
const ACTION_MIN_FONT_SIZE := 17
## Room for the anchors drawn at both ends of the button art.
const ACTION_PADDING_PIXELS := 84.0
const CONFIRM_ACTION := &"ui_accept"
## Buttons that already mean something on this page, even when a socket is bound to them.
const POINTER_BUTTONS: Array[MouseButton] = [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]
const PERCENT_SCALE := 100.0
const NO_VALUE := "—"
const LOCKED_NAME := "???"
const LOCKED_EFFECT := "Find this charm to learn what it does."
const SP_PER_SECOND_PARAM := &"sp_per_second"
const SOCKET_ACTIONS := {
	CharmConstants.SocketId.Q: &"charm_slot_q",
	CharmConstants.SocketId.SPACE: &"charm_slot_space",
	CharmConstants.SocketId.E: &"charm_slot_e",
}
const REJECTION_TEXT := {
	&"unsafe_location": "Charms can only be changed at a safe location.",
	&"socket_locked": "That socket is still locked.",
	&"charm_not_owned": "You have not acquired this charm yet.",
	&"registry_rejected": "This charm could not be changed right now.",
}

var charms: CharmSocketManager

var _filter: Filter = Filter.ALL
var _entries: Array[CharmData] = []
var _selected_id: StringName = &""
var _target_socket: int = CharmConstants.SocketId.Q
## The player clicked the target, so the page highlights it and stops choosing one. Ends with the
## next change, a drag or closing the page.
var _target_chosen: bool = false
## Cell or socket under the cursor or keyboard focus, whichever moved last.
var _pointed: Control
var _slots: Array[InventoryCatalogSlot] = []
var _awaiting_result: bool = false
var _last_rejection: StringName = &""
var _dirty: bool = true
## Charms listed first, newest first. Kept while the page stays open so a clicked cell does not
## jump away from the cursor when it stops being new.
var _pinned_ids: Array[StringName] = []

@onready var _audio := get_node("/root/AudioManager")
@onready var _drag: InventoryCharmDrag = %CharmDrag
@onready var _grid: GridContainer = %Grid
@onready var _grid_scroll: ScrollContainer = %GridScroll
@onready var _counter_label: Label = %CounterLabel
@onready var _empty_label: Label = %EmptyLabel
@onready var _safe_label: Label = %SafeLabel
@onready var _socket_count_label: Label = %SocketCountLabel
@onready var _big_icon: TextureRect = %BigIcon
@onready var _charm_name: Label = %CharmName
@onready var _type_banner: Label = %TypeBanner
@onready var _type_banner_art: TextureRect = %TypeBannerArt
@onready var _status_banner: Label = %StatusBanner
@onready var _cost_value: Label = %CostValue
@onready var _type_value: Label = %TypeValue
@onready var _socket_value: Label = %SocketValue
@onready var _cooldown_value: Label = %CooldownValue
@onready var _chance_value: Label = %ChanceValue
@onready var _owned_value: Label = %OwnedValue
@onready var _effect_scroll: ScrollContainer = %EffectScroll
@onready var _effect_text: Label = %EffectText
@onready var _action_hint: Label = %ActionHint
@onready var _action_button: Button = %ActionButton
@onready var _hint_bottom: float = _action_hint.offset_bottom
@onready var _socket_buttons: Dictionary[int, InventoryCharmSocketButton] = {
	CharmConstants.SocketId.Q: %SocketQ,
	CharmConstants.SocketId.SPACE: %SocketSpace,
	CharmConstants.SocketId.E: %SocketE,
}
@onready var _filter_chips: Dictionary[Filter, InventoryFilterChip] = {
	Filter.ALL: %FilterAll,
	Filter.ACTIVE: %FilterActive,
	Filter.PASSIVE: %FilterPassive,
}


func _ready() -> void:
	for socket_id: int in _socket_buttons:
		var button := _socket_buttons[socket_id]
		button.pressed.connect(_audio.play_bag_selection)
		button.pressed.connect(_select_socket.bind(socket_id))
		button.gui_input.connect(_on_socket_gui_input.bind(socket_id))
		_drag.bind_socket(
			button, socket_id, _draggable_in_socket.bind(socket_id), _is_unlocked.bind(socket_id)
		)
		_track_pointer(button)
	_drag.bind_return_area(_grid_scroll)
	_drag.drag_started.connect(_on_drag_started)
	_drag.drag_ended.connect(_show_drop_targets.bind(false))
	_drag.socket_hovered.connect(_preview_target)
	_drag.charm_dropped.connect(_equip_by_socket)
	_drag.charm_returned.connect(_unequip_by_drag)
	for filter: Filter in _filter_chips:
		_filter_chips[filter].pressed.connect(_set_filter.bind(filter))
	_action_button.pressed.connect(_on_action_pressed)
	_audio.bind_blocked_press(_action_button)
	visibility_changed.connect(_on_visibility_changed)
	InventoryHoverFeedback.attach(_action_button)


## Socket keys equip the pointed charm. Runs before the GUI because the default third key, Space,
## would otherwise press the focused cell.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or event.is_echo() or _drag.is_dragging():
		return
	if event is InputEventMouseButton and event.button_index in POINTER_BUTTONS:
		return
	for socket_id: int in SOCKET_ACTIONS:
		if not event.is_action_pressed(SOCKET_ACTIONS[socket_id]):
			continue
		var charm_id := _pointed_charm_id()
		# Space on a button that is not a charm still presses that button.
		if charm_id.is_empty() and not event.is_action_pressed(CONFIRM_ACTION):
			charm_id = _selected_id
		if not charm_id.is_empty() and is_instance_valid(charms):
			_equip_by_socket(charm_id, socket_id)
			get_viewport().set_input_as_handled()
		return


func setup(manager: CharmSocketManager) -> void:
	if is_instance_valid(charms):
		return
	charms = manager
	var bag := get_node("/root/GameManager").inventory as Inventory
	if is_instance_valid(bag):
		bag.changed.connect(_request_refresh)
	if is_instance_valid(charms):
		charms.loadout_changed.connect(_on_loadout_changed)
		charms.socket_unlocked.connect(_on_socket_unlocked)
		charms.safe_location_changed.connect(_on_safe_location_changed)
		charms.loadout_change_rejected.connect(_on_loadout_change_rejected)
		if is_instance_valid(charms.registry):
			charms.registry.charm_owned.connect(_on_ownership_changed)
			charms.registry.charm_ownership_removed.connect(_on_ownership_changed)
			charms.registry.charm_registered.connect(_on_ownership_changed)
			charms.registry.charm_unregistered.connect(_on_ownership_changed)
	_request_refresh()


func refresh() -> void:
	_dirty = false
	_rebuild_entries()
	if not _has_entry(_selected_id):
		_selected_id = _entries[0].charm_id if not _entries.is_empty() else &""
	_update_target()
	_refresh_grid()
	_refresh_sockets(false)
	_refresh_details()


func cancel_drag() -> void:
	_drag.cancel()


## Entrance animation played by the menu when this page appears.
func play_intro() -> void:
	InventoryMenuFx.stagger_in(_slots)
	InventoryMenuFx.stagger_in(_socket_buttons.values())
	InventoryMenuFx.pop(_big_icon, InventoryMenuFx.ICON_POP_FROM_SCALE)


func focus_default() -> void:
	var index := _index_of(_selected_id)
	var target: Control = _slots[index] if index >= 0 else _socket_buttons[_target_socket]
	target.grab_focus.call_deferred()


func get_selected_charm_id() -> StringName:
	return _selected_id


## The grid cell showing `charm_id`, or null while the current filter hides it.
func get_charm_slot(charm_id: StringName) -> Control:
	var index := _index_of(charm_id)
	return _slots[index] if index >= 0 else null


func get_all_filter() -> Control:
	return _filter_chips[Filter.ALL]


func get_equip_button() -> Button:
	return _action_button


func _request_refresh() -> void:
	if is_visible_in_tree():
		refresh()
	else:
		_dirty = true


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		_drag.cancel()
		_pinned_ids.clear()
		_target_chosen = false
		_pointed = null
		_dirty = true
	elif _dirty:
		refresh()


func _on_loadout_changed(_socket_id: int, _charm_id: StringName) -> void:
	_request_refresh()


func _on_socket_unlocked(_socket_id: int, _count: int) -> void:
	_request_refresh()


func _on_safe_location_changed(_safe: bool) -> void:
	_request_refresh()


func _on_ownership_changed(_charm_id: StringName) -> void:
	_request_refresh()


func _on_loadout_change_rejected(reason: StringName) -> void:
	if _awaiting_result:
		_last_rejection = reason


## Prototype and disabled charms stay hidden unless already owned (e.g. granted by debug tools),
## matching the registry rule that only playable charms can be acquired.
func _rebuild_entries() -> void:
	_entries.clear()
	if not is_instance_valid(charms) or not is_instance_valid(charms.registry):
		return
	var registry := charms.registry
	for charm_id: StringName in registry.get_new_ids():
		if not _pinned_ids.has(charm_id):
			_pinned_ids.push_front(charm_id)
	var visible_total: int = 0
	var owned_total: int = 0
	for charm_id: StringName in registry.get_registered_ids():
		var definition := registry.get_definition(charm_id)
		if definition == null:
			continue
		var owned := registry.is_owned(charm_id)
		if not definition.is_playable() and not owned:
			continue
		if definition.hidden_until_owned and not owned:
			continue
		if not definition.hidden_until_owned:
			visible_total += 1
			owned_total += 1 if owned else 0
		if _matches(definition):
			_entries.append(definition)
	_move_pinned_to_front()
	_prioritize_favorites()
	_counter_label.text = "%d/%d" % [owned_total, visible_total]


## Keep the existing order within each group, including the newest-charm ordering.
func _prioritize_favorites() -> void:
	var bag := get_node("/root/GameManager").inventory as Inventory
	if not is_instance_valid(bag):
		return
	var ordered: Array[CharmData] = []
	for favorite: bool in [true, false]:
		for definition: CharmData in _entries:
			if bag.is_favorite("charm:" + String(definition.charm_id)) == favorite:
				ordered.append(definition)
	_entries = ordered


func _move_pinned_to_front() -> void:
	var insert_at: int = 0
	for charm_id: StringName in _pinned_ids:
		var index := _index_of(charm_id)
		if index < 0:
			continue
		var definition := _entries[index]
		_entries.remove_at(index)
		_entries.insert(insert_at, definition)
		insert_at += 1


func _matches(definition: CharmData) -> bool:
	match _filter:
		Filter.ACTIVE:
			return definition.is_active()
		Filter.PASSIVE:
			return definition.is_passive()
	return true


func _set_filter(filter: Filter) -> void:
	var changed := filter != _filter
	_filter = filter
	for chip_filter: Filter in _filter_chips:
		_filter_chips[chip_filter].set_active(chip_filter == _filter)
	refresh()
	if changed:
		InventoryMenuFx.stagger_in(_slots)


func _refresh_grid() -> void:
	for chip_filter: Filter in _filter_chips:
		_filter_chips[chip_filter].set_active(chip_filter == _filter)
	var rows: int = maxi(MIN_VISIBLE_ROWS, ceili(float(_entries.size()) / GRID_COLUMNS))
	var cell_count: int = rows * GRID_COLUMNS
	while _slots.size() < cell_count:
		var slot := SLOT_SCENE.instantiate() as InventoryCatalogSlot
		_grid.add_child(slot)
		slot.pressed.connect(_audio.play_bag_selection)
		slot.pressed.connect(_select_index.bind(_slots.size()))
		slot.gui_input.connect(_on_cell_gui_input.bind(slot))
		_drag.bind_cell(slot, _draggable_at.bind(_slots.size()))
		_track_pointer(slot)
		_slots.append(slot)
	for index in range(_slots.size()):
		var slot := _slots[index]
		slot.visible = index < cell_count
		if index >= _entries.size():
			slot.present_placeholder()
			continue
		var definition := _entries[index]
		var owned := charms.registry.is_owned(definition.charm_id)
		var socket_id := _equipped_socket(definition.charm_id)
		slot.present(
			definition.sprite, true, not owned, UI_ICONS.EQUIPPED_BADGE if socket_id >= 0 else null
		)
		slot.set_new(charms.registry.is_new(definition.charm_id))
		slot.set_selected(definition.charm_id == _selected_id)
		slot.tooltip_text = (
			TEXT.text(definition.display_name) + _state_suffix(owned, socket_id)
			if owned
			else TEXT.text("GAME_TEXT_0868")
		)
	_empty_label.visible = _entries.is_empty()
	for index in range(_entries.size()):
		var definition := _entries[index]
		InventoryFavoriteBadge.present(
			_slots[index],
			get_node("/root/GameManager").inventory,
			(
				"charm:" + String(definition.charm_id)
				if charms.registry.is_owned(definition.charm_id)
				else ""
			)
		)


func _refresh_sockets(animate: bool) -> void:
	var unlocked_count: int = 0
	var safe := is_instance_valid(charms) and charms.can_change_loadout()
	for socket_id: int in _socket_buttons:
		var unlocked := _is_unlocked(socket_id)
		var definition := _equipped_definition(socket_id)
		unlocked_count += 1 if unlocked else 0
		var key := InventoryMenuFormat.action_key(SOCKET_ACTIONS[socket_id])
		var button := _socket_buttons[socket_id]
		var icon := definition.sprite if definition != null else null
		var is_target := socket_id == _target_socket
		button.present(
			key, icon, unlocked, is_target, is_target and _target_chosen and safe, animate
		)
		button.tooltip_text = (
			(
				TEXT.text("GAME_TEXT_0046")
				% [
					key,
					TEXT.text(definition.display_name) if definition != null else TEXT.text("empty")
				]
			)
			if unlocked
			else TEXT.text("GAME_TEXT_0045") % key
		)
	_safe_label.text = (TEXT.text("GAME_TEXT_0692") if safe else TEXT.text("GAME_TEXT_0557"))
	_socket_count_label.text = (
		TEXT.text("GAME_TEXT_0760") % [unlocked_count, CharmConstants.MAX_SOCKET_COUNT]
	)


func _select_index(index: int) -> void:
	if index < _entries.size():
		var changed := _entries[index].charm_id != _selected_id
		_selected_id = _entries[index].charm_id
		_awaiting_result = false
		charms.registry.mark_seen(_selected_id)
		refresh()
		if changed:
			InventoryMenuFx.pop(_big_icon, InventoryMenuFx.ICON_POP_FROM_SCALE)
	_scroll_to_selected()


func _select_socket(socket_id: int) -> void:
	if not _is_unlocked(socket_id):
		_action_hint.text = TEXT.text("GAME_TEXT_0800") % _socket_name(socket_id)
		InventoryMenuFx.shake(_socket_buttons[socket_id])
		return
	_target_socket = socket_id
	_target_chosen = true
	var definition := _equipped_definition(socket_id)
	if definition != null:
		if not _matches(definition):
			_set_filter(Filter.ALL)
		_selected_id = definition.charm_id
		charms.registry.mark_seen(_selected_id)
	refresh()
	_refresh_sockets(true)
	_scroll_to_selected()


## Waits a frame: after a filter change the list does not know its new height until then.
func _scroll_to_selected() -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var slot := get_charm_slot(_selected_id)
	if slot != null and is_visible_in_tree():
		_grid_scroll.ensure_control_visible(slot)


func _refresh_details() -> void:
	_effect_scroll.scroll_vertical = 0
	var definition := _selected_definition()
	if definition == null:
		_big_icon.texture = null
		_big_icon.material = null
		_type_banner_art.visible = false
		_charm_name.text = TEXT.text("GAME_TEXT_0530")
		_fit_charm_name()
		_charm_name.tooltip_text = ""
		_type_banner.text = ""
		_status_banner.text = ""
		for label: Label in [
			_cost_value, _type_value, _socket_value, _cooldown_value, _chance_value, _owned_value
		]:
			label.text = NO_VALUE
		_effect_text.text = TEXT.text("GAME_TEXT_0213")
		_set_action_text(TEXT.text("GAME_TEXT_0337"))
		_action_button.disabled = true
		_action_hint.text = ""
		return

	var owned := charms.registry.is_owned(definition.charm_id)
	var socket_id := _equipped_socket(definition.charm_id)
	_big_icon.texture = definition.sprite
	_big_icon.material = null if owned else UI_STYLES.SILHOUETTE_MATERIAL
	if not owned:
		_show_locked_details()
		_refresh_action(owned, socket_id)
		return
	_charm_name.text = TEXT.text(definition.display_name)
	_fit_charm_name()
	_charm_name.tooltip_text = TEXT.text(definition.display_name)
	_type_banner_art.visible = true
	_type_banner.text = (
		TEXT.text("GAME_TEXT_0112") if definition.is_active() else TEXT.text("GAME_TEXT_0588")
	)
	_status_banner.text = _status_text(definition, owned)
	_cost_value.text = _cost_text(definition)
	_type_value.text = _type_banner.text
	_socket_value.text = (
		_socket_name(socket_id) if socket_id >= 0 else TEXT.text("GAME_TEXT_0551")
	)
	_cooldown_value.text = (
		InventoryMenuFormat.number(definition.cooldown_seconds) + "s"
		if definition.cooldown_seconds > 0.0
		else NO_VALUE
	)
	_chance_value.text = InventoryMenuFormat.number(definition.proc_chance * PERCENT_SCALE) + "%"
	_owned_value.text = TEXT.text("CHARM_OWNED_YES" if owned else "CHARM_OWNED_NO")
	_effect_text.text = (
		TEXT.text(definition.description).strip_edges()
		if not TEXT.text(definition.description).strip_edges().is_empty()
		else TEXT.text("GAME_TEXT_0537")
	)
	_refresh_action(owned, socket_id)


## Undiscovered charms reveal nothing but their silhouette.
func _show_locked_details() -> void:
	_charm_name.text = LOCKED_NAME
	_fit_charm_name()
	_charm_name.tooltip_text = ""
	_type_banner.text = ""
	_type_banner_art.visible = false
	_status_banner.text = TEXT.text("GAME_TEXT_0560")
	for label: Label in [
		_cost_value, _type_value, _socket_value, _cooldown_value, _chance_value, _owned_value
	]:
		label.text = NO_VALUE
	_effect_text.text = TEXT.text(LOCKED_EFFECT)


func _fit_charm_name() -> void:
	InventoryMenuFormat.fit_font_size(
		_charm_name, _charm_name.size.x, CHARM_NAME_FONT_SIZE, CHARM_NAME_MIN_FONT_SIZE
	)


func _refresh_action(owned: bool, equipped_socket: int) -> void:
	var safe := charms.can_change_loadout()
	_set_action_text(_action_label(equipped_socket))
	_action_button.disabled = not owned or not safe
	_action_button.visible = safe
	# With no button, the reason takes the middle of the space the two shared.
	_action_hint.offset_bottom = _hint_bottom if safe else _action_button.offset_bottom
	if not owned:
		_action_hint.text = TEXT.text("GAME_TEXT_0934")
	elif not safe:
		_action_hint.text = TEXT.text("GAME_TEXT_0556")
	else:
		_action_hint.text = _change_hint(equipped_socket)


## Names what pressing the button will do to the target socket.
func _action_label(equipped_socket: int) -> String:
	if equipped_socket == _target_socket:
		return TEXT.text("GAME_TEXT_0870")
	var is_free := charms.get_equipped_charm(_target_socket).is_empty()
	var key := "GAME_TEXT_0341" if is_free else "CHARM_ACTION_REPLACE"
	if equipped_socket >= 0:
		key = "CHARM_ACTION_MOVE" if is_free else "CHARM_ACTION_SWAP"
	return TEXT.text(TOUCH_UI.key(key)) % _socket_name(_target_socket)


func _change_hint(equipped_socket: int) -> String:
	if equipped_socket == _target_socket:
		return TEXT.text("CHARM_HINT_UNEQUIP")
	var occupant := _equipped_definition(_target_socket)
	if occupant == null:
		return TEXT.text(TOUCH_UI.key("CHARM_HINT_EQUIP")) % _unlocked_socket_keys()
	var occupant_name := TEXT.text(occupant.display_name)
	if equipped_socket >= 0:
		var swap_hint := TEXT.text(TOUCH_UI.key("CHARM_HINT_SWAP"))
		return swap_hint % [occupant_name, _socket_name(equipped_socket)]
	return TEXT.text("CHARM_HINT_REPLACE") % occupant_name


func _unlocked_socket_keys() -> String:
	var keys := PackedStringArray()
	for socket_id: int in CharmConstants.SOCKET_UNLOCK_ORDER:
		if _is_unlocked(socket_id):
			keys.append(_socket_name(socket_id))
	return " / ".join(keys)


## The swap labels are longer than the button art in some languages and key bindings.
func _set_action_text(text: String) -> void:
	_action_button.text = text
	var font := _action_button.get_theme_font(&"font")
	var max_width := _action_button.size.x - ACTION_PADDING_PIXELS
	var font_size := ACTION_FONT_SIZE
	while (
		font_size > ACTION_MIN_FONT_SIZE
		and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > max_width
	):
		font_size -= 1
	_action_button.add_theme_font_size_override(&"font_size", font_size)


func _on_action_pressed() -> void:
	var definition := _selected_definition()
	if definition == null or not is_instance_valid(charms):
		return
	if charms.get_equipped_charm(_target_socket) == definition.charm_id:
		_unequip(_target_socket, _action_button)
	else:
		_equip(definition, _target_socket, _action_button)


## A double click does what the button says; the first click already selected the charm.
func _on_cell_gui_input(event: InputEvent, cell: InventoryCatalogSlot) -> void:
	if not _is_double_click(event):
		return
	# Swallowed so the second release does not select the cell again and hide the result.
	cell.accept_event()
	if _action_button.disabled:
		InventoryMenuFx.shake(_action_button)
	else:
		_on_action_pressed()


func _on_socket_gui_input(event: InputEvent, socket_id: int) -> void:
	if not _is_double_click(event) or _equipped_definition(socket_id) == null:
		return
	_socket_buttons[socket_id].accept_event()
	_unequip(socket_id, _socket_buttons[socket_id])


func _is_double_click(event: InputEvent) -> bool:
	var mouse := event as InputEventMouseButton
	return mouse != null and mouse.double_click and mouse.button_index == MOUSE_BUTTON_LEFT


func _on_drag_started(charm_id: StringName) -> void:
	_target_chosen = false
	_select_charm(charm_id)
	refresh()
	_show_drop_targets(true)


## Aims at the socket under the dragged charm, so the button names what a drop there will do.
func _preview_target(socket_id: int) -> void:
	if socket_id == _target_socket:
		return
	_target_socket = socket_id
	_refresh_sockets(true)
	_refresh_action(true, _equipped_socket(_selected_id))


func _show_drop_targets(dragging: bool) -> void:
	for socket_id: int in _socket_buttons:
		_socket_buttons[socket_id].set_drop_target(dragging and _is_unlocked(socket_id), dragging)


func _equip_by_socket(charm_id: StringName, socket_id: int) -> void:
	_select_charm(charm_id)
	_scroll_to_selected()
	var definition := _selected_definition()
	if charms.get_equipped_charm(socket_id) == charm_id:
		refresh()
	elif definition != null:
		_equip(definition, socket_id, _socket_buttons[socket_id])


func _unequip_by_drag(socket_id: int) -> void:
	_unequip(socket_id, _socket_buttons[socket_id])


func _select_charm(charm_id: StringName) -> void:
	_selected_id = charm_id
	charms.registry.mark_seen(charm_id)


func _equip(definition: CharmData, socket_id: int, source: Control) -> void:
	charms.registry.mark_seen(definition.charm_id)
	_begin_change()
	var changed := charms.assign_charm(definition.charm_id, socket_id)
	_end_change(changed, source)
	if not changed:
		return
	var cue := EQUIP_SOUND
	if definition.charm_id in CHARM_AUDIO.STAT_CHARMS:
		cue = CHARM_AUDIO.CUES[definition.charm_id]
	_audio.play_ui(cue, EQUIP_VOLUME_DB)
	_celebrate("GAME_TEXT_0036", definition, socket_id)


func _unequip(socket_id: int, source: Control) -> void:
	var definition := _equipped_definition(socket_id)
	if definition == null:
		return
	_begin_change()
	var changed := charms.unequip_charm(socket_id)
	_end_change(changed, source)
	if not changed:
		return
	_audio.play_bag_selection()
	_celebrate("GAME_TEXT_0043", definition, socket_id)


func _begin_change() -> void:
	_awaiting_result = true
	_last_rejection = &""


func _end_change(changed: bool, source: Control) -> void:
	_awaiting_result = false
	if changed:
		_target_chosen = false
	refresh()
	if not changed:
		_action_hint.text = TEXT.text(REJECTION_TEXT.get(_last_rejection, "GAME_TEXT_0812"))
		InventoryMenuFx.shake(source)
		_audio.play_menu_cue(_audio.MenuCue.ERROR)


func _celebrate(message: String, definition: CharmData, socket_id: int) -> void:
	_action_hint.text = (
		TEXT.text(message) % [TEXT.text(definition.display_name), _socket_name(socket_id)]
	)
	_socket_buttons[socket_id].play_change_feedback()


## Follows the selected charm unless the player picked a socket: the socket it sits in, else the
## current target while that is free, else the first free one.
func _update_target() -> void:
	if _target_chosen or not is_instance_valid(charms):
		return
	var current := _equipped_socket(_selected_id)
	if current >= 0:
		_target_socket = current
	elif not _is_free(_target_socket):
		for socket_id: int in CharmConstants.SOCKET_UNLOCK_ORDER:
			if _is_free(socket_id):
				_target_socket = socket_id
				return


func _is_unlocked(socket_id: int) -> bool:
	return is_instance_valid(charms) and charms.is_socket_unlocked(socket_id)


func _is_free(socket_id: int) -> bool:
	return _is_unlocked(socket_id) and charms.get_equipped_charm(socket_id).is_empty()


func _track_pointer(control: Control) -> void:
	control.mouse_entered.connect(_set_pointed.bind(control))
	control.focus_entered.connect(_set_pointed.bind(control))
	control.mouse_exited.connect(_clear_pointed.bind(control))


func _set_pointed(control: Control) -> void:
	_pointed = control


## Leaving a cell with the mouse hands the keys back to the focused control.
func _clear_pointed(control: Control) -> void:
	if _pointed == control:
		_pointed = get_viewport().gui_get_focus_owner()


func _pointed_charm_id() -> StringName:
	var index := _slots.find(_pointed as InventoryCatalogSlot)
	if index >= 0 and index < _entries.size():
		return _entries[index].charm_id
	for socket_id: int in _socket_buttons:
		if _socket_buttons[socket_id] == _pointed and is_instance_valid(charms):
			return charms.get_equipped_charm(socket_id)
	return &""


## Outside a safe location nothing can be picked up, so a drag never promises a change.
func _draggable_in_socket(socket_id: int) -> CharmData:
	if not is_instance_valid(charms) or not charms.can_change_loadout():
		return null
	return _equipped_definition(socket_id)


func _draggable_at(index: int) -> CharmData:
	if index >= _entries.size() or not charms.can_change_loadout():
		return null
	if not charms.registry.is_owned(_entries[index].charm_id):
		return null
	return _entries[index]


func _selected_definition() -> CharmData:
	if _selected_id.is_empty() or not is_instance_valid(charms):
		return null
	if not is_instance_valid(charms.registry):
		return null
	return charms.registry.get_definition(_selected_id)


func _equipped_definition(socket_id: int) -> CharmData:
	if not is_instance_valid(charms) or not is_instance_valid(charms.registry):
		return null
	var charm_id := charms.get_equipped_charm(socket_id)
	return charms.registry.get_definition(charm_id) if not charm_id.is_empty() else null


func _equipped_socket(charm_id: StringName) -> int:
	if not is_instance_valid(charms):
		return CharmConstants.SocketId.UNASSIGNED
	return charms.find_socket_of(charm_id)


func _has_entry(charm_id: StringName) -> bool:
	return _index_of(charm_id) >= 0


func _index_of(charm_id: StringName) -> int:
	for index in range(_entries.size()):
		if _entries[index].charm_id == charm_id:
			return index
	return -1


func _socket_name(socket_id: int) -> String:
	return InventoryMenuFormat.action_key(SOCKET_ACTIONS.get(socket_id, &""))


func _status_text(definition: CharmData, owned: bool) -> String:
	if definition.is_prototype():
		return "Prototype"
	return TEXT.text("GAME_TEXT_0580") if owned else TEXT.text("GAME_TEXT_0560")


func _state_suffix(owned: bool, socket_id: int) -> String:
	if not owned:
		return TEXT.text("GAME_TEXT_0012")
	if socket_id >= 0:
		return TEXT.text("GAME_TEXT_0010") % _socket_name(socket_id)
	return ""


func _cost_text(definition: CharmData) -> String:
	if definition.effect_params.has(SP_PER_SECOND_PARAM):
		return (
			InventoryMenuFormat.number(definition.get_param_float(SP_PER_SECOND_PARAM))
			+ TEXT.text("GAME_TEXT_0016")
		)
	if definition.resource_cost > 0.0:
		return InventoryMenuFormat.number(definition.resource_cost) + TEXT.text("GAME_TEXT_0015")
	return NO_VALUE
