class_name MistyShyBloom
extends DestructibleProp
## A shy flower (Misty room 04). Foxy running about nearby startles it shut; once she stands
## still it opens again, so she reaches it in short dashes. Only an open flower can be cut, and
## it always drops its herbs. Like other plants it grows back after a rest.

const PLAYER_GROUP := &"player"
const SHUT_PROMPT := "MISTY_04_BLOOM_SHUT"
const CALM_COLOR := Color(0.55, 1.0, 0.82)
const NERVOUS_COLOR := Color(1.0, 0.55, 0.38)
const NERVOUS_FRACTION := 0.45
## Drifting slower than this counts as standing still.
const STILL_METERS_PER_SECOND := 0.8
const FOLD_SCALE := Vector3(1.18, 0.62, 1.0)
const FOLD_SECONDS := 0.28

## The flower only minds what happens within this distance.
@export_range(1.0, 20.0, 0.1, "suffix:m") var sense_meters: float = 8.0
## Running nearby for this long folds an open flower.
@export_range(0.1, 5.0, 0.05, "suffix:s") var startle_seconds: float = 0.5
## Standing still for this long opens a folded one.
@export_range(0.1, 5.0, 0.05, "suffix:s") var calm_seconds: float = 1.1
@export var open_texture: Texture2D
@export var shut_texture: Texture2D

var _calm := 1.0
var _open := true

@onready var _sprite := visual_root as Sprite3D
@onready var _cue := $Cue as GimmickCue


func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(PLAYER_GROUP) as Player
	var near := player != null and _flat_distance(player) <= sense_meters
	var before := _calm
	if near and Vector2(player.velocity.x, player.velocity.z).length() > STILL_METERS_PER_SECOND:
		_calm = maxf(_calm - delta / startle_seconds, 0.0)
	else:
		_calm = minf(_calm + delta / calm_seconds, 1.0)
	if _open and _calm <= 0.0:
		_set_open(false)
	elif not _open and _calm >= 1.0:
		_set_open(true)
	elif _calm != before:
		_show_calm()


func is_open() -> bool:
	return _open


func receive_damage(damage: DamageContext) -> float:
	return super(damage) if _open else 0.0


func break_from_impact() -> void:
	if _open:
		super()


func can_charm_shatter() -> bool:
	return _open


func _on_broken(_damage: DamageContext) -> void:
	set_physics_process(false)
	_cue.finish()
	_cue.count_use()


func _set_open(open: bool) -> void:
	_open = open
	_sprite.texture = open_texture if open else shut_texture
	_play_material_sound(false)
	# The leaves snap together, or spring back up.
	_sprite.scale = FOLD_SCALE
	var settle := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	settle.tween_property(_sprite, "scale", Vector3.ONE, FOLD_SECONDS)
	if open:
		_cue.reset()
	else:
		_cue.block(SHUT_PROMPT)


## The ring is a nerve gauge: it drains while Foxy runs and fills while she waits.
func _show_calm() -> void:
	if not _open:
		_cue.recover(_calm, SHUT_PROMPT)
	elif _calm >= 1.0:
		_cue.reset()
	else:
		_cue.dial(_calm, CALM_COLOR if _calm > NERVOUS_FRACTION else NERVOUS_COLOR)


func _flat_distance(player: Player) -> float:
	var offset := player.global_position - global_position
	return Vector2(offset.x, offset.z).length()
