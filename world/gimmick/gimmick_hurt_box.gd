class_name GimmickHurtBox
extends HurtBox
## Takes the blows meant for a gimmick and shows that they landed: the art flashes and jolts, dust
## and a sound come off it. The weapon gets its full hit too, so it sparks as on any solid target.
## The gimmick's own body never shields it from Foxy (HarpoonThrust.solid_hit).

## Everything a blow of Foxy's can land on besides enemies and training dummies.
const GROUP := &"gimmick_scenery"
const FLASH_SHADER := preload("res://world/objects/destructible_hit_flash.gdshader")
const DUST := preload("res://world/objects/destructible_smoke.tscn")
const FLASH_COLOR := Color(1.0, 0.97, 0.9)
const FLASH_HOLD_SECONDS := 0.06
const FLASH_FADE_SECONDS := 0.2
const JOLT_METERS := 0.12
const JOLT_SECONDS := 0.2
const DUST_AMOUNT := 7
const DUST_LIFT_METERS := 0.2
const SHAKE_PIXELS := 2.5
const SHAKE_SECONDS := 0.1

## What flashes: one Sprite3D, or a node whose Sprite3D children do.
@export var art: Node3D
@export var sound: DestructibleProp.SoundMaterial = DestructibleProp.SoundMaterial.WOOD
## True for a gimmick that is meant to be a wall: shots and thrusts stop at it.
@export var stops_shots := false

var _blow := GimmickBlow.new()
var _reaction: Tween
var _flashing: Dictionary[Sprite3D, ShaderMaterial] = {}
var _rest_offsets: Dictionary[Sprite3D, Vector2] = {}


## Builds the box for `host`, standing on the ground at its feet.
static func attach(
	host: Node3D,
	size: Vector3,
	host_art: Node3D,
	material: DestructibleProp.SoundMaterial,
	layers: int = CombatLayers.ENEMY_HURTBOX,
	is_wall: bool = false
) -> GimmickHurtBox:
	var hurt_box := GimmickHurtBox.new()
	hurt_box.actor = host
	hurt_box.art = host_art
	hurt_box.sound = material
	hurt_box.stops_shots = is_wall
	# Melee and arrows look for enemy hurt boxes.
	hurt_box.collision_layer = layers
	hurt_box.collision_mask = 0
	hurt_box.monitoring = false
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position.y = size.y * 0.5
	hurt_box.add_child(shape)
	host.add_child(hurt_box)
	return hurt_box


## The hurt box of a gimmick, or null for anything else.
static func of(node: Node) -> GimmickHurtBox:
	for child: Node in node.get_children():
		if child is GimmickHurtBox:
			return child
	return null


func _ready() -> void:
	actor.add_to_group(GROUP)


func take_damage(damage: DamageContext) -> float:
	if not enabled or damage == null or damage.amount_hp <= 0.0 or not is_instance_valid(actor):
		return 0.0
	var is_foxy := damage.source_team == CombatTeams.PLAYER
	if _blow.is_new(damage):
		_react(damage)
		var applied := super(damage)
		if not is_foxy:
			return applied
	# Nothing here loses health, but the weapon must know that it struck something solid.
	return damage.amount_hp if is_foxy else 0.0


func _react(damage: DamageContext) -> void:
	_settle()
	var push := signf(damage.direction.x) if not is_zero_approx(damage.direction.x) else 1.0
	_reaction = create_tween().set_parallel().set_ignore_time_scale(true)
	for sprite: Sprite3D in _sprites():
		_flash(sprite)
		_jolt(sprite, push)
	_reaction.chain().tween_callback(_settle)
	var hit_sound := DestructibleProp.HIT_SOUNDS[sound]
	if hit_sound != null:
		get_node("/root/AudioManager").play_sfx_3d(
			hit_sound,
			global_position,
			DestructibleProp.MATERIAL_HIT_VOLUME_DB,
			randf_range(0.94, 1.06)
		)
	if damage.source_team == CombatTeams.PLAYER:
		get_node("/root/ScreenShakeController").request(SHAKE_PIXELS, SHAKE_SECONDS)
	_raise_dust()


func _sprites() -> Array[Sprite3D]:
	var found: Array[Sprite3D] = []
	if art is Sprite3D:
		found.append(art)
	elif is_instance_valid(art):
		for child: Node in art.get_children():
			if child is Sprite3D:
				found.append(child)
	return found


func _flash(sprite: Sprite3D) -> void:
	var flash := ShaderMaterial.new()
	flash.shader = FLASH_SHADER
	flash.set_shader_parameter("sprite_texture", sprite.texture)
	flash.set_shader_parameter("flash_color", FLASH_COLOR)
	flash.set_shader_parameter("billboard", sprite.billboard)
	flash.set_shader_parameter("strength", 1.0)
	sprite.material_overlay = flash
	_flashing[sprite] = flash
	_reaction.tween_property(flash, "shader_parameter/strength", 0.0, FLASH_FADE_SECONDS).set_delay(
		FLASH_HOLD_SECONDS
	)


## Moves the picture inside its frame: gimmicks tween their own position and scale.
func _jolt(sprite: Sprite3D, push: float) -> void:
	var rest := sprite.offset
	_rest_offsets[sprite] = rest
	sprite.offset.x = rest.x + push * JOLT_METERS / sprite.pixel_size
	(
		_reaction
		. tween_property(sprite, "offset:x", rest.x, JOLT_SECONDS)
		. set_trans(Tween.TRANS_ELASTIC)
		. set_ease(Tween.EASE_OUT)
	)


func _settle() -> void:
	if _reaction != null:
		_reaction.kill()
	for sprite: Sprite3D in _flashing:
		if is_instance_valid(sprite) and sprite.material_overlay == _flashing[sprite]:
			sprite.material_overlay = null
	for sprite: Sprite3D in _rest_offsets:
		if is_instance_valid(sprite):
			sprite.offset.x = _rest_offsets[sprite].x
	_flashing.clear()
	_rest_offsets.clear()


func _raise_dust() -> void:
	var room := get_tree().current_scene
	var shape := get_child(0) as CollisionShape3D
	if room == null or shape == null:
		return
	var dust := DUST.instantiate() as GPUParticles3D
	dust.amount = DUST_AMOUNT
	room.add_child(dust)
	dust.global_position = shape.global_position + Vector3.UP * DUST_LIFT_METERS
	dust.restart()
