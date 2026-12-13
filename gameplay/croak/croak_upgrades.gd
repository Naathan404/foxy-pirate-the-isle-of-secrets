class_name CroakUpgrades
extends RefCounted
## Permanent brews are story flags, one per level, so they follow the existing save, death and
## room-change rules. A freshly built Player reads them back through `apply`.

const CATALOG_PATH := "res://data/croak/croak_catalog.tres"
const FLAG_FORMAT := "croak_upgrade.%s.%d"
const MODIFIER_PREFIX := "croak_upgrade."


static func flag(upgrade: CroakUpgrade, level: int) -> StringName:
	return StringName(FLAG_FORMAT % [upgrade.id, level])


static func level(upgrade: CroakUpgrade, session: Node) -> int:
	var reached := 0
	while reached < upgrade.steps.size() and session.has_story_flag(flag(upgrade, reached + 1)):
		reached += 1
	return reached


## Safe to call repeatedly: every value is derived from the level, never added on top.
static func apply(player: Player, session: Node) -> void:
	var catalog := load(CATALOG_PATH) as CroakCatalog
	var inventory := player.get_node_or_null("Inventory") as Inventory
	for upgrade: CroakUpgrade in catalog.upgrades:
		var bonus := upgrade.value_at(level(upgrade, session)) - upgrade.base_value
		var source := StringName(MODIFIER_PREFIX + String(upgrade.id))
		match upgrade.kind:
			CroakUpgrade.Kind.MAX_HP:
				player.hp.set_max_hp_modifier(source, bonus)
			CroakUpgrade.Kind.MAX_SP:
				player.stamina.set_max_sp_modifier(source, bonus)
			CroakUpgrade.Kind.MOVE_SPEED:
				player.set_permanent_move_speed_multiplier(1.0 + float(bonus) / 100.0)
			CroakUpgrade.Kind.POTION_POWER:
				if player.potion != null:
					player.potion.recovery_multiplier = 1.0 + float(bonus) / 100.0
			CroakUpgrade.Kind.STAMINA_REGEN:
				player.stamina.set_regeneration_multiplier(1.0 + float(bonus) / 100.0)
			CroakUpgrade.Kind.POTION_CAPACITY:
				if inventory != null:
					var target := _base_capacity(inventory, upgrade.potion_kind) + bonus
					if inventory.get_potion_capacity(upgrade.potion_kind) < target:
						inventory.set_potion_capacity(upgrade.potion_kind, target)


static func _base_capacity(inventory: Inventory, kind: Potion.Kind) -> int:
	match kind:
		Potion.Kind.HEALTH:
			return inventory.default_healing_potion_capacity
		Potion.Kind.STAMINA:
			return inventory.default_stamina_potion_capacity
	return inventory.default_dual_essence_potion_capacity
