class_name MistyMirage
extends Node3D
## A false Misty Skeleton that splits off the real one as a flame. It has the same shape and the
## same strikes, but its flame burns paler, and paler still with every hit. The last one blows it
## away together with its strike.

signal popped

const SCENE_PATH := "res://gameplay/enemies/misty_skeleton/misty_mirage.tscn"
const BODY_TINT := Color(0.86, 0.96, 0.96, 0.94)
## How much paler its flame burns than the real one.
const PALENESS := 0.65
## A swing touches it for several frames but counts only once.
const HIT_REST_SECONDS := 0.15
const HIT_PITCH := 1.35
const CHEST_HEIGHT_METERS := 1.1
const POP_SOUND := preload("res://assets/audio/charms/ward.wav")
const POP_VOLUME_DB := -14.0
const RECALL_HEIGHT_METERS := 1.2

var team: int = CombatTeams.ENEMY
var is_gone := false
var hits_left := 1
## Warns of its own strikes; whoever plans them keeps it running.
var telegraph := EnemyTelegraph.new()
var _hits_taken := 0
var _hit_rest := 0.0
var _last_attack_id := 0
@onready var art: MistySkeletonVisual = $Visual
@onready var hurtbox: HurtBox = $HurtBox


func _ready() -> void:
	add_to_group(TimeDilation.GROUP)
	hurtbox.actor = self
	hurtbox.team = team
	hurtbox.collision_layer = CombatLayers.ENEMY_HURTBOX
	hurtbox.collision_mask = CombatLayers.PLAYER_ATTACK
	add_child(telegraph)
	art.set_tint(BODY_TINT)
	art.set_paleness(PALENESS)
	set_flying(true)


## As a flame it cannot be hit; as a body it can.
func set_flying(value: bool) -> void:
	hurtbox.enabled = not value
	hurtbox.set_deferred("monitorable", not value)
	art.set_mist(1.0 if value else 0.0)
	art.set_lantern(
		MistySkeletonVisual.Lantern.BLAZING if value else MistySkeletonVisual.Lantern.LIT
	)


func stand(at: Vector3) -> void:
	art.play_directional(&"idle", at - global_position)


func wind_up(at: Vector3) -> void:
	art.play_directional(&"shoot", at - global_position, true)


func _physics_process(delta: float) -> void:
	_hit_rest = maxf(0.0, _hit_rest - delta)


## It was never there: no damage is counted, so it feeds no charm or gauge.
func receive_damage(damage: DamageContext) -> float:
	var is_same_swing := damage.attack_id != 0 and damage.attack_id == _last_attack_id
	if is_gone or is_same_swing or _hit_rest > 0.0:
		return 0.0
	_last_attack_id = damage.attack_id
	_hit_rest = HIT_REST_SECONDS
	_hits_taken += 1
	hits_left -= 1
	var pitch := randf_range(0.9, 1.1) * (1.0 if hits_left <= 0 else HIT_PITCH)
	get_node("/root/AudioManager").play_sfx_3d(POP_SOUND, global_position, POP_VOLUME_DB, pitch)
	if hits_left <= 0:
		vanish()
		popped.emit()
		return 0.0
	art.play_hit_feedback()
	art.set_paleness(lerpf(PALENESS, 1.0, float(_hits_taken) / (_hits_taken + hits_left)))
	var chest := global_position + Vector3.UP * CHEST_HEIGHT_METERS * art.scale.y
	MistyImpact.burst(get_parent(), chest, &"spark", art.scale.x)
	return 0.0


## The real one was hit: the mirage turns back into a flame and returns to it.
func recall(into: MistySkeletonVisual) -> void:
	if is_gone:
		return
	var chest := global_position + Vector3.UP * RECALL_HEIGHT_METERS * art.scale.y
	MistyFlame.recall(get_parent(), chest, into, PALENESS)
	vanish()


func vanish() -> void:
	if is_gone:
		return
	is_gone = true
	art.leave_after_image(get_parent())
	MistyMist.burst(get_parent(), global_position, art.scale.x)
	queue_free()
