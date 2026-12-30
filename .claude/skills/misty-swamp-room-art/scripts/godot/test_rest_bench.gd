## Plays a rest bench of Misty room 01 in the real scene: sits Foxy down (she must be held
## still), waits 3.5 s (she must be rested), then presses a move key (she must stand).
## Prints `BENCH ...` and `BENCH RESULT ok|fail`.
##
## godot --path . --script <this> -- res://world/biomes/misty_swamp/map/room_01.tscn
extends SceneTree

const SETTLE_FRAMES := 60
const SIT_WAIT_SECONDS := 3.3
const PROMPT_OFFSET := Vector3(0.0, 0.0, 1.2)
const PROMPT_WAIT_SECONDS := 1.0

var _failures := 0


func _initialize() -> void:
	change_scene_to_file.call_deferred(OS.get_cmdline_user_args()[0])
	for _frame in SETTLE_FRAMES:
		await process_frame
	# After the game has applied its saved language.
	if not OS.get_environment("BENCH_LOCALE").is_empty():
		TranslationServer.set_locale(OS.get_environment("BENCH_LOCALE"))
	var bench: Node3D = current_scene.find_children("*", "MistyRestBench", true, false)[0]
	var foxy := get_first_node_in_group(&"player") as Node3D
	var area: Node = bench.get_node("InteractionArea")
	# PROMPT_SHOT=<png>: walk Foxy up to the bench and save the screen with its prompt showing.
	if not OS.get_environment("PROMPT_SHOT").is_empty():
		foxy.global_position = bench.global_position + PROMPT_OFFSET
		await create_timer(PROMPT_WAIT_SECONDS).timeout
		root.get_texture().get_image().save_png(OS.get_environment("PROMPT_SHOT"))
	area.emit_signal("interaction_requested", foxy)
	await create_timer(SIT_WAIT_SECONDS).timeout
	# BENCH_SHOT=<png> [BENCH_LOCALE=vi]: save the screen with the rest note showing.
	if not OS.get_environment("BENCH_SHOT").is_empty():
		await process_frame
		root.get_texture().get_image().save_png(OS.get_environment("BENCH_SHOT"))
	var seated: bool = bench.call("is_seated")
	var held: bool = foxy.get("blocked")
	var rested: bool = foxy.call("is_rested")
	print("BENCH seated %s, held still %s, rested %s" % [seated, held, rested])
	_expect(seated and held and rested, "sitting did not hold Foxy and rest her")
	_send_up(true)
	await process_frame
	await process_frame
	_send_up(false)
	await process_frame
	var stood: bool = not bench.call("is_seated") and not foxy.get("blocked")
	print("BENCH stood up on a move key: %s" % stood)
	_expect(stood, "a move key did not stand Foxy up")
	print("BENCH RESULT %s" % ("ok" if _failures == 0 else "fail (%d)" % _failures))
	quit()


func _send_up(pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = &"up"
	event.pressed = pressed
	Input.parse_input_event(event)


func _expect(condition: bool, failure: String) -> void:
	if not condition:
		_failures += 1
		print("BENCH FAIL %s" % failure)
