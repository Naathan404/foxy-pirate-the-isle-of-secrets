class_name SilasProgressStore
extends Node

## Merchant progress. Its own file keeps the latest state between launches; the game save
## slot is the authority on New Game (reset) and Continue (restore), so a loaded game never
## keeps a purchase made after that save.
const DEFAULT_SAVE_PATH := "user://silas_progress.save"
const SAVE_VERSION := 1

@export var save_path := DEFAULT_SAVE_PATH
@export_group("Restock")
## Play time (menus and loading excluded) after which the stock changes; each wait is drawn
## at random between the two values and never shown to the player.
@export_range(30.0, 3600.0, 5.0, "suffix:s") var restock_min_seconds := 360.0
@export_range(30.0, 3600.0, 5.0, "suffix:s") var restock_max_seconds := 720.0

## Sealed crates opened, the Charm guarantee and the roll seed; saved with the game.
var parcels := SilasParcelState.new()
## Visits after the first meeting; his later stories wait for a few of them.
var return_visits := 0
var _met_silas := false
var _bow_purchased := false
var _welcome_charm_claimed := false
var _shop_stock: MerchantCatalog
var _purchase_orders: SilasPurchaseOrders
var _stock_source: MerchantCatalog
var _stock_random := RandomNumberGenerator.new()
var _stock_random_ready := false
## Set by a restock trigger; the stock is only redrawn on the next visit, when it can be seen.
var _stock_stale := false
var _restock_schedule := SilasRestockSchedule.new(restock_min_seconds, restock_max_seconds)
var _seen_buy_offer_ids: Array[StringName] = []
var _has_seen_stock := false
var _dialogue_bags: Dictionary[StringName, Array] = {}
var _last_dialogues: Dictionary[StringName, String] = {}


func _ready() -> void:
	# Apply the Inspector values; nothing has been recorded yet.
	_restock_schedule = SilasRestockSchedule.new(restock_min_seconds, restock_max_seconds)
	load_progress()


func _process(delta: float) -> void:
	# The tree is paused during menus and scene transitions, so only real play time counts.
	if _restock_schedule.advance(delta, _get_stock_random()):
		_stock_stale = true


func has_met_silas() -> bool:
	return _met_silas


func has_bow_purchase() -> bool:
	return _bow_purchased


## Returns the session stock, drawing a new one first if none exists yet or a restock trigger
## fired. `excluded_offer_ids` only matters when a new stock is drawn.
func get_shop_stock(
	source: MerchantCatalog, excluded_offer_ids: Array[StringName] = []
) -> MerchantCatalog:
	if _shop_stock == null or _stock_source != source or _stock_stale:
		return reroll_shop_stock(source, excluded_offer_ids)
	return _shop_stock


func reroll_shop_stock(
	source: MerchantCatalog, excluded_offer_ids: Array[StringName] = []
) -> MerchantCatalog:
	if source == null or not source.validate().is_empty():
		return null
	var previous := _shop_stock if _stock_source == source else null
	# The first draw after loading is not a restock: crates opened before the save stay open.
	if _shop_stock != null:
		parcels.new_shipment()
	_shop_stock = source.roll_buy_stock(_get_stock_random(), previous, excluded_offer_ids)
	_stock_source = source
	_stock_stale = false
	_purchase_orders = SilasPurchaseOrders.draw(source, get_visited_areas(), _get_stock_random())
	return _shop_stock


## The materials Silas currently pays extra for; null until a stock has been drawn.
func get_purchase_orders() -> SilasPurchaseOrders:
	return _purchase_orders


## The full catalog the current stock was drawn from.
func get_stock_source() -> MerchantCatalog:
	return _stock_source


## Silas restocks the first time Foxy reaches each area of the run.
func note_area_entered(area_id: StringName) -> void:
	if _restock_schedule.note_area_entered(area_id):
		_stock_stale = true


## Compare against what the player actually saw, not the timer or the last random roll.
func has_new_shipment() -> bool:
	return _has_seen_stock and _shop_stock != null and _buy_offer_ids() != _seen_buy_offer_ids


func mark_stock_seen() -> void:
	if _shop_stock != null:
		_seen_buy_offer_ids = _buy_offer_ids()
		_has_seen_stock = true


## Bags live on the session store so leaving Silas's room does not restart his stories.
func next_dialogue_path(channel: StringName, paths: Array[String], fallback: String) -> String:
	if paths.is_empty():
		return fallback
	# An older save may still hold lines that have since been cut.
	var bag: Array = _dialogue_bags.get(channel, []).filter(func(path): return paths.has(path))
	if bag.is_empty():
		bag = paths.duplicate()
		for index in range(bag.size() - 1, 0, -1):
			var other := _get_stock_random().randi_range(0, index)
			var entry: String = bag[index]
			bag[index] = bag[other]
			bag[other] = entry
		if bag.size() > 1 and bag.back() == _last_dialogues.get(channel, ""):
			var last: String = bag.back()
			bag[bag.size() - 1] = bag.front()
			bag[0] = last
	var selected: String = bag.pop_back()
	_dialogue_bags[channel] = bag
	_last_dialogues[channel] = selected
	return selected


func mark_met_silas() -> bool:
	if _met_silas:
		return true
	_met_silas = true
	return save_progress()




func has_claimed_welcome_charm() -> bool:
	return _welcome_charm_claimed


func mark_welcome_charm_claimed() -> bool:
	if _welcome_charm_claimed:
		return true
	_welcome_charm_claimed = true
	return save_progress()


func mark_bow_purchased() -> bool:
	if _bow_purchased:
		return true
	_bow_purchased = true
	return save_progress()


func get_save_data() -> Dictionary:
	return {
		"met_silas": _met_silas,
		"bow_purchased": _bow_purchased,
		"welcome_charm_claimed": _welcome_charm_claimed,
		"return_visits": return_visits,
		"parcels": parcels.to_data(),
	}


## Expects data already checked by GameSaveSnapshot. Stock is rerolled on the next visit.
func apply_save_data(saved: Dictionary) -> bool:
	_met_silas = bool(saved.get("met_silas", false))
	_bow_purchased = bool(saved.get("bow_purchased", false))
	_welcome_charm_claimed = bool(saved.get("welcome_charm_claimed", false))
	return_visits = int(saved.get("return_visits", 0))
	parcels.apply(saved.get("parcels"))
	_clear_shop_stock()
	return save_progress()


func reset_progress() -> bool:
	return apply_save_data({})


func load_progress() -> bool:
	_met_silas = false
	_bow_purchased = false
	_welcome_charm_claimed = false
	return_visits = 0
	parcels.apply(null)
	if not FileAccess.file_exists(save_path):
		return true
	var file := FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		push_warning("SilasProgressStore: unable to read progress save")
		return false
	var values: Dictionary = file.get_var(false)
	if values.is_empty():
		push_warning("SilasProgressStore: invalid progress save")
		return false
	_met_silas = bool(values.get(&"met_silas", false))
	_bow_purchased = bool(values.get(&"bow_purchased", false))
	_welcome_charm_claimed = bool(values.get(&"welcome_charm_claimed", false))
	return_visits = int(values.get(&"return_visits", 0))
	parcels.apply(values.get(&"parcels"))
	return true


func save_progress() -> bool:
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_warning("SilasProgressStore: unable to write progress save")
		return false
	file.store_var(
		{
			&"version": SAVE_VERSION,
			&"met_silas": _met_silas,
			&"bow_purchased": _bow_purchased,
			&"welcome_charm_claimed": _welcome_charm_claimed,
			&"return_visits": return_visits,
			&"parcels": parcels.to_data(),
		},
		false
	)
	return true


func _clear_shop_stock() -> void:
	_shop_stock = null
	_purchase_orders = null
	_stock_source = null
	_stock_stale = false
	_restock_schedule.reset()
	_seen_buy_offer_ids.clear()
	_has_seen_stock = false
	_dialogue_bags.clear()
	_last_dialogues.clear()


## Biomes Foxy has been to, as far as Silas's goods are concerned.
func get_visited_areas() -> Array[StringName]:
	var areas: Array[StringName] = []
	var manager := get_node_or_null("/root/GameManager") if is_inside_tree() else null
	if manager == null:
		return areas
	for scene_path: String in manager.map_progress.get_visited_rooms():
		for area: StringName in SilasPurchaseOrders.AREA_MATERIALS:
			if scene_path.contains("/%s/" % area) and not areas.has(area):
				areas.append(area)
	return areas


func _get_stock_random() -> RandomNumberGenerator:
	if not _stock_random_ready:
		_stock_random.randomize()
		_stock_random_ready = true
	return _stock_random


func _buy_offer_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for offer in _shop_stock.get_buy_offers():
		ids.append(offer.offer_id)
	ids.sort()
	return ids
