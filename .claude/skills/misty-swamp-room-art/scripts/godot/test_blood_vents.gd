## Solves Misty room 18 the way a player would: checks every pillar starts flooded, rolls each
## rock onto its vent with the planned hits, then checks the vents are plugged, the streams are
## dry and the pillars light. Prints `VENT ...` lines and `VENT RESULT ok|fail`.
##
## godot --path . --script <this> -- res://world/biomes/misty_swamp/map/room_18.tscn
extends SceneTree

const SETTLE_SECONDS := 0.9
## Hits per rock, as world directions (x east, z south), matching district_gimmicks.json.
const PLAN := {
	"Rock1": [Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD],
	"Rock2": [Vector3.RIGHT, Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD],
	"Rock3": [Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT],
}

var _failures := 0

# Untyped on purpose: under --script, typed references to the pillar class chain fail to resolve.


func _initialize() -> void:
	change_scene_to_file.call_deferred(OS.get_cmdline_user_args()[0])
	for _frame in 20:
		await process_frame
	var vents: Array[Node] = []
	for node: Node in current_scene.find_children("Vent*", "Node3D", true, false):
		if node.has_method("is_plugged"):
			vents.append(node)
	print("VENT %d vents" % vents.size())
	for vent: Node in vents:
		_hit(vent.get("pillar"), Vector3.FORWARD, CombatTeams.PLAYER)
		_expect(not vent.get("pillar").call("is_lit"), "%s lit while flooded" % vent.name)
	for rock_name: String in PLAN:
		var rock := current_scene.find_child(rock_name, true, false) as Node3D
		for direction: Vector3 in PLAN[rock_name]:
			_hit(rock, direction, CombatTeams.PLAYER)
			await _wait(SETTLE_SECONDS)
		print("VENT %s rests at %s" % [rock_name, rock.global_position.snapped(Vector3.ONE * 0.1)])
	for vent: Node in vents:
		_expect(vent.call("is_plugged"), "%s not plugged" % vent.name)
		_expect(not vent.get("stream").get("enabled"), "%s stream still flows" % vent.name)
		_hit(vent.get("pillar"), Vector3.FORWARD, CombatTeams.PLAYER)
		_expect(vent.get("pillar").call("is_lit"), "%s pillar does not light" % vent.name)
	print("VENT RESULT %s" % ("ok" if _failures == 0 else "fail (%d)" % _failures))
	quit()


func _hit(target: Node, direction: Vector3, team: int) -> void:
	var damage := DamageContext.new()
	damage.amount_hp = 1.0
	damage.source_team = team
	damage.direction = direction
	damage.origin = (target as Node3D).global_position - direction
	target.call("receive_damage", damage)


func _wait(seconds: float) -> void:
	var waited := 0.0
	while waited < seconds:
		await physics_frame
		waited += root.get_physics_process_delta_time()


func _expect(condition: bool, failure: String) -> void:
	if not condition:
		_failures += 1
		print("VENT FAIL %s" % failure)
