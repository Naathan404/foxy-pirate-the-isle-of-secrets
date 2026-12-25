extends RefCounted
## Shows a room for the first time, behind the loading screen. The renderer uploads a texture and
## compiles a shader when something is first seen, so without this a room wider than the view
## hitches while Foxy walks into its other parts.
##
## Drawing from far enough back to see the whole room at once costs no more than drawing the
## view Foxy will have: what counts is how many things are drawn, not how large they appear.

const ARRIVAL_RENDER := preload("res://core/utils/arrival_render.gd")
const WARMUP_LIGHTING := preload("res://core/utils/warmup_lighting.gd")
## Wider than the follow camera, at the same angle.
const VIEW_FOV_DEGREES := 60.0
## Ground a view from the distance of the follow camera is trusted to cover, as X/Z metres. Kept
## under the real footprint at 4:3.
const VIEW_METERS := Vector2(48.0, 40.0)
## Reaches everything such a view sees.
const LAMP_RANGE_METERS := 80.0
## Under a visible chart a room is first shown in this many parts; see WarmupBatch.
const REVEAL_SLICES := 12
## The far camera of these draws. Screen effects that measure the view leave it out.
const VIEW_GROUP := &"loading_view"

## Rooms whose materials were already drawn both near a lamp and away from any. Weapon effects
## carry small lamps, and the first one near a lit material makes it compile once more.
static var _lit_rooms: Dictionary[String, bool] = {}

var _room: Node
var _render: ARRIVAL_RENDER
## Pairs of a visual and its layers, taken off every camera until `reveal()`.
var _hidden: Array[Array] = []


## Hides `room`, which must be in the tree, so that nothing is drawn before everything is in its
## place. Unlike `visible`, no gameplay script writes layers. Lights stay on, because materials
## first drawn without the sun would compile for a darkness that never comes.
func _init(room: Node, render: ARRIVAL_RENDER) -> void:
	_room = room
	_render = render
	if not ARRIVAL_RENDER.is_drawing():
		return
	for node: Node in room.find_children("*", "GeometryInstance3D", true, false):
		var visual := node as GeometryInstance3D
		_hidden.append([visual, visual.layers])
		visual.layers = 0


## Shows the room and draws all of it: at once behind black, in parts under a visible chart.
## `follow_camera` supplies the view angle and is made current again afterwards. Without one, the
## scene is drawn as its own camera sees it.
func reveal(follow_camera: Camera3D) -> void:
	var size := _hidden.size()
	if _render.is_chart_visible():
		size = ceili(size / float(REVEAL_SLICES))
	await _draw_parts(follow_camera, maxi(1, size))


## For things left out of the first draws because their shader was not ready yet.
func draw_again(follow_camera: Camera3D) -> void:
	await _draw_parts(follow_camera, 1)


func _draw_parts(follow_camera: Camera3D, first_size: int) -> void:
	if not ARRIVAL_RENDER.is_drawing():
		await _render.present()
		return
	var view: Node3D
	var lighting: WARMUP_LIGHTING
	var shadow_meters: Dictionary[DirectionalLight3D, float] = {}
	if is_instance_valid(follow_camera):
		var ground := _get_ground(follow_camera)
		var zoom := maxf(1.0, maxf(ground.size.x / VIEW_METERS.x, ground.size.z / VIEW_METERS.y))
		var height := follow_camera.global_position.y - ground.position.y
		var distance := height / follow_camera.global_basis.z.y * zoom
		view = _add_wide_view(follow_camera, ground, distance)
		_add_dormant_meshes(view)
		# Shadows have shaders too, so they must reach the far side of the ground.
		var reach := distance + ground.size.length() * 0.5
		for node: Node in _room.find_children("*", "DirectionalLight3D", true, false):
			var sun := node as DirectionalLight3D
			shadow_meters[sun] = sun.directional_shadow_max_distance
			sun.directional_shadow_max_distance = maxf(sun.directional_shadow_max_distance, reach)
		if not _lit_rooms.has(_room.scene_file_path):
			_lit_rooms[_room.scene_file_path] = true
			lighting = WARMUP_LIGHTING.new(_room, view, LAMP_RANGE_METERS * zoom)
	# New nodes hand their transforms to the renderer while this frame is processed.
	await _render.present()
	var batch := WarmupBatch.new()
	batch.size = first_size
	var index := 0
	while index == 0 or index < _hidden.size():
		batch.start()
		for entry: Array in _hidden.slice(index, index + batch.size):
			if is_instance_valid(entry[0]):
				(entry[0] as GeometryInstance3D).layers = entry[1]
		index += batch.size
		if lighting != null:
			await lighting.draw_round(_render)
			batch.finish(WARMUP_LIGHTING.DRAWS_PER_ROUND)
		else:
			await _render.draw()
			batch.finish()
	_hidden.clear()
	if lighting != null:
		lighting.restore()
	for sun: Variant in shadow_meters:
		if is_instance_valid(sun):
			(sun as DirectionalLight3D).directional_shadow_max_distance = shadow_meters[sun]
	if is_instance_valid(follow_camera):
		follow_camera.make_current()
	if view != null:
		view.queue_free()


## A node in the middle of `ground`, turned like `follow_camera`, whose camera sees all of it from
## `distance` metres away.
func _add_wide_view(follow_camera: Camera3D, ground: AABB, distance: float) -> Node3D:
	var view := Node3D.new()
	_room.add_child(view)
	view.global_transform = Transform3D(follow_camera.global_basis, ground.get_center())
	var camera := Camera3D.new()
	camera.fov = VIEW_FOV_DEGREES
	camera.cull_mask = follow_camera.cull_mask
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.position = Vector3.BACK * distance
	camera.add_to_group(VIEW_GROUP)
	view.add_child(camera)
	camera.make_current()
	return view


## The flat area the follow camera may move over. A room without bounds has only the place
## Foxy arrives at.
func _get_ground(follow_camera: Camera3D) -> AABB:
	var corner_a := _room.get_node_or_null("CameraBounds/CornerA") as Node3D
	var corner_b := _room.get_node_or_null("CameraBounds/CornerB") as Node3D
	if corner_a == null or corner_b == null:
		var actor := follow_camera.get_parent() as Node3D
		return AABB(actor.global_position if actor != null else Vector3.ZERO, Vector3.ZERO)
	var ground := AABB(corner_a.global_position, Vector3.ZERO).expand(corner_b.global_position)
	ground.position.y = ground.get_center().y
	ground.size.y = 0.0
	return ground


## Meshes that stay hidden until Foxy comes close are copied into the middle of the view.
func _add_dormant_meshes(view: Node3D) -> void:
	for node: Node in _room.find_children("*", "", true, false):
		if not node.has_method(&"get_warmup_meshes"):
			continue
		for mesh: MeshInstance3D in node.call(&"get_warmup_meshes"):
			# No flags: a copy without scripts, signals or groups.
			var copy := mesh.duplicate(0) as MeshInstance3D
			view.add_child(copy)
			copy.transform = Transform3D.IDENTITY
			copy.visible = true
