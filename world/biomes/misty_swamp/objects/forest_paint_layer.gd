@tool
class_name ForestPaintLayer
extends Node3D
## Scene-owned placement mask; its preview is only built inside the editor.

const CELL_SIZE_METERS := 0.5
const PREVIEW_COLOR := Color(0.15, 0.85, 0.35, 0.45)
const DEFAULT_PAINT_BOUNDS := Rect2(-64.0, -64.0, 128.0, 128.0)

@export_storage var painted_cells := PackedVector2Array():
	set(value):
		painted_cells = value
		_queue_preview()
@export_range(-2.0, 5.0, 0.01, "suffix:m") var plane_height_meters := 0.32:
	set(value):
		plane_height_meters = value
		_queue_preview()
@export var preview_enabled := true:
	set(value):
		preview_enabled = value
		_queue_preview()
@export var paint_bounds := DEFAULT_PAINT_BOUNDS

var _preview: MeshInstance3D
var _preview_queued := false


func _ready() -> void:
	_queue_preview()


func cell_center(cell: Vector2) -> Vector3:
	return Vector3(
		(cell.x + 0.5) * CELL_SIZE_METERS, plane_height_meters, (cell.y + 0.5) * CELL_SIZE_METERS
	)


func _queue_preview() -> void:
	if not Engine.is_editor_hint() or not is_inside_tree() or _preview_queued:
		return
	_preview_queued = true
	_rebuild_preview.call_deferred()


func _rebuild_preview() -> void:
	_preview_queued = false
	if not is_instance_valid(_preview):
		_preview = MeshInstance3D.new()
		_preview.name = "ForestMaskPreview"
		_preview.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_preview, false, Node.INTERNAL_MODE_BACK)
	_preview.visible = preview_enabled and not painted_cells.is_empty()
	if not _preview.visible:
		_preview.mesh = null
		return
	var vertices := PackedVector3Array()
	var half_cell := CELL_SIZE_METERS * 0.5
	for cell in painted_cells:
		var center := cell_center(cell)
		var first := center + Vector3(-half_cell, 0.0, -half_cell)
		var second := center + Vector3(half_cell, 0.0, -half_cell)
		var third := center + Vector3(half_cell, 0.0, half_cell)
		var fourth := center + Vector3(-half_cell, 0.0, half_cell)
		vertices.append_array(PackedVector3Array([first, third, second, first, fourth, third]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = PREVIEW_COLOR
	mesh.surface_set_material(0, material)
	_preview.mesh = mesh
