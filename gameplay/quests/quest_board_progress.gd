class_name QuestBoardProgress
extends RefCounted
## Session state for the hub board. Empty offers and no active quest mean it needs repair.
## The offers stay posted behind the accepted quest; only claiming a reward draws new ones.

signal board_changed
signal quest_accepted(quest: BoardQuest)
signal quest_advanced(quest: BoardQuest)
signal quest_completed(quest: BoardQuest)
signal quest_claimed(quest: BoardQuest)

const POOL: BoardQuestPool = preload("res://data/quests/castaway_board.tres")
const UNREPAIRED := {"offers": [], "active": "", "progress": 0, "step": 0}

## Takes a BoardQuest and tells whether the player can finish it yet.
var availability := Callable()
var active: BoardQuest
var step_index := 0
var progress := 0
var _offers: Array[BoardQuest] = []
var _transacting := false


func is_repaired() -> bool:
	return active != null or not _offers.is_empty()


func get_offers() -> Array[BoardQuest]:
	return _offers.duplicate()


func get_current_step() -> BoardQuestStep:
	return active.steps[step_index] if active != null else null


func is_complete() -> bool:
	return (
		active != null
		and step_index == active.steps.size() - 1
		and progress >= get_current_step().amount
	)


## The current step's tally. A delivery counts what is carried until it is handed over.
func get_shown_count(inventory: Inventory) -> int:
	var step := get_current_step()
	if step.kind != BoardQuestStep.Kind.DELIVER or is_complete() or inventory == null:
		return progress
	return mini(inventory.count_item(step.item.item_id), step.amount)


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
	if _transacting or active != null or not _offers.has(quest):
		return false
	active = quest
	step_index = 0
	progress = 0
	board_changed.emit()
	quest_accepted.emit(quest)
	return true


## Drops the accepted quest and shows the same offers again, so dropping never rerolls them.
## Items already handed over are not returned.
func abandon() -> bool:
	if _transacting or active == null:
		return false
	# Older saves kept no offers behind the accepted quest.
	if _offers.size() != BoardQuestPool.OFFER_COUNT or not _offers.has(active):
		_offers = POOL.draw(active, availability)
	_clear_active()
	board_changed.emit()
	return true


func can_hand_in(inventory: Inventory) -> bool:
	var step := get_current_step()
	return (
		step != null
		and step.kind == BoardQuestStep.Kind.DELIVER
		and not is_complete()
		and inventory.has_item(step.item.item_id, step.amount)
	)


func hand_in(inventory: Inventory) -> bool:
	if _transacting or not can_hand_in(inventory):
		return false
	var step := get_current_step()
	_transacting = true
	var removed := inventory.remove_item(step.item.item_id, step.amount)
	if removed != step.amount:
		inventory.add_item(step.item, removed)
		_transacting = false
		return false
	_transacting = false
	_advance(step.amount)
	return true


func record_enemy_defeated(entry: MonsterNote) -> void:
	var step := get_current_step()
	if step != null and step.kind == BoardQuestStep.Kind.HUNT and step.matches_enemy(entry):
		_advance(1)


func record_pickup(item: BaseItem, quantity: int) -> void:
	var step := get_current_step()
	if (
		step != null
		and step.kind == BoardQuestStep.Kind.GATHER
		and item.item_id == step.item.item_id
	):
		_advance(quantity)


func record_campfire(room: String) -> void:
	var step := get_current_step()
	if step != null and step.kind == BoardQuestStep.Kind.VISIT and step.room == room:
		_advance(step.amount)


## `step` is the one that marked the enemy, so a mark left over from a dropped quest is ignored.
func record_bounty(step: BoardQuestStep) -> void:
	if step != null and step == get_current_step():
		_advance(1)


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
	_offers = POOL.draw(active, availability)
	_clear_active()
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
		"step": step_index,
	}


## Called with validated JSON. Replaced content must never force a second repair.
func restore(saved: Dictionary) -> void:
	_offers.clear()
	_clear_active()
	active = POOL.find_quest(StringName(saved.active))
	if active != null:
		# Saves made before postings had steps have no "step".
		step_index = clampi(int(saved.get("step", 0)), 0, active.steps.size() - 1)
		progress = mini(int(saved.progress), get_current_step().amount)
	for quest_id: String in saved.offers:
		var quest := POOL.find_quest(quest_id)
		if quest != null:
			_offers.append(quest)
	if (
		active == null
		and (not String(saved.active).is_empty() or _offers.size() != saved.offers.size())
	):
		push_warning("Quest board: a saved posting was removed; drawing new offers.")
		_offers = POOL.draw(null, availability)
	board_changed.emit()


func _clear_active() -> void:
	active = null
	step_index = 0
	progress = 0


func _advance(amount: int) -> void:
	if amount <= 0 or is_complete() or _transacting:
		return
	var required := get_current_step().amount
	progress += mini(amount, required - progress)
	var step_done := progress >= required and step_index < active.steps.size() - 1
	if step_done:
		step_index += 1
		progress = 0
	board_changed.emit()
	if step_done:
		quest_advanced.emit(active)
	elif is_complete():
		quest_completed.emit(active)


func _open_for_postings() -> void:
	_offers = POOL.draw(null, availability)
	board_changed.emit()
