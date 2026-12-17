class_name CoralWildlife
extends Node3D
## Decorative birds of a Coral Valley room: sometimes a flock of seagulls feeds on the sand, and
## now and then storks cross the sky. Both stay away from rooms under a weather preset (storm,
## drizzle, forge ash), boss fights and Silas's night market. Gulls leave for good when Foxy or
## an enemy comes near, a raid starts or a hazard erupts.

const PLAYER_GROUP := &"player"
const ENEMY_GROUP := &"enemy"
const BOSS_GROUP := &"boss"
const NIGHT_MARKET_GROUP := &"silas_market_music"
const GULL_SOUND: AudioStream = preload("res://assets/audio/ambience/coastal_gulls.wav")
const GULL_SOUND_VOLUME_DB := -15.0
## Arrival placement moves Foxy just after the room is ready.
const SETTLE_PHYSICS_FRAMES := 3
const THREAT_CHECK_SECONDS := 0.12
const STARTLE_DELAY_PER_METER := 0.09
const STARTLE_JITTER_SECONDS := 0.18
const GROUND_RAY_UP_METERS := 5.0
const GROUND_RAY_DOWN_METERS := 3.0
## A hit further than this from the floor is a prop, a wall or water, not open sand.
const FLOOR_TOLERANCE_METERS := 0.3
## A flock needs this much open sand around its middle.
const FLOCK_CLEARANCE_METERS := 1.6
const PLACEMENT_ATTEMPTS := 80
## Rays sampled around Foxy to read the floor height of the room.
const FLOOR_SAMPLE_HALF_EXTENT := Vector2i(24, 16)
const FLOOR_SAMPLE_STEP_METERS := 4
const FLOOR_BUCKET_METERS := 0.05
const GULL_SPACING_METERS := 1.0
const SIZE_VARIATION := Vector2(0.9, 1.08)

@export var gull_skeleton: Resource
@export var stork_skeleton: Resource

@export_group("Seagulls")
@export_range(0.0, 1.0, 0.05) var gull_flock_chance := 0.45
@export var gull_flock_size := Vector2i(2, 6)
## World units per Spine unit.
@export_range(0.0001, 0.01, 0.0001) var gull_pixel_size := 0.0022
@export_range(1.0, 10.0, 0.1, "suffix:m") var gull_flock_radius_meters := 2.6
## Distance from Foxy, so a flock is on screen but not yet startled.
@export var gull_spawn_distance_meters := Vector2(7.5, 15.0)
@export_range(1.0, 12.0, 0.1, "suffix:m") var player_flee_radius_meters := 5.0
@export_range(1.0, 20.0, 0.1, "suffix:m") var enemy_flee_radius_meters := 6.5

@export_group("Storks")
@export var stork_first_delay_seconds := Vector2(3.0, 14.0)
@export var stork_interval_seconds := Vector2(28.0, 60.0)
@export_range(0.0, 1.0, 0.05) var stork_big_flock_chance := 0.35
@export var stork_small_flock_size := Vector2i(1, 3)
@export var stork_big_flock_size := Vector2i(5, 7)
@export_range(0.0001, 0.01, 0.0001) var stork_pixel_size := 0.0017
@export var stork_speed_meters := Vector2(4.5, 6.5)
@export_range(3.0, 14.0, 0.5, "suffix:m") var stork_altitude_meters := 7.0

var _gulls: Array[BeachGull] = []
var _player: Node3D
var _floor_y := 0.0
var _threat_seconds := 0.0
var _stork_seconds := 0.0


func _ready() -> void:
	set_process(false)
	for frame in SETTLE_PHYSICS_FRAMES:
		await get_tree().physics_frame
	var room := get_parent()
	if not _is_room_open_to_birds(room):
		return
	_player = get_tree().get_first_node_in_group(PLAYER_GROUP) as Node3D
	if _player == null or not ClassDB.class_exists("SpineSprite3D"):
		return
	_floor_y = _find_floor_height()
	_stork_seconds = randf_range(stork_first_delay_seconds.x, stork_first_delay_seconds.y)
	if randf() < gull_flock_chance:
		spawn_gull_flock()
	_watch_disturbances(room)
	set_process(true)


## Read by the loading screen's effect warmup, which draws one stork once per session.
func get_warmup_key() -> String:
	return "flying_stork"


func get_warmup_visuals() -> Array[Node]:
	var visuals: Array[Node] = []
	if stork_skeleton != null and ClassDB.class_exists("SpineSprite3D"):
		visuals.append(FlyingStork.build_warmup_visuals(stork_skeleton, stork_pixel_size))
	return visuals


func _process(delta: float) -> void:
	_stork_seconds -= delta
	if _stork_seconds <= 0.0:
		_stork_seconds = randf_range(stork_interval_seconds.x, stork_interval_seconds.y)
		spawn_stork_flock()
	_threat_seconds -= delta
	if _threat_seconds <= 0.0:
		_threat_seconds = THREAT_CHECK_SECONDS
		_check_threats()


## Puts a flock on open sand near Foxy, away from enemies. Returns how many gulls landed.
func spawn_gull_flock() -> int:
	var center: Variant = _find_flock_center()
	if center == null:
		return 0
	var wanted := mini(
		randi_range(gull_flock_size.x, gull_flock_size.y),
		randi_range(gull_flock_size.x, gull_flock_size.y) + 1
	)
	var placed: Array[Vector3] = []
	for attempt in PLACEMENT_ATTEMPTS:
		if placed.size() >= wanted:
			break
		var offset := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * gull_flock_radius_meters
		var point: Variant = _sand_at((center as Vector3) + Vector3(offset.x, 0.0, offset.y))
		if point == null or _is_crowded(point, placed):
			continue
		placed.append(point)
		_add_gull(point)
	return placed.size()


## Sends one gull's neighbours after it, the ones nearest the threat first.
func startle_gulls(threat: Vector3) -> void:
	var nearest := INF
	var calm: Array[BeachGull] = []
	for gull: BeachGull in _gulls:
		if is_instance_valid(gull) and not gull.is_fleeing():
			calm.append(gull)
			nearest = minf(nearest, _flat_distance(gull.global_position, threat))
	if calm.is_empty():
		return
	for gull: BeachGull in calm:
		var lag := _flat_distance(gull.global_position, threat) - nearest
		var delay := lag * STARTLE_DELAY_PER_METER + randf() * STARTLE_JITTER_SECONDS
		gull.startle(threat, delay)
	get_node("/root/AudioManager").play_sfx(
		GULL_SOUND, GULL_SOUND_VOLUME_DB, randf_range(1.05, 1.15)
	)


## Sends a single stork, a few, or a whole skein across the upper part of the screen.
func spawn_stork_flock() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var view := get_viewport().get_visible_rect().size
	var height := _floor_y + stork_altitude_meters
	var from_left := randf() < 0.5
	var row := view.y * randf_range(0.14, 0.38)
	var drift := view.y * randf_range(-0.08, 0.08)
	var near_side := -0.08 if from_left else 1.08
	var far_side := 1.25 if from_left else -0.25
	var start := _sky_point(camera, Vector2(view.x * near_side, row), height)
	var finish := _sky_point(camera, Vector2(view.x * far_side, row + drift), height)
	var path := finish - start
	var direction := path.normalized()
	var across := direction.cross(Vector3.UP).normalized()
	var size_range := (
		stork_big_flock_size if randf() < stork_big_flock_chance else stork_small_flock_size
	)
	var speed := randf_range(stork_speed_meters.x, stork_speed_meters.y)
	var count := randi_range(size_range.x, size_range.y)
	for index in count:
		# A loose V: each pair sits further back and further out than the one before.
		var rank := ceili(index / 2.0)
		var side := 1.0 if index % 2 == 0 else -1.0
		var offset := -direction * rank * randf_range(1.6, 2.1)
		offset += across * side * rank * randf_range(1.0, 1.4)
		offset.y = randf_range(-0.35, 0.35)
		var stork := FlyingStork.new()
		add_child(stork)
		stork.global_position = start + offset
		stork.setup(
			stork_skeleton,
			stork_pixel_size,
			randf_range(SIZE_VARIATION.x, SIZE_VARIATION.y),
			direction * speed,
			path.length() + rank * 2.1,
			_floor_y
		)


func _is_room_open_to_birds(room: Node) -> bool:
	if room == null or room.is_in_group(NIGHT_MARKET_GROUP):
		return false
	if not room.find_children("*", "RoomWeather", true, false).is_empty():
		return false
	for boss: Node in get_tree().get_nodes_in_group(BOSS_GROUP):
		if room.is_ancestor_of(boss):
			return false
	return true


func _watch_disturbances(room: Node) -> void:
	for node: Node in room.find_children("*", "RaidStage", true, false):
		(node as RaidStage).started.connect(_on_raid_started)
	for node: Node in room.find_children("*", "StormDirector", true, false):
		(node as StormDirector).strike_landed.connect(_on_strike_landed)


func _on_raid_started() -> void:
	if is_instance_valid(_player):
		startle_gulls(_player.global_position)


func _on_strike_landed(point: Vector3, _hit_player: bool, _hit_enemies: int) -> void:
	startle_gulls(point)


func _check_threats() -> void:
	_gulls.assign(_gulls.filter(is_instance_valid))
	for gull: BeachGull in _gulls:
		if gull.is_fleeing():
			continue
		var from := gull.global_position
		if (
			is_instance_valid(_player)
			and _flat_distance(from, _player.global_position) < player_flee_radius_meters
		):
			startle_gulls(_player.global_position)
			return
		var enemy := _enemy_near(from, enemy_flee_radius_meters)
		if enemy != null:
			startle_gulls(enemy.global_position)
			return


func _enemy_near(point: Vector3, radius: float) -> Node3D:
	for node: Node in get_tree().get_nodes_in_group(ENEMY_GROUP):
		var enemy := node as EnemyBase
		if (
			enemy != null
			and not enemy.dead
			and enemy.is_visible_in_tree()
			and _flat_distance(point, enemy.global_position) < radius
		):
			return enemy
	return null


func _find_flock_center() -> Variant:
	for attempt in PLACEMENT_ATTEMPTS:
		var distance := randf_range(gull_spawn_distance_meters.x, gull_spawn_distance_meters.y)
		var offset := Vector2.from_angle(randf() * TAU) * distance
		# The screen is wider than it is deep.
		var at := _player.global_position + Vector3(offset.x, 0.0, offset.y * 0.65)
		var point: Variant = _sand_at(at)
		if point == null or _flat_distance(point, _player.global_position) < 6.0:
			continue
		if _enemy_near(point, enemy_flee_radius_meters + gull_flock_radius_meters) != null:
			continue
		if _has_room_around(point):
			return point
	return null


func _has_room_around(point: Vector3) -> bool:
	for step: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		if _sand_at(point + step * FLOCK_CLEARANCE_METERS) == null:
			return false
	return true


func _is_crowded(point: Vector3, others: Array[Vector3]) -> bool:
	for other: Vector3 in others:
		if _flat_distance(point, other) < GULL_SPACING_METERS:
			return true
	return false


func _add_gull(point: Vector3) -> void:
	var gull := BeachGull.new()
	add_child(gull)
	gull.global_position = point
	gull.reset_physics_interpolation()
	var size := randf_range(SIZE_VARIATION.x, SIZE_VARIATION.y)
	gull.setup(gull_skeleton, gull_pixel_size, size, _sand_at)
	_gulls.append(gull)


## The most common height around Foxy, so a crate or ledge under her cannot pass for the floor.
func _find_floor_height() -> float:
	var origin := _player.global_position
	var counts: Dictionary[int, int] = {}
	var best := 0
	var best_count := 0
	for x in range(-FLOOR_SAMPLE_HALF_EXTENT.x, FLOOR_SAMPLE_HALF_EXTENT.x + 1,
			FLOOR_SAMPLE_STEP_METERS):
		for z in range(-FLOOR_SAMPLE_HALF_EXTENT.y, FLOOR_SAMPLE_HALF_EXTENT.y + 1,
				FLOOR_SAMPLE_STEP_METERS):
			var hit: Variant = _ray_down(origin + Vector3(x, 0.0, z))
			if hit == null:
				continue
			var bucket := roundi((hit as Vector3).y / FLOOR_BUCKET_METERS)
			counts[bucket] = counts.get(bucket, 0) + 1
			if counts[bucket] > best_count:
				best = bucket
				best_count = counts[bucket]
	return best * FLOOR_BUCKET_METERS


func _sand_at(point: Vector3) -> Variant:
	var hit: Variant = _ray_down(Vector3(point.x, _floor_y, point.z))
	if hit == null or absf((hit as Vector3).y - _floor_y) > FLOOR_TOLERANCE_METERS:
		return null
	return hit


func _ray_down(point: Vector3) -> Variant:
	var query := PhysicsRayQueryParameters3D.create(
		point + Vector3.UP * GROUND_RAY_UP_METERS,
		point + Vector3.DOWN * GROUND_RAY_DOWN_METERS,
		CombatLayers.WORLD
	)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.get("position")


## Where the view through `screen_point` crosses the horizontal plane at `height`.
func _sky_point(camera: Camera3D, screen_point: Vector2, height: float) -> Vector3:
	var origin := camera.project_ray_origin(screen_point)
	var normal := camera.project_ray_normal(screen_point)
	return origin + normal * ((height - origin.y) / minf(normal.y, -0.05))


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
