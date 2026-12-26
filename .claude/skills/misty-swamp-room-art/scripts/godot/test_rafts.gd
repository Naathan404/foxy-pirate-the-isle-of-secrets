## Plays the rafts of Misty room 12 in the real scene: Foxy walks from the bank toward the
## islet and must be stopped while a raft is sunk; after turning each winch once all three
## rafts float and the same walk must reach the islet chest. Prints `RAFT ...` and
## `RAFT RESULT ok|fail`.
##
## godot --path . --script <this> -- res://world/biomes/misty_swamp/map/room_12.tscn
extends SceneTree

const SETTLE_FRAMES := 60
const WALK_SECONDS := 5.0
const ISLET_METERS := 3.0

var _failures := 0


func _initialize() -> void:
	change_scene_to_file.call_deferred(OS.get_cmdline_user_args()[0])
	for _frame in SETTLE_FRAMES:
		await process_frame
	var line: Node3D = current_scene.find_children("*", "MistyRaftLine", true, false)[0]
	var chest: Node3D = current_scene.find_child("RaftChest", true, false)
	_expect(chest != null, "no chest on the islet")
	var reached_early := await _walk(line, chest)
	print("RAFT before: reached islet %s, floating %s" % [reached_early, line.get("floating")])
	_expect(not reached_early, "Foxy crossed while a raft was sunk")
	# Back on the bank: a raft under Foxy refuses to sink.
	var foxy := get_first_node_in_group(&"player") as Node3D
	var bank: Vector3 = line.global_position - line.global_basis.z.normalized() * 6.0
	foxy.global_position = Vector3(bank.x, foxy.global_position.y, bank.z)
	await create_timer(0.2).timeout
	for winch: Node in current_scene.find_children("*", "MistyWinch", true, false):
		winch.call("receive_damage", _blow())
	await create_timer(0.6).timeout
	var reached := await _walk(line, chest)
	print("RAFT after three turns: floating %s, reached islet %s" % [line.get("floating"), reached])
	_expect(line.call("all_floating") and reached, "the rafts did not carry Foxy to the islet")
	print("RAFT RESULT %s" % ("ok" if _failures == 0 else "fail (%d)" % _failures))
	quit()


## Puts Foxy on the bank past the shore raft and walks her along the raft line.
func _walk(line: Node3D, chest: Node3D) -> bool:
	var foxy := get_first_node_in_group(&"player") as Node3D
	var along: Vector3 = line.global_basis.z.normalized()
	var start: Vector3 = line.global_position - along * 5.5
	foxy.global_position = Vector3(start.x, foxy.global_position.y, start.z)
	await create_timer(0.3).timeout
	foxy.set("blocked", true)
	foxy.set("scripted_move_direction", along)
	await create_timer(WALK_SECONDS).timeout
	foxy.set("scripted_move_direction", Vector3.ZERO)
	foxy.set("blocked", false)

	var offset := foxy.global_position - chest.global_position
	return Vector2(offset.x, offset.z).length() < ISLET_METERS


func _blow() -> DamageContext:
	var damage := DamageContext.new()
	damage.source = get_first_node_in_group(&"player")
	damage.source_team = CombatTeams.PLAYER
	damage.amount_hp = 1.0
	return damage


func _expect(condition: bool, failure: String) -> void:
	if not condition:
		_failures += 1
		print("RAFT FAIL %s" % failure)
