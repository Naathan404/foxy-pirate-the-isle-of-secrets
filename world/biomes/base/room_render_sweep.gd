extends RefCounted
## Draws a whole large room once behind the loading screen. The renderer compiles a shader when
## something is first seen, so without this a room much wider than the view hitches while Foxy
## walks into parts of it. Rooms opt in with `BaseRoom.prewarm_whole_room`.

## Wider than the follow camera, so a few frames cover the room from the same angle and height.
const SWEEP_FOV_DEGREES := 60.0
## Ground one sweep frame is trusted to cover, as X/Z metres. Kept under the real footprint at
## 4:3 so neighbouring frames overlap.
const CELL_METERS := Vector2(48.0, 40.0)


## `room` must be in the tree and the screen already covered. `follow_camera` supplies the view
## angle and is made current again afterwards.
static func prepare(room: Node, follow_camera: Camera3D) -> void:
	if DisplayServer.get_name() == "headless" or not room.get(&"prewarm_whole_room"):
		return
	var corner_a := room.get_node_or_null("CameraBounds/CornerA") as Node3D
	var corner_b := room.get_node_or_null("CameraBounds/CornerB") as Node3D
	if corner_a == null or corner_b == null or not is_instance_valid(follow_camera):
		push_warning("RoomRenderSweep: '%s' needs CameraBounds and a camera." % room.name)
		return
	var first := Vector2(corner_a.global_position.x, corner_a.global_position.z)
	var second := Vector2(corner_b.global_position.x, corner_b.global_position.z)
	var area := Rect2(first.min(second), (second - first).abs())
	var ground_height := (corner_a.global_position.y + corner_b.global_position.y) * 0.5
	var camera := Camera3D.new()
	camera.fov = SWEEP_FOV_DEGREES
	camera.cull_mask = follow_camera.cull_mask
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	room.add_child(camera)
	camera.global_basis = follow_camera.global_basis
	camera.make_current()
	var backward := camera.global_basis.z
	var distance := (follow_camera.global_position.y - ground_height) / backward.y
	_add_dormant_meshes(room, camera, distance)
	var cells := Vector2i((area.size / CELL_METERS).ceil()).max(Vector2i.ONE)
	for row in cells.y:
		for column in cells.x:
			var share := (Vector2(column, row) + Vector2(0.5, 0.5)) / Vector2(cells)
			var point := area.position + area.size * share
			camera.global_position = (
				Vector3(point.x, ground_height, point.y) + backward * distance
			)
			await RenderingServer.frame_post_draw
	follow_camera.make_current()
	camera.queue_free()


## Meshes that stay hidden until Foxy comes close are copied into the middle of the view.
## The copies are children of the sweep camera and are freed with it.
static func _add_dormant_meshes(room: Node, camera: Camera3D, distance: float) -> void:
	for node: Node in room.find_children("*", "", true, false):
		if not node.has_method(&"get_warmup_meshes"):
			continue
		for mesh: MeshInstance3D in node.call(&"get_warmup_meshes"):
			# No flags: a copy without scripts, signals or groups.
			var copy := mesh.duplicate(0) as MeshInstance3D
			camera.add_child(copy)
			copy.transform = Transform3D(Basis.IDENTITY, Vector3.FORWARD * distance)
			copy.visible = true
