class_name TortugaCatalog
extends Resource

@export var recipes: Array[TortugaRecipe] = []
@export_group("Reforge cost")
@export_range(0, 1000000, 1) var forge_gold_cost := 20
@export var forge_gold_by_level := PackedInt32Array([20, 15, 15])
@export var forge_material_amount_by_level := PackedInt32Array([2, 2, 1])
@export var forge_ingredients: Array[TortugaIngredient] = []
@export var forge_pool: WeaponForgePool


func get_recipe(weapon_id: StringName) -> TortugaRecipe:
	for recipe in recipes:
		if recipe != null and recipe.weapon != null and recipe.weapon.weapon_id == weapon_id:
			return recipe
	return null


func with_forge_discount() -> TortugaCatalog:
	var priced := TortugaCatalog.new()
	priced.forge_pool = forge_pool
	priced.forge_gold_cost = forge_gold_by_level[1]
	priced.forge_gold_by_level = forge_gold_by_level
	priced.forge_material_amount_by_level = forge_material_amount_by_level
	priced.forge_ingredients = _discounted_ingredients(forge_ingredients)
	for recipe in recipes:
		var entry := recipe.duplicate() as TortugaRecipe
		entry.gold_cost = BuildingDefinition.discounted_price(recipe.gold_cost)
		entry.ingredients = _discounted_ingredients(recipe.ingredients)
		priced.recipes.append(entry)
	return priced


## A copy whose crafting costs materials only; reforging keeps its price.
func without_craft_fee() -> TortugaCatalog:
	var priced := duplicate() as TortugaCatalog
	var free_recipes: Array[TortugaRecipe] = []
	for recipe in recipes:
		var entry := recipe.duplicate() as TortugaRecipe
		entry.gold_cost = 0
		free_recipes.append(entry)
	priced.recipes = free_recipes
	return priced


func roll_forge_ingredients(
	weapon_id: StringName, random: RandomNumberGenerator
) -> Array[TortugaIngredient]:
	var recipe := get_recipe(weapon_id)
	if recipe == null or recipe.forge_material_options.is_empty():
		return forge_ingredients
	var option_index := random.randi_range(0, recipe.forge_material_options.size() - 1)
	return [recipe.forge_material_options[option_index]]


func _discounted_ingredients(source: Array[TortugaIngredient]) -> Array[TortugaIngredient]:
	var result: Array[TortugaIngredient] = []
	for ingredient in source:
		var entry := ingredient.duplicate() as TortugaIngredient
		entry.amount = BuildingDefinition.discounted_price(ingredient.amount)
		result.append(entry)
	return result


func is_valid() -> bool:
	if forge_pool == null or not forge_pool.is_valid() or forge_gold_cost < 0:
		return false
	var seen: Dictionary[StringName, bool] = {}
	for recipe in recipes:
		if recipe == null or not recipe.is_valid() or seen.has(recipe.weapon.weapon_id):
			return false
		seen[recipe.weapon.weapon_id] = true
	for ingredient in forge_ingredients:
		if ingredient == null or not ingredient.is_valid():
			return false
	return true
