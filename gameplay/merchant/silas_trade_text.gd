class_name SilasTradeText
extends RefCounted
## Sentences the Silas panel builds from an offer and the player's bag.

const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")
const ITEM_TEXT := preload("res://gameplay/merchant/silas_item_text.gd")


static func no_room_reason(item: BaseItem, inventory: Inventory) -> String:
	if item is Potion:
		var kind := (item as Potion).potion_kind
		var limit := inventory.get_potion_capacity(kind)
		if inventory.count_potions(kind) >= limit:
			return _tr("GAME_TEXT_0943") % [limit, limit]
	return _tr("GAME_TEXT_0939")


## Why one more purchase is not possible; empty when it is.
static func buy_block_reason(
	offer: MerchantOffer, quantity: int, inventory: Inventory, wallet: GoldWallet
) -> String:
	if (
		not offer.is_unique_purchase()
		and not inventory.can_add_item(offer.item, offer.get_buy_amount(quantity))
	):
		return no_room_reason(offer.item, inventory)
	return gold_reason(offer.get_buy_price(quantity), wallet)


static func gold_reason(price: int, wallet: GoldWallet) -> String:
	if wallet.can_afford(price):
		return ""
	var short := InventoryMenuFormat.grouped(price - wallet.get_balance())
	return _tr("Need %s more gold.") % short


static func sell_block_reason(
	entry: SilasSellEntry, bundles: int, gold: int, wallet: GoldWallet, inventory: Inventory = null
) -> String:
	if inventory != null and inventory.is_favorite("item:" + entry.item.item_id):
		return _tr("ITEM_FAVORITE_SELL_BLOCKED")
	if bundles < 1:
		return _tr("GAME_TEXT_0729") % entry.offer.trade_amount
	if wallet.get_balance() > GoldWallet.MAX_GOLD - gold:
		return _tr("Your gold pouch is full.")
	return ""


static func receive(offer: MerchantOffer, quantity: int) -> String:
	if offer.kind == MerchantOffer.Kind.RUMOR:
		return _tr("SILAS_RUMOR_RECEIVE")
	if offer.kind == MerchantOffer.Kind.WEAPON:
		return _tr("GAME_TEXT_0400")
	if offer.item.charm != null:
		return _tr("GAME_TEXT_0339")
	return _tr("You receive %d %s.") % [offer.get_buy_amount(quantity), offer.get_display_name()]


## Explains how a sale splits between a purchase order and the usual price.
static func sale_hint(entry: SilasSellEntry, quantity: int, premium: int) -> String:
	var item_name := _tr(entry.item.display_name)
	if premium == 0:
		return _tr("Hand over %d %s.") % [entry.offer.trade_amount * quantity, item_name]
	if premium < quantity:
		return _tr("SILAS_ORDER_SPLIT") % [premium, quantity - premium]
	return _tr("SILAS_ORDER_FILLS") % [premium, item_name]


static func unit_price(price: int, trade_amount: int) -> String:
	if trade_amount > 1:
		return _tr("%s G per %d") % [InventoryMenuFormat.grouped(price), trade_amount]
	return _tr("%s G each") % InventoryMenuFormat.grouped(price)


static func buy_tooltip(offer: MerchantOffer, state: SilasShopSlot.PriceState) -> String:
	var text := offer.get_display_name()
	if offer.trade_amount > 1:
		text += _tr("  ·  bundle of %d") % offer.trade_amount
	match state:
		SilasShopSlot.PriceState.OWNED:
			text += _tr("  ·  already owned")
		SilasShopSlot.PriceState.UNAFFORDABLE:
			text += _tr("  ·  not enough gold")
	return text


## The banner under an offer's name: its kind of goods.
static func offer_category(offer: MerchantOffer, weapons: WeaponController) -> String:
	match offer.kind:
		MerchantOffer.Kind.WEAPON:
			return _tr("Weapon")
		MerchantOffer.Kind.RUMOR:
			return _tr("SILAS_RUMOR_CATEGORY")
	return ITEM_TEXT.category(offer.item, weapons)


## How many Foxy has; for a rumor, how many Silas still has to sell.
static func owned_banner(offer: MerchantOffer, owned: int) -> String:
	if offer.kind == MerchantOffer.Kind.RUMOR:
		return _tr("SILAS_RUMOR_LEFT") % offer.rumors_left
	if offer.is_unique_purchase():
		return _tr("Owned") if owned > 0 else _tr("Not owned")
	return _tr("Have %d") % owned


static func offer_effect(offer: MerchantOffer, weapons: WeaponController) -> String:
	if offer.kind == MerchantOffer.Kind.RUMOR:
		return ""
	if offer.kind == MerchantOffer.Kind.WEAPON:
		return (
			_tr("GAME_TEXT_0965")
			% [
				InventoryMenuFormat.number(offer.weapon.stagger_damage),
				InventoryMenuFormat.number(offer.weapon.chaos_per_hit),
			]
		)
	return ITEM_TEXT.effect(offer.item, ITEM_TEXT.is_ammunition(offer.item, weapons))


static func _tr(key: String) -> String:
	return TranslationServer.translate(TOUCH_UI.key(key))
