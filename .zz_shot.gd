extends SceneTree
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	change_scene_to_file("res://world/biomes/misty_swamp/map/room_00.tscn")
	await create_timer(2.5).timeout
	var room := current_scene
	(room.get_node("Foxy") as Node3D).global_position = Vector3(float(args[1]), 0.3, float(args[2]))
	await create_timer(1.5).timeout
	var cam := room.get_viewport().get_camera_3d()
	var img := root.get_viewport().get_texture().get_image()
	for group in ["Forest", "SwampProps"]:
		for n in room.get_node(group).get_children():
			var prop := n as DestructibleProp
			if prop.water_contact == DestructibleProp.WaterContact.WET and not cam.is_position_behind(prop.global_position):
				var p := cam.unproject_position(prop.global_position)
				if Rect2(Vector2.ZERO, Vector2(img.get_size())).has_point(p):
					print(n.name, " at ", p)
	img.save_png(args[0])
	quit()
