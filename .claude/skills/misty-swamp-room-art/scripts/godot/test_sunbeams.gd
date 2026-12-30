## Plays the sunbeam of a Misty room (02, 10, 33, 39) in the real scene: hurt Foxy stands outside
## (no heal), then in the drifting light long enough for 3 heals (she must get only 2 HP and the
## light goes out), then the room is entered again (still out) and once more after a rest (back).
## Prints `SUN ...` and `SUN RESULT ok|fail`.
##
## godot --path . --script <this> -- res://world/biomes/misty_swamp/map/room_02.tscn
extends SceneTree

const SETTLE_FRAMES := 60
const HURT_HP := 3.0

var _failures := 0
var _session: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_session = root.get_node("GameManager")
	var beam := await _enter()
	var health: Node = _session.player.hp
	var stay: float = beam.heal_seconds * (beam.heals_per_rest + 1) + 1.0
	health.set_current_hp(HURT_HP)
	await _stand(beam, Vector3(beam.heal_radius + 0.6, 0.0, 0.0), stay)
	_expect(health.get_current_hp() == HURT_HP, "Foxy healed outside the ring")
	await _stand(beam, Vector3.ZERO, beam.heal_seconds * beam.heals_per_rest + 0.5)
	var healed: float = health.get_current_hp() - HURT_HP
	await _stand(beam, Vector3.ZERO, stay)
	print("SUN healed %s, at the end %s" % [healed, health.get_current_hp() - HURT_HP])
	_expect(healed == 2.0, "the light did not heal 2 HP in time")
	_expect(health.get_current_hp() == HURT_HP + 2.0, "the light healed past its limit")
	_expect(not beam.get_node("Visual").visible, "the light did not go out")
	beam = await _enter()
	_expect(not beam.visible, "the light came back without a rest")
	_session.room_states.begin_new_cycle({})
	beam = await _enter()
	_expect(beam.visible, "a rest did not bring the light back")
	print("SUN RESULT %s" % ("ok" if _failures == 0 else "fail (%d)" % _failures))
	quit()


func _enter() -> MistySunbeam:
	change_scene_to_file(OS.get_cmdline_user_args()[0])
	for _frame in SETTLE_FRAMES:
		await process_frame
	for enemy: Node in get_nodes_in_group(&"enemy"):
		enemy.process_mode = Node.PROCESS_MODE_DISABLED
	return current_scene.find_children("*", "MistySunbeam", true, false)[0]


func _stand(beam: Node3D, offset: Vector3, seconds: float) -> void:
	var foxy: Node3D = _session.player
	var waited := 0.0
	while waited < seconds:
		var spot := beam.global_position + offset
		foxy.global_position = Vector3(spot.x, foxy.global_position.y, spot.z)
		await physics_frame
		waited += root.get_physics_process_delta_time()


func _expect(condition: bool, failure: String) -> void:
	if not condition:
		_failures += 1
		print("SUN FAIL %s" % failure)
