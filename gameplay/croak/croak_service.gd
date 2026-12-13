class_name CroakService
extends RefCounted
## Owns every payment and grant at Madame Croak's cauldron. A refused brew takes nothing.

enum Result { OK, NO_GOLD, NO_MATERIALS, CARRY_FULL, BAG_FULL, MAXED, LOCKED }

var _session: Node
var _player: Player
var _inventory: Inventory
var _wallet: GoldWallet
var _discounted: bool


func _init(session: Node, player: Player, inventory: Inventory, wallet: GoldWallet) -> void:
	_session = session
	_player = player
	_inventory = inventory
	_wallet = wallet
	_discounted = session.has_story_flag(BuildingDefinition.CROAK_HUT_FLAG)


## Her repaired hut lowers the gold fee; materials are never discounted.
func price(gold_cost: int) -> int:
	return BuildingDefinition.discounted_price(gold_cost) if _discounted else gold_cost


func level(upgrade: CroakUpgrade) -> int:
	return CroakUpgrades.level(upgrade, _session)


func potion_recovery_multiplier() -> float:
	return _player.potion.recovery_multiplier if _player.potion != null else 1.0


func next_step(upgrade: CroakUpgrade) -> CroakUpgradeStep:
	var reached := level(upgrade)
	return upgrade.steps[reached] if reached < upgrade.steps.size() else null


func check_brew(recipe: CroakRecipe) -> Result:
	var kind := recipe.potion.potion_kind
	if _inventory.count_potions(kind) >= _inventory.get_potion_capacity(kind):
		return Result.CARRY_FULL
	if _inventory.get_available_space(recipe.potion) < 1:
		return Result.BAG_FULL
	return _check_payment(recipe.gold_cost, recipe.materials)


func brew(recipe: CroakRecipe) -> Result:
	var result := check_brew(recipe)
	if result != Result.OK:
		return result
	if not _pay(recipe.gold_cost, recipe.materials):
		return Result.NO_MATERIALS
	_inventory.add_item(recipe.potion, 1)
	return Result.OK


func check_upgrade(upgrade: CroakUpgrade, rank: int = 0) -> Result:
	if rank > 0 and rank != level(upgrade) + 1:
		return Result.MAXED if rank <= level(upgrade) else Result.LOCKED
	var step := next_step(upgrade)
	if step == null:
		return Result.MAXED
	return _check_payment(step.gold_cost, step.materials)


func cook(upgrade: CroakUpgrade, rank: int = 0) -> Result:
	var result := check_upgrade(upgrade, rank)
	if result != Result.OK:
		return result
	var step := next_step(upgrade)
	var reached := level(upgrade) + 1
	if not _pay(step.gold_cost, step.materials):
		return Result.NO_MATERIALS
	_session.set_story_flag(CroakUpgrades.flag(upgrade, reached))
	CroakUpgrades.apply(_player, _session)
	# The new part of the bar arrives filled, so the effect shows at once.
	if upgrade.kind == CroakUpgrade.Kind.MAX_HP:
		_player.hp.heal(upgrade.increment_at(reached))
	elif upgrade.kind == CroakUpgrade.Kind.MAX_SP:
		_player.stamina.restore(upgrade.increment_at(reached))
	return Result.OK


func _check_payment(gold_cost: int, materials: Dictionary[BaseItem, int]) -> Result:
	for item: BaseItem in materials:
		if not _inventory.has_item(item.item_id, materials[item]):
			return Result.NO_MATERIALS
	return Result.OK if _wallet.can_afford(price(gold_cost)) else Result.NO_GOLD


func _pay(gold_cost: int, materials: Dictionary[BaseItem, int]) -> bool:
	var paid: Dictionary[BaseItem, int] = {}
	for item: BaseItem in materials:
		paid[item] = _inventory.remove_item(item.item_id, materials[item])
		if paid[item] != materials[item]:
			_refund(paid)
			return false
	if not _wallet.try_spend(price(gold_cost)):
		_refund(paid)
		return false
	return true


func _refund(paid: Dictionary[BaseItem, int]) -> void:
	for item: BaseItem in paid:
		_inventory.add_item(item, paid[item])
