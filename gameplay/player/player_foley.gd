extends Node
## Plays Foxy's footsteps and confirmed hurt feedback.

const SAND: Array[AudioStream] = [
	preload("res://assets/audio/foley/foot_sand_1.wav"),
	preload("res://assets/audio/foley/foot_sand_2.wav"),
	preload("res://assets/audio/foley/foot_sand_3.wav"),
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
const STRIDE_METERS := 0.95
const FIRST_STEP_METERS := 0.26
const MAX_DISPLACEMENT_METERS := 0.45
const FOOTSTEP_VOLUME_DB := -22.0
const HURT_VOLUME_DB := -11.0
const MIN_FLOOR_ALIGNMENT := 0.7

@export var player: Player

var _distance_meters: float = 0.0
var _walking := false
var _on_wood := false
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


func _physics_process(_delta: float) -> void:
	var position := player.global_position
	var displacement := position - _previous_position
	_previous_position = position
	displacement.y = 0.0
	var moved := displacement.length()
	var running: bool = not player.dead and player.fsm.current_state == player.fsm.states.get("run")
	if not running or not player.is_on_floor() or moved > MAX_DISPLACEMENT_METERS:
		_walking = false
		_on_wood = false
		_distance_meters = 0.0
		return
	if is_zero_approx(moved):
		return
	_update_floor()
	_distance_meters += moved
	var stride := STRIDE_METERS if _walking else FIRST_STEP_METERS
	if _distance_meters < stride:
		return
	_distance_meters -= stride
	_walking = true
	var sounds := SAND
	if player.environment_is_water:
		sounds = WATER
	elif player.is_in_mud():
		sounds = MUD
	elif _on_wood:
		sounds = WOOD
	var variant := randi_range(0, sounds.size() - 2)
	if _last_variant >= 0 and variant >= _last_variant:
		variant += 1
	elif _last_variant < 0:
		variant = randi_range(0, sounds.size() - 1)
	_last_variant = variant
	_audio.play_sfx(sounds[variant], FOOTSTEP_VOLUME_DB, randf_range(0.95, 1.06))


func _update_floor() -> void:
	for index in player.get_slide_collision_count():
		var collision := player.get_slide_collision(index)
		if collision.get_normal().dot(player.up_direction) < MIN_FLOOR_ALIGNMENT:
			continue
		var floor_body := collision.get_collider() as Node
		_on_wood = floor_body != null and floor_body.is_in_group(WOOD_GROUP)
		return


func _on_player_damaged(_applied_hp: float) -> void:
	if not player.is_suppressing_hit_reaction():
		_audio.play_sfx(HURT_SOUND, HURT_VOLUME_DB, randf_range(0.97, 1.03))
