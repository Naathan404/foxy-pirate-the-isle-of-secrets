class_name MistyBottleChimes
extends Node3D
## Bottles hung from a beam in the night market (Misty room 07). Each rings its own note when
## Foxy hits it, and the hooded shoppers bob to the beat. Keep a tune going on different
## bottles (`tune_notes` in a row, never two on the same one, none later than `beat_seconds`)
## and the crowd throws coins, once for good. After that it is simply an instrument.
## One swing reaches several bottles but plays only the one nearest to Foxy's aim.

signal played(bottle: int)
signal tune_finished

const BOTTLE_TEXTURE := preload(
	"res://assets/sprites/biomes/misty_swamp/props/district/misty_chime_bottle.png"
)
const NOTE_SOUND := preload("res://assets/audio/world/bottle_chime.wav")
const TOY_PROMPT := "MISTY_07_CHIMES_TOY"
const CHEER_TEXT := "MISTY_07_CHIMES_CHEER"
## A pentatonic scale: any order of these notes sounds like a tune.
const NOTE_PITCHES: Array[float] = [0.75, 0.8409, 1.0, 1.1225, 1.3348]
const BOTTLE_TINTS: Array[Color] = [
	Color(1.0, 0.55, 0.5), Color(1.0, 0.82, 0.45), Color(0.55, 1.0, 0.65),
	Color(0.5, 0.88, 1.0), Color(0.86, 0.62, 1.0),
]
const PIXEL_SIZE := 0.0107
const BOTTLE_SPACING_METERS := 1.156
## Height of the cord ends on the painted beam.
const HANG_HEIGHT_METERS := 1.88
## A little in front of the beam, which is drawn at the node's own depth.
const BOTTLE_DEPTH_METERS := 0.06
const HURT_BOX_SIZE := Vector3(0.85, 2.6, 1.3)
const SWING_RADIANS := 0.42
const SWING_SECONDS := 0.9
const FLASH := 1.7
const SPARK_RISE_METERS := 1.8
const SPARK_SECONDS := 0.7
const SHOPPER_HOP_METERS := 0.22
const SHOPPER_HOP_SECONDS := 0.16
const TUNE_COLOR := Color(0.86, 0.72, 1.0)
const COIN_FLIGHT := 1.8
## How far ahead of Foxy her aim is measured.
const AIM_METERS := 1.0
## Bottles reached by one swing within this time are weighed against each other.
const SWING_WINDOW_SECONDS := 0.05

@export_range(2, 40) var tune_notes: int = 10
@export_range(0.3, 5.0, 0.05, "suffix:s") var beat_seconds: float = 1.3
@export_range(0, 100) var tune_gold: int = 10
@export var tune_flag: StringName
@export var shoppers: Array[Node3D] = []

var _bottles: Array[Bottle] = []
var _blow := GimmickBlow.new()
var _swing_left := 0.0
var _swing_bottle := 0
var _aim_x := 0.0
var _notes := 0
var _last := -1
var _beat_left := 0.0
var _paid := false

@onready var _cue := $Cue as GimmickCue


func _ready() -> void:
	for index in NOTE_PITCHES.size():
		var bottle := Bottle.new()
		add_child(bottle)
		var side := (index - (NOTE_PITCHES.size() - 1) * 0.5) * BOTTLE_SPACING_METERS
		bottle.position = Vector3(side, 0.0, BOTTLE_DEPTH_METERS)
		bottle.build(BOTTLE_TINTS[index])
		bottle.struck.connect(_on_bottle_struck.bind(index))
		_bottles.append(bottle)
	_paid = get_node("/root/GameManager").has_story_flag(tune_flag)
	if _paid:
		_cue.set_idle_prompt(TOY_PROMPT)


## Bottles from left to right (for tests).
func bottles() -> Array[Bottle]:
	return _bottles


func _process(delta: float) -> void:
	if _swing_left > 0.0:
		_swing_left -= delta
		if _swing_left <= 0.0:
			_play(_swing_bottle)
	if _beat_left <= 0.0:
		return
	_beat_left -= delta
	if _beat_left <= 0.0:
		_notes = 0
		_last = -1
		_cue.reset()


func _on_bottle_struck(damage: DamageContext, index: int) -> void:
	if _swing_left <= 0.0:
		if not _blow.is_new(damage):
			return
		_swing_left = SWING_WINDOW_SECONDS
		_swing_bottle = index
		_aim_x = to_local(damage.origin).x + damage.direction.x * AIM_METERS
	elif _distance_to_aim(index) < _distance_to_aim(_swing_bottle):
		_swing_bottle = index


func _distance_to_aim(index: int) -> float:
	return absf(_bottles[index].position.x - _aim_x)


func _play(index: int) -> void:
	_bottles[index].ring(NOTE_PITCHES[index])
	_send_spark(index)
	for shopper: Node3D in shoppers:
		_bob(shopper)
	played.emit(index)
	if _paid:
		_cue.count_use()
		return
	if index == _last:
		return
	_last = index
	_notes += 1
	_beat_left = beat_seconds
	_cue.dial(_notes / float(tune_notes), TUNE_COLOR)
	if _notes >= tune_notes:
		_cheer()


func _cheer() -> void:
	_paid = true
	_beat_left = 0.0
	_cue.count_use()
	get_node("/root/GameManager").set_story_flag(tune_flag)
	_cue.set_idle_prompt(TOY_PROMPT)
	_cue.announce(CHEER_TEXT, [tune_gold])
	var pool := GoldPickupPool.for_scene(self)
	if pool != null:
		pool.spawn_gold(_cue.global_position, tune_gold, Vector3.BACK, COIN_FLIGHT)
	tune_finished.emit()


func _bob(shopper: Node3D) -> void:
	if not is_instance_valid(shopper) or shopper.has_meta(&"bobbing"):
		return
	shopper.set_meta(&"bobbing", true)
	var ground := shopper.position.y
	var hop := shopper.create_tween().set_trans(Tween.TRANS_QUAD)
	hop.tween_property(
		shopper, "position:y", ground + SHOPPER_HOP_METERS, SHOPPER_HOP_SECONDS
	).set_ease(Tween.EASE_OUT)
	hop.tween_property(shopper, "position:y", ground, SHOPPER_HOP_SECONDS).set_ease(Tween.EASE_IN)
	hop.tween_callback(shopper.remove_meta.bind(&"bobbing"))


func _send_spark(index: int) -> void:
	var from := _bottles[index].global_position + Vector3.UP * HANG_HEIGHT_METERS
	GimmickSignal.send(
		get_parent(), from, from + Vector3.UP * SPARK_RISE_METERS, BOTTLE_TINTS[index],
		SPARK_SECONDS, 0.0, 0.0
	)


## One bottle: swings and rings when Foxy hits it, takes no damage.
class Bottle:
	extends Node3D

	signal struck(damage: DamageContext)

	var _art: Sprite3D
	var _swing: Tween

	func build(tint: Color) -> void:
		_art = Sprite3D.new()
		_art.texture = BOTTLE_TEXTURE
		_art.pixel_size = PIXEL_SIZE
		# Hung by the neck: the pivot is the top of the art.
		_art.offset = Vector2(0.0, BOTTLE_TEXTURE.get_height() * -0.5)
		_art.position.y = HANG_HEIGHT_METERS
		_art.shaded = false
		_art.modulate = tint
		_art.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		add_child(_art)
		var hurt_box := HurtBox.new()
		hurt_box.actor = self
		hurt_box.team = CombatTeams.NONE
		hurt_box.collision_layer = CombatLayers.ENEMY_HURTBOX
		hurt_box.collision_mask = 0
		hurt_box.monitoring = false
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = HURT_BOX_SIZE
		shape.shape = box
		shape.position.y = HURT_BOX_SIZE.y * 0.5
		hurt_box.add_child(shape)
		add_child(hurt_box)

	func receive_damage(damage: DamageContext) -> float:
		if damage != null and damage.source_team == CombatTeams.PLAYER:
			struck.emit(damage)
		return 0.0

	func ring(pitch: float) -> void:
		var at := global_position
		get_node("/root/AudioManager").play_sfx_3d(NOTE_SOUND, at, 0.0, pitch)
		if _swing != null:
			_swing.kill()
		_swing = create_tween().set_parallel().set_trans(Tween.TRANS_ELASTIC)
		_art.rotation.z = SWING_RADIANS
		_swing.tween_property(_art, "rotation:z", 0.0, SWING_SECONDS).set_ease(Tween.EASE_OUT)
		_art.scale = Vector3.ONE * FLASH ** 0.4
		_swing.tween_property(_art, "scale", Vector3.ONE, SWING_SECONDS).set_ease(Tween.EASE_OUT)
