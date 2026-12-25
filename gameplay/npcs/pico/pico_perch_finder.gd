class_name PicoPerchFinder
extends RefCounted
## Picks where Pico lands beside Foxy. A spot must be solid, dry-side ground that Foxy could
## reach, with room for his body; among those the one wins where his picture overlaps other
## sprites the least, stays clear of the dialogue box and is close to where he was asked to land.

const BODY_RADIUS_METERS := 0.6
const BODY_LIFT_METERS := 0.05
const RAY_UP_METERS := 8.0
const RAY_DOWN_METERS := 24.0
const REACH_HEIGHT_METERS := 0.6
const RING_STEP_METERS := 0.6
const SEARCH_RADIUS_METERS := 4.8
const RING_SPOTS := 14
## Ground more than this above or below Foxy's is a rock or a hole, not a place to stand beside her.
const STEP_TOLERANCE_METERS := 0.5
const KEEP_CLEAR_METERS := 2.6
## Things farther behind Pico than this are background; in front of him they always count, since
## a mast or a treetop can hide him from several metres away.
const BEHIND_METERS := 4.0
const GATHER_RADIUS_METERS := 14.0
## Wider or flatter than this is a ground, a fog sheet or a floor decal, not a thing to avoid.
const SCENERY_WIDTH_METERS := 9.0
const LOW_HEIGHT_METERS := 0.35
const FLAT_NORMAL := 0.7
const BACKGROUND_METERS := 1.6
const BACKGROUND_WEIGHT := 0.35
## Pico's picture against his body height, with room to spread his wings and rise off the spot.
const PICTURE_RATIO := Vector2(1.1, 2.0)
const FOXY_SIZE_METERS := Vector2(1.3, 1.9)
## The dialogue box covers this much of the screen from the bottom.
const DIALOGUE_SCREEN_RATIO := 0.33
const OVERLAP_COST := 8.0
const DISTANCE_COST_PER_METER := 0.35
const WET_COST := 2.0
const HIDDEN_COST := 6.0


## `height` is Pico's body height. Falls back to `center` only when no spot around it can hold him.
static func find(
	pico: Node3D, center: Vector3, foxy: Vector3, height: float, keep_clear: Array[Vector3]
) -> Vector3:
	var space := pico.get_world_3d().direct_space_state
	var camera := pico.get_viewport().get_camera_3d()
	var own_body: Array[RID] = []
	for body in pico.find_children("*", "CollisionObject3D", true, false):
		own_body.append((body as CollisionObject3D).get_rid())
	var obstacles := _gather_sprites(pico, center, foxy, camera)
	var wet := _wet_zones(pico)
	var best := center
	var best_cost := INF
	var ring := 0.0
	while ring <= SEARCH_RADIUS_METERS:
		# Farther rings can only cost more.
		if best_cost <= ring * DISTANCE_COST_PER_METER:
			break
		for step in RING_SPOTS if ring > 0.0 else 1:
			var angle := TAU * step / RING_SPOTS
			var wanted := center + Vector3(cos(angle), 0.0, sin(angle)) * ring
			var ground: Variant = _standing_ground(space, wanted, foxy, own_body)
			if ground == null or _is_near_any(ground, keep_clear):
				continue
			var cost := ring * DISTANCE_COST_PER_METER
			cost += _picture_cost(ground, height, camera, obstacles)
			for zone in wet:
				if zone.contains_world_point(ground):
					cost += WET_COST
			if cost < best_cost:
				best_cost = cost
				best = ground
		ring += RING_STEP_METERS
	return best


## The screen rectangle of an upright picture `size` metres big standing on `feet`.
static func screen_rect(camera: Camera3D, feet: Vector3, size: Vector2) -> Rect2:
	return _project(camera, feet, Rect2(-size.x * 0.5, 0.0, size.x, size.y))


static func _project(camera: Camera3D, origin: Vector3, plane: Rect2) -> Rect2:
	var right := camera.global_basis.x.normalized()
	var up := camera.global_basis.y.normalized()
	var a := camera.unproject_position(origin + right * plane.position.x + up * plane.position.y)
	var b := camera.unproject_position(origin + right * plane.end.x + up * plane.end.y)
	return Rect2(a, Vector2.ZERO).expand(b)


## Solid ground at the height Foxy stands on, clear of bodies, with no wall or deep water between.
static func _standing_ground(
	space: PhysicsDirectSpaceState3D, point: Vector3, foxy: Vector3, own_body: Array[RID]
) -> Variant:
	var down := PhysicsRayQueryParameters3D.create(
		point + Vector3.UP * RAY_UP_METERS,
		point + Vector3.DOWN * RAY_DOWN_METERS,
		CombatLayers.WORLD,
		own_body
	)
	var hit := space.intersect_ray(down)
	if hit.is_empty():
		return null
	var ground: Vector3 = hit.position
	if absf(ground.y - foxy.y) > STEP_TOLERANCE_METERS + BODY_RADIUS_METERS:
		return null
	var lift := Vector3.UP * REACH_HEIGHT_METERS
	var across := PhysicsRayQueryParameters3D.create(
		Vector3(foxy.x, ground.y, foxy.z) + lift, ground + lift, CombatLayers.PLAYER_BOUNDARY
	)
	if not space.intersect_ray(across).is_empty():
		return null
	var shape := SphereShape3D.new()
	shape.radius = BODY_RADIUS_METERS
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(
		Basis(), ground + Vector3.UP * (BODY_RADIUS_METERS + BODY_LIFT_METERS)
	)
	query.collision_mask = 0xFFFFFFFF
	query.exclude = own_body
	return ground if space.intersect_shape(query, 1).is_empty() else null


static func _picture_cost(
	feet: Vector3, height: float, camera: Camera3D, obstacles: Array[Dictionary]
) -> float:
	if camera == null:
		return 0.0
	var rect := screen_rect(camera, feet, PICTURE_RATIO * height)
	var free := camera.get_viewport().get_visible_rect()
	free.size.y *= 1.0 - DIALOGUE_SCREEN_RATIO
	var area := maxf(1.0, rect.get_area())
	var cost := HIDDEN_COST * (1.0 - rect.intersection(free).get_area() / area)
	for obstacle in obstacles:
		var ahead: float = obstacle.feet.z - feet.z
		if ahead < -BEHIND_METERS:
			continue
		var weight := BACKGROUND_WEIGHT if ahead < -BACKGROUND_METERS else 1.0
		var shared := rect.intersection(obstacle.rect).get_area()
		var smaller := minf(area, maxf(1.0, (obstacle.rect as Rect2).get_area()))
		cost += OVERLAP_COST * weight * shared / smaller
	return cost


static func _gather_sprites(
	pico: Node3D, center: Vector3, foxy: Vector3, camera: Camera3D
) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var room := pico.get_tree().current_scene
	if camera == null or room == null:
		return found
	found.append({"feet": foxy, "rect": screen_rect(camera, foxy, FOXY_SIZE_METERS)})
	for node in room.find_children("*", "SpriteBase3D", true, false):
		var sprite := node as SpriteBase3D
		if not sprite.is_visible_in_tree() or pico.is_ancestor_of(sprite):
			continue
		var origin := sprite.global_position
		var away := Vector2(origin.x - center.x, origin.z - center.z).length()
		if away > GATHER_RADIUS_METERS or camera.is_position_behind(origin):
			continue
		var flat := sprite.billboard == BaseMaterial3D.BILLBOARD_DISABLED
		if flat and (sprite.axis == Vector3.AXIS_Y or absf(sprite.global_basis.z.y) > FLAT_NORMAL):
			continue
		var pixels := sprite.get_item_rect()
		var scale := sprite.global_basis.get_scale() * sprite.pixel_size
		var plane := Rect2(
			pixels.position * Vector2(scale.x, scale.y), pixels.size * Vector2(scale.x, scale.y)
		)
		if plane.size.x > SCENERY_WIDTH_METERS or plane.size.y < LOW_HEIGHT_METERS:
			continue
		found.append({"feet": origin, "rect": _project(camera, origin, plane)})
	return found


static func _wet_zones(pico: Node3D) -> Array[Node]:
	var room := pico.get_tree().current_scene
	if room == null:
		return []
	return (
		room.find_children("*", "ShallowWaterRegion", true, false)
		+ room.find_children("*", "MudZone", true, false)
	)


static func _is_near_any(point: Vector3, spots: Array[Vector3]) -> bool:
	for spot in spots:
		if Vector2(point.x - spot.x, point.z - spot.z).length() < KEEP_CLEAR_METERS:
			return true
	return false
