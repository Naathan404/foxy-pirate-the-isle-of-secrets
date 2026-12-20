## Plays the dugout of Misty room 34 in the real scene: boards it (Foxy must be held, hidden
## and unhurt by a hit mid-trip), waits for the 8 s trip (she must land on the islet), then
## rows back (she must land on the bank). Prints `DUGOUT ...` and `DUGOUT RESULT ok|fail`.
##
## godot --path . --script <this> -- res://world/biomes/misty_swamp/map/room_34.tscn
extends SceneTree

const SETTLE_FRAMES := 60
const MID_TRIP_SECONDS := 3.0
const TRIP_SLACK_SECONDS := 6.0
const LANDING_TOLERANCE := 0.6

var _failures := 0


func _initialize() -> void:
	change_scene_to_file.call_deferred(OS.get_cmdline_user_args()[0])
	for _frame in SETTLE_FRAMES:
		await process_frame
	var boat: Node3D = current_scene.find_children("*", "MistyDugout", true, false)[0]
	var foxy := get_first_node_in_group(&"player") as Node3D
	var area: Node = boat.get_node("InteractionArea")
	var chest := current_scene.find_child("IsletChest", true, false) as Node3D
	print("DUGOUT chest spawned: %s" % (chest != null))
	_expect(chest != null, "no islet chest")
	area.emit_signal("interaction_requested", foxy)
	await create_timer(MID_TRIP_SECONDS).timeout
	var hp_before: int = foxy.get("hp").call("get_current_hp")
	foxy.call("take_damage", 1.0)
	var hp_after: int = foxy.get("hp").call("get_current_hp")
	var hidden: bool = foxy.has_meta(&"hidden_from_enemies")
	print("DUGOUT mid-trip: sailing %s, hidden %s, hp %d -> %d" % [
		boat.call("is_sailing"), hidden, hp_before, hp_after])
	_expect(boat.call("is_sailing") and hidden and hp_after == hp_before, "unsafe mid-trip")
	await create_timer(TRIP_SLACK_SECONDS).timeout
	var islet: Vector3 = boat.get("islet_landing")
	_expect_landed(foxy, islet, boat, "islet")
	area.emit_signal("interaction_requested", foxy)
	await create_timer(MID_TRIP_SECONDS + TRIP_SLACK_SECONDS).timeout
	_expect_landed(foxy, boat.get("bank_landing"), boat, "bank")
	print("DUGOUT RESULT %s" % ("ok" if _failures == 0 else "fail (%d)" % _failures))
	quit()


func _expect_landed(foxy: Node3D, landing: Vector3, boat: Node3D, label: String) -> void:
	var gap := Vector2(foxy.global_position.x - landing.x, foxy.global_position.z - landing.z)
	var free: bool = not foxy.get("blocked") and not boat.call("is_sailing")
	print("DUGOUT landed on the %s: off by %.2f m, free %s" % [label, gap.length(), free])
	_expect(gap.length() < LANDING_TOLERANCE and free, "did not land on the " + label)


func _expect(condition: bool, failure: String) -> void:
	if not condition:
		_failures += 1
		print("DUGOUT FAIL %s" % failure)
