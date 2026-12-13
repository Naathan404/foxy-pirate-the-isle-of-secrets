class_name BlubberbeardAttackWarning
extends MeshInstance3D
## Ground circle announcing a round attack: the rim is the exact damage radius and the fill
## reaches it as the blow lands. One quad and one shader shared by every attack.

const WARNING_SHADER := preload("res://gameplay/bosses/blubberbeard/attack_warning.gdshader")
const OUTLINE_METERS := 0.07
const RIM_METERS := 0.13

static var _shared_quad: PlaneMesh

## Damage radius in metres.
var radius: float = 1.0:
	set(value):
		radius = maxf(value, 0.1)
		_resize()
## From 0 when the attack is announced to 1 when it lands.
var progress: float = 0.0:
	set(value):
		progress = clampf(value, 0.0, 1.0)
		_material.set_shader_parameter("progress", progress)

var _material := ShaderMaterial.new()


func _init(radius_meters: float = 1.0) -> void:
	if _shared_quad == null:
		_shared_quad = PlaneMesh.new()
		_shared_quad.size = Vector2.ONE * 2.0
	mesh = _shared_quad
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material.shader = WARNING_SHADER
	material_override = _material
	radius = radius_meters


func _resize() -> void:
	var half := radius + OUTLINE_METERS
	scale = Vector3(half, 1.0, half)
	_material.set_shader_parameter("edge_ratio", radius / half)
	_material.set_shader_parameter("rim_ratio", RIM_METERS / half)
	_material.set_shader_parameter("ink_ratio", OUTLINE_METERS / half)
