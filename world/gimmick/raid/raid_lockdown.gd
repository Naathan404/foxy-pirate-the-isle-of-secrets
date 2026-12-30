class_name RaidLockdown
extends Node
## Room rules of a raid. While any stage with `locks_room` is fighting, the room exits are
## locked and every gate is raised; when it is cleared they open again. Once every stage is
## cleared, the optional reward chest appears. With `open_after_chest` the exits stay shut until
## Foxy opens that chest. Progress lives in the stages, so re-entering a room restores exactly
## what was earned, and never locks Foxy in with a chest she left behind.

## Emitted once every stage of the room is cleared (not on re-entering a cleared room).
signal raid_cleared
## Emitted once the exits open for good: with the win, or with its chest (`open_after_chest`).
signal exits_opened

const CHEST_ARRIVAL := preload("res://world/objects/chest_arrival.gd")
const ROOM_BANNER := preload("res://ui/room_banner/room_banner.gd")
## Victory card line while the exits wait for the chest, and the card once it is opened.
const OPEN_CHEST_SUBTITLE := "RAID_OPEN_CHEST"
const EXITS_OPEN_TITLE := "RAID_EXITS_OPEN"
const VICTORY_GOLD := Color(1.0, 0.78, 0.32)
## Lets the last enemy fall and the reward chest land before the victory card.
const VICTORY_DELAY_SECONDS := 0.9
const VICTORY_FLASH_OPACITY := 0.18
const VICTORY_FLASH_SECONDS := 0.35
const VICTORY_RING_PIXELS := 520.0
const VICTORY_SHAKE_PIXELS := 5.0
const VICTORY_SHAKE_SECONDS := 0.3

@export var room: BaseRoom
@export var stages: Array[RaidStage] = []
## Gates raised while a locking stage fights; usually one per open exit.
@export var gates: Array[RaidBoulderGate] = []
## Optional. Spawned once every stage is cleared; must have a `TreasureChest` root.
@export var reward_chest_scene: PackedScene
## Spawn position of the reward chest in room-local coordinates.
@export var reward_position: Vector3 = Vector3.ZERO
## Keep the exits locked and the gates up until the reward chest is opened.
@export var open_after_chest: bool = false
@export_group("Start Card")
## Shown as the exits shut, for a raid the player does not see coming. Empty shows nothing.
@export var start_title: String = ""
@export var start_subtitle: String = ""
@export var start_accent: Color = Color(1.0, 0.42, 0.32)
@export_group("Victory Card")
## Shown once, right after the raid is won. Leave the title empty for a silent finish.
@export var victory_title: String = "RAID CLEARED"
@export var victory_subtitle: String = "The way is open."
## With `open_after_chest`: second line of the card shown as the exits open.
@export var open_subtitle: String = ""
@export_group("")

var _locking_stages: Dictionary[RaidStage, bool] = {}
var _reward_chest: TreasureChest


func _ready() -> void:
	if room == null or stages.is_empty() or stages.has(null) or gates.has(null):
		push_error("RaidLockdown: assign the room and at least one stage; no empty gate slots.")
		return
	for stage in stages:
		stage.started.connect(_on_stage_started.bind(stage))
		stage.cleared.connect(_on_stage_cleared.bind(stage))
	if is_cleared():
		_spawn_reward.call_deferred()


## Read by the loading screen's effect warmup, which draws the chest's entrance once.
func get_warmup_key() -> String:
	return CHEST_ARRIVAL.WARMUP_KEY


func get_warmup_visuals() -> Array[Node]:
	return CHEST_ARRIVAL.build_warmup_visuals()


func _on_stage_started(stage: RaidStage) -> void:
	if not stage.locks_room:
		return
	if _locking_stages.is_empty():
		room.set_exits_locked(true)
		for gate in gates:
			gate.raise()
		ROOM_BANNER.announce(room, start_title, start_subtitle, start_accent)
	_locking_stages[stage] = true


func _on_stage_cleared(stage: RaidStage) -> void:
	var was_locked := _locking_stages.erase(stage) and _locking_stages.is_empty()
	var won := is_cleared()
	if won:
		# Just won: the chest makes an entrance.
		_spawn_reward(true)
	var waits_for_chest := won and open_after_chest and is_instance_valid(_reward_chest)
	if waits_for_chest:
		_reward_chest.destroyed.connect(_open_exits, CONNECT_ONE_SHOT)
	elif was_locked:
		_unlock_room()
	if not won:
		return
	raid_cleared.emit()
	if not waits_for_chest:
		exits_opened.emit()
	_celebrate()


func _open_exits() -> void:
	_unlock_room()
	exits_opened.emit()
	ROOM_BANNER.announce(room, EXITS_OPEN_TITLE, open_subtitle, VICTORY_GOLD)


func _unlock_room() -> void:
	room.set_exits_locked(false)
	for gate in gates:
		gate.lower()


## True once every stage of the room has been cleared in this run.
func is_cleared() -> bool:
	for stage in stages:
		if not stage.is_cleared():
			return false
	return true


func _celebrate() -> void:
	if victory_title.is_empty():
		return
	await create_tween().tween_interval(VICTORY_DELAY_SECONDS).finished
	CharmFeel.flash(self, VICTORY_GOLD, VICTORY_FLASH_OPACITY, VICTORY_FLASH_SECONDS)
	var player := get_node("/root/GameManager").player as Player
	if is_instance_valid(player):
		if is_instance_valid(player.performance):
			player.performance.celebrate()
		CharmFeel.shockwave(self, player.global_position, VICTORY_GOLD, VICTORY_RING_PIXELS)
	get_node("/root/ScreenShakeController").request(VICTORY_SHAKE_PIXELS, VICTORY_SHAKE_SECONDS)
	var subtitle := OPEN_CHEST_SUBTITLE if open_after_chest else victory_subtitle
	ROOM_BANNER.announce(room, victory_title, subtitle, VICTORY_GOLD, true)


func _spawn_reward(earned_now: bool = false) -> void:
	if reward_chest_scene == null or is_instance_valid(_reward_chest):
		return
	var instance := reward_chest_scene.instantiate()
	_reward_chest = instance as TreasureChest
	if _reward_chest == null:
		instance.free()
		push_error("RaidLockdown: reward scene must have a TreasureChest root.")
		return
	_reward_chest.position = reward_position
	room.add_child(_reward_chest)
	# Added after the room was built, so it registers itself; once opened it stays open.
	room.track_object(_reward_chest)
	if earned_now:
		CHEST_ARRIVAL.play(_reward_chest)
