class_name MistyFallingTree
extends Node3D
## A dead giant tree with a glowing crack at its foot (Misty room 39). Foxy fells it in
## `hits_to_fall` hits. It falls east or west, away from the last blow: the lane it will
## crush glows for `warning_seconds`, then everyone in it is hit (enemies hard, Foxy lightly).
## The trunk then lies across the ground as a low wall for the rest of the visit.
## The fall runs along local X; only east or west, so the trunk reads well from the camera.

const STANDING_RADIUS_METERS := 0.7
const STANDING_HEIGHT_METERS := 3.0
const LYING_HEIGHT_METERS := 1.0
const LANE_MARK_HEIGHT_METERS := 0.05
const LANE_TEXTURE := preload(
	"res://assets/sprites/biomes/misty_swamp/props/district/misty_zone_lane.png"
)
const SHAKE_SECONDS := 0.12

@export_range(1, 20) var hits_to_fall: int = 5
@export_range(2.0, 15.0, 0.5, "suffix:m") var fall_meters: float = 7.0
@export_range(0.5, 4.0, 0.1, "suffix:m") var lane_width_meters: float = 1.8
@export_range(0.1, 3.0, 0.05, "suffix:s") var warning_seconds: float = 0.6
@export_range(0.0, 50.0, 0.5) var enemy_damage_hp: float = 10.0
@export_range(0.0, 10.0, 0.5) var player_damage_hp: float = 2.0
@export var lane_color := Color(0.95, 0.6, 0.2, 0.55)
## Shown on `Standing` from the first hit: the glowing crack spreads. Same frame.
@export var cracked_texture: Texture2D

var _blow := GimmickBlow.new()
var _hits := 0
var _fallen := false
var _standing_shape: CollisionShape3D
var _hurt_box: HurtBox
var _standing: Node3D
var _lying: Node3D

@onready var _cue := $Cue as GimmickCue


func _ready() -> void:
	_standing = get_node_or_null("Standing") as Node3D
	_lying = get_node_or_null("Lying") as Node3D
	if _lying != null:
		_lying.visible = false
	_build()


func is_fallen() -> bool:
	return _fallen


func receive_damage(damage: DamageContext) -> float:
	if _fallen or damage == null or damage.source_team != CombatTeams.PLAYER:
		return 0.0
	if not _blow.is_new(damage):
		return 0.0
	_hits += 1
	if _standing is Sprite3D and cracked_texture != null:
		(_standing as Sprite3D).texture = cracked_texture
	_cue.dial(_hits / float(hits_to_fall))
	if _hits < hits_to_fall:
		_shake()
		return 0.0
	_fallen = true
	var push := damage.direction.x
	if is_zero_approx(push) and damage.origin != Vector3.ZERO:
		push = global_position.x - damage.origin.x
	_fall(1.0 if push >= 0.0 else -1.0)
	return 0.0


func _fall(side: float) -> void:
	_hurt_box.queue_free()
	_cue.finish()
	_cue.count_use()
	var lane := Sprite3D.new()
	lane.texture = LANE_TEXTURE
	lane.axis = Vector3.AXIS_Y
	lane.shaded = false
	lane.modulate = lane_color
	lane.pixel_size = lane_width_meters / LANE_TEXTURE.get_width()
	lane.scale.z = fall_meters / (LANE_TEXTURE.get_height() * lane.pixel_size)
	lane.rotation.y = side * PI * 0.5
	lane.position = Vector3(side * fall_meters * 0.5, LANE_MARK_HEIGHT_METERS, 0.0)
	add_child(lane)
	if _standing != null:
		var lean := create_tween()
		lean.tween_property(_standing, "position:x", side * 0.3, warning_seconds)
	await get_tree().create_timer(warning_seconds, false).timeout
	lane.queue_free()
	_crush(side)
	_standing_shape.set_deferred("disabled", true)
	if _standing != null:
		_standing.visible = false
	if _lying != null:
		_lying.position.x = side * fall_meters * 0.5
		_lying.visible = true
	_lay_down(side)
	var shake := get_node_or_null("/root/ScreenShakeController")
	if shake != null and shake.has_method("request"):
		shake.call("request", 4.0, 0.25)


func _crush(side: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and not player.dead and _in_lane(player.global_position, side):
		player.receive_damage(_hit(player_damage_hp))
	for node: Node in get_tree().get_nodes_in_group(&"enemy"):
		var enemy := node as EnemyBase
		if enemy != null and not enemy.dead and _in_lane(enemy.global_position, side):
			enemy.receive_damage(_hit(enemy_damage_hp))


func _in_lane(point: Vector3, side: float) -> bool:
	var local := to_local(point)
	var along := local.x * side
	return along >= 0.0 and along <= fall_meters and absf(local.z) <= lane_width_meters * 0.5


func _hit(amount: float) -> DamageContext:
	var damage := DamageContext.new()
	damage.source = self
	damage.source_team = CombatTeams.NONE
	damage.amount_hp = amount
	damage.base_amount_hp = amount
	damage.origin = global_position
	damage.tag = &"misty_hazard"
	return damage


func _lay_down(side: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = CombatLayers.WORLD
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(fall_meters, LYING_HEIGHT_METERS, lane_width_meters * 0.6)
	shape.shape = box
	shape.position = Vector3(side * fall_meters * 0.5, LYING_HEIGHT_METERS * 0.5, 0.0)
	body.add_child(shape)
	add_child(body)


func _shake() -> void:
	if _standing == null:
		return
	var tween := create_tween()
	tween.tween_property(_standing, "position:x", 0.1, SHAKE_SECONDS * 0.5)
	tween.tween_property(_standing, "position:x", 0.0, SHAKE_SECONDS * 0.5)


func _build() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = CombatLayers.WORLD
	body.collision_mask = 0
	_standing_shape = CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = STANDING_RADIUS_METERS
	cylinder.height = STANDING_HEIGHT_METERS
	_standing_shape.shape = cylinder
	_standing_shape.position.y = STANDING_HEIGHT_METERS * 0.5
	body.add_child(_standing_shape)
	add_child(body)
	# Foxy's attacks look for enemy hurt boxes.
	_hurt_box = HurtBox.new()
	_hurt_box.actor = self
	_hurt_box.team = CombatTeams.NONE
	_hurt_box.collision_layer = CombatLayers.ENEMY_HURTBOX
	_hurt_box.collision_mask = 0
	_hurt_box.monitoring = false
	var hurt_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(STANDING_RADIUS_METERS * 3.0, 2.0, STANDING_RADIUS_METERS * 3.0)
	hurt_shape.shape = box
	hurt_shape.position.y = 1.0
	_hurt_box.add_child(hurt_shape)
	add_child(_hurt_box)
