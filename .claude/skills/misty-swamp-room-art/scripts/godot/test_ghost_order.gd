## Plays the mist figure of Misty room 37 in the real scene: charges a pillar out of turn
## (only that one must drain, the first stays charged and the figure stays put), then follows
## the figure (the sync pillar must complete).
## Prints `GHOST ...` and `GHOST RESULT ok|fail`.
##
## godot --path . --script <this> -- res://world/biomes/misty_swamp/map/room_37.tscn
extends SceneTree
# Untyped on purpose: naming the sync pillar class here makes a --script run compile the
# chest scripts before DestructibleProp is known.

const SETTLE_FRAMES := 60

var _failures := 0


func _initialize() -> void:
	change_scene_to_file.call_deferred(OS.get_cmdline_user_args()[0])
	for _frame in SETTLE_FRAMES:
		await process_frame
	var order: Node = current_scene.find_children("*", "MistyGhostOrder", true, false)[0]
	var pillars: Array = order.get("burst_pillars")
	var sync: Node = order.get("sync_pillar")
	var first: Node = order.call("next_pillar")
	_charge(first)
	var second: Node = order.call("next_pillar")
	var moved: bool = second != first
	# Out of turn: the pillar that is neither charged nor next.
	for pillar: Node in pillars:
		if pillar != first and pillar != second:
			_charge(pillar)
	var kept: bool = first.call("is_charged") and order.call("next_pillar") == second
	var drained: bool = pillars.all(
		func(p: Node) -> bool: return p == first or not p.call("is_charged")
	)
	print("GHOST figure moved on %s, wrong pillar drained %s, progress kept %s" % [
		moved, drained, kept
	])
	_expect(moved and drained and kept, "out-of-turn charge was not handled gently")
	for _step in pillars.size() - 1:
		var next: Node3D = order.call("next_pillar")
		var near := (order as Node3D).global_position.distance_to(next.global_position) < 2.0
		_expect(near, "figure is not by the next pillar")
		_charge(order.call("next_pillar"))
		await physics_frame
	await physics_frame
	print("GHOST in order: synced %s" % sync.call("is_completed"))
	_expect(sync.call("is_completed"), "charging in order did not sync")
	print("GHOST RESULT %s" % ("ok" if _failures == 0 else "fail (%d)" % _failures))
	quit()


func _charge(pillar: Node) -> void:
	var damage := DamageContext.new()
	damage.source = get_first_node_in_group(&"player")
	damage.source_team = CombatTeams.PLAYER
	damage.amount_hp = pillar.get("required_damage")
	pillar.call("receive_damage", damage)


func _expect(condition: bool, failure: String) -> void:
	if not condition:
		_failures += 1
		print("GHOST FAIL %s" % failure)
