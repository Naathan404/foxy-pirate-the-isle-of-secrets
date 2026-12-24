class_name StarShardAltar
extends TrialAltar
## Holds one shard of the Homeward Star. It stays underground until the room's challenge sets
## `trial_flag`, then rises; a room finished before the altar existed shows it at once.

@export var shard: MistyStar.Shard = MistyStar.Shard.TIDEGRAVE
## Story flag the room sets when its challenge is done.
@export var trial_flag: StringName = &""

@onready var _glints: CPUParticles3D = $Visual/Pearl/Glints


func _ready() -> void:
	pearl_flag = MistyStar.FOUND_FLAGS[shard]
	if trial_flag.is_empty():
		push_error("StarShardAltar: assign the trial flag of the room.")
		return
	_light.light_color = MistyStar.COLORS[shard]
	_glints.color = MistyStar.COLORS[shard]
	super()


func _is_trial_passed() -> bool:
	return get_node("/root/GameManager").has_story_flag(trial_flag)


func _await_trial() -> void:
	get_node("/root/GameManager").story_flag_set.connect(_on_story_flag_set)


func _on_story_flag_set(flag: StringName) -> void:
	if flag != trial_flag:
		return
	get_node("/root/GameManager").story_flag_set.disconnect(_on_story_flag_set)
	_rise()


## Shards already set into the lantern are no longer in the bag but still count.
func _count_received(_player: Player) -> int:
	return MistyStar.count_found(get_node("/root/GameManager"))
