extends Node3D
## The visible stare: light from the eyes down to the ground, and the lit ground below it.

const BEAM_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_gaze_beam.gdshader")
const ARC_STEPS := 28
const REACH_STEPS := 10
const GROUND_LIFT_METERS := 0.09
const GROUND_STRENGTH := 0.85
const SHAFT_STRENGTH := 0.50
const RENDER_PRIORITY := 112

var _materials: Array[ShaderMaterial] = []


func setup(
	eyes: Vector3, origin: Vector3, direction: Vector3, cone_degrees: float, reach_meters: float
) -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	var ground := origin + Vector3.UP * GROUND_LIFT_METERS
	_add_fan(ground, ground, direction, cone_degrees, reach_meters, GROUND_STRENGTH)
	_add_fan(eyes, ground, direction, cone_degrees, reach_meters, SHAFT_STRENGTH)


func set_front(share: float) -> void:
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(&"front", clampf(share, 0.0, 1.0))


func set_fade(share: float) -> void:
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(&"fade", clampf(share, 0.0, 1.0))


func _add_fan(
	from: Vector3, ground: Vector3, direction: Vector3, cone_degrees: float,
	reach_meters: float, strength: float
) -> void:
	var half := deg_to_rad(cone_degrees) * 0.5
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring: int in range(REACH_STEPS + 1):
		var reach := float(ring) / float(REACH_STEPS)
		for step: int in range(ARC_STEPS + 1):
			var across := float(step) / float(ARC_STEPS)
			var side := direction.rotated(Vector3.UP, lerpf(half, -half, across))
			tool.set_uv(Vector2(across, reach))
			tool.add_vertex(from.lerp(ground + side * reach_meters, reach))
	for ring: int in range(REACH_STEPS):
		for step: int in range(ARC_STEPS):
			var a := ring * (ARC_STEPS + 1) + step
			var b := a + ARC_STEPS + 1
			for index: int in [a, b, a + 1, a + 1, b, b + 1]:
				tool.add_index(index)
	var material := ShaderMaterial.new()
	material.shader = BEAM_SHADER
	material.render_priority = RENDER_PRIORITY
	material.set_shader_parameter(&"strength", strength)
	_materials.append(material)
	var fan := MeshInstance3D.new()
	fan.mesh = tool.commit()
	fan.material_override = material
	fan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fan)
