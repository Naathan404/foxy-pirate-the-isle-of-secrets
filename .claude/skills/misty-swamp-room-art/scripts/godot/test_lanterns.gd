## Plays the lantern street of Misty room 35 in the real scene: walks Foxy past seven lanterns
## (nothing must fly), then the eighth (all must fly within 6 s and the flag must be set).
## Prints `LANTERN ...` and `LANTERN RESULT ok|fail`.
##
## godot --path . --script <this> -- res://world/biomes/misty_swamp/map/room_35.tscn
extends SceneTree

const SETTLE_FRAMES := 60
const FLY_WAIT_SECONDS := 6.0

var _failures := 0


func _initialize() -> void:
	change_scene_to_file.call_deferred(OS.get_cmdline_user_args()[0])
	for _frame in SETTLE_FRAMES:
		await process_frame
	var festival: Node = current_scene.find_children("*", "MistyLanternFestival", true, false)[0]
	var lanterns: Array = festival.get("lanterns")
	var foxy := get_first_node_in_group(&"player") as Node3D
	for index in lanterns.size():
		var spot: Vector3 = lanterns[index].global_position
		foxy.global_position = Vector3(spot.x + 1.0, foxy.global_position.y, spot.z)
		for _frame in 4:
			await physics_frame
		if index == lanterns.size() - 2:
			var early: bool = festival.call("is_done")
			var lit_now: int = festival.call("lit_count")
			print("LANTERN %d of %d lit, festival done %s" % [lit_now, lanterns.size(), early])
			_expect(not early, "the lanterns flew before all were lit")
	await create_timer(FLY_WAIT_SECONDS).timeout
	var done: bool = festival.call("is_done")
	var shown := 0
	for lantern: Node in lanterns:
		var visual: Sprite3D = lantern.get_node("Visual")
		shown += 1 if visual.visible else 0
	var flag: bool = root.get_node("GameManager").call("has_story_flag", festival.get("done_flag"))
	print("LANTERN all lit: done %s, pole lanterns still showing %d, flag %s" % [done, shown, flag])
	_expect(done and shown == 0 and flag, "the lanterns did not fly away")
	print("LANTERN RESULT %s" % ("ok" if _failures == 0 else "fail (%d)" % _failures))
	quit()


func _expect(condition: bool, failure: String) -> void:
	if not condition:
		_failures += 1
		print("LANTERN FAIL %s" % failure)
