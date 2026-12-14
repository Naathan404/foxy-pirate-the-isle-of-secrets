class_name BlubberbeardPlantedAnchor
extends Node3D
## The anchor driven into the sand at the heart of the Thunder Spiral. Foxy can hack it loose
## to cut the spiral short.

signal broken

const ANCHOR_TEXTURE := preload("res://assets/sprites/bosses/blubberbeard/whirlwind_anchor.png")
const MAX_HP := 14.0
const HEIGHT_METERS := 2.8
## The flukes sit this far under the sand.
const SINK_METERS := 0.45
const DROP_METERS := 3.0
const DROP_SECONDS := 0.18
const HURT_RADIUS_METERS := 0.9
const HURT_HEIGHT_METERS := 2.6
const GLOW_COLOR := Color(0.82, 0.6, 1.0)
const HIT_COLOR := Color(1.0, 0.4, 0.3)
const HIT_SECONDS := 0.14
const PULSE_SPEED := 9.0

var _hp := MAX_HP
var _sprite: Sprite3D
var _hurtbox: HurtBox
var _flash_left := 0.0
var _clock := 0.0


func _ready() -> void:
	_sprite = Sprite3D.new()
	_sprite.texture = ANCHOR_TEXTURE
	_sprite.pixel_size = HEIGHT_METERS / float(ANCHOR_TEXTURE.get_height())
	_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var rest := HEIGHT_METERS * 0.5 - SINK_METERS
	_sprite.position.y = rest + DROP_METERS
	add_child(_sprite)
	var drop := create_tween().tween_property(_sprite, "position:y", rest, DROP_SECONDS)
	drop.set_ease(Tween.EASE_IN)
	_build_hurtbox()


func _process(delta: float) -> void:
	_clock += delta
	_flash_left = maxf(0.0, _flash_left - delta)
	var pulse := 0.5 + 0.5 * sin(_clock * PULSE_SPEED)
	_sprite.modulate = HIT_COLOR if _flash_left > 0.0 else Color.WHITE.lerp(GLOW_COLOR, pulse)


func receive_damage(damage: DamageContext) -> float:
	if _hp <= 0.0 or damage.source_team != CombatTeams.PLAYER:
		return 0.0
	var applied := minf(_hp, damage.amount_hp)
	_hp -= applied
	_flash_left = HIT_SECONDS
	if _hp <= 0.0:
		_hurtbox.set_deferred("collision_layer", 0)
		broken.emit()
		queue_free()
	return applied


func _build_hurtbox() -> void:
	_hurtbox = HurtBox.new()
	_hurtbox.actor = self
	_hurtbox.team = CombatTeams.ENEMY
	_hurtbox.collision_layer = CombatLayers.ENEMY_HURTBOX
	_hurtbox.collision_mask = 0
	var collider := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = HURT_RADIUS_METERS
	shape.height = HURT_HEIGHT_METERS
	collider.shape = shape
	collider.position.y = HURT_HEIGHT_METERS * 0.5
	_hurtbox.add_child(collider)
	add_child(_hurtbox)
