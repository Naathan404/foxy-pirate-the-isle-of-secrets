class_name StarShardAltar
extends TrialAltar
## Holds one shard of the Homeward Star. It stays underground until the room's challenge sets
## `trial_flag`, then rises; a room finished before the altar existed shows it at once. Without a
## flag it stands from the start, where reaching it is the challenge (the islet of room 12).

## The glass of each point, in `MistyStar.Shard` order. In the bag they share one icon.
const SHARD_TEXTURES: Array[Texture2D] = [
	preload("res://assets/sprites/items/star_lantern_shard_blue.png"),
	preload("res://assets/sprites/items/star_lantern_shard.png"),
	preload("res://assets/sprites/items/star_lantern_shard_purple.png"),
	preload("res://assets/sprites/items/star_lantern_shard_teal.png"),
]

@export var shard: MistyStar.Shard = MistyStar.Shard.TIDEGRAVE
## Story flag the room sets when its challenge is done. Empty: the altar always stands.
@export var trial_flag: StringName = &""

@onready var _glass: Sprite3D = $Visual/Pearl
@onready var _glints: CPUParticles3D = $Visual/Pearl/Glints


func _ready() -> void:
	pearl_flag = MistyStar.FOUND_FLAGS[shard]
	_light.light_color = MistyStar.COLORS[shard]
	_glass.texture = SHARD_TEXTURES[shard]
	_glints.color = MistyStar.COLORS[shard]
	super()


func _is_trial_passed() -> bool:
	return trial_flag.is_empty() or get_node("/root/GameManager").has_story_flag(trial_flag)


func _await_trial() -> void:
	get_node("/root/GameManager").story_flag_set.connect(_on_story_flag_set)


func _on_story_flag_set(flag: StringName) -> void:
	if flag != trial_flag:
		return
	get_node("/root/GameManager").story_flag_set.disconnect(_on_story_flag_set)
	_rise()


## The found flags are what counts, so a full bag never holds up the main quest.
func _store_pearl(inventory: Inventory) -> bool:
	inventory.add_item(pearl_item, 1)
	return true


## Shards already set into the lantern are no longer in the bag but still count.
## The note would show the shared bag icon in the wrong colour; the receipt already says it all.
func _announce_pickup(_inventory: Inventory) -> void:
	pass


func _dress_presentation(presentation: Node) -> void:
	presentation.set_look(SHARD_TEXTURES[shard], MistyStar.COLORS[shard])


func _count_received(_player: Player) -> int:
	return MistyStar.count_found(get_node("/root/GameManager"))
