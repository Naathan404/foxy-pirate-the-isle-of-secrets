class_name MistyBirdStatue
extends Node3D
## A stone bird by the park fountain (Misty room 16). It glows wet while the fountain points
## at it, and reports Foxy's hits to its MistyBirdChorus.

signal struck

const BODY_RADIUS_METERS := 0.5
const BODY_HEIGHT_METERS := 2.0
const BIRD_PROMPT := "MISTY_CUE_BIRD"

## The bird glistening under the fountain's jet. Same frame as the dry art on `Visual`.
@export var lit_texture: Texture2D

var _visual: Sprite3D
var _dry_texture: Texture2D
var _blow := GimmickBlow.new()

@onready var _cue := $Cue as GimmickCue


func _ready() -> void:
	_visual = get_node_or_null("Visual") as Sprite3D
	if _visual != null:
		_dry_texture = _visual.texture
	_build()


func set_lit(lit: bool) -> void:
	if _visual != null and lit_texture != null:
		_visual.texture = lit_texture if lit else _dry_texture


## Shows the strike ring while the fountain waits for an answer.
func set_listening(listening: bool) -> void:
	if listening:
		_cue.invite_strike(BIRD_PROMPT)
	else:
		_cue.finish()


func receive_damage(damage: DamageContext) -> float:
	if damage == null or damage.source_team != CombatTeams.PLAYER:
		return 0.0
	if _blow.is_new(damage):
		if _cue.ring == GimmickCue.Ring.STRIKE:
			_cue.count_use()
		struck.emit()
	return 0.0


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
	box.size = Vector3(1.3, BODY_HEIGHT_METERS, 1.3)
	hurt_shape.shape = box
	hurt_shape.position.y = BODY_HEIGHT_METERS * 0.5
	hurt_box.add_child(hurt_shape)
	add_child(hurt_box)
