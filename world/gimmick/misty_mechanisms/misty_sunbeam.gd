class_name MistySunbeam
extends Node3D
## A shaft of sun through the canopy (Misty room 02). It drifts slowly round its start point.
## While Foxy stands in its pool of light she heals `heal_hp` every `heal_seconds`, up to full.

const PULSE_SECONDS := 0.4
const PULSE_SCALE := 1.15

@export_range(0.0, 6.0, 0.1, "suffix:m") var drift_meters: float = 2.0
@export_range(5.0, 120.0, 1.0, "suffix:s") var drift_seconds: float = 40.0
@export_range(0.5, 4.0, 0.1, "suffix:m") var heal_radius: float = 1.4
@export_range(1.0, 30.0, 0.5, "suffix:s") var heal_seconds: float = 5.0
@export_range(0.5, 4.0, 0.5) var heal_hp: float = 1.0

var _home := Vector3.ZERO
var _time := 0.0
var _standing := 0.0
var _visual: Sprite3D
var _status: Label3D


func _ready() -> void:
	_home = position
	_time = randf() * drift_seconds
	_visual = get_node_or_null("Visual") as Sprite3D
	_build_ring()
	_status = Label3D.new()
	_status.position.y = 2.9
	_status.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_status.no_depth_test = true
	_status.font_size = 44
	_status.outline_size = 12
	_status.pixel_size = 0.009
	_status.hide()
	add_child(_status)


func _physics_process(delta: float) -> void:
	_time += delta
	var angle := TAU * _time / drift_seconds
	position = _home + Vector3(cos(angle), 0.0, sin(angle) * 0.6) * drift_meters
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null or not _is_inside(player.global_position):
		_standing = 0.0
		_status.hide()
		return
	var health: Variant = player.get("hp")
	if health == null or not health.call("is_alive"):
		_status.hide()
		return
	_status.show()
	if health.call("get_current_hp") >= health.call("get_max_hp"):
		_status.text = &"MISTY_02_FULL"
		_standing = 0.0
		return
	_standing += delta
	_status.text = tr(&"MISTY_02_HEALS_IN") % ceili(maxf(0.0, heal_seconds - _standing))
	if _standing >= heal_seconds:
		_standing = 0.0
		health.call("heal", heal_hp)
		_pulse()


func is_on(point: Vector3) -> bool:
	return _is_inside(point)


func _is_inside(point: Vector3) -> bool:
	var offset := point - global_position
	return Vector2(offset.x, offset.z).length() <= heal_radius


func _build_ring() -> void:
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = heal_radius - 0.08
	mesh.outer_radius = heal_radius
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1.0, 0.83, 0.42)
	mesh.material = material
	ring.mesh = mesh
	ring.position.y = 0.08
	ring.scale.y = 0.1
	add_child(ring)


func _pulse() -> void:
	if _visual == null:
		return
	var pulse := create_tween()
	pulse.tween_property(_visual, "scale", Vector3.ONE * PULSE_SCALE, PULSE_SECONDS * 0.5)
	pulse.tween_property(_visual, "scale", Vector3.ONE, PULSE_SECONDS * 0.5)
