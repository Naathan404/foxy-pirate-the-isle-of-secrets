class_name SilasSellEntry
extends RefCounted
## A carried item as shown on the Sell tab: its total count and Silas's offer, if any.

var item: BaseItem
var count: int = 0
var offer: MerchantOffer


## One entry per carried item, sellable goods first, so a sale never shifts another index.
static func collect(inventory: Inventory, catalog: MerchantCatalog) -> Array[SilasSellEntry]:
	var accepted: Array[SilasSellEntry] = []
	var refused: Array[SilasSellEntry] = []
	var seen: Dictionary[String, bool] = {}
	for slot: InventorySlot in inventory.slots:
		if slot == null or slot.is_empty() or seen.has(slot.item.item_id):
			continue
		seen[slot.item.item_id] = true
		var entry := SilasSellEntry.new()
		entry.item = slot.item
		entry.count = inventory.count_item(StringName(slot.item.item_id))
		entry.offer = catalog.get_sell_offer_for_item(StringName(slot.item.item_id))
		if entry.offer != null:
			accepted.append(entry)
		else:
			refused.append(entry)
	accepted.append_array(refused)
	return accepted
