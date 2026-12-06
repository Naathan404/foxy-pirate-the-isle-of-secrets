class_name CharmDirectionIndicator
extends Node3D
## A short ground arrow that previews direction without implying attack range.

const SCENE_PATH := "res://assets/vfx/charm_direction_indicator/charm_direction_indicator.tscn"
const GROUND_CLEARANCE_METERS := 0.04

@export var tint: Color = Color(1.0, 0.62, 0.16)

var _actor: Node3D
var _direction: Vector3 = Vector3.RIGHT

@onready var _surface: MeshInstance3D = $Surface


static func spawn(
	parent: Node3D, actor: Node3D, color: Color, direction: Vector3
) -> CharmDirectionIndicator:
	var scene := load(SCENE_PATH) as PackedScene
	var indicator := scene.instantiate() as CharmDirectionIndicator
	indicator.tint = color
	parent.add_child(indicator)
	indicator.setup(actor, direction)
	return indicator


func _ready() -> void:
	var material := _surface.material_override.duplicate() as ShaderMaterial
	_surface.material_override = material
	material.set_shader_parameter("tint", tint)


func _process(_delta: float) -> void:
	_follow_actor()


func setup(actor: Node3D, direction: Vector3) -> void:
	_actor = actor
	set_aim(direction)
	_follow_actor()


func set_aim(direction: Vector3) -> void:
	var horizontal := Vector3(direction.x, 0.0, direction.z)
	if not horizontal.is_zero_approx():
		_direction = horizontal.normalized()
	global_basis = Basis(Vector3.UP, atan2(-_direction.z, _direction.x))


func _follow_actor() -> void:
	if _actor == null:
		return
	if not is_instance_valid(_actor):
		queue_free()
		return
	global_position = _actor.global_position + Vector3.UP * GROUND_CLEARANCE_METERS
