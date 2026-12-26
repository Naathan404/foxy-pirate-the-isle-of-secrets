class_name BossEncounter
extends Node
## Persist a defeated boss and its uncollected chest items across room transitions.

## A living boss's arena was entered and its exits are locked.
signal player_entered(player: Player)

const ITEM_PICKUP := preload("res://gameplay/inventory/item_pickup.tscn")

@export var encounter_id: StringName
@export var boss: BossBase
## Optional boundary lock for rooms using the shared BaseRoom implementation.
@export var room: BaseRoom
@export var activation_area: Area3D
## Off when the room stages an introduction and starts the fight itself.
@export var starts_fight_on_entry: bool = true
## Item ids the chest no longer hands over; copies an older save left on the floor are dropped.
@export var claimed_elsewhere: Array[StringName] = []
## Where the reward chest appears; empty leaves it where the boss fell.
@export var reward_spot: Node3D
## Chest of a beaten boss fought again; empty drops the first-kill chest once more.
@export var rematch_reward_chest: PackedScene

## True while this visit is a rematch of an already beaten boss.
var is_rematch := false

var _state: Dictionary
var _tracked: Dictionary[int, ItemPickup] = {}
var _room: Node3D
var _reward_scene: PackedScene


func _ready() -> void:
	_room = get_parent() as Node3D
	if encounter_id.is_empty() or not is_instance_valid(boss) or _room == null:
		push_error("BossEncounter requires an ID, boss and Node3D room")
		return
	if room != null:
		if activation_area == null:
			push_error("BossEncounter: a boundary-locked room requires an activation area.")
			return
		room.set_exits_locked(false)
	var manager := get_node("/root/GameManager")
	if not manager.boss_encounters.has(encounter_id):
		manager.boss_encounters[encounter_id] = {"defeated": false, "opened": false, "items": {}}
	_state = manager.boss_encounters[encounter_id]
	is_rematch = manager.take_boss_rematch(encounter_id) and bool(_state.defeated)
	if is_rematch:
		if rematch_reward_chest != null:
			boss.reward_chest = rematch_reward_chest
	elif bool(_state.defeated):
		_reward_scene = (
			rematch_reward_chest if bool(_state.get("rematch", false)) else boss.reward_chest
		)
		_restore_reward.call_deferred()
		boss.queue_free()
		_allow_charm_changes()
		return
	boss.fight_finished.connect(_on_boss_defeated)
	boss.reward_spawned.connect(_on_reward_spawned)
	if room != null:
		activation_area.body_entered.connect(_on_player_entered)


## True while the latest chest is shut or something it gave still lies in the room: a new fight
## would replace that chest and lose what is left.
func has_unclaimed_rewards() -> bool:
	if (
		not bool(_state.get("opened", false))
		or not (_state.get("items", {}) as Dictionary).is_empty()
	):
		return true
	# Journal pages laid out again on a revisit are not tracked, so the room is asked too.
	for node: Node in _room.find_children("*", "ItemPickup", true, false):
		var pickup := node as ItemPickup
		if pickup.is_queued_for_deletion() or pickup.quantity <= 0:
			continue
		if pickup.note != null or pickup.is_special_reward():
			return true
	return false


func _exit_tree() -> void:
	for index: int in _tracked.keys():
		_save_pickup(index)


func _on_player_entered(body: Node3D) -> void:
	if not body is Player or (body as Player).dead:
		return
	if not is_instance_valid(boss) or boss.dead or boss.is_queued_for_deletion():
		return
	room.set_exits_locked(true)
	player_entered.emit(body as Player)
	if starts_fight_on_entry:
		boss.start_fight(body)


func _on_boss_defeated() -> void:
	_state.defeated = true
	var player := get_node("/root/GameManager").player as Player
	if is_instance_valid(player):
		if is_instance_valid(player.performance):
			player.performance.celebrate()
	if is_rematch:
		# The chest about to land is a new one, shut and untouched.
		_state.rematch = true
		_state.opened = false
		(_state.items as Dictionary).clear()
	_state.position = _room.to_local(boss.global_position)
	if room != null:
		room.set_exits_locked(false)
		activation_area.set_deferred("monitoring", false)
	_allow_charm_changes()


## A beaten boss leaves its room safe enough to change Charms.
func _allow_charm_changes() -> void:
	if _room is BaseRoom:
		(_room as BaseRoom).allow_charm_changes()


func _on_reward_spawned(node: Node3D) -> void:
	var chest := node as BossRewardChest
	if chest == null:
		return
	if reward_spot != null:
		chest.position = reward_spot.position
	chest.reward_pickup_spawned.connect(_track_pickup)
	chest.destroyed.connect(func(): _state.opened = true)


func _track_pickup(index: int, pickup: ItemPickup) -> void:
	_tracked[index] = pickup
	_save_pickup(index)
	pickup.tree_exiting.connect(_on_pickup_exiting.bind(index))


func _on_pickup_exiting(index: int) -> void:
	_save_pickup(index)
	_tracked.erase(index)


func _save_pickup(index: int) -> void:
	var pickup: Variant = _tracked.get(index)
	if not is_instance_valid(pickup) or _state.is_empty():
		return
	var items: Dictionary = _state.items
	if pickup.quantity <= 0:
		items.erase(index)
	else:
		items[index] = {
			"item": pickup.item,
			"note": pickup.note,
			"quantity": pickup.quantity,
			"position": pickup.position,
		}


func _restore_reward() -> void:
	if _reward_scene == null or not is_inside_tree():
		return
	var chest := _reward_scene.instantiate() as BossRewardChest
	if chest == null:
		return
	_room.add_child(chest)
	chest.position = _state.position
	_on_reward_spawned(chest)
	if not bool(_state.opened):
		return
	chest.vanish_opened()
	var items: Dictionary = _state.items.duplicate()
	for index: int in items:
		var entry: Dictionary = items[index]
		var item := entry.item as BaseItem
		# Note pages come back from the chest, which asks the journal what is still missing.
		if item == null or item.opens_note or claimed_elsewhere.has(item.item_id):
			_state.items.erase(index)
			continue
		var pickup := ITEM_PICKUP.instantiate() as ItemPickup
		pickup.item = entry.item
		pickup.note = entry.get("note") as MonsterNote
		pickup.quantity = entry.quantity
		_room.add_child(pickup)
		pickup.position = entry.position
		if pickup.is_special_reward():
			pickup.show_highlight()
		_track_pickup(index, pickup)
