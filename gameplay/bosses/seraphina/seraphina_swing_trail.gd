extends MeshInstance3D
## A streak of torn air between the last positions of the swinging tail.

const TRAIL_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_swing_trail.gdshader")
const STEPS_PER_FRAME := 4
const MAX_STEPS := 32

var _steps: Array[PackedVector3Array] = []
var _mesh := ArrayMesh.new()
var _draw_pending := false


func _ready() -> void:
	top_level = true
	mesh = _mesh
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = TRAIL_SHADER
	material_override = material


func advance(steps: Array[PackedVector3Array]) -> void:
	## Pass the newest joints on every step of a swing, and nothing after it so the streak fades.
	if steps.is_empty():
		if _steps.is_empty():
			return
		_steps = _steps.slice(STEPS_PER_FRAME)
	elif not _steps.is_empty() and _steps[0].size() != steps[0].size():
		_steps.clear()
	_steps.append_array(steps)
	if _steps.size() > MAX_STEPS:
		_steps = _steps.slice(_steps.size() - MAX_STEPS)
	_draw_pending = true


func _process(_delta: float) -> void:
	if _draw_pending:
		_draw_pending = false
		_rebuild()


func _rebuild() -> void:
	_mesh.clear_surfaces()
	if _steps.size() < 2 or _steps[0].size() < 2:
		return
	var joints := _steps[0].size()
	var last_step := float(_steps.size() - 1)
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for step: int in range(_steps.size()):
		vertices.append_array(_steps[step])
		for joint: int in range(joints):
			uvs.append(Vector2(float(step) / last_step, float(joint) / float(joints - 1)))
			if step > 0 and joint > 0:
				var here := step * joints + joint
				var before := here - joints
				indices.append_array([before - 1, here - 1, here, before - 1, here, before])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
