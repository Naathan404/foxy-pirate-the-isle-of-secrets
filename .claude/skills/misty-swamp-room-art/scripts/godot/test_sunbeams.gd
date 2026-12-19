## Plays the sunbeams of Misty room 02 in the real scene: hurt Foxy, keep her in a drifting
## beam's pool for 11 s (she must heal 2 HP), then away from every beam for 11 s (no heal).
## Prints `SUN ...` and `SUN RESULT ok|fail`.
##
## godot --path . --script <this> -- res://world/biomes/misty_swamp/map/room_02.tscn
extends SceneTree

const SETTLE_FRAMES := 60
const STAY_SECONDS := 11.0
const HURT_HP := 4.0

var _failures := 0


func _initialize() -> void:
	change_scene_to_file.call_deferred(OS.get_cmdline_user_args()[0])
	for _frame in SETTLE_FRAMES:
		await process_frame
	var beam: Node3D = current_scene.find_children("*", "MistySunbeam", true, false)[0]
	var foxy := get_first_node_in_group(&"player") as Node3D
	var health: Node = foxy.get("hp")
	health.call("set_current_hp", HURT_HP)
	var waited := 0.0
	while waited < STAY_SECONDS:
		var spot := beam.global_position
		foxy.global_position = Vector3(spot.x, foxy.global_position.y, spot.z)
		await physics_frame
		waited += root.get_physics_process_delta_time()
	var in_light: float = health.call("get_current_hp")
	foxy.global_position = Vector3(0.0, foxy.global_position.y, 20.0)
	health.call("set_current_hp", HURT_HP)
	await create_timer(STAY_SECONDS).timeout
	var in_shade: float = health.call("get_current_hp")
	print("SUN hp after 11 s in the light %s, after 11 s in shade %s" % [in_light, in_shade])
	_expect(in_light == HURT_HP + 2.0, "the beam did not heal 1 HP every 5 s")
	_expect(in_shade == HURT_HP, "Foxy healed outside the beams")
	print("SUN RESULT %s" % ("ok" if _failures == 0 else "fail (%d)" % _failures))
	quit()


func _expect(condition: bool, failure: String) -> void:
	if not condition:
		_failures += 1
		print("SUN FAIL %s" % failure)
