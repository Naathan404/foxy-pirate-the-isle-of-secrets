class_name MerchantTransactionService
extends RefCounted

## Keeps each trade atomic from the caller's perspective.
enum Result {
	SUCCESS,
	INVALID_OFFER,
	INSUFFICIENT_GOLD,
	INVENTORY_FULL,
	ALREADY_OWNED,
	NOT_OWNED,
	GOLD_CAP_REACHED,
	GRANT_FAILED,
	FAVORITE_LOCKED,
}

const TEXT := preload("res://ui/localization/game_text.gd")
var catalog: MerchantCatalog


func _init(merchant_catalog: MerchantCatalog = null) -> void:
	catalog = merchant_catalog


## Zero quantity uses the offer's default. Explicit quantities count items for quantity-priced
## offers, and bundles for all other offers.
func purchase(
	offer_id: StringName,
	inventory: Inventory,
	wallet: GoldWallet,
	weapons: WeaponController,
	quantity: int = 0,
	charms: CharmRegistry = null
) -> Result:
	var offer := _get_buy_offer(offer_id)
	if offer != null and quantity == 0:
		quantity = offer.get_default_buy_quantity()
	if offer == null or wallet == null or quantity < 1 or quantity > 99:
		return Result.INVALID_OFFER

	if offer.kind == MerchantOffer.Kind.WEAPON:
		if quantity != 1:
			return Result.INVALID_OFFER
		return _purchase_weapon(offer, wallet, weapons)
	if offer.kind == MerchantOffer.Kind.RUMOR:
		# The merchant tells the rumor himself; the sale only takes the gold.
		if quantity != 1:
			return Result.INVALID_OFFER
		return Result.SUCCESS if wallet.try_spend(offer.buy_price) else Result.INSUFFICIENT_GOLD
	if offer.item != null and offer.item.charm != null:
		var id := offer.item.charm.charm_id
		if charms == null or quantity != 1 or charms.get_definition(id) != offer.item.charm:
			return Result.INVALID_OFFER
		if charms.is_owned(id):
			return Result.ALREADY_OWNED
		if not wallet.try_spend(offer.buy_price):
			return Result.INSUFFICIENT_GOLD
		if not charms.set_owned(id, true):
			wallet.add_gold(offer.buy_price)
			return Result.GRANT_FAILED
		return Result.SUCCESS
	return _purchase_item(offer, inventory, wallet, quantity)


func _purchase_weapon(
	offer: MerchantOffer, wallet: GoldWallet, weapons: WeaponController
) -> Result:
	if weapons == null or offer.weapon == null:
		return Result.INVALID_OFFER
	if weapons.is_weapon_owned(offer.weapon.weapon_id):
		return Result.ALREADY_OWNED
	if not wallet.can_afford(offer.buy_price):
		return Result.INSUFFICIENT_GOLD
	if not wallet.try_spend(offer.buy_price):
		return Result.INSUFFICIENT_GOLD
	if not weapons.grant_weapon(offer.weapon.weapon_id):
		wallet.add_gold(offer.buy_price)
		return Result.GRANT_FAILED
	return Result.SUCCESS


func _purchase_item(
	offer: MerchantOffer, inventory: Inventory, wallet: GoldWallet, quantity: int
) -> Result:
	if inventory == null or offer.item == null:
		return Result.INVALID_OFFER
	var price := offer.get_buy_price(quantity)
	var amount := offer.get_buy_amount(quantity)
	if not wallet.can_afford(price):
		return Result.INSUFFICIENT_GOLD
	if not inventory.can_add_item(offer.item, amount):
		return Result.INVENTORY_FULL
	if not wallet.try_spend(price):
		return Result.INSUFFICIENT_GOLD
	if inventory.add_item(offer.item, amount) != 0:
		wallet.add_gold(price)
		return Result.INVENTORY_FULL
	return Result.SUCCESS


## With `orders`, items Silas is asking for are paid at the order price and count towards it.
func sell(
	offer_id: StringName,
	inventory: Inventory,
	wallet: GoldWallet,
	quantity: int = 1,
	orders: SilasPurchaseOrders = null
) -> Result:
	var offer := _get_sell_offer(offer_id)
	if (
		offer == null
		or inventory == null
		or wallet == null
		or offer.item == null
		or quantity < 1
		or quantity > 99
	):
		return Result.INVALID_OFFER
	if inventory.is_favorite("item:" + offer.item.item_id):
		return Result.FAVORITE_LOCKED
	var price := orders.quote(offer, quantity) if orders != null else offer.sell_price * quantity
	var amount := offer.trade_amount * quantity
	if not inventory.has_item(offer.item.item_id, amount):
		return Result.NOT_OWNED
	if wallet.get_balance() > GoldWallet.MAX_GOLD - price:
		return Result.GOLD_CAP_REACHED
	if inventory.remove_item(offer.item.item_id, amount) != amount:
		return Result.NOT_OWNED
	# Counted before paying: the wallet signal redraws the order notices.
	var item_id := StringName(offer.item.item_id)
	var premium := orders.premium_units(item_id, quantity) if orders != null else 0
	if premium > 0:
		orders.deliver(item_id, premium)
	if not wallet.add_gold(price):
		if premium > 0:
			orders.take_back(item_id, premium)
		inventory.add_item(offer.item, amount)
		return Result.GOLD_CAP_REACHED
	return Result.SUCCESS


func get_result_message(result: Result) -> String:
	match result:
		Result.FAVORITE_LOCKED:
			return TEXT.text("ITEM_FAVORITE_SELL_BLOCKED")
		Result.SUCCESS:
			return TEXT.text("GAME_TEXT_0853")
		Result.INSUFFICIENT_GOLD:
			return TEXT.text("GAME_TEXT_0559")
		Result.INVENTORY_FULL:
			return TEXT.text("GAME_TEXT_0543")
		Result.ALREADY_OWNED:
			return TEXT.text("GAME_TEXT_0931")
		Result.NOT_OWNED:
			return TEXT.text("GAME_TEXT_0933")
		Result.GOLD_CAP_REACHED:
			return TEXT.text("GAME_TEXT_0941")
		Result.GRANT_FAILED:
			return TEXT.text("GAME_TEXT_0861")
		_:
			return TEXT.text("GAME_TEXT_0827")


func _get_buy_offer(offer_id: StringName) -> MerchantOffer:
	if catalog == null:
		return null
	var offer := catalog.get_offer(offer_id)
	return offer if offer != null and offer.buy_price > 0 else null


func _get_sell_offer(offer_id: StringName) -> MerchantOffer:
	if catalog == null:
		return null
	var offer := catalog.get_offer(offer_id)
	return (
		offer
		if offer != null and offer.kind == MerchantOffer.Kind.ITEM and offer.sell_price > 0
		else null
	)
