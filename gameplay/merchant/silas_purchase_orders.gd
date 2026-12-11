class_name SilasPurchaseOrders
extends RefCounted
## Materials Silas wants right now. Each order pays a premium for a limited number of items;
## anything beyond that sells at the normal price. Drawn together with his stock, so a restock
## also brings new orders.

const ORDER_COUNT := 3
const PRICE_MULTIPLIER := 2
const MIN_WANTED := 3
const MAX_WANTED := 6
## Silas only asks for materials from places Foxy has already been. Coral Valley is the first
## area, so its materials can always be ordered.
const STARTING_AREA := &"coral_valley"
const AREA_MATERIALS: Dictionary[StringName, Array] = {
	&"coral_valley":
	[&"crab_claw", &"hermit_shell", &"skeleton_bone", &"coral", &"coconut", &"gunpowder_bag"],
	&"misty_swamp": [&"mushroom_cap", &"fireflies_tail", &"venom_vine", &"misty_swamp_weed"],
}

var orders: Array[Order] = []


## `areas` are the biomes Foxy has entered; unknown names are ignored.
static func draw(
	source: MerchantCatalog, areas: Array[StringName], random: RandomNumberGenerator
) -> SilasPurchaseOrders:
	var result := SilasPurchaseOrders.new()
	var pool: Array[MerchantOffer] = []
	for area: StringName in AREA_MATERIALS:
		if area != STARTING_AREA and not areas.has(area):
			continue
		for item_id: StringName in AREA_MATERIALS[area]:
			var offer := source.get_sell_offer_for_item(item_id)
			if offer != null and offer.trade_amount == 1 and premium_price(offer) > offer.sell_price:
				pool.append(offer)
	while result.orders.size() < ORDER_COUNT and not pool.is_empty():
		var offer: MerchantOffer = pool.pop_at(random.randi_range(0, pool.size() - 1))
		var order := Order.new()
		order.item = offer.item
		order.base_price = offer.sell_price
		order.unit_price = premium_price(offer)
		order.wanted = random.randi_range(MIN_WANTED, MAX_WANTED)
		result.orders.append(order)
	return result


## Kept below what Silas charges for the same item, even with the tent discount, so buying from
## him to fill his own order never makes gold.
static func premium_price(offer: MerchantOffer) -> int:
	var price := offer.sell_price * PRICE_MULTIPLIER
	if offer.buy_price > 0:
		price = mini(price, BuildingDefinition.discounted_price(offer.buy_price) - 1)
	return price


func find(item_id: StringName) -> Order:
	for order: Order in orders:
		if StringName(order.item.item_id) == item_id:
			return order
	return null


## How many of `amount` items would be paid at the order price.
func premium_units(item_id: StringName, amount: int) -> int:
	var order := find(item_id)
	return mini(amount, order.remaining()) if order != null else 0


## Gold for selling `quantity` bundles of `offer`.
func quote(offer: MerchantOffer, quantity: int) -> int:
	var item_id := StringName(offer.item.item_id)
	var premium := premium_units(item_id, quantity)
	if premium == 0:
		return offer.sell_price * quantity
	return premium * find(item_id).unit_price + (quantity - premium) * offer.sell_price


func deliver(item_id: StringName, units: int) -> void:
	var order := find(item_id)
	if order != null:
		order.delivered = mini(order.wanted, order.delivered + units)


## Reopens room in an order when a sale is bought back.
func take_back(item_id: StringName, units: int) -> void:
	var order := find(item_id)
	if order != null:
		order.delivered = maxi(0, order.delivered - units)


class Order:
	extends RefCounted

	var item: BaseItem
	var base_price := 0
	var unit_price := 0
	var wanted := 0
	var delivered := 0

	func remaining() -> int:
		return maxi(0, wanted - delivered)
