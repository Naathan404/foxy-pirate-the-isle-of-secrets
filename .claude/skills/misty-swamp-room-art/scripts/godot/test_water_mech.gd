extends SceneTree
## Water-crossing check on room 16: deep-water banks block, holes carry Foxy, bridges open.
## Run: godot --path . --resolution 1280x720 --script \
##   res://.claude/skills/misty-swamp-room-art/scripts/godot/test_water_mech.gd

var fails := 0


func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func walk(foxy: Player, dir: Vector3, seconds: float) -> void:
	foxy.blocked = true
	foxy.scripted_move_direction = dir
	await create_timer(seconds).timeout
	foxy.scripted_move_direction = Vector3.ZERO
	foxy.blocked = false


func _initialize() -> void:
	change_scene_to_file("res://world/biomes/misty_swamp/map/room_16.tscn")
	await create_timer(2.5).timeout
	var room := current_scene
	var foxy := room.get_node("Foxy") as Player
	# Monsters would stop her on the way.
	room.get_node("RoomEnemies").queue_free()
	foxy.global_position = Vector3(6, foxy.global_position.y, 0)
	await create_timer(0.3).timeout
	await walk(foxy, Vector3(0, 0, 1), 2.5)
	check(
		foxy.global_position.z < 7.0 and not foxy.falling_into_void,
		"south bank blocks (z=%.2f)" % foxy.global_position.z
	)
	foxy.global_position = Vector3(6, foxy.global_position.y, 0)
	await create_timer(0.2).timeout
	await walk(foxy, Vector3(0, 0, -1), 2.5)
	check(foxy.global_position.z > -7.0, "north bank blocks (z=%.2f)" % foxy.global_position.z)
	# Sunk bridge still blocks at x=0.
	foxy.global_position = Vector3(0, foxy.global_position.y, 3)
	await create_timer(0.2).timeout
	await walk(foxy, Vector3(0, 0, 1), 2.5)
	check(foxy.global_position.z < 7.0, "sunk bridge blocks (z=%.2f)" % foxy.global_position.z)
	# Hole travel middle-east -> north.
	var hole := room.get_node("HoleMiddleEast") as MistyBurrowHole
	foxy.global_position = hole.global_position + Vector3(1, 0, 0)
	await create_timer(0.3).timeout
	hole._on_interaction_requested(foxy)
	await create_timer(2.0).timeout
	var target := (room.get_node("HoleNorth") as MistyBurrowHole).get_arrival_position()
	check(
		(
			(
				(
					Vector2(foxy.global_position.x - target.x, foxy.global_position.z - target.z)
					. length()
				)
				< 0.6
			)
			and foxy.is_on_floor()
			and not foxy.blocked
		),
		"hole carried Foxy to the north band (%s)" % foxy.global_position
	)
	check(foxy.hurtbox == null or foxy.hurtbox.enabled, "hurtbox back on after hole")
	# The fountain raises the bridge.
	var bridge := room.get_node("BridgeSouth") as MistyRaisingBridge
	bridge.raise()
	await create_timer(1.6).timeout
	check(bridge.get_node("Blocker/CollisionShape3D").disabled, "bridge blocker off")
	foxy.global_position = Vector3(0, foxy.global_position.y, 14)
	await create_timer(0.2).timeout
	await walk(foxy, Vector3(0, 0, -1), 3.0)
	check(
		foxy.global_position.z < 4.0 and not foxy.falling_into_void,
		"walked north over the bridge (z=%.2f)" % foxy.global_position.z
	)
	print("RESULT fails=%d" % fails)
	quit()
