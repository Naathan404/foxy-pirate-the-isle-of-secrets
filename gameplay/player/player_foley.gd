extends Node
## Plays Foxy's footsteps and confirmed hurt feedback.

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
const WOOD_GROUP := &"footstep_wood"
const STRIDE_METERS := 3.2
const FIRST_STEP_METERS := 0.70
const MIN_STEP_INTERVAL_SECONDS := 0.30
const MAX_DISPLACEMENT_METERS := 0.45
const FOOTSTEP_VOLUME_DB := -22.0
const HURT_VOLUME_DB := -11.0
const FLOOR_PROBE_START_METERS := 0.25
const FLOOR_PROBE_DEPTH_METERS := 1.1

@export var player: Player

var _distance_meters: float = 0.0
var _walking := false
var _seconds_until_step := 0.0
var _last_variant: int = -1
var _previous_position: Vector3

@onready var _audio := get_node("/root/AudioManager")


func _ready() -> void:
	if not is_instance_valid(player):
		set_physics_process(false)
		return
	_previous_position = player.global_position
	if is_instance_valid(player.hp):
		player.hp.damaged.connect(_on_player_damaged)


func _physics_process(delta: float) -> void:
	var position := player.global_position
	var displacement := position - _previous_position
	_previous_position = position
	_seconds_until_step = maxf(0.0, _seconds_until_step - delta)
	displacement.y = 0.0
	var moved := displacement.length()
	var running: bool = not player.dead and player.fsm.current_state == player.fsm.states.get("run")
	if not running or not player.is_on_floor() or moved > MAX_DISPLACEMENT_METERS:
		_walking = false
		_distance_meters = 0.0
		return
	if is_zero_approx(moved):
		return
	_distance_meters += moved
	var stride := STRIDE_METERS if _walking else FIRST_STEP_METERS
	if _distance_meters < stride or _seconds_until_step > 0.0:
		return
	_distance_meters = 0.0
	_seconds_until_step = MIN_STEP_INTERVAL_SECONDS
	_walking = true
	var sounds := _floor_sounds()
	var variant := randi_range(0, sounds.size() - 1)
	if variant == _last_variant:
		variant = (variant + randi_range(1, sounds.size() - 1)) % sounds.size()
	_last_variant = variant
	_audio.play_sfx(sounds[variant], FOOTSTEP_VOLUME_DB, randf_range(0.95, 1.06))


func _floor_sounds() -> Array[AudioStream]:
	if player.environment_is_water:
		return WATER
	if player.is_in_mud():
		return MUD

	# A body moving along a snapped floor may have no slide collision on this frame.
	# Foxy's origin is above the bottom of the movement capsule.
	var origin := player.global_position
	var query := PhysicsRayQueryParameters3D.create(
		origin + player.up_direction * FLOOR_PROBE_START_METERS,
		origin - player.up_direction * FLOOR_PROBE_DEPTH_METERS,
		CombatLayers.WORLD
	)
	var contact := player.get_world_3d().direct_space_state.intersect_ray(query)
	var floor_body := contact.get("collider") as Node
	if floor_body == null:
		return SAND
	if floor_body.is_in_group(WOOD_GROUP):
		return WOOD
	var terrain := floor_body.get_parent() as HubTerrain
	if terrain != null:
		var surface := terrain.footstep_surface_at(contact.position)
		return STONE if surface == HubTerrain.FootstepSurface.STONE else GRASS
	return SAND


func _on_player_damaged(_applied_hp: float) -> void:
	if not player.is_suppressing_hit_reaction():
		_audio.play_sfx(HURT_SOUND, HURT_VOLUME_DB, randf_range(0.97, 1.03))
