## Plays the temple mirrors of Misty room 40 in the real scene: the statue must start dark,
## then turning the mirrors to the solution (north 135°, west 135°, south 45°) must light it
## and keep both Sustain pillars lit. A three-blow combo must turn a mirror one step only.
## Prints `MIRROR ...` and `MIRROR RESULT ok|fail`.
##
## godot --path . --script <this> -- res://world/biomes/misty_swamp/map/room_40.tscn
extends SceneTree

const SETTLE_FRAMES := 60
const SOLUTION := {"MirrorNorth": 3, "MirrorWest": 3, "MirrorSouth": 1}
const COMBO_BLOWS := 3
## Longer than the mirror's pause between deliberate hits.
const HIT_PAUSE_SECONDS := 0.5

var _failures := 0


func _initialize() -> void:
	change_scene_to_file.call_deferred(OS.get_cmdline_user_args()[0])
	for _frame in SETTLE_FRAMES:
		await process_frame
	var beam: Node = current_scene.find_children("*", "MistyMirrorBeam", true, false)[0]
	var dark_first: bool = not beam.call("is_statue_lit")
	var first: Node = beam.get("mirrors")[0]
	var before := int(first.get("step"))
	for _blow_index in COMBO_BLOWS:
		first.call("receive_damage", _blow())
	var combo_steps := posmod(int(first.get("step")) - before, 8)
	print("MIRROR a %d-blow combo turned it %d step(s)" % [COMBO_BLOWS, combo_steps])
	_expect(combo_steps == 1, "a combo turned the mirror more than once")
	for mirror: Node in beam.get("mirrors"):
		var hits := 0
		while int(mirror.get("step")) != SOLUTION[String(mirror.name)] and hits < 8:
			await create_timer(HIT_PAUSE_SECONDS).timeout
			mirror.call("receive_damage", _blow())
			hits += 1
		print("MIRROR %s turned %d times" % [mirror.name, hits])
	await process_frame
	var lit: bool = beam.call("is_statue_lit")
	var pillars: Array = beam.get("sustain_pillars")
	var held := pillars.all(func(p: Node) -> bool: return p.call("is_lit"))
	print("MIRROR dark first %s, statue lit %s, pillars held %s, path %s" % [
		dark_first, lit, held, beam.call("path_points")
	])
	_expect(dark_first and lit and held, "the beam did not light the statue and hold the pillars")
	print("MIRROR RESULT %s" % ("ok" if _failures == 0 else "fail (%d)" % _failures))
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
		print("MIRROR FAIL %s" % failure)
