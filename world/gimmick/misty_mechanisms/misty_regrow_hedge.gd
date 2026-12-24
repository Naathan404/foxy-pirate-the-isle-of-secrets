class_name MistyRegrowHedge
extends Node3D
## A clipped park hedge (Misty room 33) that walls off a lane. Foxy cuts it down in
## `hits_to_cut` hits; it grows back after `regrow_seconds`, warning for `warning_seconds`
## as shoots rise from the stump. Enemies caught in it as it grows back are held fast for
## `trap_seconds`; Foxy is pushed out to the nearer side, unharmed.

const BODY_HEIGHT_METERS := 1.8
const STUMP_SCALE := 0.25
const SHAKE_SECONDS := 0.12
const PUSH_CLEARANCE_METERS := 0.6

@export var size := Vector2(2.4, 1.2)
@export_range(1, 10) var hits_to_cut: int = 2
@export_range(1.0, 60.0, 0.5, "suffix:s") var regrow_seconds: float = 8.0
@export_range(0.1, 5.0, 0.1, "suffix:s") var warning_seconds: float = 1.0
@export_range(0.0, 10.0, 0.5, "suffix:s") var trap_seconds: float = 3.0
@export_group("Look")
## Stump left after a cut, and shoots rising during the warning. Same frame as `Visual`.
@export var cut_texture: Texture2D
@export var growing_texture: Texture2D

var _hits := 0
var _cut := false
var _regrow_left := 0.0
var _warned := false
var _body_shape: CollisionShape3D
var _visual: Node3D
var _full_texture: Texture2D

@onready var _status: Label3D = $Status


func _ready() -> void:
	_visual = get_node_or_null("Visual") as Node3D
	if _visual is Sprite3D:
		_full_texture = (_visual as Sprite3D).texture
	_build()


func is_cut() -> bool:
	return _cut


## Only Foxy's blades cut the hedge.
func receive_damage(damage: DamageContext) -> float:
	if _cut or damage == null or damage.source_team != CombatTeams.PLAYER:
		return 0.0
	_hits += 1
	if _hits < hits_to_cut:
		_shake()
		_status.text = &"MISTY_33_CUT_AGAIN"
		return 0.0
	_hits = 0
	_cut = true
	_warned = false
	_regrow_left = regrow_seconds
	_body_shape.set_deferred("disabled", true)
	_set_growth(STUMP_SCALE, cut_texture)
	_status.text = &"MISTY_33_GAP"
	return 0.0


func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	_status.visible = player != null and global_position.distance_to(player.global_position) <= 7.0
	if not _cut:
		return
	_regrow_left -= delta
	if not _warned and _regrow_left <= warning_seconds:
		_warned = true
		_status.text = &"MISTY_33_REGROW"
		_status.modulate = Color(1, 0.77, 0.38)
		_set_growth(0.6, growing_texture, warning_seconds)
	if _regrow_left > 0.0:
		return
	_cut = false
	_status.text = &"MISTY_33_CUT"
	_status.modulate = Color.WHITE
	_set_growth(1.0, _full_texture)
	_close_on_whoever_is_inside()
	_body_shape.set_deferred("disabled", false)


func _close_on_whoever_is_inside() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and not player.dead and _contains(player.global_position):
		var local := to_local(player.global_position)
		var half := size.y * 0.5 + PUSH_CLEARANCE_METERS
		local.z = half if local.z >= 0.0 else -half
		player.global_position = to_global(local)
	for node: Node in get_tree().get_nodes_in_group(&"enemy"):
		var enemy := node as EnemyBase
		if enemy != null and not enemy.dead and _contains(enemy.global_position):
			enemy.apply_charm_stun(trap_seconds)


func _contains(point: Vector3) -> bool:
	var local := to_local(point)
	return absf(local.x) <= size.x * 0.5 and absf(local.z) <= size.y * 0.5 + 0.3


## Shows `texture` when the hedge has art for this stage, else squashes the art to `amount`.
func _set_growth(amount: float, texture: Texture2D, seconds: float = 0.2) -> void:
	if _visual is Sprite3D and texture != null:
		(_visual as Sprite3D).texture = texture
		_visual.scale.y = 1.0
	elif _visual != null:
		create_tween().tween_property(_visual, "scale:y", amount, seconds)


func _shake() -> void:
	if _visual == null:
		return
	var tween := create_tween()
	tween.tween_property(_visual, "position:x", 0.08, SHAKE_SECONDS * 0.5)
	tween.tween_property(_visual, "position:x", 0.0, SHAKE_SECONDS * 0.5)


func _build() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = CombatLayers.WORLD
	body.collision_mask = 0
	_body_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, BODY_HEIGHT_METERS, size.y)
	_body_shape.shape = box
	_body_shape.position.y = BODY_HEIGHT_METERS * 0.5
	body.add_child(_body_shape)
	add_child(body)
	# Foxy's attacks look for enemy hurt boxes.
	var hurt_box := HurtBox.new()
	hurt_box.actor = self
	hurt_box.team = CombatTeams.NONE
	hurt_box.collision_layer = CombatLayers.ENEMY_HURTBOX
	hurt_box.collision_mask = 0
	hurt_box.monitoring = false
	var hurt_shape := CollisionShape3D.new()
	var hurt_box_shape := BoxShape3D.new()
	hurt_box_shape.size = Vector3(size.x + 0.4, BODY_HEIGHT_METERS, size.y + 0.4)
	hurt_shape.shape = hurt_box_shape
	hurt_shape.position.y = BODY_HEIGHT_METERS * 0.5
	hurt_box.add_child(hurt_shape)
	add_child(hurt_box)
