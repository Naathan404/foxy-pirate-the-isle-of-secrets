extends Node
## Plays Foxy's footsteps, landings and confirmed hurt feedback.

const SAND: Array[AudioStream] = [
	preload("res://assets/audio/foley/foot_sand_1.wav"),
	preload("res://assets/audio/foley/foot_sand_2.wav"),
	preload("res://assets/audio/foley/foot_sand_3.wav"),
]
const GRASS: Array[AudioStream] = [
	preload("res://assets/audio/foley/foot_grass_1.wav"),
	preload("res://assets/audio/foley/foot_grass_2.wav"),
	preload("res://assets/audio/foley/foot_grass_3.wav"),
]
const STONE: Array[AudioStream] = [
	preload("res://assets/audio/foley/foot_stone_1.wav"),
	preload("res://assets/audio/foley/foot_stone_2.wav"),
	preload("res://assets/audio/foley/foot_stone_3.wav"),
]
const WOOD: Array[AudioStream] = [
	preload("res://assets/audio/foley/foot_wood_1.wav"),
	preload("res://assets/audio/foley/foot_wood_2.wav"),
	preload("res://assets/audio/foley/foot_wood_3.wav"),
]
const MUD: Array[AudioStream] = [
	preload("res://assets/audio/foley/foot_mud_1.wav"),
	preload("res://assets/audio/foley/foot_mud_2.wav"),
	preload("res://assets/audio/foley/foot_mud_3.wav"),
]
const WATER: Array[AudioStream] = [
	preload("res://assets/audio/foley/foot_water_1.wav"),
	preload("res://assets/audio/foley/foot_water_2.wav"),
	preload("res://assets/audio/foley/foot_water_3.wav"),
]
const HURT_SOUND: AudioStream = preload("res://assets/audio/combat/foxy_hurt.wav")
const LAND_SOUND: AudioStream = preload("res://assets/audio/foley/land.wav")
const WATER_ENTRY_SOUND: AudioStream = preload("res://assets/audio/foley/water_entry.wav")
const WOOD_GROUP := &"footstep_wood"
const STONE_GROUP := &"footstep_stone"
const GRASS_GROUP := &"footstep_grass"
const STRIDE_METERS := 2.6
const FIRST_STEP_METERS := 0.55
const MIN_STEP_INTERVAL_SECONDS := 0.22
const MIN_AIRBORNE_SECONDS := 0.15
const DISCONTINUITY_METERS := 1.5
const FOOTSTEP_VOLUME_DB := -14.0
const SAND_FOOTSTEP_VOLUME_DB := -17.0
const LAND_VOLUME_DB := -12.0
const WATER_ENTRY_VOLUME_DB := -11.0
const HURT_VOLUME_DB := -11.0
const FLOOR_PROBE_START_METERS := 0.25
const FLOOR_PROBE_DEPTH_METERS := 1.1

@export var player: Player

var _distance_meters: float = 0.0
var _has_stepped := false
var _seconds_until_step := 0.0
var _airborne_seconds := 0.0
var _was_in_water := false
var _last_step: AudioStream
var _previous_position: Vector3

@onready var _audio := get_node("/root/AudioManager")


func _ready() -> void:
	if not is_instance_valid(player):
		set_physics_process(false)
		return
	_previous_position = player.global_position
	_was_in_water = player.environment_is_water
	if is_instance_valid(player.hp):
		player.hp.damaged.connect(_on_player_damaged)


func _physics_process(delta: float) -> void:
	var position := player.global_position
	var displacement := position - _previous_position
	_previous_position = position
	_seconds_until_step = maxf(0.0, _seconds_until_step - delta)
	var grounded := player.is_on_floor()
	var in_water := player.environment_is_water
	var relocated := displacement.length_squared() > DISCONTINUITY_METERS ** 2
	if player.dead or relocated:
		_airborne_seconds = 0.0
	elif grounded:
		if in_water and not _was_in_water:
			_audio.play_sfx(WATER_ENTRY_SOUND, WATER_ENTRY_VOLUME_DB)
			_seconds_until_step = MIN_STEP_INTERVAL_SECONDS
		elif _airborne_seconds >= MIN_AIRBORNE_SECONDS:
			var land_sound := WATER_ENTRY_SOUND if in_water else LAND_SOUND
			_audio.play_sfx(land_sound, LAND_VOLUME_DB)
			_seconds_until_step = MIN_STEP_INTERVAL_SECONDS
		_airborne_seconds = 0.0
	else:
		_airborne_seconds += delta
	_was_in_water = in_water and grounded

	var running: bool = player.fsm.current_state == player.fsm.states.get("run")
	if player.dead or relocated or not grounded or not running:
		_has_stepped = false
		_distance_meters = 0.0
		return
	# Distance carried by a moving deck does not belong to Foxy's stride.
	displacement -= player.get_platform_velocity() * delta
	displacement.y = 0.0
	var moved := displacement.length()
	if is_zero_approx(moved):
		return
	_distance_meters += moved
	var stride := STRIDE_METERS if _has_stepped else FIRST_STEP_METERS
	if _distance_meters < stride or _seconds_until_step > 0.0:
		return
	_distance_meters = 0.0
	_seconds_until_step = MIN_STEP_INTERVAL_SECONDS
	_has_stepped = true
	var sounds := _floor_sounds()
	var variant := randi_range(0, sounds.size() - 1)
	if sounds[variant] == _last_step:
		variant = (variant + randi_range(1, sounds.size() - 1)) % sounds.size()
	_last_step = sounds[variant]
	var volume_db := SAND_FOOTSTEP_VOLUME_DB if sounds == SAND else FOOTSTEP_VOLUME_DB
	_audio.play_sfx(_last_step, volume_db, randf_range(0.97, 1.04))


func _floor_sounds() -> Array[AudioStream]:
	if player.environment_is_water:
		return WATER
	if player.is_in_mud():
		return MUD

	# At the edge of a deck the capsule can be supported even when its centre misses the deck.
	var min_floor_dot := cos(player.floor_max_angle)
	for index in player.get_slide_collision_count():
		var collision := player.get_slide_collision(index)
		var body := collision.get_collider() as PhysicsBody3D
		if body == null or (body.collision_layer & CombatLayers.WORLD) == 0:
			continue
		if collision.get_normal().dot(player.up_direction) >= min_floor_dot:
			return _surface_sounds(body, collision.get_position())

	# A body moving along a snapped floor may have no slide collision on this frame.
	# Foxy's origin is above the bottom of the movement capsule.
	var origin := player.global_position
	var query := PhysicsRayQueryParameters3D.create(
		origin + player.up_direction * FLOOR_PROBE_START_METERS,
		origin - player.up_direction * FLOOR_PROBE_DEPTH_METERS,
		CombatLayers.WORLD
	)
	var contact := player.get_world_3d().direct_space_state.intersect_ray(query)
	var floor_body := contact.get("collider") as PhysicsBody3D
	if floor_body == null or (contact.normal as Vector3).dot(player.up_direction) < min_floor_dot:
		return SAND
	return _surface_sounds(floor_body, contact.position)


func _surface_sounds(floor_body: PhysicsBody3D, at: Vector3) -> Array[AudioStream]:
	if floor_body.is_in_group(WOOD_GROUP):
		return WOOD
	if floor_body.is_in_group(STONE_GROUP):
		return STONE
	if floor_body.is_in_group(GRASS_GROUP):
		return GRASS
	var terrain := floor_body.get_parent() as HubTerrain
	if terrain != null:
		var surface := terrain.footstep_surface_at(at)
		return STONE if surface == HubTerrain.FootstepSurface.STONE else GRASS
	return SAND


func _on_player_damaged(_applied_hp: float) -> void:
	if not player.is_suppressing_hit_reaction():
		_audio.play_sfx(HURT_SOUND, HURT_VOLUME_DB, randf_range(0.97, 1.03))
