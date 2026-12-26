class_name RepairFragments
extends Node3D
## One mesh holds every painted fragment; its shader animates them from one clock update.

signal row_assembled

const SHADER := preload("res://gameplay/buildings/repair_fragment.gdshader")
const GRID_JITTER_RATIO := 0.18
const GRID_SEED := 713
const MAX_LIFT_RATIO := 1.2
const DEPTH_SPREAD_METERS := 0.25

@export_range(2, 8, 1) var columns := 4
@export_range(2, 8, 1) var rows := 5
@export_range(0.1, 2.0, 0.05, "suffix:s") var lift_seconds := 0.65
@export_range(0.0, 0.2, 0.005, "suffix:s") var lift_stagger_seconds := 0.035
@export_range(0.0, 2.0, 0.05, "suffix:s") var float_seconds := 0.45
@export_range(0.1, 2.0, 0.05, "suffix:s") var assembly_seconds := 0.25
@export_range(0.0, 0.5, 0.005, "suffix:s") var assembly_stagger_seconds := 0.16
@export_range(0.0, 1.0, 0.01, "suffix:s") var assembly_row_pause_seconds := 0.12
@export_range(0.0, 1.5, 0.05, "suffix:s") var final_piece_pause_seconds := 0.3
@export_range(0.1, 4.0, 0.1, "suffix:m") var lift_height_meters := 1.25
@export_range(0.0, 2.0, 0.1, "suffix:m") var spread_meters := 0.6

var _mesh_instance: MeshInstance3D
var _material: ShaderMaterial
var _piece_count := 0
var _duration := 0.0
var _row_finish_times := PackedFloat32Array()
var _last_assembled_row := -1


func prepare(art: Sprite3D, camera: Camera3D, restored_frame: int) -> void:
	clear()
	top_level = true
	global_basis = camera.global_basis.orthonormalized()
	var scale_xyz := art.global_basis.get_scale()
	var pixel_size := art.pixel_size
	global_position = (
		art.global_position
		+ global_basis.x * art.offset.x * pixel_size * scale_xyz.x
		+ global_basis.y * art.offset.y * pixel_size * scale_xyz.y
	)
	var size_pixels := Vector2(art.texture.get_size()) / Vector2(art.hframes, art.vframes)
	var size_meters := size_pixels * pixel_size * Vector2(scale_xyz.x, scale_xyz.y)
	_piece_count = columns * rows
	_duration = _piece_assembly_start(_piece_count - 1) + assembly_seconds
	for row in rows:
		_row_finish_times.append(_piece_assembly_start((row + 1) * columns - 1) + assembly_seconds)
	_material = _make_material(art, restored_frame, size_meters)
	_mesh_instance = MeshInstance3D.new()
	_mesh_instance.mesh = _build_mesh(size_meters)
	_mesh_instance.material_override = _material
	_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Vertex animation cannot update CPU culling bounds. Include the entire flight envelope.
	var padding := lift_height_meters * MAX_LIFT_RATIO + spread_meters + DEPTH_SPREAD_METERS
	_mesh_instance.custom_aabb = _mesh_instance.mesh.get_aabb().grow(padding)
	add_child(_mesh_instance)
	sample(0.0)


func get_duration() -> float:
	return _duration


## The pieces without a building, for the loading screen to draw before the first repair.
func build_warmup_visual() -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	visual.mesh = _build_mesh(Vector2.ONE)
	var material := ShaderMaterial.new()
	material.shader = SHADER
	visual.material_override = material
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return visual


func sample(clock_seconds: float) -> void:
	if _material == null:
		return
	_material.set_shader_parameter(&"clock_seconds", clock_seconds)
	while (
		_last_assembled_row + 1 < _row_finish_times.size()
		and clock_seconds >= _row_finish_times[_last_assembled_row + 1]
	):
		_last_assembled_row += 1
		row_assembled.emit()


func clear() -> void:
	if is_instance_valid(_mesh_instance):
		remove_child(_mesh_instance)
		_mesh_instance.queue_free()
	_mesh_instance = null
	_material = null
	_piece_count = 0
	_duration = 0.0
	_row_finish_times.clear()
	_last_assembled_row = -1


func _assembly_start() -> float:
	return (_piece_count - 1) * lift_stagger_seconds + lift_seconds + float_seconds


func _piece_assembly_start(index: int) -> float:
	var row_index := floori(float(index) / float(columns))
	var delay := index * assembly_stagger_seconds + row_index * assembly_row_pause_seconds
	if index == _piece_count - 1:
		delay += final_piece_pause_seconds
	return _assembly_start() + delay


func _frame_region(art: Sprite3D, frame: int) -> Vector4:
	return Vector4(
		float(frame % art.hframes) / art.hframes,
		float(floori(float(frame) / art.hframes)) / art.vframes,
		1.0 / art.hframes,
		1.0 / art.vframes
	)


func _make_grid() -> PackedVector2Array:
	var random := RandomNumberGenerator.new()
	random.seed = GRID_SEED
	var grid := PackedVector2Array()
	for row in rows + 1:
		for column in columns + 1:
			var uv := Vector2(float(column) / columns, float(row) / rows)
			if column > 0 and column < columns:
				uv.x += random.randf_range(-GRID_JITTER_RATIO, GRID_JITTER_RATIO) / columns
			if row > 0 and row < rows:
				uv.y += random.randf_range(-GRID_JITTER_RATIO, GRID_JITTER_RATIO) / rows
			grid.append(uv)
	return grid


func _make_material(art: Sprite3D, restored_frame: int, size_meters: Vector2) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter(&"artwork", art.texture)
	material.set_shader_parameter(&"source_region", _frame_region(art, art.frame))
	material.set_shader_parameter(&"restored_region", _frame_region(art, restored_frame))
	material.set_shader_parameter(&"tint", art.modulate)
	material.set_shader_parameter(&"unshaded", not art.shaded)
	material.set_shader_parameter(&"sprite_size", size_meters)
	material.set_shader_parameter(&"lift_seconds", lift_seconds)
	material.set_shader_parameter(&"lift_stagger_seconds", lift_stagger_seconds)
	material.set_shader_parameter(&"assembly_seconds", assembly_seconds)
	material.set_shader_parameter(&"lift_height_meters", lift_height_meters)
	material.set_shader_parameter(&"spread_meters", spread_meters)
	return material


func _build_mesh(size_meters: Vector2) -> ArrayMesh:
	var grid := _make_grid()
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var seams := PackedVector2Array()
	var motion := PackedFloat32Array()
	var indices := PackedInt32Array()
	var piece_index := 0
	# Bottom row first, alternating direction; timing data stays identical for all four vertices.
	for row in range(rows - 1, -1, -1):
		for index in columns:
			var column := index if row % 2 == 0 else columns - 1 - index
			var corners := PackedVector2Array(
				[
					grid[row * (columns + 1) + column],
					grid[row * (columns + 1) + column + 1],
					grid[(row + 1) * (columns + 1) + column + 1],
					grid[(row + 1) * (columns + 1) + column],
				]
			)
			var center := (corners[0] + corners[1] + corners[2] + corners[3]) * 0.25
			var home := (center - Vector2.ONE * 0.5) * size_meters * Vector2(1.0, -1.0)
			var first_vertex := vertices.size()
			for uv: Vector2 in corners:
				vertices.append(
					Vector3((uv.x - 0.5) * size_meters.x, (0.5 - uv.y) * size_meters.y, 0)
				)
				motion.append_array(
					PackedFloat32Array(
						[home.x, home.y, float(piece_index), _piece_assembly_start(piece_index)]
					)
				)
			uvs.append_array(corners)
			seams.append_array(
				PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])
			)
			for offset: int in [0, 2, 1, 0, 3, 2]:
				indices.append(first_vertex + offset)
			piece_index += 1
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = seams
	arrays[Mesh.ARRAY_CUSTOM0] = motion
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(
		Mesh.PRIMITIVE_TRIANGLES,
		arrays,
		[],
		{},
		Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	)
	return mesh
