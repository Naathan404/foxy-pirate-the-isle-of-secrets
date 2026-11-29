class_name BuildingDefinition
extends Resource
## A permanent repair uses the existing story flags, which survive rest, death and saves.

const FORGE_FLAG := &"built.forge"
const MERCHANT_FLAG := &"built.merchant_tent"
const RESTORED_PRICE_RATIO := 0.9

@export var flag: StringName
@export var title: String
@export_multiline var benefit: String
@export var initially_restored := false
@export var gold_cost := 0
@export var materials: Dictionary[BaseItem, int] = {}
## A waystone uses its flag as the arrival trigger ID in this room.
@export_file("*.tscn") var travel_scene := ""


static func discounted_price(amount: int) -> int:
	return maxi(1, roundi(amount * RESTORED_PRICE_RATIO)) if amount > 0 else 0


func is_restored(session: Node) -> bool:
	return initially_restored or session.has_story_flag(flag)


func can_repair(session: Node) -> bool:
	if is_restored(session) or not session.gold_wallet.can_afford(gold_cost):
		return false
	for item: BaseItem in materials:
		if not session.inventory.has_item(item.item_id, materials[item]):
			return false
	return true


func repair(session: Node) -> bool:
	if not can_repair(session):
		return false
	var paid: Dictionary[BaseItem, int] = {}
	for item: BaseItem in materials:
		paid[item] = session.inventory.remove_item(item.item_id, materials[item])
		if paid[item] != materials[item]:
			_refund(session.inventory, paid)
			return false
	if not session.gold_wallet.try_spend(gold_cost):
		_refund(session.inventory, paid)
		return false
	session.set_story_flag(flag)
	return true


func _refund(inventory: Inventory, paid: Dictionary[BaseItem, int]) -> void:
	for item: BaseItem in paid:
		inventory.add_item(item, paid[item])
