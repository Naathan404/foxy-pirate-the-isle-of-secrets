extends SceneTree
## Room 28: enemies held by a channel.
## Run: godot --path . --resolution 1280x720 --script \
##   res://.claude/skills/misty-swamp-room-art/scripts/godot/test_water_mech2.gd

const MUSHROOM := preload("res://gameplay/enemies/mushroom/mushroom.tscn")

var fails := 0


func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	change_scene_to_file("res://world/biomes/misty_swamp/map/room_28.tscn")
	await create_timer(2.5).timeout
	var room := current_scene
	var foxy := room.get_node("Foxy") as Player
	var enemy := MUSHROOM.instantiate() as Node3D
	room.add_child(enemy)
	enemy.global_position = Vector3(-4, foxy.global_position.y, 4)
	foxy.global_position = Vector3(-4, foxy.global_position.y, 13.5)
	await create_timer(6.0).timeout
	check(
		enemy.global_position.z < 7.5,
		"28 enemy stays on its bank (z=%.2f)" % enemy.global_position.z
	)
	print("RESULT fails=%d" % fails)
	quit()
