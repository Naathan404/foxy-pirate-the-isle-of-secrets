## Checks that every enemy in Misty rooms stays where Foxy can reach it.
##
## For each room: flood-fills the ground Foxy can walk to from where she spawns (sphere casts
## against the world and the player boundary, so deep water, walls and the island edge count),
## starts any raid, then pulls each enemy into action by standing Foxy next to it in turn and
## records every grounded enemy position. A position farther than REACH_METERS from walkable
## ground is a problem: Foxy cannot hit that enemy there.
## Prints `REACH room_XX ok` or `REACH room_XX FAIL <enemy> at (x, z) <m> from land`.
##
## godot --headless --path . --script <this> -- [room numbers...]   (default: all 45)
extends SceneTree

const ROOM_PATH := "res://world/biomes/misty_swamp/map/room_%02d.tscn"
const ROOM_COUNT := 45
const CELL_METERS := 0.5
const HALF_EXTENT_METERS := 32.0
const FOXY_RADIUS_METERS := 0.35
const PROBE_HEIGHT_METERS := 0.7
const FLOOR_MIN_Y := 0.0
const FLOOR_MAX_Y := 0.6
## Melee and short shots still land this far past the edge Foxy stands on.
const REACH_METERS := 1.2
const WATCH_SECONDS := 24.0
const SWITCH_SECONDS := 3.0
const LOAD_FRAMES := 20

var _failures := 0


func _initialize() -> void:
	var rooms: Array[int] = []
	for arg in OS.get_cmdline_user_args():
		rooms.append(int(arg))
	if rooms.is_empty():
		for room in ROOM_COUNT:
			rooms.append(room)
	for room in rooms:
		await _check_room(room)
	print("REACH DONE failures=%d" % _failures)
	quit()


func _check_room(room: int) -> void:
	change_scene_to_file(ROOM_PATH % room)
	for _frame in LOAD_FRAMES:
		await physics_frame
	var scene := current_scene
	var player := get_first_node_in_group(&"player") as Node3D
	if scene == null or player == null:
		print("REACH room_%02d skipped (no scene or Foxy)" % room)
		return
	var land := _walkable_cells(scene as Node3D, player.global_position)
	for stage in scene.find_children("*", "RaidStage", true, false):
		if stage.has_method("start_manually"):
			stage.call("start_manually")
	var worst := {}
	var elapsed := 0.0
	var turn := 0
	while elapsed < WATCH_SECONDS:
		var enemies := _live_enemies()
		var due := fmod(elapsed, SWITCH_SECONDS) < root.get_physics_process_delta_time()
		if not enemies.is_empty() and due:
			var target := enemies[turn % enemies.size()]
			turn += 1
			# Stand Foxy on the nearest walkable cell to the enemy, so it notices and acts.
			var spot := _nearest_cell_point(land, target.global_position)
			player.global_position = Vector3(spot.x, player.global_position.y, spot.y)
		if player.get("hp") != null:
			player.get("hp").call("heal", 1000.0)
		for enemy: Node3D in enemies:
			if enemy.has_method("is_airborne") and enemy.call("is_airborne"):
				continue
			var at := Vector2(enemy.global_position.x, enemy.global_position.z)
			var gap := _nearest_cell_point(land, enemy.global_position).distance_to(at)
			var key := String(enemy.name)
			if gap > REACH_METERS and gap > float(worst.get(key, [0.0])[0]):
				worst[key] = [gap, at]
		await physics_frame
		elapsed += root.get_physics_process_delta_time()
	if worst.is_empty():
		print("REACH room_%02d ok (%d walkable cells)" % [room, land.size()])
		return
	for key: String in worst:
		_failures += 1
		var entry: Array = worst[key]
		print(
			"REACH room_%02d FAIL %s at (%.1f, %.1f) %.1f m from land"
			% [room, key, entry[1].x, entry[1].y, entry[0]]
		)


func _live_enemies() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for node in get_nodes_in_group(&"enemy"):
		var enemy := node as Node3D
		if enemy != null and not enemy.get("dead") and not enemy.is_in_group(&"boss"):
			out.append(enemy)
	return out


## Cells (grid keys) Foxy can walk to from `start`.
func _walkable_cells(scene: Node3D, start: Vector3) -> Dictionary:
	var space := scene.get_world_3d().direct_space_state
	var sphere := SphereShape3D.new()
	sphere.radius = FOXY_RADIUS_METERS
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.collision_mask = CombatLayers.WORLD | CombatLayers.PLAYER_BOUNDARY
	var origin := _cell_of(start)
	var land := {origin: true}
	var queue: Array[Vector2i] = [origin]
	var steps: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var limit := int(HALF_EXTENT_METERS / CELL_METERS)
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for step in steps:
			var next := cell + step
			if land.has(next) or absi(next.x) > limit or absi(next.y) > limit:
				continue
			if not _has_floor(space, next):
				continue
			var from := _cell_point(cell)
			var to := _cell_point(next)
			query.transform = Transform3D(Basis.IDENTITY, from)
			query.motion = to - from
			var result := space.cast_motion(query)
			if result.is_empty() or result[0] < 1.0:
				continue
			land[next] = true
			queue.append(next)
	return land


func _has_floor(space: PhysicsDirectSpaceState3D, cell: Vector2i) -> bool:
	var at := _cell_point(cell)
	var ray := PhysicsRayQueryParameters3D.create(
		at + Vector3.UP * 2.0, at + Vector3.DOWN * 3.0, CombatLayers.WORLD
	)
	var hit := space.intersect_ray(ray)
	return not hit.is_empty() and hit.position.y >= FLOOR_MIN_Y and hit.position.y <= FLOOR_MAX_Y


func _nearest_cell_point(land: Dictionary, at: Vector3) -> Vector2:
	var center := _cell_of(at)
	for radius in range(0, 40):
		var best := Vector2.INF
		var target := Vector2(at.x, at.z)
		for dx in range(-radius, radius + 1):
			for dz in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dz)) != radius:
					continue
				var cell := center + Vector2i(dx, dz)
				if land.has(cell):
					var point := Vector2(cell.x, cell.y) * CELL_METERS
					if point.distance_to(target) < best.distance_to(target):
						best = point
		if best != Vector2.INF:
			return best
	return Vector2.INF


func _cell_of(at: Vector3) -> Vector2i:
	return Vector2i(roundi(at.x / CELL_METERS), roundi(at.z / CELL_METERS))


func _cell_point(cell: Vector2i) -> Vector3:
	return Vector3(cell.x * CELL_METERS, PROBE_HEIGHT_METERS, cell.y * CELL_METERS)
