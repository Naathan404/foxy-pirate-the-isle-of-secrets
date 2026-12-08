extends PicoStoryMeeting
## The talk beside the victory campfire. Adds a reminder when the Key of Tides is still in
## the captain's chest, or when Tide Grapple is not in a socket to cross the broken bridge.

const KEY_ITEM_ID := &"key_tide"
const KEY_TABLE_ID := &"key_tide"
const GRAPPLE_ID := &"tide_grapple"
const KEY_LINE := "PICO_VICTORY_KEY"
const GRAPPLE_LINE := "PICO_VICTORY_GRAPPLE"
## The key reminder follows the line that sends Foxy home with it.
const KEY_AFTER_LINE := "PICO_VICTORY_006"


func _compose_lines(player_now: Player) -> PackedStringArray:
	var spoken := lines.duplicate()
	var session := get_node("/root/GameManager")
	var carried: bool = session.inventory.has_item(KEY_ITEM_ID)
	if not carried and not session.has_stone_table_key(KEY_TABLE_ID):
		var after := spoken.find(KEY_AFTER_LINE)
		spoken.insert(after + 1 if after >= 0 else spoken.size(), KEY_LINE)
	if not _is_equipped(player_now, GRAPPLE_ID):
		spoken.append(GRAPPLE_LINE)
	return spoken


func _is_equipped(player_now: Player, charm_id: StringName) -> bool:
	for socket_id: int in CharmConstants.SOCKET_UNLOCK_ORDER:
		if player_now.charm_socket_manager.get_equipped_charm(socket_id) == charm_id:
			return true
	return false
