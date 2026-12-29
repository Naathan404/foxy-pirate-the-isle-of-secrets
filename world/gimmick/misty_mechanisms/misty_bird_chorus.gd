class_name MistyBirdChorus
extends Node3D
## The dry park fountain of Misty room 16. When Foxy comes near it plays a tune on the stone
## birds around it: its jet wets each bird once, in random order. Foxy then hits the birds in the
## same order. Only her whole answer is judged: right, and the fountain flows again and raises
## `bridge`; wrong, and all birds flash and the same tune plays again. Birds she has answered
## stay lit, and more blows on them change nothing. Hitting the fountain replays the tune, but
## only before the first bird: a stray blow never wipes an answer.
##
## With `is_dry` (room 37) there is no water and no tune: the order is the order of `birds`, and
## Foxy reads it from the flowers at each bird's feet (`MistyBirdStatue.flower_count`).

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
const DRY_PROMPT := "MISTY_CUE_BIRDS_DRY"
const WRONG_TUNE_TEXT := "MISTY_16_REPLAY"
const WRONG_FLOWERS_TEXT := "MISTY_37_WRONG"

@export var birds: Array[MistyBirdStatue] = []
## Raised when the fountain flows again. Optional.
@export var bridge: MistyRaisingBridge
## The fountain has run dry: nothing is played, the flowers tell the order.
@export var is_dry := false
@export var done_flag: StringName
@export_range(0.2, 2.0, 0.05, "suffix:s") var note_seconds: float = 0.6
@export_range(0.0, 1.0, 0.05, "suffix:s") var gap_seconds: float = 0.3
@export_range(1.0, 20.0, 0.5, "suffix:m") var wake_meters: float = 7.0

var state := State.WAITING
var tune: Array[int] = []
var _answer: Array[int] = []
var _play_id := 0

@onready var _cue := $Cue as GimmickCue


func _ready() -> void:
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
		# The game may have closed while the water was on its way to the bridge.
		if bridge != null:
			bridge.raise.call_deferred()
	elif is_dry:
		tune.assign(range(birds.size()))
		_listen.call_deferred()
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


## Picks a fresh order of the birds and plays it.
func play_new_tune() -> void:
	tune.clear()
	for index in birds.size():
		tune.append(index)
	tune.shuffle()
	_play()


func receive_damage(damage: DamageContext) -> float:
	var is_foxy := damage != null and damage.source_team == CombatTeams.PLAYER
	if is_foxy and not is_dry and state == State.LISTENING and _answer.is_empty():
		_play()
	return 0.0


func _play() -> void:
	state = State.PLAYING
	_answer.clear()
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
			audio.call(
				"play_sfx_3d", WATER_NOTE, birds[bird].global_position, -15.0, 0.85 + bird * 0.18
			)
		await get_tree().create_timer(note_seconds, false).timeout
		birds[bird].set_lit(false)
		await get_tree().create_timer(gap_seconds, false).timeout
		if play_id != _play_id:
			return
	_listen()


func _listen() -> void:
	state = State.LISTENING
	for statue in birds:
		statue.set_listening(true)
	_show_progress()


func _on_bird_struck(index: int) -> void:
	if state != State.LISTENING:
		return
	if _answer.has(index):
		return
	_answer.append(index)
	birds[index].set_lit(true)
	if not is_dry:
		_show_stream(birds[index].global_position + Vector3.UP, FLASH_SECONDS)
	_show_progress()
	if _answer.size() < tune.size():
		return
	if _answer == tune:
		_finish()
	else:
		_fail()


func _fail() -> void:
	state = State.PLAYING
	for bird: MistyBirdStatue in birds:
		bird.set_listening(false)
	_cue.announce(WRONG_FLOWERS_TEXT if is_dry else WRONG_TUNE_TEXT)
	var all: Array[int] = []
	for index in birds.size():
		all.append(index)
	_flash(all)
	await get_tree().create_timer(REPLAY_DELAY_SECONDS, false).timeout
	if not is_dry:
		_play()
		return
	_answer.clear()
	_listen()


func _finish() -> void:
	state = State.DONE
	_cue.finish()
	# The fountain flows again and keeps every bird wet.
	for bird: MistyBirdStatue in birds:
		bird.set_lit(true)
		bird.set_listening(false)
	var manager := get_node_or_null("/root/GameManager")
	if not done_flag.is_empty() and manager != null:
		manager.call("set_story_flag", done_flag)
	if bridge == null:
		for bird: MistyBirdStatue in birds:
			_show_stream(bird.global_position + Vector3.UP, FLOW_SECONDS)
		return
	_show_stream(bridge.global_position, FLOW_SECONDS)
	await get_tree().create_timer(FLOW_SECONDS, false).timeout
	bridge.raise()


## One stroke of the ring per bird answered; the card says whether to watch or to replay.
func _show_progress() -> void:
	_cue.dial(_answer.size() / float(maxi(tune.size(), 1)), WATER_COLOR)
	if is_dry:
		_cue.say(DRY_PROMPT)
	elif state == State.LISTENING:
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
	GimmickHurtBox.attach(
		self,
		Vector3(BODY_RADIUS_METERS * 2.0, BODY_HEIGHT_METERS, BODY_RADIUS_METERS * 2.0),
		$Visual,
		DestructibleProp.SoundMaterial.STONE
	)
