class_name CrabBroodVfx
extends Node3D
## Shared brood telegraphs and short-lived shell/spark bursts; each owns its material.

const RING_SHADER: Shader = preload("res://gameplay/enemies/crab/crab_brood_ring.gdshader")
const BROOD_COLOR := Color(1.0, 0.38, 0.12)
const EFFECT_SECONDS := 0.65
const GROUND_LIFT_METERS := 0.045

var radius: float = 1.0
var _elapsed: float = 0.0
var _ring: MeshInstance3D


static func create_marker(parent: Node, point: Vector3, size_meters: float) -> MeshInstance3D:
	var marker := MeshInstance3D.new()
	marker.name = "BroodTelegraph"
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * size_meters * 2.0
	marker.mesh = plane
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = RING_SHADER
	marker.material_override = material
	parent.add_child(marker)
	marker.global_position = point + Vector3.UP * GROUND_LIFT_METERS
	return marker


static func burst(parent: Node, point: Vector3, size_meters: float = 1.0) -> void:
	if not is_instance_valid(parent) or parent.is_queued_for_deletion():
		return
	var effect := CrabBroodVfx.new()
	effect.radius = size_meters
	parent.add_child(effect)
	effect.global_position = point


func _ready() -> void:
	add_to_group(TimeDilation.GROUP)
	_ring = create_marker(self, global_position, radius)
	var sparks := CPUParticles3D.new()
	sparks.amount = 28
	sparks.lifetime = EFFECT_SECONDS
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.direction = Vector3.UP
	sparks.spread = 75.0
	sparks.initial_velocity_min = 1.5 * radius
	sparks.initial_velocity_max = 3.8 * radius
	sparks.gravity = Vector3.DOWN * 8.0
	sparks.scale_amount_min = 0.5
	sparks.scale_amount_max = 1.6
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray(
		[
			Color(1.0, 0.85, 0.45),
			BROOD_COLOR,
			Color(0.55, 0.12, 0.05, 0.0),
		]
	)
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	sparks.color_ramp = gradient
	var chip := SphereMesh.new()
	chip.radius = 0.055
	chip.height = 0.15
	chip.radial_segments = 6
	chip.rings = 3
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	chip.material = material
	sparks.mesh = chip
	add_child(sparks)
	sparks.emitting = true


func _process(delta: float) -> void:
	_elapsed += maxf(0.0, delta)
	var progress := clampf(_elapsed / EFFECT_SECONDS, 0.0, 1.0)
	_ring.scale = Vector3.ONE * lerpf(0.3, 1.5, ease(progress, 0.4))
	var material := _ring.material_override as ShaderMaterial
	material.set_shader_parameter("progress", progress)
	material.set_shader_parameter("opacity", 1.0 - progress)
	if progress >= 1.0:
		queue_free()
