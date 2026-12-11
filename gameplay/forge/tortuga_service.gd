class_name TortugaService
extends RefCounted

const TEXT := preload("res://ui/localization/game_text.gd")
## Share of the roll's gold paid again to keep the current forge, rounded up.
const KEEP_FEE_RATIO := 0.5
var catalog: TortugaCatalog
var inventory: Inventory
var wallet: GoldWallet
var weapons: WeaponController
var random := RandomNumberGenerator.new()
var _forge_material_rolls: Dictionary[StringName, Array] = {}
var _paid_forge_ingredients: Array[TortugaIngredient] = []
var _paid_weapon_id: StringName = &""
var _paid_gold := 0
var _has_paid_roll := false


func _init(
	config: TortugaCatalog, bag: Inventory, gold: GoldWallet, controller: WeaponController
) -> void:
	catalog = config
	inventory = bag
	wallet = gold
	weapons = controller
	random.randomize()


func can_pay(gold_cost: int, ingredients: Array[TortugaIngredient]) -> bool:
	if inventory == null or wallet == null or not wallet.can_afford(gold_cost):
		return false
	for ingredient in ingredients:
		if ingredient == null or not ingredient.is_valid():
			return false
		if not inventory.has_item(StringName(ingredient.item.item_id), ingredient.amount):
			return false
	return true


func craft(weapon_id: StringName) -> String:
	var recipe := catalog.get_recipe(weapon_id) if catalog != null else null
	if recipe == null or not recipe.is_valid() or weapons == null:
		return TEXT.text("GAME_TEXT_0533")
	if weapons.is_weapon_owned(weapon_id):
		return TEXT.text("GAME_TEXT_0920")
	if not weapons.is_blueprint_unlocked(weapon_id):
		return TEXT.text("GAME_TEXT_0162")
	if not can_pay(recipe.gold_cost, recipe.ingredients):
		return TEXT.text("GAME_TEXT_0558")
	if not _pay(recipe.gold_cost, recipe.ingredients):
		return TEXT.text("GAME_TEXT_0594")
	if not weapons.grant_unforged_weapon(weapon_id):
		_refund(recipe.gold_cost, recipe.ingredients)
		return TEXT.text("GAME_TEXT_0862")
	return ""


## Keep the quoted random material stable through UI refreshes and payment failures.
func get_forge_ingredients(weapon_id: StringName) -> Array[TortugaIngredient]:
	if catalog == null:
		return []
	if not _forge_material_rolls.has(weapon_id):
		_forge_material_rolls[weapon_id] = catalog.roll_forge_ingredients(weapon_id, random)
	return _forge_material_rolls[weapon_id]


## Payment happens when the pair is rolled. One of these two results can then be applied.
func roll_forges(weapon_id: StringName) -> Array[WeaponForge]:
	var result: Array[WeaponForge] = []
	if catalog == null or not catalog.is_valid() or weapons == null:
		return result
	if not weapons.is_weapon_owned(weapon_id):
		return result
	if _has_paid_roll:
		return result
	var ingredients := get_forge_ingredients(weapon_id)
	if ingredients.is_empty():
		return result
	var pool := catalog.forge_pool
	var first := pool.roll(random)
	if first == null:
		return result
	var total := 0.0
	for forge in pool.forges:
		if forge != null and forge != first:
			total += forge.drop_weight
	if total <= 0.0 or not can_pay(catalog.forge_gold_cost, ingredients):
		return result
	if not _pay(catalog.forge_gold_cost, ingredients):
		return result
	_paid_forge_ingredients = ingredients.duplicate()
	_paid_weapon_id = weapon_id
	_paid_gold = catalog.forge_gold_cost
	_has_paid_roll = true
	var roll := random.randf() * total
	for forge in pool.forges:
		if forge == null or forge == first or forge.drop_weight <= 0.0:
			continue
		roll -= forge.drop_weight
		if roll < 0.0:
			result.assign([first, forge])
			return result
	# Floating-point boundary fallback.
	for forge in pool.forges:
		if forge != null and forge != first and forge.drop_weight > 0.0:
			result.assign([first, forge])
			return result
	refund_forge_roll()
	return result


func apply_forge(weapon_id: StringName, chosen: WeaponForge) -> bool:
	if chosen == null or weapons == null or not weapons.set_weapon_forge(weapon_id, chosen):
		return false
	_finish_roll()
	return true


## Extra gold that keeping the current forge costs for the open roll; 0 without one.
func get_keep_cost() -> int:
	return ceili(_paid_gold * KEEP_FEE_RATIO) if _has_paid_roll else 0


## Ends the open roll without replacing the weapon's forge. The roll stays paid and the extra
## fee is charged; returns false (and charges nothing) without a forge to keep or enough gold.
func keep_current_forge() -> bool:
	if not _has_paid_roll or not is_instance_valid(weapons) or not is_instance_valid(wallet):
		return false
	if not _has_forge(_paid_weapon_id) or not wallet.try_spend(get_keep_cost()):
		return false
	_finish_roll()
	return true


## Returns one Forge roll's payment. Only for a paid roll that can no longer be chosen, such as
## the panel being torn down with the choice still open; a normal close keeps the choice modal.
func refund_forge_roll() -> void:
	if (
		_has_paid_roll
		and catalog != null
		and is_instance_valid(wallet)
		and is_instance_valid(inventory)
	):
		_refund(catalog.forge_gold_cost, _paid_forge_ingredients)
		_has_paid_roll = false
		_paid_forge_ingredients.clear()
		_paid_weapon_id = &""
		_paid_gold = 0


## The next roll for this weapon quotes a freshly rolled material.
func _finish_roll() -> void:
	_has_paid_roll = false
	_paid_forge_ingredients.clear()
	_forge_material_rolls.erase(_paid_weapon_id)
	_paid_weapon_id = &""
	_paid_gold = 0


func _has_forge(weapon_id: StringName) -> bool:
	for weapon: WeaponInstance in weapons.get_owned_weapons():
		if weapon != null and weapon.definition != null:
			if weapon.definition.weapon_id == weapon_id:
				return weapon.forge != null
	return false


func _pay(gold_cost: int, ingredients: Array[TortugaIngredient]) -> bool:
	if not can_pay(gold_cost, ingredients) or not wallet.try_spend(gold_cost):
		return false
	var removed: Array[TortugaIngredient] = []
	for ingredient in ingredients:
		var amount := inventory.remove_item(StringName(ingredient.item.item_id), ingredient.amount)
		if amount != ingredient.amount:
			if amount > 0:
				inventory.add_item(ingredient.item, amount)
			_refund(gold_cost, removed)
			return false
		removed.append(ingredient)
	return true


func _refund(gold_cost: int, ingredients: Array[TortugaIngredient]) -> void:
	if gold_cost > 0:
		wallet.add_gold(gold_cost)
	for ingredient in ingredients:
		inventory.add_item(ingredient.item, ingredient.amount)
