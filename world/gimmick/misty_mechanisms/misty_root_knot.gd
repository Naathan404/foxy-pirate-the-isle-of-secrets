class_name MistyRootKnot
extends Node3D
## A clenched knot of strangling roots (Misty room 26). Foxy hits it and its roots shoot out to
## every enemy within `reach_meters`, drag them to the knot and hold them there: a crowd to blow
## up or cut down in one go. It may also stir on its own (MistyGimmickClock). Venom Vines, which
## no hook can move, are torn out of the soil too.

const ENEMY_GROUP := &"enemy"
const BOSS_GROUP := &"boss"
const NOBODY_PROMPT := "MISTY_26_KNOT_NOBODY"
const RECOVER_PROMPT := "MISTY_26_KNOT_RECOVERING"
const PULLED := &"target_pulled"
const LASH_SOUND := preload("res://assets/audio/world/foliage_break.wav")
const LASH_TEXTURE := preload(
	"res://assets/sprites/biomes/misty_swamp/props/district/misty_root_lash.png"
)
const LASH_WIDTH_METERS := 1.5
const LASH_HEIGHT_METERS := 0.12
const LASH_FADE_SECONDS := 0.35
const NOBODY_SECONDS := 1.4
## Stirring on its own, the knot clenches this many times, this far apart, before it lashes.
const STIR_CLENCHES := 3
const STIR_SECONDS := 0.45
const SQUEEZE_SCALE := Vector3(1.14, 0.84, 1.0)
const SQUEEZE_SECONDS := 0.4
const SHAKE_PIXELS := 4.0
const SHAKE_SECONDS := 0.2

@export_range(1.0, 25.0, 0.5, "suffix:m") var reach_meters: float = 9.0
## The roots take this long to shoot out before they pull.
@export_range(0.05, 2.0, 0.05, "suffix:s") var reach_seconds: float = 0.3
@export_range(1.0, 60.0, 0.5, "suffix:m/s") var pull_speed: float = 18.0
@export_range(0.5, 6.0, 0.1, "suffix:m") var gather_meters: float = 2.0
@export_range(0.1, 10.0, 0.1, "suffix:s") var hold_seconds: float = 2.5
@export_range(1.0, 60.0, 0.5, "suffix:s") var recover_seconds: float = 12.0
@export var spent_texture: Texture2D

var _recover_left := 0.0
var _ready_texture: Texture2D
var _blow := GimmickBlow.new()

@onready var _visual := $Visual as Sprite3D
@onready var _cue := $Cue as GimmickCue


func _ready() -> void:
	_ready_texture = _visual.texture
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	_recover_left -= delta
	if _recover_left > 0.0:
		_cue.recover(1.0 - _recover_left / recover_seconds, RECOVER_PROMPT)
		return
	set_physics_process(false)
	_visual.texture = _ready_texture
	_cue.reset()


## Only Foxy's hits wake it. The knot itself takes no damage.
func receive_damage(damage: DamageContext) -> float:
	if damage == null or damage.source_team != CombatTeams.PLAYER or is_physics_processing():
		return 0.0
	if not _blow.is_new(damage):
		return 0.0
	_squeeze()
	if _lash_out():
		_cue.count_use()
	else:
		_cue.say(NOBODY_PROMPT)
		get_tree().create_timer(NOBODY_SECONDS, false).timeout.connect(_invite_again)
	return 0.0


## Clenches a few times as a warning, then grabs whoever is in reach.
func set_off() -> bool:
	if is_physics_processing() or _enemies_in_reach().is_empty():
		return false
	var stir := create_tween()
	for _clench in STIR_CLENCHES:
		stir.tween_callback(_squeeze)
		stir.tween_interval(STIR_SECONDS)
	stir.tween_callback(_lash_out)
	return true


## Returns false when no enemy is in reach, or the knot is still recovering from a hit.
func _lash_out() -> bool:
	var prey := _enemies_in_reach()
	if prey.is_empty() or is_physics_processing():
		return false
	_recover_left = recover_seconds
	_visual.texture = spent_texture
	set_physics_process(true)
	get_node("/root/AudioManager").play_sfx_3d(LASH_SOUND, global_position)
	for enemy in prey:
		_lash(enemy)
	return true


func _invite_again() -> void:
	if not is_physics_processing():
		_cue.reset()


func _enemies_in_reach() -> Array[EnemyBase]:
	var found: Array[EnemyBase] = []
	for node: Node in get_tree().get_nodes_in_group(ENEMY_GROUP):
		var enemy := node as EnemyBase
		if enemy == null or enemy.dead or enemy.is_in_group(BOSS_GROUP):
			continue
		var offset := enemy.global_position - global_position
		if Vector2(offset.x, offset.z).length() <= reach_meters:
			found.append(enemy)
	return found


## One root shoots along the ground to the enemy, pulls it in and withers.
func _lash(enemy: EnemyBase) -> void:
	var offset := enemy.global_position - global_position
	offset.y = 0.0
	var length := maxf(offset.length(), 0.1)
	var arm := Node3D.new()
	add_child(arm)
	arm.position.y = LASH_HEIGHT_METERS
	arm.rotation.y = atan2(-offset.z, offset.x)
	var root := Sprite3D.new()
	root.texture = LASH_TEXTURE
	root.axis = Vector3.AXIS_Y
	root.centered = false
	root.offset = Vector2(0.0, -LASH_TEXTURE.get_height() * 0.5)
	root.pixel_size = LASH_WIDTH_METERS / LASH_TEXTURE.get_height()
	root.shaded = true
	root.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	arm.add_child(root)
	var full := length / (LASH_TEXTURE.get_width() * root.pixel_size)
	var held := gather_meters / (LASH_TEXTURE.get_width() * root.pixel_size)
	root.scale.x = 0.01
	var pull_seconds := maxf(length - gather_meters, 0.0) / pull_speed
	var motion := arm.create_tween()
	motion.tween_property(root, "scale:x", full, reach_seconds).set_ease(Tween.EASE_OUT)
	motion.tween_callback(_grab.bind(enemy))
	motion.tween_property(root, "scale:x", minf(full, held), pull_seconds)
	motion.tween_interval(hold_seconds)
	motion.tween_property(root, "modulate:a", 0.0, LASH_FADE_SECONDS)
	motion.tween_callback(arm.queue_free)


func _grab(enemy: EnemyBase) -> void:
	if not is_instance_valid(enemy) or enemy.dead:
		return
	if enemy.apply_charm_grapple(self, gather_meters, pull_speed, hold_seconds) == PULLED:
		return
	enemy.apply_charm_stun(hold_seconds)
	var offset := enemy.global_position - global_position
	offset.y = 0.0
	var travel := offset.length() - gather_meters
	if travel <= 0.0:
		return
	var goal := enemy.global_position - offset.normalized() * travel
	var drag := enemy.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	drag.tween_property(enemy, "global_position", goal, travel / pull_speed)


func _squeeze() -> void:
	_visual.scale = SQUEEZE_SCALE
	var settle := create_tween().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	settle.tween_property(_visual, "scale", Vector3.ONE, SQUEEZE_SECONDS)
	get_node("/root/ScreenShakeController").request(SHAKE_PIXELS, SHAKE_SECONDS)
