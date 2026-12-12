extends "res://gameplay/npcs/pico/pico_equip_highlight.gd"
## Points at the next control while Pico shows Foxy the Voyage Log: the tab, the quest, Track,
## then Show on map. Same look as the Charm lesson; the player still presses every control.

const VOYAGE_HINT_TAB := "VOYAGE_GUIDE_HINT_TAB"
const VOYAGE_HINT_PICK := "VOYAGE_GUIDE_HINT_PICK"
const VOYAGE_HINT_TRACK := "VOYAGE_GUIDE_HINT_TRACK"
const VOYAGE_HINT_MAP := "VOYAGE_GUIDE_HINT_MAP"

var _quest: StoryQuest


func watch(inventory_ui: InventoryUI, quest: StoryQuest) -> void:
	_inventory_ui = inventory_ui
	_quest = quest


func _find_target() -> void:
	_target = null
	if not is_instance_valid(_inventory_ui) or not _inventory_ui.is_open():
		return
	if _inventory_ui.get_current_tab() != InventoryUI.Tab.VOYAGE:
		_target = _inventory_ui.get_tab_button(InventoryUI.Tab.VOYAGE)
		_set_hint(VOYAGE_HINT_TAB, false)
		return
	var page := _inventory_ui.get_voyage_tab()
	if page.get_selected_quest() != _quest:
		_target = page.get_quest_entry(_quest)
		_set_hint(VOYAGE_HINT_PICK, true)
	elif not _is_tracked():
		_target = page.get_track_button()
		_set_hint(VOYAGE_HINT_TRACK, false)
	else:
		_target = page.get_show_map_button()
		_set_hint(VOYAGE_HINT_MAP, false)


func _is_tracked() -> bool:
	return get_node("/root/GameManager").story_quests.is_pinned(_quest)
