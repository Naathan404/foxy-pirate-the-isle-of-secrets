## Plays the clear pool of Misty room 03 in the real scene: Foxy on dry land (no reflection),
## then wading in the pool (her reflection must show and copy her frame), then out again (it
## must fade). Prints `POOL ...` and `POOL RESULT ok|fail`. POOL_SHOT=<png> saves the screen
## while she wades.
##
## godot --path . --script <this> -- res://world/biomes/misty_swamp/map/room_03.tscn
extends SceneTree

const SETTLE_FRAMES := 60
const FADE_WAIT_SECONDS := 0.8
const WADE_OFFSET := Vector3(0.0, 0.0, -0.8)
const DRY_OFFSET := Vector3(0.0, 0.0, 6.0)

var _failures := 0


func _initialize() -> void:
	change_scene_to_file.call_deferred(OS.get_cmdline_user_args()[0])
	for _frame in SETTLE_FRAMES:
		await process_frame
	var pool: Node3D = current_scene.find_children("*", "MistyClearPool", true, false)[0]
	var foxy := get_first_node_in_group(&"player") as Node3D
	foxy.global_position = pool.global_position + DRY_OFFSET
	await create_timer(FADE_WAIT_SECONDS).timeout
	var dry: float = pool.call("reflection_alpha")
	print("POOL on dry land: alpha %.2f" % dry)
	_expect(is_zero_approx(dry), "a reflection showed on dry land")
	foxy.global_position = pool.global_position + WADE_OFFSET
	await create_timer(FADE_WAIT_SECONDS).timeout
	var wading: float = pool.call("reflection_alpha")
	var reflection := pool.get_node("Reflection") as Sprite3D
	var source := foxy.get_node("Visual/Sprite3D") as Sprite3D
	print("POOL wading: alpha %.2f, frame %d / %d" % [wading, reflection.frame, source.frame])
	_expect(wading > 0.3 and reflection.frame == source.frame, "no reflection while wading")
	if not OS.get_environment("POOL_SHOT").is_empty():
		root.get_texture().get_image().save_png(OS.get_environment("POOL_SHOT"))
	foxy.global_position = pool.global_position + DRY_OFFSET
	await create_timer(FADE_WAIT_SECONDS).timeout
	var after: float = pool.call("reflection_alpha")
	print("POOL back on land: alpha %.2f" % after)
	_expect(is_zero_approx(after), "the reflection stayed after leaving")
	print("POOL RESULT %s" % ("ok" if _failures == 0 else "fail (%d)" % _failures))
	quit()


func _expect(condition: bool, failure: String) -> void:
	if not condition:
		_failures += 1
		print("POOL FAIL %s" % failure)
