class_name CroakCatalog
extends Resource
## Everything Madame Croak can brew. Prices live here, never in the panel.

@export var recipes: Array[CroakRecipe] = []
@export var upgrades: Array[CroakUpgrade] = []


func is_valid() -> bool:
	var seen: Dictionary[StringName, bool] = {}
	for recipe: CroakRecipe in recipes:
		if recipe == null or not recipe.is_valid() or seen.has(recipe.id):
			return false
		seen[recipe.id] = true
	for upgrade: CroakUpgrade in upgrades:
		if upgrade == null or not upgrade.is_valid() or seen.has(upgrade.id):
			return false
		seen[upgrade.id] = true
	return not seen.is_empty()
