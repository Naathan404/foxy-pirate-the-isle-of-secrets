class_name SeaPhantomFlame
extends Node3D
## The bolt stays aligned to its flight on screen while embers linger in world space.

var _direction := Vector3.FORWARD
var _elapsed_seconds := 0.0

@onready var _flame: MeshInstance3D = $Flame
@onready var _embers: CPUParticles3D = $Embers


func _process(delta: float) -> void:
	_elapsed_seconds += delta
	_flame.set_instance_shader_parameter(&"phase", _elapsed_seconds)
	var camera := get_viewport().get_camera_3d()
	if is_instance_valid(camera):
		var camera_basis := camera.global_basis.orthonormalized()
		var angle := atan2(_direction.dot(camera_basis.y), _direction.dot(camera_basis.x))
		_flame.global_basis = camera_basis * Basis(Vector3.BACK, angle)


func face_direction(direction: Vector3) -> void:
	if not direction.is_zero_approx():
		_direction = direction


func dissipate() -> void:
	_flame.hide()
	_embers.emitting = false
	set_process(false)
	var cleanup := create_tween()
	cleanup.tween_interval(_embers.lifetime)
	cleanup.tween_callback(queue_free)
