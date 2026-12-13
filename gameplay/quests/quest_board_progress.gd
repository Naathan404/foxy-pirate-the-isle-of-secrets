class_name QuestBoardProgress
extends RefCounted
## Session state for the hub board. Empty offers and no active quest mean it needs repair.

signal board_changed
signal quest_accepted(quest: BoardQuest)
signal quest_completed(quest: BoardQuest)
signal quest_claimed(quest: BoardQuest)

const POOL: BoardQuestPool = preload("res://data/quests/castaway_board.tres")
const UNREPAIRED := {"offers": [], "active": "", "progress": 0}

var active: BoardQuest
var progress := 0
var _offers: Array[BoardQuest] = []
var _transacting := false


func is_repaired() -> bool:
	return active != null or not _offers.is_empty()


func get_offers() -> Array[BoardQuest]:
	return _offers.duplicate()


func is_complete() -> bool:
	return active != null and progress >= active.target_amount


func can_repair(wallet: GoldWallet, inventory: Inventory) -> bool:
	return (
		not is_repaired()
		and wallet.can_afford(POOL.repair_gold)
		and inventory.has_item(POOL.repair_item.item_id, POOL.repair_item_count)
	)


func repair(wallet: GoldWallet, inventory: Inventory) -> bool:
	if _transacting or not can_repair(wallet, inventory):
		return false
	_transacting = true
	var removed := inventory.remove_item(POOL.repair_item.item_id, POOL.repair_item_count)
	if removed != POOL.repair_item_count or not wallet.try_spend(POOL.repair_gold):
		inventory.add_item(POOL.repair_item, removed)
		_transacting = false
		return false
	_transacting = false
	_open_for_postings()
	return true


func debug_repair() -> void:
	if OS.is_debug_build() and not _transacting and not is_repaired():
		_open_for_postings()


func accept(quest: BoardQuest) -> bool:
	if _transacting or not _offers.has(quest):
		return false
	active = quest
	progress = 0
	_offers.clear()
	board_changed.emit()
	quest_accepted.emit(quest)
	return true


func record_enemy_defeated(entry: MonsterNote) -> void:
	if active == null or active.gather_item != null:
		return
	var base: MonsterNote = entry.counts_as if entry != null else null
	if active.enemies.is_empty() or entry in active.enemies or base in active.enemies:
		_advance(1)


func record_pickup(item: BaseItem, quantity: int) -> void:
	if active != null and active.gather_item != null and item.item_id == active.gather_item.item_id:
		_advance(quantity)


func debug_advance_one() -> void:
	if OS.is_debug_build() and active != null:
		_advance(1)


func claim(wallet: GoldWallet, inventory: Inventory) -> bool:
	if (
		_transacting
		or not is_complete()
		or not inventory.can_add_item(active.material, active.material_count)
	):
		return false
	# Both economy APIs emit synchronous signals. Reserve the claim until both grants settle.
	_transacting = true
	var granted := (
		active.material_count - inventory.add_item(active.material, active.material_count)
	)
	if granted != active.material_count or not wallet.add_gold(active.gold):
		inventory.remove_item(active.material.item_id, granted)
		_transacting = false
		return false
	var claimed := active
	_offers = POOL.draw(active)
	active = null
	progress = 0
	_transacting = false
	board_changed.emit()
	quest_claimed.emit(claimed)
	return true


func get_save_data() -> Dictionary:
	var offered_ids: Array[String] = []
	for quest in _offers:
		offered_ids.append(String(quest.quest_id))
	return {
		"offers": offered_ids,
		"active": String(active.quest_id) if active != null else "",
		"progress": progress,
	}


## Called with validated JSON. Replaced content must never force a second repair.
func restore(saved: Dictionary) -> void:
	_offers.clear()
	active = POOL.find_quest(StringName(saved.active))
	progress = mini(int(saved.progress), active.target_amount) if active != null else 0
	for quest_id: String in saved.offers:
		var quest := POOL.find_quest(quest_id)
		if quest != null:
			_offers.append(quest)
	if (
		active == null
		and (not String(saved.active).is_empty() or _offers.size() != saved.offers.size())
	):
		push_warning("Quest board: a saved posting was removed; drawing new offers.")
		_offers = POOL.draw()
	board_changed.emit()


func _advance(amount: int) -> void:
	if amount <= 0 or is_complete() or _transacting:
		return
	progress += mini(amount, active.target_amount - progress)
	board_changed.emit()
	if is_complete():
		quest_completed.emit(active)


func _open_for_postings() -> void:
	_offers = POOL.draw()
	board_changed.emit()
