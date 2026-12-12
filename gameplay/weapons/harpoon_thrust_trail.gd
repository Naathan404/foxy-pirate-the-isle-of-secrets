extends MeshInstance3D
## Smear of one harpoon jab. It stays in the world and fades by itself, so a quick next jab or
## the end of the attack never cuts it short.

const SMEAR_SHADER: Shader = preload("res://gameplay/weapons/weapon_smear.gdshader")
const THRUST_SHAPE := 1
const LIFE_SECONDS := 0.2
## The needle shoots out to its full length during this share of its life.
const EXTEND_SHARE := 0.22
const START_LENGTH_SHARE := 0.55
const HAND_OFFSET_METERS := 0.5
const TIP_OVERSHOOT_METERS := 0.35
const WIDTH_SCALE := 1.7

var _age: float = 0.0
var _length: float = 1.0
var _width: float = 1.0
var _direction := Vector3.FORWARD
var _origin := Vector3.ZERO
var _material := ShaderMaterial.new()


func _init() -> void:
	name = "HarpoonThrustTrail"
	mesh = QuadMesh.new()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_material.shader = SMEAR_SHADER
	_material.set_shader_parameter("shape", THRUST_SHAPE)
	_material.set_shader_parameter("seed", randf())
	material_override = _material


func launch(origin: Vector3, direction: Vector3, reach: float, hit_width: float) -> void:
	_direction = direction.normalized()
	_origin = origin + _direction * HAND_OFFSET_METERS
	_length = reach - HAND_OFFSET_METERS + TIP_OVERSHOOT_METERS
	_width = hit_width * WIDTH_SCALE
	_update_shape()


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE_SECONDS:
		queue_free()
		return
	_update_shape()


## Lies along the jab and turns its flat side to the camera.
func _update_shape() -> void:
	var share := _age / LIFE_SECONDS
	_material.set_shader_parameter("progress", share)
	var view := Vector3.UP
	var camera := get_viewport().get_camera_3d()
	if is_instance_valid(camera):
		view = camera.global_basis.z
	var side := view.cross(_direction).normalized()
	var normal := side.cross(_direction).normalized()
	var extended := ease(clampf(share / EXTEND_SHARE, 0.0, 1.0), 0.4)
	var length := _length * lerpf(START_LENGTH_SHARE, 1.0, extended)
	# The quad's top, where UV.y is 0, is the hand end.
	global_transform = Transform3D(
		Basis(side * _width, -_direction * length, normal), _origin + _direction * length * 0.5
	)
