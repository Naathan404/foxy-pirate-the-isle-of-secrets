class_name StormRecallRod
extends Node3D
## A lightning rod that appears once a room's raid is won and calls its mini boss back when
## Foxy asks. Beating the boss spends the rod until the next rest (or death); leaving the room
## or dying mid-fight leaves it ready. Every call takes the bait items, win or lose. It has its own
## spawner, so the raid never sees the boss.

const TEXT := preload("res://ui/localization/game_text.gd")
const CALL_PROMPT := "STORM_RECALL_CALL"
const SPENT_PROMPT := "STORM_RECALL_SPENT"

@export var lockdown: RaidLockdown
## The island floor the boss climbs out of.
@export var spawn_ground: StaticBody3D
## One enemy, placed like a raid spawn around this rod.
@export var summon_wave: RaidWave
@export_group("Call Cost")
## The bait placed on the rod for each call.
@export var cost_item: BaseItem
@export_range(1, 99) var cost_amount: int = 5

var _room: BaseRoom
var _built_cycle: int = -1
var _summoned := false
var _inventory: Inventory

@onready var _rod: LightningRod = $Rod
@onready var _interaction: NpcInteractionArea = $InteractionArea
@onready var _spawner: RaidGroundSpawner = $Spawner


func _ready() -> void:
	_room = BaseRoom.find_room(self)
	_built_cycle = get_node("/root/GameManager").room_states.cycle
	_set_revealed(false)
	if lockdown == null or spawn_ground == null or summon_wave == null or cost_item == null:
		push_error("StormRecallRod: assign the lockdown, spawn ground, wave and cost item.")
		return
	_inventory = get_node("/root/GameManager").inventory
	_inventory.changed.connect(_refresh_prompt)
	_spawner.spawn_ground = spawn_ground
	_spawner.enemy_spawned.connect(_on_enemy_spawned)
	_interaction.interaction_requested.connect(_on_interaction_requested)
	if lockdown.is_cleared():
		_set_revealed(true)
	else:
		lockdown.raid_cleared.connect(_set_revealed.bind(true), CONNECT_ONE_SHOT)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_prompt()


## True once the boss was beaten in the current rest cycle.
func is_spent() -> bool:
	if _room == null:
		return false
	var states: RoomStateRegistry = get_node("/root/GameManager").room_states
	return states.is_cleared(_room.scene_file_path, _state_key())


func _set_revealed(revealed: bool) -> void:
	_rod.visible = revealed
	# A disabled body leaves the physics space, so a hidden rod blocks nothing.
	_rod.process_mode = Node.PROCESS_MODE_INHERIT if revealed else Node.PROCESS_MODE_DISABLED
	_refresh_prompt()
	_interaction.set_interaction_enabled(revealed)


func _refresh_prompt() -> void:
	var spent := is_spent()
	_interaction.set_prompt_text(TEXT.text(SPENT_PROMPT if spent else CALL_PROMPT))
	if spent or _inventory == null:
		_interaction.clear_prompt_cost()
		return
	_interaction.set_prompt_cost(
		cost_item.icon,
		TEXT.text(cost_item.display_name),
		_inventory.count_item(cost_item.item_id),
		cost_amount
	)


func _on_interaction_requested(_interactor: Player) -> void:
	if _summoned or is_spent() or not _inventory.has_item(cost_item.item_id, cost_amount):
		return
	if not _spawner.spawn_wave(summon_wave):
		return
	_summoned = true
	_inventory.remove_item(cost_item.item_id, cost_amount)
	_interaction.set_interaction_enabled(false)
	_rod.begin_charge(summon_wave.lead_in_seconds + _spawner.elite_telegraph_seconds)


func _on_enemy_spawned(enemy: EnemyBase, _is_elite: bool) -> void:
	_rod.discharge()
	enemy.died.connect(_on_boss_died, CONNECT_ONE_SHOT)


func _on_boss_died() -> void:
	_summoned = false
	if _room != null:
		var states: RoomStateRegistry = get_node("/root/GameManager").room_states
		states.mark_cleared(_room.scene_file_path, _state_key(), _built_cycle)
	_refresh_prompt()
	_interaction.set_interaction_enabled(true)


func _state_key() -> String:
	return String(_room.get_path_to(self))
