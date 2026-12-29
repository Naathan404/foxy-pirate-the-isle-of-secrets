## Plays the temple mirrors of Misty room 40 in the real scene: the statue must start dark,
## then turning the mirrors to the solution (north 135°, west 135°,
## south-west 45°, south 0°) must light it. One swing must turn a mirror one step only, however many
## physics frames it stays in contact, and the next swing must turn it again.
## Prints `MIRROR ...` and `MIRROR RESULT ok|fail`.
##
## godot --path . --script <this> -- res://world/biomes/misty_swamp/map/room_40.tscn
extends SceneTree

const SETTLE_FRAMES := 60
const SOLUTION := {"MirrorNorth": 3, "MirrorWest": 3, "MirrorSouthWest": 1, "MirrorSouth": 0}
const SWINGS := 2
const CONTACT_FRAMES := 3

var _failures := 0


func _initialize() -> void:
	change_scene_to_file.call_deferred(OS.get_cmdline_user_args()[0])
	for _frame in SETTLE_FRAMES:
		await process_frame
	var beam: Node = current_scene.find_children("*", "MistyMirrorBeam", true, false)[0]
	var dark_first: bool = not beam.call("is_statue_lit")
	var first: Node = beam.get("mirrors")[0]
	var before := int(first.get("step"))
	for swing in SWINGS:
		for _frame in CONTACT_FRAMES:
			GimmickHurtBox.of(first).take_damage(_blow(swing + 1))
	var steps := posmod(int(first.get("step")) - before, 8)
	print("MIRROR %d swings turned it %d step(s)" % [SWINGS, steps])
	_expect(steps == SWINGS, "a swing did not turn the mirror exactly once")
	for mirror: Node in beam.get("mirrors"):
		var hits := 0
		while int(mirror.get("step")) != SOLUTION[String(mirror.name)] and hits < 8:
			GimmickHurtBox.of(mirror).take_damage(_blow())
			hits += 1
		print("MIRROR %s turned %d times" % [mirror.name, hits])
	await process_frame
	var lit: bool = beam.call("is_statue_lit")
	print(
		"MIRROR dark first %s, statue lit %s, path %s" % [dark_first, lit, beam.call("path_points")]
	)
	_expect(dark_first and lit, "the beam did not light the statue")
	print("MIRROR RESULT %s" % ("ok" if _failures == 0 else "fail (%d)" % _failures))
	quit()


## `swing` 0 is a hit without an attack id, which always counts.
func _blow(swing: int = 0) -> DamageContext:
	var damage := DamageContext.new()
	damage.attack_id = swing
	damage.source = get_first_node_in_group(&"player")
	damage.source_team = CombatTeams.PLAYER
	damage.amount_hp = 1.0
	return damage


func _expect(condition: bool, failure: String) -> void:
	if not condition:
		_failures += 1
		print("MIRROR FAIL %s" % failure)
