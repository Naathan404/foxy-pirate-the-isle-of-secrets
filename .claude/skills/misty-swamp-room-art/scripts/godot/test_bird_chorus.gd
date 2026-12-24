## Plays the fountain birds of Misty room 16 in the real scene: walks Foxy up to the fountain,
## answers the first tune wrong (the same tune must play again), then answers it right with
## a three-blow combo on every bird (both Sustain pillars must stay lit).
## Prints `BIRDS ...` and `BIRDS RESULT ok|fail`.
##
## godot --path . --script <this> -- res://world/biomes/misty_swamp/map/room_16.tscn
extends SceneTree
# Untyped on purpose: naming the pillar classes here makes a --script run compile the chest
# scripts before DestructibleProp is known.

const SETTLE_FRAMES := 60
const LISTENING := 2
const DONE := 3
const WAIT_LIMIT_SECONDS := 15.0
const COMBO_BLOWS := 3

var _failures := 0


func _initialize() -> void:
	change_scene_to_file.call_deferred(OS.get_cmdline_user_args()[0])
	for _frame in SETTLE_FRAMES:
		await process_frame
	var chorus: Node3D = current_scene.find_children("*", "MistyBirdChorus", true, false)[0]
	var player := get_first_node_in_group(&"player") as Node3D
	player.global_position = chorus.global_position + Vector3(0.0, 0.0, 3.5)
	await _wait_for(chorus, LISTENING)
	var tune: Array = chorus.get("tune")
	var first_tune := tune.duplicate()
	var birds: Array = chorus.get("birds")
	var wrong := (int(tune[0]) + 1) % birds.size()
	birds[wrong].call("receive_damage", _blow())
	await _wait_for(chorus, LISTENING)
	tune = chorus.get("tune")
	print("BIRDS first tune %s, after a wrong bird %s" % [first_tune, tune])
	_expect(tune == first_tune, "a wrong bird changed the tune")
	for note: int in tune:
		for _blow_index in COMBO_BLOWS:
			birds[note].call("receive_damage", _blow())
	# The water needs a moment to reach the pillars.
	await create_timer(2.5).timeout
	var pillars: Array = chorus.get("sustain_pillars")
	var held := pillars.all(func(p: Node) -> bool: return p.call("is_lit"))
	var done: bool = int(chorus.get("state")) == DONE
	print("BIRDS answered right: done %s, pillars held %s" % [done, held])
	_expect(done and held, "the right answer did not finish the fountain")
	print("BIRDS RESULT %s" % ("ok" if _failures == 0 else "fail (%d)" % _failures))
	quit()


func _wait_for(chorus: Node, wanted: int) -> void:
	var waited := 0.0
	while int(chorus.get("state")) != wanted and waited < WAIT_LIMIT_SECONDS:
		await physics_frame
		waited += root.get_physics_process_delta_time()


func _blow() -> DamageContext:
	var damage := DamageContext.new()
	damage.source = get_first_node_in_group(&"player")
	damage.source_team = CombatTeams.PLAYER
	damage.amount_hp = 1.0
	return damage


func _expect(condition: bool, failure: String) -> void:
	if not condition:
		_failures += 1
		print("BIRDS FAIL %s" % failure)
