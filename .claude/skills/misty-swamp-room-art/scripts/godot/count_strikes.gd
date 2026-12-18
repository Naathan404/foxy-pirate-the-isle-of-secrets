## Loads a room, idles Foxy for a while and counts the storm strikes its directors call, so a
## hazard's rhythm can be checked without watching. Prints `STRIKES <room> <count> <seconds>`.
##
## godot --path . --script <this> -- res://world/biomes/misty_swamp/map/room_XX.tscn [seconds]
extends SceneTree

var _count := 0
var _blocked_seconds := 0.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var scene_path := args[0]
	var seconds := float(args[1]) if args.size() > 1 else 20.0
	node_added.connect(_on_node_added)
	change_scene_to_file.call_deferred(scene_path)
	var elapsed := 0.0
	while elapsed < seconds:
		await process_frame
		var delta := root.get_process_delta_time()
		elapsed += delta
		var player := get_first_node_in_group(&"player") as Player
		if player != null and player.is_gameplay_input_blocked():
			_blocked_seconds += delta
	print("STRIKES %s %d in %.0f s (input blocked %.1f s)" % [
		scene_path.get_file(), _count, seconds, _blocked_seconds])
	quit()


func _on_node_added(node: Node) -> void:
	if node is StormStrike:
		_count += 1
