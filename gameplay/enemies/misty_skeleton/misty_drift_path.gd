class_name MistyDriftPath
extends RefCounted
## Finds where a Misty Skeleton may take shape: open, level ground that it reaches in a straight
## line without crossing a wall, a closed gate or a gap.

const BLOCKERS := CombatLayers.WORLD | CombatLayers.ENEMY_BOUNDARY
const BODY_RADIUS_METERS := 0.6
const BODY_HEIGHT_METERS := 1.6
const PROBE_LIFT_METERS := 0.15
const PATH_PROBE_HEIGHT_METERS := 0.7
const PATH_STEP_METERS := 0.8
const EDGE_MARGIN_METERS := 0.9
const EDGE_DIRECTIONS := 8
const MAX_FLOOR_STEP_METERS := 0.5
const MIN_MOVE_METERS := 1.6
## Turned away from the side it stands on now, the far side first.
const FLANK_ANGLES_DEGREES: Array[float] = [150.0, 180.0, 120.0, 95.0, 70.0, 45.0]
const FLANK_SPREAD_DEGREES := 14.0
const FLANK_DISTANCE_SCALES: Array[float] = [1.0, 0.8, 1.25]
const WANDER_ATTEMPTS := 16
const WANDER_MIN_METERS := 3.5
const WANDER_MAX_METERS := 7.5
const NEAR_RINGS_METERS: Array[float] = [1.0, 2.0, 3.2]
const NEAR_DIRECTIONS := 8
## Shares of a predicted run to try, the whole run first.
const PREDICTION_SHARES: Array[float] = [1.0, 0.75, 0.5, 0.25]


static func find_flank(enemy: EnemyBase, around: Vector3, distance: float) -> Variant:
	var bearing := _flat(enemy.global_position - around)
	if bearing.is_zero_approx():
		bearing = -enemy.last_facing_direction
	bearing = bearing.normalized()
	var side := 1.0 if randf() < 0.5 else -1.0
	for scale: float in FLANK_DISTANCE_SCALES:
		for degrees: float in FLANK_ANGLES_DEGREES:
			var jitter := randf_range(-FLANK_SPREAD_DEGREES, FLANK_SPREAD_DEGREES)
			for turn: float in [side, -side]:
				var angle := deg_to_rad(degrees * turn + jitter)
				var spot: Variant = validate(
					enemy,
					enemy.global_position,
					around + bearing.rotated(Vector3.UP, angle) * distance * scale
				)
				if spot is Vector3:
					return spot
	return null


static func find_near(enemy: EnemyBase, point: Vector3) -> Variant:
	for ring: float in NEAR_RINGS_METERS:
		var offset := randf() * TAU
		for index in NEAR_DIRECTIONS:
			var angle := offset + TAU * index / NEAR_DIRECTIONS
			var spot: Variant = validate(
				enemy, enemy.global_position, point + Vector3(cos(angle), 0.0, sin(angle)) * ring
			)
			if spot is Vector3:
				return spot
	return null


static func find_wander(enemy: EnemyBase) -> Variant:
	for _attempt in WANDER_ATTEMPTS:
		var heading := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		var spot: Variant = validate(
			enemy,
			enemy.global_position,
			enemy.global_position + heading * randf_range(WANDER_MIN_METERS, WANDER_MAX_METERS)
		)
		if spot is Vector3:
			return spot
	return null


## The ground under `point`, which may be in the air (a target that is jumping), or the enemy's own
## level when there is none.
static func ground_under(enemy: EnemyBase, point: Vector3) -> Vector3:
	var excluded: Array[RID] = [enemy.get_rid()]
	var space := enemy.get_world_3d().direct_space_state
	var height: Variant = _ground(space, point, enemy.global_position.y, excluded)
	return Vector3(point.x, height if height is float else enemy.global_position.y, point.z)


## Where someone at `point` ends up after moving by `offset`: short of any wall, gate or gap.
static func predict(enemy: EnemyBase, point: Vector3, offset: Vector3) -> Vector3:
	var from := ground_under(enemy, point)
	var space := enemy.get_world_3d().direct_space_state
	var excluded: Array[RID] = [enemy.get_rid()]
	for share: float in PREDICTION_SHARES:
		var to := from + _flat(offset) * share
		var height: Variant = ground_height(enemy, to, from.y)
		if height is float:
			to.y = height
			if _is_path_open(space, from, to, excluded):
				return to
	return from


## The height of the ground at `point`, or null where there is none near that level.
static func ground_height(enemy: EnemyBase, point: Vector3, near_height: float) -> Variant:
	var excluded: Array[RID] = [enemy.get_rid()]
	var height: Variant = _ground(
		enemy.get_world_3d().direct_space_state, point, near_height, excluded
	)
	if not height is float or absf(height - near_height) > MAX_FLOOR_STEP_METERS:
		return null
	return height


## The ground at `candidate`, or null when the body does not fit or `from` cannot reach it.
static func validate(enemy: EnemyBase, from: Vector3, candidate: Vector3) -> Variant:
	if _flat(candidate - enemy.global_position).length() < MIN_MOVE_METERS:
		return null
	var space := enemy.get_world_3d().direct_space_state
	var excluded: Array[RID] = [enemy.get_rid()]
	var height: Variant = _ground(space, candidate, from.y, excluded)
	if not height is float or absf(height - from.y) > MAX_FLOOR_STEP_METERS:
		return null
	var spot := Vector3(candidate.x, height, candidate.z)
	for index in EDGE_DIRECTIONS:
		var angle := TAU * index / EDGE_DIRECTIONS
		var edge := spot + Vector3(cos(angle), 0.0, sin(angle)) * EDGE_MARGIN_METERS
		var edge_height: Variant = _ground(space, edge, height, excluded)
		if not edge_height is float or absf(edge_height - height) > MAX_FLOOR_STEP_METERS:
			return null
	if _is_occupied(space, spot, excluded) or not _is_path_open(space, from, spot, excluded):
		return null
	return spot


static func _ground(
	space: PhysicsDirectSpaceState3D, point: Vector3, near_height: float, excluded: Array[RID]
) -> Variant:
	return VenomVineRelocateHelper.probe_ground_height(space, point, near_height, excluded)


static func _is_occupied(
	space: PhysicsDirectSpaceState3D, spot: Vector3, excluded: Array[RID]
) -> bool:
	var body := CylinderShape3D.new()
	body.radius = BODY_RADIUS_METERS
	body.height = BODY_HEIGHT_METERS
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = BLOCKERS | CombatLayers.ENEMY_BODY | CombatLayers.PLAYER_BODY
	query.exclude = excluded
	query.transform.origin = spot + Vector3.UP * (BODY_HEIGHT_METERS * 0.5 + PROBE_LIFT_METERS)
	return not space.intersect_shape(query, 1).is_empty()


static func _is_path_open(
	space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, excluded: Array[RID]
) -> bool:
	var lift := Vector3.UP * PATH_PROBE_HEIGHT_METERS
	var ray := PhysicsRayQueryParameters3D.create(from + lift, to + lift, BLOCKERS, excluded)
	if not space.intersect_ray(ray).is_empty():
		return false
	var steps := ceili(_flat(to - from).length() / PATH_STEP_METERS)
	for index in range(1, steps):
		var point := from.lerp(to, float(index) / steps)
		if not _ground(space, point, point.y, excluded) is float:
			return false
	return true


static func _flat(offset: Vector3) -> Vector3:
	return Vector3(offset.x, 0.0, offset.z)
