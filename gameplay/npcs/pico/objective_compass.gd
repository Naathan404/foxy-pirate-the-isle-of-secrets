class_name ObjectiveCompass
extends Node3D
## Small chevron at Foxy's feet that points at the current tutorial objective. The guide
## supplies the objective; once it has none, a shown `fallback` arrow is used. It draws over
## the scenery, so trees and the campfire never hide the way.

const CHEVRON_SCALE := 0.55
const OUTLINE_SCALE := 1.45
const FOOT_DISTANCE_METERS := 2.2
const GROUND_LIFT_METERS := 0.2
## Above the character art, so Foxy never covers the chevron.
const DRAW_PRIORITY := 20
## Hidden this close to the objective, where the direction is obvious and would jitter.
const ARRIVED_DISTANCE_METERS := 3.0
const PULSE_PERIOD_SECONDS := 1.1
const PULSE_METERS := 0.18
const FILL_COLOR := Color(1.0, 0.86, 0.32, 0.95)
const OUTLINE_COLOR := Color(0.15, 0.07, 0.025, 0.85)

@export var guide: Node
## The exit arrow still waiting for Foxy after the guide has finished.
@export var fallback: PathGuideArrow

var _clock_seconds := 0.0

@onready var _manager: Node = get_node("/root/GameManager")


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var mesh := PathGuideArrow.build_chevron_mesh()
	_add_chevron(mesh, OUTLINE_COLOR, CHEVRON_SCALE * OUTLINE_SCALE, DRAW_PRIORITY)
	_add_chevron(mesh, FILL_COLOR, CHEVRON_SCALE, DRAW_PRIORITY + 1)
	visible = false


func _process(delta: float) -> void:
	var player := _manager.player as Player
	var target: Variant = _get_target()
	if (
		target == null
		or not is_instance_valid(player)
		or player.dead
		or player.is_gameplay_input_blocked()
	):
		visible = false
		return
	var feet := player.get_global_transform_interpolated().origin
	var offset: Vector3 = target - feet
	offset.y = 0.0
	visible = offset.length() > ARRIVED_DISTANCE_METERS
	if not visible:
		return
	_clock_seconds += delta
	var heading := offset.normalized()
	var pulse := sin(TAU * _clock_seconds / PULSE_PERIOD_SECONDS) * PULSE_METERS
	global_position = feet + heading * (FOOT_DISTANCE_METERS + pulse)
	global_position.y += GROUND_LIFT_METERS
	# The chevron mesh points along local -Z.
	rotation.y = atan2(-heading.x, -heading.z)


func _add_chevron(mesh: ArrayMesh, color: Color, size: float, priority: int) -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.no_depth_test = true
	material.render_priority = priority
	material.albedo_color = color
	var chevron := MeshInstance3D.new()
	chevron.mesh = mesh
	chevron.material_override = material
	chevron.scale = Vector3(size, 1.0, size)
	chevron.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(chevron)


func _get_target() -> Variant:
	if is_instance_valid(guide) and not guide.is_queued_for_deletion():
		var target: Variant = guide.call(&"get_objective_position")
		if target != null:
			return target
	if is_instance_valid(fallback) and fallback.shown:
		return fallback.global_position
	return null
