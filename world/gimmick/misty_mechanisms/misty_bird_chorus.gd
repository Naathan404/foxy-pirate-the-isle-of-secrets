class_name MistyBirdChorus
extends Node3D
## The dry park fountain of Misty room 16. When Foxy comes near it plays a tune on the stone
## birds around it: its jet wets one bird after another (`start_length` of them, in random
## order). Foxy then hits the birds in the same order. Right to the end: the fountain flows
## again and every pillar in `sustain_pillars` stays lit for good, which raises the room's
## bridges through its sync pillar. A wrong bird: all birds flash and the same tune plays
## again, so a slip costs a moment, not progress. Extra blows of a combo on the bird just
## answered are ignored. Hitting the fountain replays the tune.

enum State { WAITING, PLAYING, LISTENING, DONE }

const FLASH_SECONDS := 0.5
const REPLAY_DELAY_SECONDS := 1.0
const BODY_RADIUS_METERS := 1.3
const BODY_HEIGHT_METERS := 1.4
const FLOW_SECONDS := 0.65
const WATER_NOTE := preload("res://assets/audio/foley/foot_water_1.wav")
const WATER_COLOR := Color(0.35, 0.85, 1.0)
const SPOUT_HEIGHT_METERS := 1.4
const WATER_FLIGHT_SECONDS := 0.35
const WATCH_PROMPT := "MISTY_CUE_BIRDS_WATCH"
const REPLAY_PROMPT := "MISTY_CUE_BIRDS_REPLAY"

@export var birds: Array[MistyBirdStatue] = []
@export var sustain_pillars: Array[MistySustainPillar] = []
@export var done_flag: StringName
@export_range(2, 8) var start_length: int = 4
@export_range(0.2, 2.0, 0.05, "suffix:s") var note_seconds: float = 0.6
@export_range(0.0, 1.0, 0.05, "suffix:s") var gap_seconds: float = 0.3
@export_range(1.0, 20.0, 0.5, "suffix:m") var wake_meters: float = 7.0

var state := State.WAITING
var tune: Array[int] = []
var _length := 0
var _heard := 0
var _play_id := 0

@onready var _cue := $Cue as GimmickCue


func _ready() -> void:
	_length = start_length
	for index in birds.size():
		birds[index].struck.connect(_on_bird_struck.bind(index))
		# Nothing to answer until the fountain has played its tune.
		birds[index].set_listening.call_deferred(false)
	var manager := get_node_or_null("/root/GameManager")
	if not done_flag.is_empty() and manager != null and manager.call("has_story_flag", done_flag):
		state = State.DONE
		for bird: MistyBirdStatue in birds:
			bird.set_lit.call_deferred(true)
	if state == State.DONE:
		_cue.finish()
	else:
		_show_progress()
	_build()


func _physics_process(_delta: float) -> void:
	if state != State.WAITING:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return
	var offset := player.global_position - global_position
	if Vector2(offset.x, offset.z).length() <= wake_meters:
		play_new_tune()


## Picks a fresh tune of the current length and plays it.
func play_new_tune() -> void:
	tune.clear()
	for _note in _length:
		var bird := randi() % birds.size()
		while not tune.is_empty() and bird == tune[-1]:
			bird = randi() % birds.size()
		tune.append(bird)
	_play()


## Hitting the fountain replays the tune while Foxy is answering.
func receive_damage(damage: DamageContext) -> float:
	if damage != null and damage.source_team == CombatTeams.PLAYER and state == State.LISTENING:
		_play()
	return 0.0


func _play() -> void:
	state = State.PLAYING
	_heard = 0
	_show_progress()
	for statue in birds:
		statue.set_lit(false)
		statue.set_listening(false)
	_play_id += 1
	var play_id := _play_id
	for bird: int in tune:
		birds[bird].set_lit(true)
		_show_stream(birds[bird].global_position + Vector3.UP, note_seconds)
		var audio := get_node_or_null("/root/AudioManager")
		if audio != null:
			audio.call("play_sfx_3d", WATER_NOTE, birds[bird].global_position, -15.0, 0.85 + bird * 0.18)
		await get_tree().create_timer(note_seconds, false).timeout
		birds[bird].set_lit(false)
		await get_tree().create_timer(gap_seconds, false).timeout
		if play_id != _play_id:
			return
	state = State.LISTENING
	for statue in birds:
		statue.set_listening(true)
	_show_progress()


func _on_bird_struck(index: int) -> void:
	if state != State.LISTENING:
		return
	if _heard > 0 and index == tune[_heard - 1]:
		return
	if index != tune[_heard]:
		_fail()
		return
	_heard += 1
	birds[index].set_lit(true)
	_show_stream(birds[index].global_position + Vector3.UP, FLASH_SECONDS)
	_show_progress()
	if _heard >= tune.size():
		_finish()


func _fail() -> void:
	state = State.PLAYING
	_cue.announce("MISTY_16_REPLAY")
	var all: Array[int] = []
	for index in birds.size():
		all.append(index)
	_flash(all)
	await get_tree().create_timer(REPLAY_DELAY_SECONDS, false).timeout
	_play()


func _finish() -> void:
	state = State.DONE
	_cue.finish()
	_cue.announce("MISTY_16_FLOWING")
	# The fountain flows again and keeps every bird wet.
	for bird: MistyBirdStatue in birds:
		bird.set_lit(true)
		bird.set_listening(false)
	for pillar: MistySustainPillar in sustain_pillars:
		if is_instance_valid(pillar):
			_show_stream(pillar.global_position + Vector3.UP, FLOW_SECONDS)
	await get_tree().create_timer(FLOW_SECONDS, false).timeout
	for pillar: MistySustainPillar in sustain_pillars:
		if is_instance_valid(pillar):
			pillar.confirm_activation()
	var manager := get_node_or_null("/root/GameManager")
	if not done_flag.is_empty() and manager != null:
		manager.call("set_story_flag", done_flag)


## One stroke of the ring per bird answered; the card says whether to watch or to replay.
func _show_progress() -> void:
	_cue.dial(_heard / float(maxi(tune.size(), 1)), WATER_COLOR)
	if state == State.LISTENING:
		_cue.say(REPLAY_PROMPT, GimmickCue.Press.ATTACK)
	else:
		_cue.say(WATCH_PROMPT)


func _flash(indices: Array[int]) -> void:
	for index in indices:
		birds[index].set_lit(true)
	await get_tree().create_timer(FLASH_SECONDS, false).timeout
	if state == State.DONE:
		return
	for index in indices:
		birds[index].set_lit(false)


func _show_stream(target: Vector3, seconds: float) -> void:
	var spout := global_position + Vector3.UP * SPOUT_HEIGHT_METERS
	GimmickSignal.send(self, spout, target, WATER_COLOR, WATER_FLIGHT_SECONDS, seconds)


func _build() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = CombatLayers.WORLD
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = BODY_RADIUS_METERS
	cylinder.height = BODY_HEIGHT_METERS
	shape.shape = cylinder
	shape.position.y = BODY_HEIGHT_METERS * 0.5
	body.add_child(shape)
	add_child(body)
	# Melee and arrows look for enemy hurt boxes.
	var hurt_box := HurtBox.new()
	hurt_box.actor = self
	hurt_box.team = CombatTeams.NONE
	hurt_box.collision_layer = CombatLayers.ENEMY_HURTBOX
	hurt_box.collision_mask = 0
	hurt_box.monitoring = false
	var hurt_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(BODY_RADIUS_METERS * 2.0, BODY_HEIGHT_METERS, BODY_RADIUS_METERS * 2.0)
	hurt_shape.shape = box
	hurt_shape.position.y = BODY_HEIGHT_METERS * 0.5
	hurt_box.add_child(hurt_shape)
	add_child(hurt_box)
