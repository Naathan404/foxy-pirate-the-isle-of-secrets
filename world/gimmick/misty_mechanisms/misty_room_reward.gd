class_name MistyRoomReward
extends Marker3D
## Awards one chest once all of this room's configured conditions are met.

signal chest_dropped(chest: TreasureChest)

const MUSHROOM_BROOD := preload("res://gameplay/enemies/mushroom/mushroom_brood.gd")
const REWARD_CHEST := preload("res://world/objects/treasure_chest.tscn")
const CHEST_ARRIVAL := preload("res://world/objects/chest_arrival.gd")

@export var enemies: Array[EnemyBase] = []
@export var wait_for_mushroom_brood := false
@export var sustain_pillars: Array[MistySustainPillar] = []
@export var exit_seal: ExitSeal
@export var exit_to_open: ExitSeal
@export var sync_pillar: MistySyncPillar
@export var required_flags: Array[StringName] = []
@export var completion_flag: StringName
@export var chest_name: StringName = &"ChallengeChest"
@export var chest_gold_range := Vector2i(10, 20)
@export var chest_item_drops: Array[ChestItemDrop] = []

var _reward_spawned := false

@onready var _room := get_parent() as BaseRoom
@onready var _game_manager := get_node("/root/GameManager")


func _ready() -> void:
	set_physics_process(false)
	if _room == null or completion_flag.is_empty():
		push_error("Misty room reward needs a room and a completion flag.")
		return
	if enemies.has(null) or sustain_pillars.has(null):
		push_error("Misty room reward has an empty enemy or pillar slot.")
		return
	var has_mechanism := exit_seal != null or sync_pillar != null or not required_flags.is_empty()
	if enemies.is_empty() and sustain_pillars.is_empty() and not has_mechanism:
		push_error("Misty room reward needs at least one completion condition.")
		return
	for enemy: EnemyBase in enemies:
		enemy.died.connect(_queue_completion_check, CONNECT_ONE_SHOT)
	for pillar: MistySustainPillar in sustain_pillars:
		pillar.lit_changed.connect(_on_pillar_lit_changed)
	if exit_seal != null:
		exit_seal.opened.connect(_queue_completion_check)
	if sync_pillar != null:
		sync_pillar.completed.connect(_queue_completion_check)
	if not required_flags.is_empty():
		_game_manager.story_flag_set.connect(_on_story_flag_set)
	# BaseRoom restores enemy state after this marker is ready.
	_queue_completion_check()


func _physics_process(_delta: float) -> void:
	_check_completion()


func _on_story_flag_set(flag: StringName) -> void:
	if required_flags.has(flag):
		_queue_completion_check()


## True once the chest was earned, on this visit or an earlier one.
func has_dropped() -> bool:
	return _reward_spawned


## Read by the loading screen's effect warmup, which draws the chest's entrance once.
func get_warmup_key() -> String:
	return CHEST_ARRIVAL.WARMUP_KEY


func get_warmup_visuals() -> Array[Node]:
	return CHEST_ARRIVAL.build_warmup_visuals()


func _on_pillar_lit_changed(lit: bool) -> void:
	if lit:
		_check_completion()


func _queue_completion_check() -> void:
	_check_completion.call_deferred()


func _refresh_progress() -> void:
	var cue := get_node_or_null("Cue") as GimmickCue
	if cue == null:
		return
	var done := 0
	for flag in required_flags:
		done += int(_game_manager.has_story_flag(flag))
	if done >= required_flags.size():
		cue.finish()
		return
	cue.dial(done / float(required_flags.size()))
	cue.say("MISTY_17_PROGRESS", GimmickCue.Press.NONE, [done, required_flags.size()])


func _check_completion() -> void:
	if _reward_spawned or not is_inside_tree():
		return
	_refresh_progress()
	var already_earned: bool = _game_manager.has_story_flag(completion_flag)
	if not already_earned and not _all_conditions_met():
		set_physics_process(false)
		return
	if not already_earned and wait_for_mushroom_brood and MUSHROOM_BROOD.has_live_brood(get_tree()):
		set_physics_process(true)
		return
	set_physics_process(false)
	_reward_spawned = true
	if exit_to_open != null:
		exit_to_open.open()
	for pillar: MistySustainPillar in sustain_pillars:
		pillar.confirm_activation(not already_earned)
	_game_manager.set_story_flag(completion_flag)
	_spawn_reward.call_deferred(not already_earned)


func _spawn_reward(earned_now: bool) -> void:
	if not is_inside_tree():
		return
	var chest := REWARD_CHEST.instantiate() as TreasureChest
	chest.name = chest_name
	chest.gold_min = chest_gold_range.x
	chest.gold_max = chest_gold_range.y
	chest.item_drops = chest_item_drops
	chest.transform = transform
	_room.add_child(chest)
	_room.track_object(chest)
	if earned_now:
		CHEST_ARRIVAL.play(chest)
	chest_dropped.emit(chest)


func _all_conditions_met() -> bool:
	for flag: StringName in required_flags:
		if not _game_manager.has_story_flag(flag):
			return false
	if exit_seal != null and not exit_seal.is_open():
		return false
	if sync_pillar != null and not sync_pillar.is_completed():
		return false
	for enemy: EnemyBase in enemies:
		if is_instance_valid(enemy) and not enemy.dead and not enemy.is_queued_for_deletion():
			return false
	for pillar: MistySustainPillar in sustain_pillars:
		if not pillar.is_lit():
			return false
	return true
