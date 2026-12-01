class_name CargoProp
extends DestructibleProp
## Breakable supplies use independent reward rolls, separate from scenery material caps.

@export_group("Cargo Supplies")
@export_range(0.0, 1.0, 0.01) var gold_drop_chance := 0.4
@export_range(1, 99, 1) var gold_min := 2
@export_range(1, 99, 1) var gold_max := 3
@export_range(0.0, 1.0, 0.01) var healing_drop_chance := 0.1
@export_range(0.0, 1.0, 0.01) var stamina_drop_chance := 0.1
@export
var healing_item: BaseItem = preload("res://data/items/consumables/small_healing_potion.tres")
@export
var stamina_item: BaseItem = preload("res://data/items/consumables/small_stamina_potion.tres")


func _drop_loot() -> void:
	if get_parent() == null:
		return
	if randf() < gold_drop_chance:
		var pool := GoldPickupPool.for_scene(self)
		if pool != null:
			var count := randi_range(mini(gold_min, gold_max), maxi(gold_min, gold_max))
			pool.spawn_gold(global_position, count, Vector3.ZERO)
	if randf() < healing_drop_chance:
		_spawn_item_pickup.call_deferred(healing_item)
	if randf() < stamina_drop_chance:
		_spawn_item_pickup.call_deferred(stamina_item)
