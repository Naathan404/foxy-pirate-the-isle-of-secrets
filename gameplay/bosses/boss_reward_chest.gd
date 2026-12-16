class_name BossRewardChest
extends TreasureChest

signal reward_pickup_spawned(index: int, pickup: ItemPickup)

const SHOCKWAVE_DURATION := 0.35
const SHOCKWAVE_STRENGTH := 0.007
const SHOCKWAVE_COLOR := Color("ffe3a0")
const SHOCKWAVE_RADIUS_PIXELS := 110.0

@export var rewards: Array[BaseItem] = []
@export var reward_notes: Array[MonsterNote] = []

var _vanishes := false


func _ready() -> void:
	super()
	destroyed.connect(_drop_rewards)


## An opened chest is gone on the next visit. Only the unique loot Foxy never picked up is
## left lying where it stood, then the chest frees itself.
func vanish_opened() -> void:
	_vanishes = true
	hide()
	# Disabled nodes leave the physics space, so nothing is left to hit or bump into.
	process_mode = Node.PROCESS_MODE_DISABLED
	restore_opened()


func _lay_out_unclaimed_rewards() -> void:
	await super()
	if not _vanishes:
		return
	if is_inside_tree():
		_lay_out_unread_notes()
	queue_free()


# Saves do not keep note pickups, so the journal decides whether a page is still waiting.
func _lay_out_unread_notes() -> void:
	var progress := get_node("/root/NoteProgress")
	for index in reward_notes.size():
		var note := reward_notes[index]
		if note == null or note.note_id.is_empty() or progress.is_unlocked(note):
			continue
		_spawn_pickup(null, note, 1, index * LOOT_SPREAD_ANGLE)


func _drop_rewards() -> void:
	get_node("/root/ShockwaveController").request_world(
		global_position + Vector3.UP,
		SHOCKWAVE_DURATION,
		SHOCKWAVE_STRENGTH,
		SHOCKWAVE_COLOR,
		SHOCKWAVE_RADIUS_PIXELS
	)
	for index in rewards.size():
		if rewards[index] == null:
			continue
		_spawn_reward_pickup(rewards[index], null, index)
	for index in reward_notes.size():
		var note := reward_notes[index]
		if note == null or note.note_id.is_empty():
			continue
		_spawn_reward_pickup(null, note, rewards.size() + index)


func _spawn_reward_pickup(item: BaseItem, note: MonsterNote, index: int) -> void:
	# Resolved on use, like TreasureChest: a preload of the pickup can come back empty.
	var pickup := (load(ITEM_PICKUP_PATH) as PackedScene).instantiate() as ItemPickup
	pickup.item = item
	pickup.note = note
	get_parent().add_child(pickup)
	pickup.global_position = global_position
	var total := rewards.size() + reward_notes.size()
	var angle := TAU * index / maxf(1.0, float(total))
	reward_pickup_spawned.emit(index, pickup)
	_eject_pickup(pickup, Vector3(cos(angle), 0.0, sin(angle)))
