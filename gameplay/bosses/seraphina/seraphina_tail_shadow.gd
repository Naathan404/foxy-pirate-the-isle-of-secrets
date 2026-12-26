@tool
extends MeshInstance3D
## Projects the animated body along the same direction as the swamp props' ground shadows.

const SHADER := preload("res://gameplay/bosses/seraphina/seraphina_tail_shadow.gdshader")
const MAX_SAMPLES := 37
const SHADOW_COLOR := Color(0.04, 0.05, 0.08, 0.48)
const GROUND_LIFT_METERS := 0.03
const SHADOW_OFFSET_PER_METER := Vector2(0.8, -0.6)
const MAX_CAST_HEIGHT_METERS := 5.5
const SOFT_SHADOW_HEIGHT_METERS := 16.0
const SHADOW_RADIUS_SCALE := 1.15
const HIGH_SHADOW_RADIUS_SCALE := 1.6

var _material: ShaderMaterial


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.orientation = PlaneMesh.FACE_Y
	mesh = quad
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	material_override = _material
	fade(0.0)


func fade(share: float) -> void:
	_material.set_shader_parameter(
		&"shadow_color", Color(SHADOW_COLOR, SHADOW_COLOR.a * (1.0 - share))
	)


func update_projection(
	points: PackedVector3Array, radii: PackedFloat32Array, ground_y: float
) -> void:
	var count := mini(points.size(), MAX_SAMPLES)
	var samples := PackedVector4Array()
	samples.resize(MAX_SAMPLES)
	var bounds := Rect2()
	for i: int in range(count):
		var index := roundi(float(i * (points.size() - 1)) / float(count - 1))
		var point := points[index]
		var elevation := maxf(point.y - ground_y, 0.0)
		var height_factor := smoothstep(0.0, SOFT_SHADOW_HEIGHT_METERS, elevation)
		var center := Vector2(point.x, point.z)
		center += SHADOW_OFFSET_PER_METER * minf(elevation, MAX_CAST_HEIGHT_METERS)
		var radius := radii[index] * lerpf(
			SHADOW_RADIUS_SCALE, HIGH_SHADOW_RADIUS_SCALE, height_factor
		)
		if point.y < ground_y:
			radius = 0.0
		samples[i] = Vector4(center.x, center.y, radius, height_factor)
		var span_bounds := Rect2(center - Vector2.ONE * radius, Vector2.ONE * (2.0 * radius))
		bounds = span_bounds if i == 0 else bounds.merge(span_bounds)
	var midpoint := bounds.get_center()
	position = Vector3(midpoint.x, ground_y + GROUND_LIFT_METERS, midpoint.y)
	scale = Vector3(bounds.size.x, 1.0, bounds.size.y)
	_material.set_shader_parameter(&"sample_count", count)
	_material.set_shader_parameter(&"shadow_samples", samples)
