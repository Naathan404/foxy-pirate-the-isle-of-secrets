extends SceneTree
## Checks hand-placed enemies and gimmicks of a Misty Swamp room against
## references/placement.md. FAIL breaks a hard rule (exit code 1); WARN needs a human decision.
##
## Not covered: enemies spawned during play (raid waves: check_raid.gd; guardian pillar waves).
##
## godot --headless --path . --script <this> -- res://world/biomes/misty_swamp/map/room_XX.tscn

## Extra distance beyond an enemy's detection radius at entrances and the campfire (M2).
const ENTRY_MARGIN_METERS := 1.0
const ENEMY_SPACING_METERS := 3.0
const EDGE_CLEARANCE_METERS := 2.0
const BLOCKER_CLEARANCE_METERS := 1.5
## A plant or mechanism blocks movement, so it must leave the doorway free (G2).
const GIMMICK_EXIT_CLEARANCE_METERS := 3.0
const GROUND_STEP_TOLERANCE_METERS := 0.5
const RAY_HEIGHT_METERS := 3.0
const RAY_DEPTH_METERS := 6.0
const WORLD_LAYER := 1
const MAX_RAY_PASSES := 8
const FALLBACK_DETECTION_METERS := 6.5
const SETTLE_SECONDS := 1.0

var _failures := 0
var _warnings := 0
## Each entry: {label, position, radius}
var _enemies: Array[Dictionary] = []
## Each entry: {label, position}
var _gimmicks: Array[Dictionary] = []
var _blockers: Array[Dictionary] = []


func _initialize() -> void:
	var path: String = OS.get_cmdline_user_args()[0]
	change_scene_to_file(path)
	await create_timer(SETTLE_SECONDS).timeout
	await physics_frame
	var room := current_scene
	# Positions come from a detached copy: in the running room, enemies already walk around.
	var authored := (load(path) as PackedScene).instantiate()
	_collect(authored, Transform3D.IDENTITY, "")
	authored.free()
	if room.get("safe_room") == true:
		_check(_enemies.is_empty(), "safe room has no enemies (M1)")
	var exits := _exit_positions(room)
	var fires := _campfire_positions(room)
	var muds := room.find_children("*", "MudZone", true, false)
	# The sluice plots of room 15 flood their own pillars on purpose: that is the puzzle.
	muds = muds.filter(func(mud: Node) -> bool: return not mud.get_parent().has_method("set_flooded"))
	# So do the blood vents of room 18: their stream runs to the pillar until it is plugged.
	var streams: Array = []
	for vent: Node in room.find_children("*", "MistyBloodVent", true, false):
		streams.append(vent.get("stream"))
	muds = muds.filter(func(mud: Node) -> bool: return not streams.has(mud))
	print(
		(
			"%d enemy(ies), %d gimmick(s), %d open exit(s), %d mud zone(s)"
			% [_enemies.size(), _gimmicks.size(), exits.size(), muds.size()]
		)
	)
	for enemy: Dictionary in _enemies:
		_check_enemy(enemy, exits, fires, muds)
	_check_spacing()
	for gimmick: Dictionary in _gimmicks:
		_check_gimmick(gimmick, exits, muds)
	_check_raid_spawners(room, muds)
	print("%d failure(s), %d warning(s)" % [_failures, _warnings])
	quit(1 if _failures > 0 else 0)


func _collect(node: Node, parent_global: Transform3D, label: String) -> void:
	var global := parent_global
	if node is Node3D:
		global = parent_global * (node as Node3D).transform
	var name_path := label
	if node.owner != null:
		name_path = label.path_join(node.name) if not label.is_empty() else String(node.name)
	if node is EnemyBase:
		_enemies.append(
			{"label": name_path, "position": global.origin, "radius": _detection_radius(node)}
		)
		return
	if node is SwampFloraPlant or node is MistyGimmickProp:
		_gimmicks.append({"label": name_path, "position": global.origin})
	if node is DestructibleProp and _blocks_movement(node):
		_blockers.append({"label": name_path, "position": global.origin})
	for child: Node in node.get_children():
		_collect(child, global, name_path)


func _detection_radius(enemy: Node) -> float:
	for property: String in ["detection_radius", "outer_detection_radius_meters"]:
		if enemy.get(property) != null:
			return float(enemy.get(property))
	return FALLBACK_DETECTION_METERS


func _blocks_movement(prop: Node) -> bool:
	var shape := prop.get_node_or_null("MovementBody/CollisionShape3D") as CollisionShape3D
	return shape != null and not shape.disabled


func _exit_positions(room: Node) -> Array[Vector3]:
	var result: Array[Vector3] = []
	for node: Node in room.find_children("*", "", true, false):
		var trigger := node as SceneChangeTrigger
		if trigger != null and trigger.enabled:
			result.append(trigger.get_exit_position())
	return result


func _campfire_positions(room: Node) -> Array[Vector3]:
	var result: Array[Vector3] = []
	for node: Node in room.find_children("*", "", true, false):
		if node is CampfireRestPoint:
			result.append((node as CampfireRestPoint).get_spawn_position())
	return result


func _check_enemy(
	enemy: Dictionary, exits: Array[Vector3], fires: Array[Vector3], muds: Array[Node]
) -> void:
	var position: Vector3 = enemy.position
	var needed: float = enemy.radius + ENTRY_MARGIN_METERS
	for point: Vector3 in exits + fires:
		var distance := _flat_distance(position, point)
		_check(
			distance >= needed,
			(
				"%s is %.1f m from an entrance or campfire at (%.0f, %.0f), needs %.1f (M2)"
				% [enemy.label, distance, point.x, point.z, needed]
			)
		)
	var ground: Variant = _ground_height(position)
	_check(ground != null, "%s stands on ground (M3)" % enemy.label)
	_check(not _is_on_path(position), "%s stands on a path, not the island (M3)" % enemy.label)
	if ground != null:
		for direction: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
			var edge: Variant = _ground_height(position + direction * EDGE_CLEARANCE_METERS)
			_check(
				edge != null and absf(float(edge) - float(ground)) <= GROUND_STEP_TOLERANCE_METERS,
				"%s is within %.1f m of the ground edge (M3)" % [enemy.label, EDGE_CLEARANCE_METERS]
			)
	for blocker: Dictionary in _blockers:
		var distance := _flat_distance(position, blocker.position)
		_check(
			distance >= BLOCKER_CLEARANCE_METERS,
			(
				"%s is %.1f m from %s, needs %.1f (M3)"
				% [enemy.label, distance, blocker.label, BLOCKER_CLEARANCE_METERS]
			)
		)
	if _is_in_mud(position, muds):
		_warn("%s stands in mud: Foxy fights it slowed and without Dash (M6)" % enemy.label)


func _check_spacing() -> void:
	for first: int in _enemies.size():
		for second: int in range(first + 1, _enemies.size()):
			var a: Dictionary = _enemies[first]
			var b: Dictionary = _enemies[second]
			var distance := _flat_distance(a.position, b.position)
			_check(
				distance >= ENEMY_SPACING_METERS,
				(
					"%s and %s are %.1f m apart, needs %.1f (M4)"
					% [a.label, b.label, distance, ENEMY_SPACING_METERS]
				)
			)


func _check_gimmick(gimmick: Dictionary, exits: Array[Vector3], muds: Array[Node]) -> void:
	var position: Vector3 = gimmick.position
	_check(_ground_height(position) != null, "%s stands on ground (G1)" % gimmick.label)
	_check(not _is_in_mud(position, muds), "%s is out of the mud (G1)" % gimmick.label)
	for exit: Vector3 in exits:
		var distance := _flat_distance(position, exit)
		_check(
			distance >= GIMMICK_EXIT_CLEARANCE_METERS,
			(
				"%s is %.1f m from a doorway, needs %.1f (G2)"
				% [gimmick.label, distance, GIMMICK_EXIT_CLEARANCE_METERS]
			)
		)


func _check_raid_spawners(room: Node, muds: Array[Node]) -> void:
	if muds.is_empty():
		return
	for node: Node in room.find_children("*", "", true, false):
		if node is RaidGroundSpawner and not node.has_method("_is_wet"):
			_warn(
				(
					"%s can raise enemies in mud: no misty_dry_raid_spawner.gd (G5)"
					% room.get_path_to(node)
				)
			)


func _is_in_mud(position: Vector3, muds: Array[Node]) -> bool:
	for node: Node in muds:
		var mud := node as MudZone
		if mud.contains_world_point(Vector3(position.x, mud.global_position.y, position.z)):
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
	# Props, enemies and Foxy share the World layer; look through them.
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


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))


func _check(condition: bool, label: String) -> void:
	if condition:
		return
	_failures += 1
	print("FAIL ", label)


func _warn(label: String) -> void:
	_warnings += 1
	print("WARN ", label)
