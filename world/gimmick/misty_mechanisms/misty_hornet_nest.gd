class_name MistyHornetNest
extends Node3D
## A hornet nest hanging from a stalk (Misty room 21). Any hit, Foxy's or an enemy's, breaks it
## open: the swarm hunts the closest enemy, then the next. With no enemy in reach it turns on
## Foxy, who shakes it off by standing in mud. The hornets rebuild after `rebuild_seconds`.

const PLAYER_GROUP := &"player"
const ENEMY_GROUP := &"enemy"
const BOSS_GROUP := &"boss"
const REBUILD_PROMPT := "MISTY_21_NEST_REBUILDING"
const CHASED_PROMPT := "MISTY_21_HORNETS_CHASE_FOXY"
const BREAK_SOUND := preload("res://assets/audio/world/foliage_break.wav")
const BUZZ_SOUND := preload("res://assets/audio/world/hornet_buzz.wav")
const BUZZ_INTERVAL_SECONDS := 0.9
const BUZZ_VOLUME_DB := -10.0
const SWAY_DEGREES := 7.0
const SWAY_SECONDS := 0.5

@export_range(1.0, 20.0, 0.5, "suffix:s") var hunt_seconds: float = 6.0
@export_range(1.0, 60.0, 0.5, "suffix:s") var rebuild_seconds: float = 18.0
## How far from the swarm it notices its next victim.
@export_range(1.0, 30.0, 0.5, "suffix:m") var notice_meters: float = 9.0
@export_range(1.0, 20.0, 0.1, "suffix:m/s") var fly_speed: float = 8.0
@export_range(0.2, 5.0, 0.1, "suffix:m") var sting_reach_meters: float = 1.3
@export_range(0.1, 5.0, 0.05, "suffix:s") var sting_seconds: float = 0.6
@export_range(0.0, 20.0, 0.5) var enemy_sting_hp: float = 1.0
@export_range(0.0, 10.0, 0.5) var player_sting_hp: float = 1.0
## Where the swarm leaves the nest, from the foot of the stalk.
@export var nest_offset := Vector3(0.45, 1.0, 0.0)
@export var broken_texture: Texture2D

var _hunt_left := 0.0
var _rebuild_left := 0.0
var _sting_left := 0.0
var _buzz_left := 0.0
var _prey: Node3D
var _whole_texture: Texture2D

@onready var _visual := $Visual as Sprite3D
@onready var _swarm := $Swarm as FireflySwarm
@onready var _cue := $Cue as GimmickCue


func _ready() -> void:
	_whole_texture = _visual.texture
	_swarm.top_level = true
	_swarm.hide()
	set_physics_process(false)


## Any hit opens a whole nest. The nest itself takes no damage.
func receive_damage(_damage: DamageContext) -> float:
	if not is_physics_processing():
		_break_open()
	return 0.0


func is_hunting() -> bool:
	return _hunt_left > 0.0


func _physics_process(delta: float) -> void:
	if is_hunting():
		_hunt_left -= delta
		_hunt(delta)
		if not is_hunting():
			_go_home()
		return
	_rebuild_left -= delta
	if _rebuild_left > 0.0:
		_cue.recover(1.0 - _rebuild_left / rebuild_seconds, REBUILD_PROMPT)
		return
	set_physics_process(false)
	_visual.texture = _whole_texture
	_cue.reset()


func _break_open() -> void:
	_hunt_left = hunt_seconds
	_rebuild_left = rebuild_seconds
	_sting_left = 0.0
	_buzz_left = 0.0
	_prey = null
	_visual.texture = broken_texture
	_visual.rotation_degrees.z = SWAY_DEGREES
	var sway := create_tween().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	sway.tween_property(_visual, "rotation_degrees:z", 0.0, SWAY_SECONDS)
	get_node("/root/AudioManager").play_sfx_3d(BREAK_SOUND, global_position)
	_swarm.global_position = to_global(nest_offset)
	_swarm.show()
	_cue.finish()
	_cue.count_use()
	set_physics_process(true)


func _hunt(delta: float) -> void:
	_buzz_left -= delta
	if _buzz_left <= 0.0:
		_buzz_left = BUZZ_INTERVAL_SECONDS
		get_node("/root/AudioManager").play_sfx_3d(
			BUZZ_SOUND, _swarm.global_position, BUZZ_VOLUME_DB
		)
	var prey := _find_prey()
	if prey != _prey and prey is Player:
		_cue.announce(CHASED_PROMPT)
	_prey = prey
	if _prey == null:
		return
	var goal := Vector3(_prey.global_position.x, _swarm.global_position.y, _prey.global_position.z)
	_swarm.global_position = _swarm.global_position.move_toward(goal, fly_speed * delta)
	_sting_left -= delta
	if _sting_left > 0.0 or _swarm.global_position.distance_to(goal) > sting_reach_meters:
		return
	_sting_left = sting_seconds
	if _prey is Player:
		(_prey as Player).receive_damage(_make_sting(player_sting_hp))
	else:
		(_prey as EnemyBase).receive_damage(_make_sting(enemy_sting_hp))


## Enemies first, and it stays on one until it falls. Foxy only when there is nobody else.
func _find_prey() -> Node3D:
	if _prey is EnemyBase and _is_live_enemy(_prey) and _reach_to(_prey) <= notice_meters:
		return _prey
	var closest: Node3D = null
	for node: Node in get_tree().get_nodes_in_group(ENEMY_GROUP):
		if not _is_live_enemy(node) or _reach_to(node as Node3D) > notice_meters:
			continue
		if closest == null or _reach_to(node as Node3D) < _reach_to(closest):
			closest = node as Node3D
	if closest != null:
		return closest
	var player := get_tree().get_first_node_in_group(PLAYER_GROUP) as Player
	if player == null or player.dead or _reach_to(player) > notice_meters or _in_mud(player):
		return null
	return player


func _is_live_enemy(node: Variant) -> bool:
	if not is_instance_valid(node):
		return false
	var enemy := node as EnemyBase
	return enemy != null and not enemy.dead and not enemy.is_in_group(BOSS_GROUP)


func _reach_to(node: Node3D) -> float:
	var offset := node.global_position - _swarm.global_position
	return Vector2(offset.x, offset.z).length()


func _in_mud(player: Player) -> bool:
	for node: Node in get_tree().get_nodes_in_group(MudZone.MUD_ZONE_GROUP):
		if (node as MudZone).contains_world_point(player.global_position):
			return true
	return false


func _go_home() -> void:
	_prey = null
	_swarm.hide()


func _make_sting(amount_hp: float) -> DamageContext:
	var damage := DamageContext.new()
	damage.source = self
	damage.source_team = CombatTeams.NONE
	damage.amount_hp = amount_hp
	damage.base_amount_hp = amount_hp
	damage.origin = _swarm.global_position
	damage.tag = &"misty_hazard"
	return damage
