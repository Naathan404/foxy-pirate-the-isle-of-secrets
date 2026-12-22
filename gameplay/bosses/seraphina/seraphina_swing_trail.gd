extends MeshInstance3D
## A streak of torn air between the last positions of the swinging tail.

const TRAIL_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_swing_trail.gdshader")
const STEPS_PER_FRAME := 4
const MAX_STEPS := 32

var _steps: Array[PackedVector3Array] = []
var _mesh := ImmediateMesh.new()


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
	_rebuild()


func _rebuild() -> void:
	_mesh.clear_surfaces()
	if _steps.size() < 2 or _steps[0].size() < 2:
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for step: int in range(_steps.size() - 1):
		for joint: int in range(_steps[0].size() - 1):
			for corner: Vector2i in [
				Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1),
				Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1),
			]:
				_add_corner(step + corner.x, joint + corner.y)
	_mesh.surface_end()


func _add_corner(step: int, joint: int) -> void:
	_mesh.surface_set_uv(Vector2(
		float(step) / float(_steps.size() - 1), float(joint) / float(_steps[0].size() - 1)
	))
	_mesh.surface_add_vertex(_steps[step][joint])
