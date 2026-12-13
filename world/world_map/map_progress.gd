class_name MapProgress
extends RefCounted
## Rooms the player has entered. Owned by GameManager so it survives scene changes;
## a new game starts empty and a loaded game restores it from the save slot.

var current_room: String = ""
## Session-only map visibility; never included in get_visited_rooms() or saves.
var debug_all_rooms_revealed: bool = false
var _pins: Dictionary[String, bool] = {}
var _visited: Dictionary[String, bool] = {}


func enter_room(scene_path: String) -> void:
	if scene_path.is_empty():
		return
	current_room = scene_path
	_visited[scene_path] = true


func has_visited(scene_path: String) -> bool:
	return (OS.is_debug_build() and debug_all_rooms_revealed) or _visited.has(scene_path)


func get_visited_rooms() -> PackedStringArray:
	var rooms := PackedStringArray(_visited.keys())
	rooms.sort()
	return rooms


func toggle_pin(scene_path: String) -> void:
	if not scene_path.is_empty() and not _pins.erase(scene_path):
		_pins[scene_path] = true


func is_pinned(scene_path: String) -> bool:
	return _pins.has(scene_path)


func get_pinned_rooms() -> PackedStringArray:
	var rooms := PackedStringArray(_pins.keys())
	rooms.sort()
	return rooms


## Pins on visible, unexplored neighbours must never count as visits.
func restore(
	visited_rooms: Array[String], saved_current_room: String, pins: Array[String] = []
) -> void:
	_pins.clear()
	for scene_path in pins:
		if not scene_path.is_empty():
			_pins[scene_path] = true
	debug_all_rooms_revealed = false
	_visited.clear()
	for scene_path: String in visited_rooms:
		if not scene_path.is_empty():
			_visited[scene_path] = true
	current_room = saved_current_room
