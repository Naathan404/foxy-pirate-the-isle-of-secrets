class_name CargoProp
extends DestructibleProp
## Each crate chooses one weighted outcome, separate from scenery material caps.

const GOLD_REWARD := &"gold"
const EMPTY_REWARD := &"nothing"
const LOOT_ITEMS := {
	&"healing_potion": preload("res://data/items/consumables/healing_potion.tres"),
	&"small_healing_potion": preload("res://data/items/consumables/small_healing_potion.tres"),
	&"stamina_potion": preload("res://data/items/consumables/stamina_potion.tres"),
	&"small_stamina_potion": preload("res://data/items/consumables/small_stamina_potion.tres"),
	&"wooden_arrow": preload("res://data/items/consumables/wooden_arrow.tres"),
	&"shotgun_shell": preload("res://data/items/consumables/shotgun_shell.tres"),
}

@export_group("Cargo Supplies")
## Defaults total 100: weights are percentages. One crate never rolls multiple rewards.
@export var loot_weights: Dictionary[StringName, int] = {
	&"healing_potion": 5,
	&"small_healing_potion": 10,
	&"stamina_potion": 3,
	&"small_stamina_potion": 7,
	&"wooden_arrow": 15,
	&"shotgun_shell": 10,
	GOLD_REWARD: 35,
	EMPTY_REWARD: 15,
}
@export_range(1, 99, 1) var gold_min := 2
@export_range(1, 99, 1) var gold_max := 3
@export_range(1, 99, 1) var arrow_min := 3
@export_range(1, 99, 1) var arrow_max := 6
@export_range(1, 99, 1) var shotgun_shell_min := 1
@export_range(1, 99, 1) var shotgun_shell_max := 3


func _drop_loot() -> void:
	if get_parent() == null:
		return
	var total_weight := 0
	for reward: StringName in loot_weights:
		if reward != GOLD_REWARD and reward != EMPTY_REWARD and not LOOT_ITEMS.has(reward):
			push_error("CargoProp: unknown loot reward '%s'." % reward)
			return
		if loot_weights[reward] < 0:
			push_error("CargoProp: loot weights cannot be negative.")
			return
		total_weight += loot_weights[reward]
	if total_weight <= 0:
		return
	var roll := randi_range(1, total_weight)
	for reward: StringName in loot_weights:
		roll -= loot_weights[reward]
		if roll > 0:
			continue
		if reward == GOLD_REWARD:
			_drop_cargo_gold()
		elif reward != EMPTY_REWARD:
			match reward:
				&"wooden_arrow":
					drop_quantity = randi_range(
						mini(arrow_min, arrow_max), maxi(arrow_min, arrow_max)
					)
				&"shotgun_shell":
					drop_quantity = randi_range(
						mini(shotgun_shell_min, shotgun_shell_max),
						maxi(shotgun_shell_min, shotgun_shell_max)
					)
			_spawn_item_pickup.call_deferred(LOOT_ITEMS[reward])
		return


func _drop_cargo_gold() -> void:
	var pool := GoldPickupPool.for_scene(self)
	if pool == null:
		return
	var count := randi_range(mini(gold_min, gold_max), maxi(gold_min, gold_max))
	pool.spawn_gold(global_position, count, Vector3.ZERO)
