class_name MerchantOffer
extends Resource

## One data-driven line item sold or bought by a merchant.
## A RUMOR is a tip told aloud: `item` only supplies its name, icon and description, and buying
## it grants nothing to the bag.
enum Kind { ITEM, WEAPON, RUMOR }

const TEXT := preload("res://ui/localization/game_text.gd")
@export var offer_id: StringName
@export var kind: Kind = Kind.ITEM
@export var item: BaseItem
@export var weapon: WeaponData
@export_group("Trade configuration")
## Number of items transferred by one click. Prices below apply to this whole bundle.
@export_range(1, 100000, 1) var trade_amount := 1
@export_range(0, 1000000, 1) var buy_price := 0
@export_range(0, 1000000, 1) var sell_price := 0
## When set, buy quantity counts individual items; trade_amount is the default selection.
## Other quantities combine the largest configured packs first, then single items.
@export var buy_quantity_prices: Dictionary[int, int] = {}
## Rumors left to sell, set by the merchant each visit; kept when the offer is duplicated.
@export_storage var rumors_left := 0


func get_default_buy_quantity() -> int:
	return trade_amount if not buy_quantity_prices.is_empty() else 1


func get_buy_amount(quantity: int) -> int:
	return quantity if not buy_quantity_prices.is_empty() else trade_amount * quantity


func get_buy_price(quantity: int) -> int:
	if buy_quantity_prices.is_empty():
		return buy_price * quantity
	var packs := buy_quantity_prices.keys()
	packs.sort()
	packs.reverse()
	var remaining := quantity
	var total := 0
	for pack: int in packs:
		total += floori(float(remaining) / float(pack)) * buy_quantity_prices[pack]
		remaining %= pack
	return total


func get_max_buy_quantity(gold: int, space: int, limit: int) -> int:
	var maximum := 1
	for quantity in range(1, limit + 1):
		if get_buy_amount(quantity) <= space and get_buy_price(quantity) <= gold:
			maximum = quantity
	return maximum


func get_display_name() -> String:
	if kind == Kind.WEAPON:
		return TEXT.text(weapon.display_name) if weapon != null else TEXT.text("GAME_TEXT_0875")
	return TEXT.text(item.display_name) if item != null else TEXT.text("GAME_TEXT_0874")


func get_icon() -> Texture2D:
	if kind == Kind.WEAPON:
		return weapon.icon if weapon != null else null
	return item.icon if item != null else null


func is_unique_purchase() -> bool:
	return kind != Kind.ITEM or (item != null and item.charm != null)


func is_valid() -> bool:
	if offer_id.is_empty():
		return false
	if trade_amount < 1:
		return false
	if not buy_quantity_prices.is_empty():
		if kind != Kind.ITEM or item == null or is_unique_purchase():
			return false
		if not buy_quantity_prices.has(1):
			return false
		for quantity: int in buy_quantity_prices:
			if quantity < 1 or quantity > 99 or buy_quantity_prices[quantity] <= 0:
				return false
		if get_buy_price(trade_amount) != buy_price:
			return false
	if kind == Kind.WEAPON:
		return weapon != null and not weapon.weapon_id.is_empty() and trade_amount == 1
	if kind == Kind.RUMOR:
		return item != null and trade_amount == 1
	return item != null and not item.item_id.is_empty()
