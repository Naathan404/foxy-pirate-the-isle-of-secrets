class_name BuildingDefinition
extends Resource
## A permanent repair uses the existing story flags, which survive rest, death and saves.

const FORGE_FLAG := &"built.forge"
const MERCHANT_FLAG := &"built.merchant_tent"
const CROAK_HUT_FLAG := &"built.croak_hut"
const WAYSTONE_NAME := "Waystone"
const RESTORED_PRICE_RATIO := 0.9
## The four pillars that open a region. Only the three in `map_chain` get dearer with each one.
const WATER_PILLAR_PATH := "res://data/buildings/water_pillar.tres"
const CHAIN_PILLAR_PATHS: Array[String] = [
	"res://data/buildings/fire_pillar.tres",
	"res://data/buildings/grass_pillar.tres",
	"res://data/buildings/wind_pillar.tres",
]
## Gold for the first, second and third region opened after Coral Valley.
const CHAIN_GOLD: Array[int] = [50, 75, 100]

@export var flag: StringName
@export var title: String
@export_multiline var benefit: String
@export var initially_restored := false
@export var gold_cost := 0
@export var materials: Dictionary[BaseItem, int] = {}
## A waystone uses its flag as the arrival trigger ID in this room.
@export_file("*.tscn") var travel_scene := ""
@export_group("Region Chain")
## On: the price is `materials` plus the materials of every region already open, and the
## gold follows how many of the three regions are open.
@export var map_chain := false
## What the region this pillar opens asks for. It is added to the price of every later region.
@export var map_materials: Dictionary[BaseItem, int] = {}
## The first region opened after Coral Valley: it is always priced as the first, and the other
## pillars are always priced as if it were already open.
@export var opens_first := false


## Every waystone reads the same beside Foxy; its `title` names the place on the travel map.
func display_name() -> String:
	return title if travel_scene.is_empty() else WAYSTONE_NAME


static func discounted_price(amount: int) -> int:
	return maxi(1, roundi(amount * RESTORED_PRICE_RATIO)) if amount > 0 else 0


func is_restored(session: Node) -> bool:
	return initially_restored or session.has_story_flag(flag)


## What the repair costs right now. A chain pillar adds the materials of the regions that are
## already open, so the same pillar costs more the later the player opens it.
func repair_materials(session: Node) -> Dictionary[BaseItem, int]:
	var total: Dictionary[BaseItem, int] = materials.duplicate()
	if not map_chain:
		return total
	_add_materials(total, (load(WATER_PILLAR_PATH) as BuildingDefinition).map_materials)
	for pillar: BuildingDefinition in _open_regions(session):
		_add_materials(total, pillar.map_materials)
	return total


func repair_gold(session: Node) -> int:
	if not map_chain:
		return gold_cost
	return CHAIN_GOLD[mini(_open_chain_regions(session), CHAIN_GOLD.size() - 1)]


func can_repair(session: Node) -> bool:
	if is_restored(session) or not session.gold_wallet.can_afford(repair_gold(session)):
		return false
	var cost := repair_materials(session)
	for item: BaseItem in cost:
		if not session.inventory.has_item(item.item_id, cost[item]):
			return false
	return true


func repair(session: Node) -> bool:
	if not can_repair(session):
		return false
	var cost := repair_materials(session)
	var gold := repair_gold(session)
	var paid: Dictionary[BaseItem, int] = {}
	for item: BaseItem in cost:
		paid[item] = session.inventory.remove_item(item.item_id, cost[item])
		if paid[item] != cost[item]:
			_refund(session.inventory, paid)
			return false
	if not session.gold_wallet.try_spend(gold):
		_refund(session.inventory, paid)
		return false
	session.set_story_flag(flag)
	return true


func _open_chain_regions(session: Node) -> int:
	return _open_regions(session).size()


## The other chain pillars whose region counts as open: the first region always does.
func _open_regions(session: Node) -> Array[BuildingDefinition]:
	var open: Array[BuildingDefinition] = []
	if opens_first:
		return open
	for path: String in CHAIN_PILLAR_PATHS:
		var pillar := load(path) as BuildingDefinition
		if pillar != self and (pillar.opens_first or pillar.is_restored(session)):
			open.append(pillar)
	return open


func _add_materials(total: Dictionary[BaseItem, int], extra: Dictionary[BaseItem, int]) -> void:
	for item: BaseItem in extra:
		total[item] = total.get(item, 0) + extra[item]


func _refund(inventory: Inventory, paid: Dictionary[BaseItem, int]) -> void:
	for item: BaseItem in paid:
		inventory.add_item(item, paid[item])
