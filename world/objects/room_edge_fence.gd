class_name RoomEdgeFence
extends RopeFence
## Draws a driftwood rope fence along the room's invisible player boundaries, so every edge that
## stops Foxy shows why. BaseRoom's walls do the blocking, and the fence is rebuilt with them, so
## openings (bridges, open exits) can never drift apart from the collision.

@export var room: BaseRoom

@export_group("Layout")
@export_range(0.8, 6.0, 0.1, "suffix:m") var post_spacing_meters: float = 2.4
## Moves the posts from the wall line back onto the floor.
@export_range(0.0, 0.6, 0.01, "suffix:m") var inset_meters: float = 0.18
## Runs shorter than this are corner slivers and get no fence.
@export_range(0.0, 3.0, 0.05, "suffix:m") var minimum_run_meters: float = 0.6


func _ready() -> void:
	if room == null:
		push_error("RoomEdgeFence: assign the room.")
		return
	room.player_boundaries_rebuilt.connect(_rebuild)


func _rebuild(walls: StaticBody3D) -> void:
	clear()
	var posts: Array[Vector3] = []
	var spans: Array[PackedVector3Array] = []
	for run: PackedVector3Array in _collect_runs(walls):
		var points := _space_posts(run)
		for i in points.size():
			# Runs meet at corners; one stake there is enough.
			if not _has_post_near(posts, points[i]):
				posts.append(points[i])
			if i > 0:
				spans.append(PackedVector3Array([points[i - 1], points[i]]))
	if posts.is_empty():
		return
	draw_posts(posts)
	draw_ropes(spans)


## Chains the wall segments into polylines on the floor, in this node's space.
func _collect_runs(walls: StaticBody3D) -> Array[PackedVector3Array]:
	var segments: Array[PackedVector3Array] = []
	var to_local_space := global_transform.affine_inverse()
	for node in walls.get_children():
		var shape_node := node as CollisionShape3D
		if shape_node == null or not shape_node.shape is BoxShape3D:
			continue
		var half := (shape_node.shape as BoxShape3D).size.x * 0.5
		var xform := to_local_space * shape_node.global_transform
		# BaseRoom builds every wall with its local +Z facing back onto the floor.
		var shift := (
			xform.basis.z.normalized() * inset_meters
			+ Vector3.DOWN * BaseRoom.GROUND_BOUNDARY_CENTER_HEIGHT_METERS
		)
		segments.append(
			PackedVector3Array(
				[xform * Vector3(-half, 0.0, 0.0) + shift, xform * Vector3(half, 0.0, 0.0) + shift]
			)
		)
	var runs: Array[PackedVector3Array] = []
	while not segments.is_empty():
		var run: PackedVector3Array = segments.pop_back()
		var grew := true
		while grew:
			grew = false
			for i in range(segments.size() - 1, -1, -1):
				if _try_join(run, segments[i]):
					segments.remove_at(i)
					grew = true
		runs.append(run)
	return runs


func _try_join(run: PackedVector3Array, segment: PackedVector3Array) -> bool:
	var head := run[0]
	var tail := run[run.size() - 1]
	for end_index in 2:
		var near := segment[end_index]
		var far := segment[1 - end_index]
		if tail.distance_to(near) <= JOIN_DISTANCE_METERS:
			run.append(far)
			return true
		if head.distance_to(near) <= JOIN_DISTANCE_METERS:
			run.insert(0, far)
			return true
	return false


## Even post positions along a run, always keeping both ends.
func _space_posts(run: PackedVector3Array) -> PackedVector3Array:
	var lengths := PackedFloat32Array([0.0])
	for i in range(1, run.size()):
		lengths.append(lengths[i - 1] + run[i - 1].distance_to(run[i]))
	var total := lengths[lengths.size() - 1]
	var result := PackedVector3Array()
	if total < minimum_run_meters:
		return result
	var spans := maxi(1, ceili(total / post_spacing_meters))
	var index := 1
	for step in spans + 1:
		var distance := total * float(step) / spans
		while index < run.size() - 1 and lengths[index] < distance:
			index += 1
		var span := maxf(lengths[index] - lengths[index - 1], 0.0001)
		result.append(run[index - 1].lerp(run[index], (distance - lengths[index - 1]) / span))
	return result


func _has_post_near(posts: Array[Vector3], point: Vector3) -> bool:
	for post: Vector3 in posts:
		if post.distance_to(point) <= JOIN_DISTANCE_METERS:
			return true
	return false
