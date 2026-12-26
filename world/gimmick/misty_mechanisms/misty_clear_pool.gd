class_name MistyClearPool
extends Node3D
## A still, clear pool (Misty room 03): while Foxy wades in it, her reflection lies on the water
## under her feet. It copies the frame of her reference sprite sheet (the hidden Sprite3D the
## animations drive), flipped, faint and tinted like the water, and fades out before it would
## reach past the pool edge. Pure scenery.

const SURFACE_LIFT_METERS := 0.02
const FADE_SPEED := 4.0
## How far the reflection runs toward the camera; it must stay on the water.
const REFLECTION_REACH_METERS := 1.2
const RIPPLE_SPEED := 1.7
const RIPPLE_AMOUNT := 0.03

## The pool, as an ellipse on the ground: half widths in metres along X and Z.
@export var half_size := Vector2(4.0, 3.0)
@export var tint := Color(0.62, 0.78, 0.8, 0.5)

var _reflection: Sprite3D
var _source: Sprite3D
var _visual: Node3D
var _time := 0.0


func _ready() -> void:
	_reflection = Sprite3D.new()
	_reflection.name = &"Reflection"
	_reflection.axis = Vector3.AXIS_Y
	_reflection.flip_v = true
	_reflection.shaded = false
	_reflection.transparent = true
	_reflection.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_reflection.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_reflection.modulate = Color(tint, 0.0)
	_reflection.visible = false
	add_child(_reflection)


func reflection_alpha() -> float:
	return _reflection.modulate.a if _reflection.visible else 0.0


func _process(delta: float) -> void:
	var foxy := get_tree().get_first_node_in_group(&"player") as Node3D
	if foxy == null:
		return
	if _source == null or not is_instance_valid(_source):
		_visual = foxy.get_node_or_null("Visual") as Node3D
		_source = foxy.get_node_or_null("Visual/Sprite3D") as Sprite3D
		if _source == null:
			return
		_reflection.texture = _source.texture
		_reflection.hframes = _source.hframes
		_reflection.vframes = _source.vframes
		_reflection.pixel_size = _source.pixel_size
		_reflection.offset = Vector2(_source.offset.x, -_source.offset.y)
	var feet := foxy.global_position
	var wading := _inside(feet) and _inside(feet + Vector3(0.0, 0.0, REFLECTION_REACH_METERS))
	var alpha := move_toward(_reflection.modulate.a, tint.a if wading else 0.0, FADE_SPEED * delta)
	_reflection.modulate.a = alpha
	_reflection.visible = alpha > 0.0
	if not _reflection.visible:
		return
	_time += delta
	_reflection.frame = _source.frame
	_reflection.flip_h = _source.flip_h
	var source_scale := _source.global_basis.get_scale()
	var ripple := 1.0 + sin(_time * RIPPLE_SPEED) * RIPPLE_AMOUNT
	_reflection.scale = Vector3(source_scale.x * ripple, 1.0, source_scale.y)
	_reflection.global_position = Vector3(feet.x, global_position.y + SURFACE_LIFT_METERS, feet.z)


func _inside(point: Vector3) -> bool:
	var local := point - global_position
	var x := local.x / half_size.x
	var z := local.z / half_size.y
	return x * x + z * z <= 1.0
