## Plays the sluice gates of Misty room 15 in the real scene: the flooded south plot must
## refuse hits; then (water to the east, light south and west, water back south, light
## east) all four Sustain pillars must be lit together and the sync pillar must finish.
## A gate with no water on either side must do nothing. Prints `SLUICE ...` and
## `SLUICE RESULT ok|fail`.
##
## godot --path . --script <this> -- res://world/biomes/misty_swamp/map/room_15.tscn
extends SceneTree
# Untyped on purpose: naming the pillar classes here makes a --script run compile the chest
# scripts before DestructibleProp is known.

const SETTLE_FRAMES := 60
const FLOW_WAIT_SECONDS := 1.8

var _failures := 0


func _initialize() -> void:
	change_scene_to_file.call_deferred(OS.get_cmdline_user_args()[0])
	for _frame in SETTLE_FRAMES:
		await process_frame
	var scene := current_scene
	var south: Node = scene.find_child("PlotSouth", true, false)
	var west: Node = scene.find_child("PlotWest", true, false)
	var east: Node = scene.find_child("PlotEast", true, false)
	var gate_west: Node = scene.find_child("GateWest", true, false)
	var gate_east: Node = scene.find_child("GateEast", true, false)
	var sync: Node = scene.find_child("MistySyncPillar", true, false)
	var south_pillar: Node = south.get("pillars")[0]
	south_pillar.call("receive_damage", _blow())
	_expect(not south_pillar.call("is_lit"), "a pillar in the flooded plot lit")
	var status: String = (south_pillar.get_node("Status") as Label3D).text
	print("SLUICE flooded pillar says: %s" % status)
	_expect(status.contains(tr("Flooded · Hit a sluice gate to move the water")), "wrong flood text")
	gate_east.call("receive_damage", _blow())
	await create_timer(FLOW_WAIT_SECONDS).timeout
	_expect(east.get("flooded") and not south.get("flooded"), "the east gate did not move the water")
	gate_west.call("receive_damage", _blow())
	await create_timer(FLOW_WAIT_SECONDS).timeout
	_expect(not west.get("flooded"), "a gate with no water beside it moved water")
	for pillar: Node in south.get("pillars") + west.get("pillars"):
		pillar.call("receive_damage", _blow())
	gate_east.call("receive_damage", _blow())
	await create_timer(FLOW_WAIT_SECONDS).timeout
	for pillar: Node in east.get("pillars"):
		pillar.call("receive_damage", _blow())
	await physics_frame
	var lit := 0
	for pillar: Node in sync.get("sustain_pillars"):
		lit += 1 if pillar.call("is_lit") else 0
	await create_timer(0.3).timeout
	var done: bool = sync.call("is_completed")
	print("SLUICE water back south %s, pillars lit %d of 4, sync done %s" % [
		south.get("flooded"), lit, done
	])
	_expect(lit == 4 and done, "the four pillars did not finish the sync pillar")
	print("SLUICE RESULT %s" % ("ok" if _failures == 0 else "fail (%d)" % _failures))
	quit()


func _blow() -> DamageContext:
	var damage := DamageContext.new()
	damage.source = get_first_node_in_group(&"player")
	damage.source_team = CombatTeams.PLAYER
	damage.amount_hp = 1.0
	return damage


func _expect(condition: bool, failure: String) -> void:
	if not condition:
		_failures += 1
		print("SLUICE FAIL %s" % failure)
