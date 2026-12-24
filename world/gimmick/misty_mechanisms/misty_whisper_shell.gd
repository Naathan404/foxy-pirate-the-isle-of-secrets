class_name MistyWhisperShell
extends Node3D
## A great shell in the last market before the boss (Misty room 23). Interact to hold an ear to
## it: each time it whispers the next of `whispers`, advice about what waits at the end of the
## swamp. The words stay up until Foxy walks away or listens again.

signal whispered(index: int)

const LISTEN_SOUND := preload("res://assets/audio/world/tide_surge.wav")
const VOLUME_DB := -14.0
const PITCH := 1.4
## Nobody can skip a whisper sooner than this by pressing twice.
const READ_SECONDS := 2.2
const AWAY_METERS := 4.5
const SHIVER_SCALE := Vector3(1.08, 0.94, 1.0)
const SHIVER_SECONDS := 0.5
const PLAYER_GROUP := &"player"

## Translation keys, in the order they are told.
@export var whispers := PackedStringArray()

var _next := 0
var _read_left := 0.0

@onready var _area: NpcInteractionArea = $InteractionArea
@onready var _cue := $Cue as GimmickCue
@onready var _visual := $Visual as Sprite3D


func _ready() -> void:
	_area.interaction_requested.connect(_listen)
	set_process(false)


func _listen(_player: Player) -> void:
	if whispers.is_empty() or _read_left > 0.0:
		return
	_read_left = READ_SECONDS
	_area.set_interaction_enabled(false)
	_area.hide_prompt_immediately()
	_cue.shows_while_busy = true
	_cue.say(whispers[_next])
	get_node("/root/AudioManager").play_sfx_3d(LISTEN_SOUND, global_position, VOLUME_DB, PITCH)
	_visual.scale = SHIVER_SCALE
	var shiver := create_tween().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	shiver.tween_property(_visual, "scale", Vector3.ONE, SHIVER_SECONDS)
	whispered.emit(_next)
	_next = (_next + 1) % whispers.size()
	set_process(true)


func _process(delta: float) -> void:
	if _read_left > 0.0:
		_read_left -= delta
		if _read_left <= 0.0:
			_area.set_interaction_enabled(true)
		return
	var player := get_tree().get_first_node_in_group(PLAYER_GROUP) as Node3D
	if player == null:
		return
	var offset := player.global_position - global_position
	if Vector2(offset.x, offset.z).length() > AWAY_METERS:
		_cue.shows_while_busy = false
		_cue.reset()
		set_process(false)
