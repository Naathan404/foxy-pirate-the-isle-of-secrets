## Rides every bounce mushroom of a Misty room in the real scene: walks Foxy onto its cap and
## checks she lands at its landing point, on land, alive. Prints `BOUNCE ...` and
## `BOUNCE RESULT ok|fail`.
##
## godot --path . --script <this> -- res://world/biomes/misty_swamp/map/room_XX.tscn
extends SceneTree

const SETTLE_FRAMES := 120
const LAND_TOLERANCE_METERS := 0.6

var _failures := 0


func _initialize() -> void:
	change_scene_to_file.call_deferred(OS.get_cmdline_user_args()[0])
	for _frame in SETTLE_FRAMES:
		await process_frame
	var player := get_first_node_in_group(&"player") as Player
	var guard := current_scene.get_node_or_null("EnemyLandGuard")
	var mushrooms := current_scene.find_children("*", "MistyBounceMushroom", true, false)
	print("BOUNCE %d mushrooms" % mushrooms.size())
	for node: Node in mushrooms:
		var mushroom := node as MistyBounceMushroom
		# Step off any cap first, as a player walking up to this one would.
		player.global_position = mushroom.global_position + Vector3(2.5, 0.05, 0.0)
		for _frame in 10:
			await physics_frame
		player.global_position = mushroom.global_position + Vector3(0.0, 0.05, 0.0)
		var waited := 0.0
		while waited < mushroom.flight_seconds + 0.6:
			await physics_frame
			waited += root.get_physics_process_delta_time()
		var target := mushroom.landing_point()
		var off := Vector2(player.global_position.x - target.x, player.global_position.z - target.z)
		var on_land: bool = guard == null or guard.call("is_land", player.global_position)
		print(
			"BOUNCE %s: landed %.2f m from target, on land %s, Foxy moves %s"
			% [mushroom.name, off.length(), on_land, player.is_physics_processing()]
		)
		_expect(off.length() <= LAND_TOLERANCE_METERS, "%s missed its landing" % mushroom.name)
		_expect(on_land, "%s dropped Foxy in water" % mushroom.name)
		_expect(player.is_physics_processing(), "%s left Foxy frozen" % mushroom.name)
	print("BOUNCE RESULT %s" % ("ok" if _failures == 0 else "fail (%d)" % _failures))
	quit()


func _expect(condition: bool, failure: String) -> void:
	if not condition:
		_failures += 1
		print("BOUNCE FAIL %s" % failure)
