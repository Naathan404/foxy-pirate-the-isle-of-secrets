extends RefCounted
## What the player may throw away. Quest items and favorite-locked stacks always stay.


static func is_discardable(item: BaseItem) -> bool:
	return item != null and item.type != GlobalConstants.ItemType.QUEST and not item.opens_note


static func can_discard(inventory: Inventory, index: int) -> bool:
	var slot := inventory.get_slot(index)
	if slot == null or slot.is_empty():
		return false
	return is_discardable(slot.item) and not inventory.is_favorite("item:" + slot.item.item_id)
