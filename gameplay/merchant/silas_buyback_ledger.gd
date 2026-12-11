class_name SilasBuybackLedger
extends RefCounted
## Sales of the current visit, newest first. Buying one back returns exactly the items for
## exactly the gold they fetched; the shop forgets the ledger when the player leaves.

const MAX_ENTRIES := 12

var entries: Array[Sale] = []


func record(item: BaseItem, amount: int, gold: int, order_units: int) -> void:
	var sale := Sale.new()
	sale.item = item
	sale.amount = amount
	sale.gold = gold
	sale.order_units = order_units
	entries.push_front(sale)
	if entries.size() > MAX_ENTRIES:
		entries.resize(MAX_ENTRIES)


func clear() -> void:
	entries.clear()


func buy_back(
	sale: Sale, inventory: Inventory, wallet: GoldWallet, orders: SilasPurchaseOrders
) -> MerchantTransactionService.Result:
	if sale == null or not entries.has(sale) or inventory == null or wallet == null:
		return MerchantTransactionService.Result.INVALID_OFFER
	if not wallet.can_afford(sale.gold):
		return MerchantTransactionService.Result.INSUFFICIENT_GOLD
	if not inventory.can_add_item(sale.item, sale.amount):
		return MerchantTransactionService.Result.INVENTORY_FULL
	if not wallet.try_spend(sale.gold):
		return MerchantTransactionService.Result.INSUFFICIENT_GOLD
	# Removed first: the wallet and bag signals redraw the shop from this list.
	entries.erase(sale)
	if orders != null:
		orders.take_back(StringName(sale.item.item_id), sale.order_units)
	inventory.add_item(sale.item, sale.amount)
	return MerchantTransactionService.Result.SUCCESS


class Sale:
	extends RefCounted

	var item: BaseItem
	var amount := 0
	var gold := 0
	## Items of this sale that counted towards a purchase order.
	var order_units := 0
