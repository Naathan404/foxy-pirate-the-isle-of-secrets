extends SceneTree
## Prints what a Misty Swamp room must keep when its scenery is rebuilt, as JSON:
## the live ground-sprite mapping (metres per pixel, centre, surface height), the exits with
## their boardwalk heights and `shore` (where the boardwalk meets the island collision: raid
## gates stand 1.7 m inside it), mud circles, and the world position of every node that is not
## generated scenery (enemies, pillars, harvestables, flora, campfire...).
##
## godot --headless --path . --script <this> -- res://world/biomes/misty_swamp/map/room_XX.tscn

const TEXTURE_PIXELS := 1254.0
const GENERATED := [
	"Forest", "Backdrop", "WaterPlants", "SwampProps", "Fireflies", "Accents", "Ruins", "DeepWater"
]
const SKIPPED_ROOTS := [
	"Exits",
	"Environment",
	"General",
	"CameraBounds",
	"Foxy",
	"ShallowWater",
	"RoomAtmosphere",
	"AmbientFog",
	"UI",
	"Camera",
	"MistyRoomLook",
	"SwampFog",
	"LootTrailPool",
	"GoldPickupPool"
]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	change_scene_to_file(args[0])
	await process_frame
	await process_frame
	await process_frame
	var room := current_scene
	var result := {"scene": args[0]}
	var sprite := room.get_node("Environment/BaseGround/Sprite3D") as Sprite3D
	var basis := sprite.global_transform.basis
	var size := TEXTURE_PIXELS * sprite.pixel_size
	result["mapping"] = {
		"metres_per_pixel_x": snappedf(basis.x.length() * sprite.pixel_size, 1e-8),
		"metres_per_pixel_z": snappedf(basis.y.length() * sprite.pixel_size, 1e-8),
		"center_x": snappedf(sprite.global_position.x, 1e-6),
		"center_z": snappedf(sprite.global_position.z, 1e-6),
		"surface_y": snappedf(sprite.global_position.y, 1e-6),
		"image_size_metres":
		[snappedf(size * basis.x.length(), 0.001), snappedf(size * basis.y.length(), 0.001)],
	}
	var foxy := room.get_node_or_null("Foxy") as Node3D
	if foxy:
		result["foxy"] = _xz(foxy.global_position)
	var exits := []
	for path_node in room.get_node("Exits").get_children():
		var trigger := path_node.get_node_or_null("SceneChangeTrigger")
		var boardwalk := path_node.get_node_or_null("Boardwalk") as Node3D
		var entry := {
			"name": str(path_node.name),
			"visible": (path_node as Node3D).visible if path_node is Node3D else true,
			"position": _xz((path_node as Node3D).global_position) if path_node is Node3D else [],
			"scale": (path_node as Node3D).scale.x if path_node is Node3D else 1.0,
			"destination": str(trigger.get("destination_scene")) if trigger else "",
		}
		if boardwalk:
			entry["boardwalk_world_y"] = snappedf(boardwalk.global_position.y, 1e-5)
			entry["boardwalk_local_y"] = snappedf(boardwalk.position.y, 1e-6)
			entry["boardwalk_local_xz"] = [
				snappedf(boardwalk.position.x, 1e-6), snappedf(boardwalk.position.z, 1e-6)
			]
			entry["boardwalk_local_scale"] = snappedf(boardwalk.scale.x, 1e-6)
		exits.append(entry)
	await physics_frame
	await physics_frame
	var ground := room.get_node_or_null("Environment/BaseGround/StaticBody3D") as CollisionObject3D
	for entry: Dictionary in exits:
		if ground != null:
			entry["shore"] = _shore_point(room, ground, entry["position"])
	result["exits"] = exits
	var mud := []
	for node in get_nodes_in_group(&"mud_zones"):
		for circle: Vector4 in (node as MudZone).get_world_circles():
			# Vector4: x, world z, radius, style.
			mud.append(
				[
					snappedf(circle.x, 0.01),
					snappedf(circle.y, 0.01),
					snappedf(circle.z, 0.01),
					str(node.name)
				]
			)
	result["mud_circles_x_z_r"] = mud
	var keep := []
	for child in room.get_children():
		if str(child.name) in GENERATED or str(child.name) in SKIPPED_ROOTS:
			continue
		_collect(child, keep)
	# Some rooms hang pillars under Exits; the four Path nodes themselves are not content.
	for child in room.get_node("Exits").get_children():
		if child.scene_file_path != "" and not str(child.name).ends_with("Path"):
			_collect(child, keep)
	result["keep"] = keep
	print("PROBE_JSON ", JSON.stringify(result))
	quit()


func _collect(node: Node, out: Array) -> void:
	# A scene instance (campfire, pillar, vine, tree...) is one object; plain containers
	# (Harvestables, RoomEnemies, Raid...) are searched for the instances inside them.
	if not node is Node3D and node.get_child_count() == 0:
		return
	if str(node.name).ends_with("Boundaries"):
		return
	if node.scene_file_path != "" and node is Node3D:
		out.append(
			{
				"path": str(node.get_path()).trim_prefix(str(current_scene.get_path()) + "/"),
				"xz": _xz((node as Node3D).global_position)
			}
		)
		return
	for child in node.get_children():
		_collect(child, out)


## Where the exit's boardwalk meets the island collision: walks from the path toward the room
## centre along the exit axis until a ray down hits the base ground. A raid gate stands here.
func _shore_point(room: Node3D, ground: CollisionObject3D, path_xz: Array) -> Array:
	var space := room.get_world_3d().direct_space_state
	var along_x := absf(path_xz[0]) > absf(path_xz[1])
	var start := Vector2(path_xz[0], path_xz[1])
	var step := Vector2(-signf(start.x), 0.0) if along_x else Vector2(0.0, -signf(start.y))
	for i in 400:
		var point := start + step * (0.1 * i)
		var query := PhysicsRayQueryParameters3D.create(
			Vector3(point.x, 3.0, point.y), Vector3(point.x, -3.0, point.y)
		)
		var excluded: Array[RID] = []
		for attempt in 6:
			query.exclude = excluded
			var hit := space.intersect_ray(query)
			if hit.is_empty():
				break
			if hit["collider"] == ground:
				return [snappedf(point.x, 0.1), snappedf(point.y, 0.1)]
			excluded.append(hit["rid"])
	return []


func _xz(position: Vector3) -> Array:
	return [snappedf(position.x, 0.01), snappedf(position.z, 0.01)]
