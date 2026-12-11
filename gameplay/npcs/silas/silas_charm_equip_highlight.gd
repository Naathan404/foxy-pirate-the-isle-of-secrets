extends "res://gameplay/npcs/pico/pico_equip_highlight.gd"
## Points at the next control to press while Foxy sockets her first Charm. Same look as Pico's
## weapon lesson; it only reads the menu and the sockets, so the player still does every step.

const CHARM_HINT_TAB := "CHARM_EQUIP_HINT_TAB"
const CHARM_HINT_FILTER := "CHARM_EQUIP_HINT_FILTER"
const CHARM_HINT_PICK := "CHARM_EQUIP_HINT_PICK"
const CHARM_HINT_SOCKET := "CHARM_EQUIP_HINT_SOCKET"
const CHARM_HINT_EQUIP := "CHARM_EQUIP_HINT_EQUIP"
const CHARM_HINT_CLOSE := "CHARM_EQUIP_HINT_CLOSE"

var _sockets: CharmSocketManager
var _charm_id: StringName


func watch(inventory_ui: InventoryUI, sockets: CharmSocketManager, charm_id: StringName) -> void:
	_inventory_ui = inventory_ui
	_sockets = sockets
	_charm_id = charm_id


func _find_target() -> void:
	_target = null
	if not is_instance_valid(_inventory_ui) or not _inventory_ui.is_open():
		return
	if _is_socketed():
		_target = _inventory_ui.get_back_button()
		_set_hint(CHARM_HINT_CLOSE, true)
		return
	if _inventory_ui.get_current_tab() != InventoryUI.Tab.CHARMS:
		_target = _inventory_ui.get_tab_button(InventoryUI.Tab.CHARMS)
		_set_hint(CHARM_HINT_TAB, false)
		return
	_find_target_on_page(_inventory_ui.get_charms_tab())


func _find_target_on_page(page: InventoryCharmsTab) -> void:
	var cell := page.get_charm_slot(_charm_id)
	if cell == null:
		_target = page.get_all_filter()
		_set_hint(CHARM_HINT_FILTER, false)
	elif _sockets.registry.is_new(_charm_id) or page.get_selected_charm_id() != _charm_id:
		# The page may preselect the gift; the player still clicks it once to read it.
		_target = cell
		_set_hint(CHARM_HINT_PICK, false)
	elif page.get_equip_button().disabled:
		_target = page.get_free_socket_button()
		_set_hint(CHARM_HINT_SOCKET, false)
	else:
		_target = page.get_equip_button()
		_set_hint(CHARM_HINT_EQUIP, true)


func _is_socketed() -> bool:
	for socket_id: int in CharmConstants.SOCKET_UNLOCK_ORDER:
		if _sockets.get_equipped_charm(socket_id) == _charm_id:
			return true
	return false
