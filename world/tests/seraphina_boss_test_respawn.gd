extends Node
## Anchors respawn inside the Seraphina test scene so losing restarts at the north entrance.

const DEFAULT_TEST_SCENE := "res://world/tests/seraphina_boss_test.tscn"

@export var rest_point: CampfireRestPoint


func _ready() -> void:
	var room := get_parent() as Node3D
	var manager := get_node_or_null("/root/GameManager")
	if room == null or not is_instance_valid(rest_point) or manager == null:
		return
	var scene_path := room.scene_file_path
	if scene_path.is_empty():
		scene_path = DEFAULT_TEST_SCENE
	manager.room_states.rest_location = {
		"scene": scene_path,
		"rest_point": String(room.get_path_to(rest_point)),
	}
