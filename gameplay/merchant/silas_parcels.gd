class_name SilasParcels
extends RefCounted
## Rules of Silas's sealed crates. A crate holds three cards and the player keeps all of them:
## materials, then ammunition or a large potion, then a prize card that may be a Charm.

enum Kind { MATERIALS, SUPPLIES, CHARM }

const PRICE := 80
const CRATES_PER_SHIPMENT := 3
## The fifth crate in a row without a Charm always has one.
const GUARANTEE_CRATES := 5
## Chances of the third card, in percent. SUPPLIES there means two large potions.
const WEIGHTS: Dictionary[Kind, int] = {Kind.SUPPLIES: 35, Kind.MATERIALS: 35, Kind.CHARM: 30}
const MIN_MATERIALS := 5
const MAX_MATERIALS := 6
const BONUS_MATERIALS := 8
const MIN_AMMUNITION := 8
const MAX_AMMUNITION := 10
const BONUS_POTIONS := 2
## Offer ids. Ammunition only appears for an owned weapon.
const AMMUNITION: Array[StringName] = [&"wooden_arrow", &"shotgun_shell"]
const LARGE_POTIONS: Array[StringName] = [
	&"healing_potion", &"stamina_potion", &"dual_essence_potion"
]


## What a crate roll depends on during the current visit.
static func make_context(
	progress: SilasProgressStore,
	stall: MerchantCatalog,
	player: Player,
	inventory: Inventory,
	discounted: bool
) -> Context:
	var context := Context.new()
	var source := progress.get_stock_source() if progress != null else null
	context.source = source if source != null else stall
	context.stall = stall
	if progress != null:
		context.areas = progress.get_visited_areas()
	context.inventory = inventory
	context.charms = player.charm_registry
	context.weapons = player.weapon_controller
	if stall.crate_price > 0:
		context.price = stall.crate_price
	if discounted:
		context.price = BuildingDefinition.discounted_price(context.price)
	return context


## Charms a crate can hold: sold by Silas, not owned yet and not on his shelf right now.
static func charm_pool(context: Context) -> Array[BaseItem]:
	var pool: Array[BaseItem] = []
	if context.charms == null:
		return pool
	for offer: MerchantOffer in context.source.get_buy_offers():
		if offer.item == null or offer.item.charm == null:
			continue
		var charm_id := offer.item.charm.charm_id
		if context.charms.get_definition(charm_id) != offer.item.charm:
			continue
		var on_shelf := context.stall.get_offer(offer.offer_id)
		if context.charms.is_owned(charm_id) or (on_shelf != null and on_shelf.buy_price > 0):
			continue
		pool.append(offer.item)
	return pool


static func is_charm_guaranteed(context: Context, state: SilasParcelState) -> bool:
	return state.crates_without_charm >= GUARANTEE_CRATES - 1 and not charm_pool(context).is_empty()


## Chance of each kind for the third card, in whole percent, exactly as the roll uses it.
static func third_card_odds(context: Context, state: SilasParcelState) -> Dictionary[Kind, int]:
	if is_charm_guaranteed(context, state):
		return {Kind.CHARM: 100}
	var weights: Dictionary[Kind, int] = WEIGHTS.duplicate()
	# Without room for potions their share goes to materials, so the Charm chance holds.
	if _potion_pool(context, BONUS_POTIONS).is_empty():
		weights[Kind.MATERIALS] += weights[Kind.SUPPLIES]
		weights.erase(Kind.SUPPLIES)
	if charm_pool(context).is_empty():
		weights.erase(Kind.CHARM)
	var total := 0
	for weight: int in weights.values():
		total += weight
	var odds: Dictionary[Kind, int] = {}
	for kind: Kind in weights:
		odds[kind] = roundi(weights[kind] * 100.0 / total)
	return odds


## Whether the second card can be anything other than more materials.
static func has_supplies(context: Context) -> bool:
	return not _ammunition_pool(context).is_empty() or not _potion_pool(context, 1).is_empty()


static func roll(context: Context, state: SilasParcelState) -> Array[Reward]:
	var random := RandomNumberGenerator.new()
	random.seed = state.get_roll_seed()
	var materials := _material_pool(context)
	var first := _materials(materials, random, MIN_MATERIALS, MAX_MATERIALS)
	# The third card is decided before the second, so its published odds always hold.
	var third := _third_card(context, state, materials, random)
	var supplies := _ammunition_pool(context)
	for potion: Reward in _potion_pool(context, 1):
		# Both cards may give the same potion, as long as the bag can take all of them.
		var shared := third.kind == Kind.SUPPLIES and potion.item == third.item
		if not shared or context.inventory.can_add_item(potion.item, third.amount + potion.amount):
			supplies.append(potion)
	var second: Reward
	if supplies.is_empty():
		second = _materials(materials, random, MIN_MATERIALS, MAX_MATERIALS)
	else:
		second = supplies[random.randi_range(0, supplies.size() - 1)]
		if not second.item is Potion:
			second.amount = random.randi_range(MIN_AMMUNITION, MAX_AMMUNITION)
	return [first, second, third]


static func _third_card(
	context: Context,
	state: SilasParcelState,
	materials: Array[BaseItem],
	random: RandomNumberGenerator
) -> Reward:
	var odds := third_card_odds(context, state)
	var ticket := random.randi_range(1, 100)
	var picked: Kind = odds.keys().back()
	for kind: Kind in odds:
		ticket -= odds[kind]
		if ticket <= 0:
			picked = kind
			break
	match picked:
		Kind.CHARM:
			var charms := charm_pool(context)
			return Reward.new(charms[random.randi_range(0, charms.size() - 1)], 1, Kind.CHARM)
		Kind.SUPPLIES:
			var potions := _potion_pool(context, BONUS_POTIONS)
			return potions[random.randi_range(0, potions.size() - 1)]
	return _materials(materials, random, BONUS_MATERIALS, BONUS_MATERIALS)


## Pays for a crate and hands over its cards, or changes nothing when that is not possible.
static func open(
	index: int, context: Context, state: SilasParcelState, wallet: GoldWallet
) -> Opening:
	var opening := Opening.new()
	if index < 0 or index >= CRATES_PER_SHIPMENT or state.is_opened(index):
		return opening
	if not wallet.can_afford(context.price):
		opening.result = MerchantTransactionService.Result.INSUFFICIENT_GOLD
		return opening
	var rewards := roll(context, state)
	if not _stow(context.inventory, rewards):
		opening.result = MerchantTransactionService.Result.INVENTORY_FULL
		return opening
	var has_charm_pool := not charm_pool(context).is_empty()
	var charm: BaseItem = null
	for reward: Reward in rewards:
		if reward.kind == Kind.CHARM:
			charm = reward.item
	# Recorded before paying: the wallet signal redraws the crates.
	state.mark_opened(index)
	if charm != null:
		state.crates_without_charm = 0
	elif has_charm_pool:
		state.crates_without_charm = mini(GUARANTEE_CRATES - 1, state.crates_without_charm + 1)
	wallet.try_spend(context.price)
	if charm != null:
		context.charms.set_owned(charm.charm.charm_id, true)
	opening.rewards = rewards
	opening.result = MerchantTransactionService.Result.SUCCESS
	return opening


## Adds every item card to the bag; when one does not fit, takes the others back out.
static func _stow(inventory: Inventory, rewards: Array[Reward]) -> bool:
	var added: Array[Reward] = []
	for reward: Reward in rewards:
		if reward.kind == Kind.CHARM:
			continue
		var leftover := inventory.add_item(reward.item, reward.amount)
		added.append(Reward.new(reward.item, reward.amount - leftover, reward.kind))
		if leftover > 0:
			for stowed: Reward in added:
				if stowed.amount > 0:
					inventory.remove_item(StringName(stowed.item.item_id), stowed.amount)
			return false
	return true


static func _material_pool(context: Context) -> Array[BaseItem]:
	var pool: Array[BaseItem] = []
	for area: StringName in SilasPurchaseOrders.AREA_MATERIALS:
		if area != SilasPurchaseOrders.STARTING_AREA and not context.areas.has(area):
			continue
		for item_id: StringName in SilasPurchaseOrders.AREA_MATERIALS[area]:
			var offer := context.source.get_sell_offer_for_item(item_id)
			if offer != null:
				pool.append(offer.item)
	return pool


## Takes the picked material out of `pool` so the cards of one crate differ.
static func _materials(
	pool: Array[BaseItem], random: RandomNumberGenerator, minimum: int, maximum: int
) -> Reward:
	var item: BaseItem = pool.pop_at(random.randi_range(0, pool.size() - 1))
	return Reward.new(item, random.randi_range(minimum, maximum), Kind.MATERIALS)


static func _ammunition_pool(context: Context) -> Array[Reward]:
	var pool: Array[Reward] = []
	for offer_id: StringName in AMMUNITION:
		var offer := context.source.get_offer(offer_id)
		if offer == null or not _owns_weapon_for(context.weapons, offer.item):
			continue
		if context.inventory.can_add_item(offer.item, MAX_AMMUNITION):
			pool.append(Reward.new(offer.item, MAX_AMMUNITION, Kind.SUPPLIES))
	return pool


## Large potions the player can still carry `amount` more of.
static func _potion_pool(context: Context, amount: int) -> Array[Reward]:
	var pool: Array[Reward] = []
	for offer_id: StringName in LARGE_POTIONS:
		var offer := context.source.get_offer(offer_id)
		if offer != null and context.inventory.can_add_item(offer.item, amount):
			pool.append(Reward.new(offer.item, amount, Kind.SUPPLIES))
	return pool


static func _owns_weapon_for(weapons: WeaponController, ammunition: BaseItem) -> bool:
	if weapons == null:
		return false
	for entry: WeaponCollectionEntry in weapons.collection:
		if entry == null or entry.definition == null:
			continue
		if not weapons.is_weapon_owned(entry.definition.weapon_id):
			continue
		for attack: AttackData in [
			entry.definition.normal_attack, entry.definition.secondary_attack
		]:
			if attack != null and String(attack.ammo_id) == ammunition.item_id:
				return true
	return false


class Context:
	extends RefCounted

	## Silas's full catalog and the stock on his shelf during this visit.
	var source: MerchantCatalog
	var stall: MerchantCatalog
	var areas: Array[StringName] = []
	var inventory: Inventory
	var charms: CharmRegistry
	var weapons: WeaponController
	var price := PRICE


class Reward:
	extends RefCounted

	var item: BaseItem
	var amount: int
	var kind: Kind

	func _init(reward_item: BaseItem, reward_amount: int, reward_kind: Kind) -> void:
		item = reward_item
		amount = reward_amount
		kind = reward_kind


class Opening:
	extends RefCounted

	var result := MerchantTransactionService.Result.INVALID_OFFER
	var rewards: Array[Reward] = []
