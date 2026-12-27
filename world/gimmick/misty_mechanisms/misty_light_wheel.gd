class_name MistyLightWheel
extends Node3D
## The light wheel of the stranded-boat market (Misty room 09): lanterns stand in a circle round
## a brass bell. Hit the bell and a light runs round the circle; hit it again to stop the light.
## Stopping it on the lantern in the gold ring wins a prize. Costs nothing to play; each win
## makes the light faster. `prizes` are paid once each for good (`prize_flag` + number); after
## the last one the game goes on for fun.

signal stopped(won: bool)

enum Phase { IDLE, SPINNING, RESULT }

const LANTERN_TEXTURE := preload(
	"res://assets/sprites/biomes/misty_swamp/props/district/misty_paper_lantern.png"
)
const LIT_TEXTURE := preload(
	"res://assets/sprites/biomes/misty_swamp/props/district/misty_paper_lantern_lit.png"
)
const BELL_SOUND := preload("res://assets/audio/world/bottle_chime.wav")
const TICK_SOUND := preload("res://assets/audio/world/lever_pull.wav")
const LOSE_SOUND := preload("res://assets/audio/ui/menu_error.wav")
const PLAY_PROMPT := "MISTY_09_WHEEL_PLAY"
const STOP_PROMPT := "MISTY_09_WHEEL_STOP"
const WIN_TEXT := "MISTY_09_WHEEL_WIN"
const WIN_FUN_TEXT := "MISTY_09_WHEEL_WIN_FUN"
const MISS_TEXT := "MISTY_09_WHEEL_MISS"
const LANTERN_PIXEL_SIZE := 0.0082
const LANTERN_FOOT_PIXELS := 112.0
const UNLIT_TINT := Color(0.6, 0.56, 0.78)
const LIT_TINT := Color(1.5, 1.4, 1.2)
const LIT_SCALE := 1.22
const GOLD_RING_METERS := 2.0
const RING_LIFT_METERS := 0.05
const HURT_BOX_SIZE := Vector3(1.3, 2.2, 1.3)
const TICK_VOLUME_DB := -18.0
## Every hit is ignored for the first part of a spin, so the rest of a combo cannot stop it.
const SPIN_GRACE_SECONDS := 0.9
const RESULT_SECONDS := 1.5
const BLINK_SECONDS := 0.12
## A blow lands a moment after the light the player aimed at: the lantern before counts too
## for this long.
const LATE_GRACE_SECONDS := 0.09
const COIN_FLIGHT := 1.6

@export_range(4, 16) var lantern_count: int = 9
@export_range(1.0, 5.0, 0.1, "suffix:m") var radius_meters: float = 3.0
@export var prizes := PackedInt32Array([4, 6, 10])
@export var prize_flag: StringName
@export_range(0.05, 1.0, 0.01, "suffix:s") var slowest_step_seconds: float = 0.27
@export_range(0.05, 1.0, 0.01, "suffix:s") var fastest_step_seconds: float = 0.17

var phase := Phase.IDLE
var _wins := 0
var _lanterns: Array[Sprite3D] = []
var _gold := 0
var _at := 0
var _spun := 0.0
var _step_left := 0.0
var _ring: Sprite3D
var _blow := GimmickBlow.new()

@onready var _cue := $Cue as GimmickCue


func _ready() -> void:
	var manager := get_node("/root/GameManager")
	while _wins < prizes.size() and manager.has_story_flag(_flag(_wins)):
		_wins += 1
	for index in lantern_count:
		_lanterns.append(_make_lantern(index))
	_ring = GimmickCue.make_ring(GOLD_RING_METERS)
	_ring.modulate = GimmickCue.STRIKE_COLOR
	add_child(_ring)
	_build_hurt_box()
	_choose_gold()
	set_process(false)


func receive_damage(damage: DamageContext) -> float:
	if damage == null or damage.source_team != CombatTeams.PLAYER:
		return 0.0
	if not _blow.is_new(damage):
		return 0.0
	if phase == Phase.IDLE:
		_spin()
	elif phase == Phase.SPINNING and _spun >= SPIN_GRACE_SECONDS:
		_stop()
	return 0.0


## Whether stopping the light now would win (for tests and the bot).
func is_on_gold() -> bool:
	var late := step_seconds() - _step_left <= LATE_GRACE_SECONDS
	return _at == _gold or (late and posmod(_at - 1, lantern_count) == _gold)


func step_seconds() -> float:
	var effort := _wins / float(maxi(prizes.size() - 1, 1))
	return lerpf(slowest_step_seconds, fastest_step_seconds, minf(effort, 1.0))


func _process(delta: float) -> void:
	_spun += delta
	_step_left -= delta
	if _step_left <= 0.0:
		_step_left += step_seconds()
		_light(posmod(_at + 1, lantern_count))
		_play(TICK_SOUND, TICK_VOLUME_DB, 1.6)


func _spin() -> void:
	phase = Phase.SPINNING
	_spun = 0.0
	_step_left = step_seconds()
	_play(BELL_SOUND, -4.0, 0.7)
	_light(posmod(_gold + 1, lantern_count))
	_cue.invite_strike(STOP_PROMPT)
	set_process(true)


func _stop() -> void:
	set_process(false)
	phase = Phase.RESULT
	_cue.count_use()
	var won := is_on_gold()
	if won:
		_light(_gold)
		_pay()
	else:
		_cue.finish()
		_cue.announce(MISS_TEXT)
		_play(LOSE_SOUND, -4.0, 1.0)
	stopped.emit(won)
	var blink := create_tween()
	for _flash in 3:
		blink.tween_callback(_lanterns[_at].hide)
		blink.tween_interval(BLINK_SECONDS)
		blink.tween_callback(_lanterns[_at].show)
		blink.tween_interval(BLINK_SECONDS)
	blink.tween_interval(RESULT_SECONDS)
	blink.tween_callback(_wait_for_player)


func _wait_for_player() -> void:
	phase = Phase.IDLE
	_choose_gold()
	_cue.invite_strike(PLAY_PROMPT)


func _pay() -> void:
	_cue.finish()
	_play(BELL_SOUND, 0.0, 1.35)
	if _wins >= prizes.size():
		_cue.announce(WIN_FUN_TEXT)
		return
	var gold := prizes[_wins]
	get_node("/root/GameManager").set_story_flag(_flag(_wins))
	_wins += 1
	_cue.announce(WIN_TEXT, [gold])
	var pool := GoldPickupPool.for_scene(self)
	if pool != null:
		pool.spawn_gold(_lanterns[_gold].global_position, gold, Vector3.BACK, COIN_FLIGHT)


## The gold ring moves to another lantern for every spin. Only those on the camera's side of
## the bell are used: Foxy, standing at the bell, would hide the ones behind her.
func _choose_gold() -> void:
	var near: Array[int] = []
	for index in lantern_count:
		if _lanterns[index].position.z > 0.0:
			near.append(index)
	_gold = near.pick_random()
	_ring.position = _lanterns[_gold].position + Vector3.UP * RING_LIFT_METERS
	_light(-1)


## Lights one lantern and puts out the others. -1 puts out all of them.
func _light(index: int) -> void:
	_at = index
	for other in lantern_count:
		var lit := other == index
		_lanterns[other].texture = LIT_TEXTURE if lit else LANTERN_TEXTURE
		_lanterns[other].scale = Vector3.ONE * (LIT_SCALE if lit else 1.0)
		if lit:
			_lanterns[other].modulate = LIT_TINT
		else:
			_lanterns[other].modulate = UNLIT_TINT


func _make_lantern(index: int) -> Sprite3D:
	var lantern := Sprite3D.new()
	lantern.texture = LANTERN_TEXTURE
	lantern.pixel_size = LANTERN_PIXEL_SIZE
	lantern.offset = Vector2(0.0, LANTERN_FOOT_PIXELS)
	lantern.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	lantern.shaded = false
	lantern.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	var angle := TAU * index / lantern_count
	lantern.position = Vector3(sin(angle), 0.0, cos(angle)) * radius_meters
	add_child(lantern)
	return lantern


func _flag(index: int) -> StringName:
	return StringName("%s_%d" % [prize_flag, index + 1])


func _play(sound: AudioStream, volume_db: float, pitch: float) -> void:
	get_node("/root/AudioManager").play_sfx_3d(sound, global_position, volume_db, pitch)


func _build_hurt_box() -> void:
	# Melee and arrows look for enemy hurt boxes.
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
