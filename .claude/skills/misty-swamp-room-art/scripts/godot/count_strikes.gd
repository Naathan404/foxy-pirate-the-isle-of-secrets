## Loads a room, idles Foxy for a while and counts the storm strikes its directors call, so a
## hazard's rhythm can be checked without watching. Prints `STRIKES <room> <count> ...`.
##
## godot --path . --script <this> -- res://.../room_XX.tscn [seconds] [raid]
## With `raid`, starts every RaidStage once the room has loaded and defeats the enemies
## every few seconds so the waves advance, for storms tied to later raid waves.
extends SceneTree

const RAID_KILL_EVERY_SECONDS := 3.0

var _count := 0
var _blocked_seconds := 0.0
var _waves_seen := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var scene_path := args[0]
	var seconds := float(args[1]) if args.size() > 1 else 20.0
	var raid := args.size() > 2 and args[2] == "raid"
	node_added.connect(_on_node_added)
	change_scene_to_file.call_deferred(scene_path)
	for _frame in 10:
		await process_frame
	if raid:
		for node: Node in current_scene.find_children("*", "RaidStage", true, false):
			var stage := node as RaidStage
			stage.wave_started.connect(func(number: int) -> void: _waves_seen = number)
			stage.start_manually()
	var elapsed := 0.0
	var kill_timer := 0.0
	while elapsed < seconds:
		await process_frame
		var delta := root.get_process_delta_time()
		elapsed += delta
		var player := get_first_node_in_group(&"player") as Player
		if player != null and player.is_gameplay_input_blocked():
			_blocked_seconds += delta
		kill_timer += delta
		if raid and kill_timer >= RAID_KILL_EVERY_SECONDS:
			kill_timer = 0.0
			_defeat_enemies()
	print(
		"STRIKES %s %d in %.0f s (input blocked %.1f s, raid waves %d)"
		% [scene_path.get_file(), _count, seconds, _blocked_seconds, _waves_seen]
	)
	quit()


func _defeat_enemies() -> void:
	for node: Node in current_scene.find_children("*", "EnemyBase", true, false):
		var enemy := node as EnemyBase
		if not enemy.dead:
			enemy.die()


func _on_node_added(node: Node) -> void:
	if node is StormStrike:
		_count += 1
