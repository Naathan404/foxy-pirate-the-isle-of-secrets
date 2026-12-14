extends SceneTree
## Finds spots for hand-placed enemies in a Misty Swamp room that pass
## check_misty_placement.gd, and prints them as `SPOTS_JSON [[x, z], ...]`.
##
## Spots are dry, off the paths, away from entrances, campfires, pillars and plants,
## and keep the fight clearance around city props. The first spot is the one farthest
## from every entrance; the rest group around it so the enemies read as one pack.
##
## Pass `near_x near_z` to keep the spots close to a point instead (moving one enemy).
##
## godot --headless --path . --script <this> -- res://.../room_XX.tscn <count> [near_x near_z]

const ENTRY_MARGIN_METERS := 1.0
const ASSUMED_DETECTION_METERS := 6.5
const ENEMY_SPACING_METERS := 3.4
const PACK_RADIUS_METERS := 7.5
const EDGE_CLEARANCE_METERS := 2.4
const BLOCKER_CLEARANCE_METERS := 2.0
const CITY_PROP_CLEARANCE_METERS := 4.5
const GIMMICK_CLEARANCE_METERS := 3.5
const HARVEST_CLEARANCE_METERS := 2.2
const GROUND_STEP_TOLERANCE_METERS := 0.3
const GRID_STEP_METERS := 0.5
const SEARCH_HALF_SIZE_METERS := 20.0
const RAY_HEIGHT_METERS := 3.0
const RAY_DEPTH_METERS := 6.0
const WORLD_LAYER := 1
const MAX_RAY_PASSES := 8
const SETTLE_SECONDS := 1.0

var _avoid: Array[Dictionary] = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var path: String = args[0]
	var count := int(args[1]) if args.size() > 1 else 3
	change_scene_to_file(path)
	await create_timer(SETTLE_SECONDS).timeout
	await physics_frame
	var room := current_scene
	var entrances := _entrances(room)
	_collect_avoid(room)
	var muds := room.find_children("*", "MudZone", true, false)
	var waters := room.find_children("*", "ShallowWaterRegion", true, false)
	var needed := ASSUMED_DETECTION_METERS + ENTRY_MARGIN_METERS
	var candidates: Array[Vector3] = []
	var steps := int(SEARCH_HALF_SIZE_METERS * 2.0 / GRID_STEP_METERS)
	for ix: int in steps + 1:
		for iz: int in steps + 1:
			var point := Vector3(
				-SEARCH_HALF_SIZE_METERS + ix * GRID_STEP_METERS,
				0.0,
				-SEARCH_HALF_SIZE_METERS + iz * GRID_STEP_METERS
			)
			if _nearest(point, entrances) < needed:
				continue
			if _is_blocked(point):
				continue
			var ground: Variant = _ground_height(point)
			if ground == null or _is_on_path(point) or not _has_flat_edges(point, ground):
				continue
			point.y = float(ground)
			if _is_in(point, muds) or _is_in(point, waters):
				continue
			candidates.append(point)
	var spots: Array[Vector3] = []
	if args.size() >= 4:
		spots = _pick_near(candidates, Vector3(float(args[2]), 0.0, float(args[3])), count)
	else:
		spots = _pick(candidates, entrances, count)
	var rows: Array = []
	for spot: Vector3 in spots:
		rows.append([snappedf(spot.x, 0.5), snappedf(spot.z, 0.5), snappedf(spot.y, 0.0001)])
	print("CANDIDATES ", candidates.size())
	print("SPOTS_JSON ", JSON.stringify(rows))
	quit()


func _pick(candidates: Array[Vector3], entrances: Array[Vector3], count: int) -> Array[Vector3]:
	var result: Array[Vector3] = []
	if candidates.is_empty():
		return result
	var anchor := candidates[0]
	for point: Vector3 in candidates:
		if _nearest(point, entrances) > _nearest(anchor, entrances):
			anchor = point
	# Pull the pack a little toward the middle so it is not pressed against the shore.
	var centre := anchor.lerp(Vector3.ZERO, 0.25)
	result.append(_closest(candidates, centre))
	while result.size() < count:
		var best := Vector3.INF
		var best_score := INF
		for point: Vector3 in candidates:
			var spacing := _nearest(point, result)
			if spacing < ENEMY_SPACING_METERS:
				continue
			var reach := _flat(point, result[0])
			if reach > PACK_RADIUS_METERS:
				continue
			var score := absf(spacing - ENEMY_SPACING_METERS - 0.6) + reach * 0.1
			if score < best_score:
				best_score = score
				best = point
		if best == Vector3.INF:
			break
		result.append(best)
	return result


func _pick_near(candidates: Array[Vector3], target: Vector3, count: int) -> Array[Vector3]:
	var result: Array[Vector3] = []
	var pool := candidates.duplicate()
	pool.sort_custom(func(a: Vector3, b: Vector3) -> bool: return _flat(a, target) < _flat(b, target))
	for point: Vector3 in pool:
		if result.size() >= count:
			break
		if result.is_empty() or _nearest(point, result) >= ENEMY_SPACING_METERS:
			result.append(point)
	return result


func _closest(points: Array[Vector3], target: Vector3) -> Vector3:
	var best := points[0]
	for point: Vector3 in points:
		if _flat(point, target) < _flat(best, target):
			best = point
	return best


func _entrances(room: Node) -> Array[Vector3]:
	var result: Array[Vector3] = []
	for node: Node in room.find_children("*", "", true, false):
		var trigger := node as SceneChangeTrigger
		if trigger != null and trigger.enabled:
			result.append(trigger.get_exit_position())
		if node is CampfireRestPoint:
			result.append((node as CampfireRestPoint).get_spawn_position())
	return result


func _collect_avoid(room: Node) -> void:
	for node: Node in room.find_children("*", "", true, false):
		var spatial := node as Node3D
		if spatial == null:
			continue
		var radius := 0.0
		if node is EnemyBase:
			radius = ENEMY_SPACING_METERS
		elif node is SwampFloraPlant or node is MistyGimmickProp:
			radius = GIMMICK_CLEARANCE_METERS
		elif node is DestructibleProp:
			var top := String(room.get_path_to(node)).get_slice("/", 0)
			if top == "Harvestables":
				radius = HARVEST_CLEARANCE_METERS
			elif top == "Ruins":
				radius = CITY_PROP_CLEARANCE_METERS
			elif _blocks_movement(node):
				radius = BLOCKER_CLEARANCE_METERS
		elif node.name == "RoomReward" or node.name.begins_with("Raid"):
			radius = GIMMICK_CLEARANCE_METERS
		if radius > 0.0:
			_avoid.append({"position": spatial.global_position, "radius": radius})


func _blocks_movement(prop: Node) -> bool:
	var shape := prop.get_node_or_null("MovementBody/CollisionShape3D") as CollisionShape3D
	return shape != null and not shape.disabled


func _is_blocked(point: Vector3) -> bool:
	for item: Dictionary in _avoid:
		if _flat(point, item.position) < float(item.radius):
			return true
	return false


func _has_flat_edges(point: Vector3, ground: float) -> bool:
	for direction: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		var edge: Variant = _ground_height(point + direction * EDGE_CLEARANCE_METERS)
		if edge == null or absf(float(edge) - ground) > GROUND_STEP_TOLERANCE_METERS:
			return false
	return true


func _is_in(point: Vector3, regions: Array[Node]) -> bool:
	for region: Node in regions:
		var origin := region as Node3D
		var probe := Vector3(point.x, origin.global_position.y, point.z)
		if region.call("contains_world_point", probe):
			return true
	return false


func _ground_height(position: Vector3) -> Variant:
	var hit := _ground_hit(position)
	return null if hit.is_empty() else (hit.position as Vector3).y


func _is_on_path(position: Vector3) -> bool:
	var hit := _ground_hit(position)
	var exits := current_scene.get_node_or_null("Exits")
	if hit.is_empty() or exits == null or not exits.is_ancestor_of(hit.collider as Node):
		return false
	return not _is_on_object(hit.collider as Node)


func _ground_hit(position: Vector3) -> Dictionary:
	var space := current_scene.get_viewport().world_3d.direct_space_state
	var query := PhysicsRayQueryParameters3D.create(
		position + Vector3.UP * RAY_HEIGHT_METERS,
		position + Vector3.DOWN * RAY_DEPTH_METERS,
		WORLD_LAYER
	)
	for attempt: int in MAX_RAY_PASSES:
		var hit := space.intersect_ray(query)
		if hit.is_empty() or not _is_on_object(hit.collider as Node):
			return hit
		query.exclude = query.exclude + [hit.rid]
	return {}


func _is_on_object(node: Node) -> bool:
	while node != null:
		if node is DestructibleProp or node is EnemyBase or node is Player:
			return true
		node = node.get_parent()
	return false


func _nearest(point: Vector3, others: Array[Vector3]) -> float:
	var best := INF
	for other: Vector3 in others:
		best = minf(best, _flat(point, other))
	return best


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))
