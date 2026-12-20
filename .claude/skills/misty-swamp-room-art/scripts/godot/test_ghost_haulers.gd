## Plays the mist scene of Misty room 11 in the real scene: Foxy far away (it must stay hidden),
## then walks up (it must fade in and haul), then waits (it must fade out and not replay).
## Prints `HAULERS ...` and `HAULERS RESULT ok|fail`.
##
## godot --path . --script <this> -- res://world/biomes/misty_swamp/map/room_11.tscn
extends SceneTree

const SETTLE_FRAMES := 60
const MID_SCENE_SECONDS := 2.5
const AFTER_SCENE_SECONDS := 7.0
const NEAR_OFFSET := Vector3(-3.0, 0.0, 3.0)

var _failures := 0


func _initialize() -> void:
	change_scene_to_file.call_deferred(OS.get_cmdline_user_args()[0])
	for _frame in SETTLE_FRAMES:
		await process_frame
	var scene: Node3D = current_scene.find_children("*", "MistyGhostHaulers", true, false)[0]
	var figures := scene.get_node("Figures") as Sprite3D
	var foxy := get_first_node_in_group(&"player") as Node3D
	var start_x := figures.position.x
	print("HAULERS far: alpha %.2f" % figures.modulate.a)
	_expect(is_zero_approx(figures.modulate.a), "visible before Foxy came near")
	foxy.global_position = scene.global_position + NEAR_OFFSET
	await create_timer(MID_SCENE_SECONDS).timeout
	print("HAULERS near: alpha %.2f, hauled %.2f m" % [
		figures.modulate.a, start_x - figures.position.x])
	_expect(figures.modulate.a > 0.3 and figures.position.x < start_x, "did not play")
	await create_timer(AFTER_SCENE_SECONDS).timeout
	print("HAULERS after: alpha %.2f, played %s" % [figures.modulate.a, scene.call("has_played")])
	_expect(is_zero_approx(figures.modulate.a), "did not fade away")
	print("HAULERS RESULT %s" % ("ok" if _failures == 0 else "fail (%d)" % _failures))
	quit()


func _expect(condition: bool, failure: String) -> void:
	if not condition:
		_failures += 1
		print("HAULERS FAIL %s" % failure)
