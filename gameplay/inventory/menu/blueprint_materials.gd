extends VBoxContainer
## Read-only crafting requirements, sourced from the same catalog as Tortuga's counter.

const CATALOG_PATH := "res://data/forge/tortuga_catalog.tres"
const COST_CHIP := preload("res://gameplay/forge/tortuga_cost_chip.tscn")


static func get_catalog() -> TortugaCatalog:
	# Weapon attack scenes depend on Player, which already owns this menu.
	return load(CATALOG_PATH) as TortugaCatalog


func show_weapon(
	weapon: WeaponData, inventory: Inventory, manager: Node, crafted: bool = false
) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	if weapon == null:
		return
	var source := get_catalog()
	var catalog := (
		source.with_forge_discount()
		if manager.has_story_flag(BuildingDefinition.FORGE_FLAG)
		else source
	)
	var recipe := catalog.get_recipe(weapon.weapon_id)
	if recipe == null:
		return
	var heading := Label.new()
	heading.text = "GAME_TEXT_0256" if crafted else "INVENTORY_BLUEPRINT_MATERIALS"
	heading.theme_type_variation = &"HeadingLabel"
	heading.add_theme_font_size_override("font_size", 24)
	add_child(heading)
	if crafted:
		_add_hint("INVENTORY_BLUEPRINT_CRAFTED_HINT")
		return
	for ingredient in recipe.ingredients:
		var chip := COST_CHIP.instantiate() as TortugaCostChip
		add_child(chip)
		chip.set_cost(
			ingredient.item.icon,
			tr(ingredient.item.display_name),
			inventory.count_item(ingredient.item.item_id),
			ingredient.amount
		)
	_add_hint("INVENTORY_BLUEPRINT_LOCATION")


func _add_hint(message: String) -> void:
	var hint := Label.new()
	hint.text = message
	hint.theme_type_variation = &"BodyLabel"
	hint.add_theme_font_size_override("font_size", 20)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(hint)
