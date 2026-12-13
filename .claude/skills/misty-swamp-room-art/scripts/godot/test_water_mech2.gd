extends SceneTree
## Rooms 23, 43, 28: covered hole opens and stays open, islet crossing, enemies held by a channel.
## Run: godot --path . --resolution 1280x720 --script \
##   res://.claude/skills/misty-swamp-room-art/scripts/godot/test_water_mech2.gd

var fails := 0


func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	change_scene_to_file("res://world/biomes/misty_swamp/map/room_23.tscn")
	await create_timer(2.5).timeout
	var room := current_scene
	var foxy := room.get_node("Foxy") as Player
	var shore := room.get_node("HoleShore") as MistyBurrowHole
	check(not shore.is_open(), "23 covered hole starts closed")
	(room.get_node("HoleCover") as DestructibleProp).break_from_impact()
	await create_timer(0.5).timeout
	check(shore.is_open(), "23 hole opens when the crates break")
	foxy.global_position = shore.global_position + Vector3(1.2, 0, 0.6)
	await create_timer(0.3).timeout
	shore._on_interaction_requested(foxy)
	await create_timer(2.0).timeout
	var islet := (room.get_node("HoleIslet") as MistyBurrowHole).get_arrival_position()
	check(
		Vector2(foxy.global_position.x - islet.x, foxy.global_position.z - islet.z).length() < 0.6,
		"23 reached islet %s" % foxy.global_position
	)
	# Revisit: cover recorded broken, hole must be open.
	change_scene_to_file("res://world/biomes/misty_swamp/map/room_23.tscn")
	await create_timer(2.5).timeout
	check(
		(current_scene.get_node("HoleShore") as MistyBurrowHole).is_open(),
		"23 hole stays open on revisit"
	)

	change_scene_to_file("res://world/biomes/misty_swamp/map/room_43.tscn")
	await create_timer(2.5).timeout
	room = current_scene
	foxy = room.get_node("Foxy") as Player
	var h := room.get_node("HoleShore") as MistyBurrowHole
	foxy.global_position = h.global_position + Vector3(0, 0, -1.2)
	await create_timer(0.3).timeout
	h._on_interaction_requested(foxy)
	await create_timer(2.0).timeout
	var a := (room.get_node("HoleIslet") as MistyBurrowHole).get_arrival_position()
	check(
		(
			Vector2(foxy.global_position.x - a.x, foxy.global_position.z - a.z).length() < 0.6
			and foxy.is_on_floor()
		),
		"43 reached islet %s" % foxy.global_position
	)
	foxy.blocked = true
	foxy.scripted_move_direction = Vector3(0, 0, -1)
	await create_timer(2.0).timeout
	foxy.blocked = false
	foxy.scripted_move_direction = Vector3.ZERO
	check(foxy.global_position.z > 5.5, "43 islet bank holds (z=%.2f)" % foxy.global_position.z)

	change_scene_to_file("res://world/biomes/misty_swamp/map/room_28.tscn")
	await create_timer(2.5).timeout
	room = current_scene
	foxy = room.get_node("Foxy") as Player
	var enemy := room.get_node("RoomEnemies/Mushroom1") as Node3D
	enemy.global_position = Vector3(-4, enemy.global_position.y, 4)
	foxy.global_position = Vector3(-4, foxy.global_position.y, 13.5)
	await create_timer(6.0).timeout
	check(
		enemy.global_position.z < 7.5,
		"28 enemy stays on its bank (z=%.2f)" % enemy.global_position.z
	)
	print("RESULT fails=%d" % fails)
	quit()
