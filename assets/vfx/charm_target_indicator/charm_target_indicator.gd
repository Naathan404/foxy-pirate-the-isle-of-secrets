class_name CharmTargetIndicator
extends Node3D
## Ground target circle that tracks the mouse until its owner removes it.

const SCENE_PATH := "res://assets/vfx/charm_target_indicator/charm_target_indicator.tscn"
const MAX_RAY_DISTANCE_METERS := 200.0
const MIN_GROUND_NORMAL_Y := 0.7
const GROUND_CLEARANCE_METERS := 0.04
const MIN_RADIUS_METERS := 0.01
const RING_RADIUS_FRACTION := 0.86

@export_range(0.01, 30.0, 0.01, "suffix:m") var radius_meters: float = 1.0
@export var tint: Color = Color(1.0, 0.62, 0.16)
@export var follow_mouse: bool = true

@onready var _surface: MeshInstance3D = $Surface


static func spawn(parent: Node3D, radius: float, color: Color) -> CharmTargetIndicator:
	var scene := load(SCENE_PATH) as PackedScene
	var indicator := scene.instantiate() as CharmTargetIndicator
	indicator.radius_meters = maxf(MIN_RADIUS_METERS, radius)
	indicator.tint = color
	parent.add_child(indicator)
	return indicator


func _ready() -> void:
	var material := _surface.material_override.duplicate() as ShaderMaterial
	_surface.material_override = material
	material.set_shader_parameter("tint", tint)
	set_radius(radius_meters)
	hide()


func _physics_process(_delta: float) -> void:
	if not follow_mouse:
		return
	var camera := get_viewport().get_camera_3d()
	if not is_instance_valid(camera):
		hide()
		return

	var mouse := get_viewport().get_mouse_position()
	var ray_start := camera.project_ray_origin(mouse)
	var ray_end := ray_start + camera.project_ray_normal(mouse) * MAX_RAY_DISTANCE_METERS
	var query := PhysicsRayQueryParameters3D.create(ray_start, ray_end, CombatLayers.WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or (hit.normal as Vector3).y < MIN_GROUND_NORMAL_Y:
		hide()
		return

	global_position = (hit.position as Vector3) + Vector3.UP * GROUND_CLEARANCE_METERS
	show()


func set_radius(radius: float) -> void:
	radius_meters = maxf(MIN_RADIUS_METERS, radius)
	if is_instance_valid(_surface):
		var surface_radius := radius_meters / RING_RADIUS_FRACTION
		_surface.scale = Vector3(surface_radius, 1.0, surface_radius)


func set_target_position(target_position: Vector3) -> void:
	follow_mouse = false
	global_position = target_position + Vector3.UP * GROUND_CLEARANCE_METERS
	show()
