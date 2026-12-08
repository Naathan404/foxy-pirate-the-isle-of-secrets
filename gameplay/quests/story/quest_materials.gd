extends RefCounted
## What Foxy still needs to craft each blueprint waiting in her pack, and where to look.

## Recipes reference weapon scenes, which reference Player and this Inventory helper.
## Load only when displaying materials, after the scripts and imports are ready.
const TEXT := preload("res://ui/localization/game_text.gd")
const CATALOG_PATH := "res://data/forge/tortuga_catalog.tres"
## Item id -> where to look. Keep in step with enemy drops and Silas's stock.
const SOURCES := {
	"crab_claw": "Crabs, thick in the Crab Kingdom",
	"hermit_shell": "Hermit Crabs, thick in Hermit Hollow; Silas sells them",
	"coral": "Coral growths in the coral garden; Silas sells it",
	"gunpowder_bag": "Barrels",
	"cannonball": "Silas",
	"fireflies_tail": "Fireflies, far from Coral Valley",
}
const UNKNOWN_SOURCE := "Source unknown"


## One block per waiting blueprint; empty when there is none.
static func describe(player: Player) -> PackedStringArray:
	var lines := PackedStringArray()
	if not is_instance_valid(player) or not is_instance_valid(player.weapon_controller):
		return lines
	var weapons := player.weapon_controller
	var bag := player.get_node_or_null("Inventory") as Inventory
	var catalog := load(CATALOG_PATH) as TortugaCatalog
	for recipe: TortugaRecipe in catalog.recipes:
		var id := recipe.weapon.weapon_id
		if not weapons.is_blueprint_unlocked(id) or weapons.is_weapon_owned(id):
			continue
		lines.append(TEXT.text(recipe.weapon.display_name))
		for part: TortugaIngredient in recipe.ingredients:
			var item_id := StringName(part.item.item_id)
			var held := _count(bag, item_id, part.amount)
			var line := "  %s %d/%d" % [TEXT.text(part.item.display_name), held, part.amount]
			if held < part.amount:
				line += (
					"  -  " + TEXT.text(String(SOURCES.get(part.item.item_id, UNKNOWN_SOURCE)))
				)
			lines.append(line)
	return lines


## How many of `item_id` Foxy holds, counted up to `wanted`.
static func _count(bag: Inventory, item_id: StringName, wanted: int) -> int:
	if bag == null:
		return 0
	var held := 0
	while held < wanted and bag.has_item(item_id, held + 1):
		held += 1
	return held
