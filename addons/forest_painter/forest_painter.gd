@tool
extends EditorPlugin
## Freehand mask authoring; each drag is a single scene undo action.

const PAINT_LAYER := preload("res://world/biomes/misty_swamp/objects/forest_paint_layer.gd")
const LAYER_NAME := "ForestPaint"
const DEFAULT_RADIUS_METERS := 2.0
const MIN_RADIUS_METERS := 0.5
const MAX_RADIUS_METERS := 10.0
const BRUSH_SEGMENTS := 48
const BRUSH_COLOR := Color(0.3, 1.0, 0.45)
const ERASER_COLOR := Color(1.0, 0.45, 0.3)
const STROKE_STEP_RATIO := 0.25

var _dock: VBoxContainer
var _paint_button: CheckButton
var _erase_button: CheckButton
var _radius: SpinBox
var _status: Label
var _camera: Camera3D
var _hover_point := Vector3.ZERO
var _has_hover := false
var _shift_erase := false
var _stroke_layer: ForestPaintLayer
var _stroke_before := PackedVector2Array()
var _stroke_cells: Dictionary[Vector2i, bool] = {}
var _last_point := Vector2.ZERO


func _enter_tree() -> void:
	_build_dock()
	add_control_to_dock(DOCK_SLOT_RIGHT_UL, _dock)
	add_control_to_container(CONTAINER_SPATIAL_EDITOR_MENU, _paint_button)
	set_input_event_forwarding_always_enabled()
	set_force_draw_over_forwarding_enabled()
	scene_changed.connect(_on_scene_changed)
	_update_status()


func _exit_tree() -> void:
	_finish_stroke()
	remove_control_from_container(CONTAINER_SPATIAL_EDITOR_MENU, _paint_button)
	_paint_button.queue_free()
	remove_control_from_docks(_dock)
	_dock.queue_free()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			_finish_stroke()


func _handles(object: Object) -> bool:
	return object is Node3D


func _apply_changes() -> void:
	_finish_stroke()


func _forward_3d_gui_input(camera: Camera3D, event: InputEvent) -> int:
	if not _paint_button.button_pressed:
		return AFTER_GUI_INPUT_PASS
	var layer := _find_layer()
	if layer == null:
		return AFTER_GUI_INPUT_PASS
	_camera = camera
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_paint_button.button_pressed = false
		return AFTER_GUI_INPUT_STOP
	if event is not InputEventMouse:
		return AFTER_GUI_INPUT_PASS
	_shift_erase = event.shift_pressed
	var plane := Plane(Vector3.UP, layer.plane_height_meters)
	var inverse := layer.global_transform.affine_inverse()
	var ray_origin := inverse * camera.project_ray_origin(event.position)
	var ray_direction := inverse.basis * camera.project_ray_normal(event.position)
	var intersection: Variant = plane.intersects_ray(ray_origin, ray_direction.normalized())
	_has_hover = intersection != null
	if _has_hover:
		_has_hover = layer.paint_bounds.has_point(Vector2(intersection.x, intersection.z))
	if _has_hover:
		_hover_point = layer.to_global(intersection)
	update_overlays()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed:
			_finish_stroke()
			return AFTER_GUI_INPUT_STOP
		if event.alt_pressed or not _has_hover:
			return AFTER_GUI_INPUT_PASS
		_start_stroke(layer, Vector2(intersection.x, intersection.z))
		return AFTER_GUI_INPUT_STOP
	if event is InputEventMouseMotion and is_instance_valid(_stroke_layer):
		if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_finish_stroke()
		elif _has_hover and not event.alt_pressed:
			_paint_segment(Vector2(intersection.x, intersection.z))
		return AFTER_GUI_INPUT_STOP
	return AFTER_GUI_INPUT_PASS


func _forward_3d_force_draw_over_viewport(overlay: Control) -> void:
	if not _paint_button.button_pressed or not _has_hover or not is_instance_valid(_camera):
		return
	var layer := _find_layer()
	if layer == null:
		return
	var points := PackedVector2Array()
	var center := layer.to_local(_hover_point)
	for index in BRUSH_SEGMENTS + 1:
		var angle := TAU * index / BRUSH_SEGMENTS
		var offset := Vector3(cos(angle), 0.0, sin(angle)) * _radius.value
		var world_point := layer.to_global(center + offset)
		if _camera.is_position_behind(world_point):
			return
		points.append(_camera.unproject_position(world_point))
	var color := ERASER_COLOR if _is_erasing() else BRUSH_COLOR
	overlay.draw_polyline(points, color, 2.0, true)


func _build_dock() -> void:
	_dock = VBoxContainer.new()
	_dock.name = "Forest Paint"
	var title := Label.new()
	title.text = "Vẽ vùng rừng"
	_dock.add_child(title)
	var create_button := Button.new()
	create_button.text = "Tạo / chọn vùng vẽ"
	create_button.pressed.connect(_select_layer)
	_dock.add_child(create_button)
	_paint_button = CheckButton.new()
	_paint_button.text = "Vẽ rừng"
	_paint_button.toggled.connect(_on_paint_toggled)
	_erase_button = CheckButton.new()
	_erase_button.text = "Tẩy (hoặc giữ Shift)"
	_dock.add_child(_erase_button)
	var radius_label := Label.new()
	radius_label.text = "Bán kính cọ (m)"
	_dock.add_child(radius_label)
	_radius = SpinBox.new()
	_radius.min_value = MIN_RADIUS_METERS
	_radius.max_value = MAX_RADIUS_METERS
	_radius.step = MIN_RADIUS_METERS
	_radius.value = DEFAULT_RADIUS_METERS
	_dock.add_child(_radius)
	var preview_button := Button.new()
	preview_button.text = "Ẩn / hiện vùng xanh"
	preview_button.pressed.connect(_toggle_preview)
	_dock.add_child(preview_button)
	var help := Label.new()
	help.text = (
		"Kéo chuột trái: tô\nShift + kéo: tẩy\nCtrl+Z: hoàn tác nét\n"
		+ "Esc: tắt cọ\nCtrl+S: lưu cùng scene"
	)
	_dock.add_child(help)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dock.add_child(_status)


func _find_layer() -> ForestPaintLayer:
	var scene := EditorInterface.get_edited_scene_root()
	if scene == null:
		return null
	return scene.get_node_or_null(NodePath(LAYER_NAME)) as ForestPaintLayer


func _select_layer() -> void:
	_finish_stroke()
	var scene := EditorInterface.get_edited_scene_root()
	if scene is not Node3D:
		_status.text = "Hãy mở một scene phòng 3D."
		return
	var layer := _find_layer()
	if layer == null:
		if scene.has_node(NodePath(LAYER_NAME)):
			_status.text = "Tên ForestPaint đã được một node khác sử dụng."
			return
		layer = PAINT_LAYER.new()
		layer.name = LAYER_NAME
		var history := get_undo_redo()
		history.create_action("Tạo vùng vẽ rừng", UndoRedo.MERGE_DISABLE, scene)
		history.add_do_method(scene, "add_child", layer)
		history.add_do_property(layer, "owner", scene)
		history.add_undo_method(scene, "remove_child", layer)
		history.add_do_reference(layer)
		history.commit_action()
	EditorInterface.get_selection().clear()
	EditorInterface.get_selection().add_node(layer)
	EditorInterface.edit_node(layer)
	_update_status()


func _start_stroke(layer: ForestPaintLayer, point: Vector2) -> void:
	_finish_stroke()
	_stroke_layer = layer
	_stroke_before = layer.painted_cells.duplicate()
	_stroke_cells.clear()
	for cell in _stroke_before:
		_stroke_cells[Vector2i(cell)] = true
	_last_point = point
	_paint_segment(point)


func _paint_segment(point: Vector2) -> void:
	var step_meters := PAINT_LAYER.CELL_SIZE_METERS * STROKE_STEP_RATIO
	var steps := maxi(1, ceili(_last_point.distance_to(point) / step_meters))
	for index in steps + 1:
		_stamp(_last_point.lerp(point, float(index) / steps))
	_last_point = point
	var cells := PackedVector2Array()
	for cell: Vector2i in _stroke_cells:
		cells.append(Vector2(cell))
	_stroke_layer.painted_cells = cells
	_update_status()


func _stamp(point: Vector2) -> void:
	var cell_size: float = PAINT_LAYER.CELL_SIZE_METERS
	var radius_squared := _radius.value * _radius.value
	var first := Vector2i(((point - Vector2.ONE * _radius.value) / cell_size).floor())
	var last := Vector2i(((point + Vector2.ONE * _radius.value) / cell_size).ceil())
	for x in range(first.x, last.x + 1):
		for z in range(first.y, last.y + 1):
			var cell := Vector2i(x, z)
			var center := (Vector2(cell) + Vector2.ONE * 0.5) * cell_size
			if not _stroke_layer.paint_bounds.has_point(center):
				continue
			if center.distance_squared_to(point) > radius_squared:
				continue
			if _is_erasing():
				_stroke_cells.erase(cell)
			else:
				_stroke_cells[cell] = true


func _finish_stroke() -> void:
	if is_instance_valid(_stroke_layer) and _stroke_layer.painted_cells != _stroke_before:
		var history := get_undo_redo()
		history.create_action("Vẽ vùng rừng", UndoRedo.MERGE_DISABLE, _stroke_layer)
		history.add_do_property(_stroke_layer, "painted_cells", _stroke_layer.painted_cells)
		history.add_undo_property(_stroke_layer, "painted_cells", _stroke_before)
		history.commit_action(false)
	_stroke_layer = null
	_stroke_cells.clear()
	_stroke_before = PackedVector2Array()


func _is_erasing() -> bool:
	return _erase_button.button_pressed or _shift_erase


func _on_paint_toggled(enabled: bool) -> void:
	_finish_stroke()
	_has_hover = false
	if enabled:
		_select_layer()
		var layer := _find_layer()
		if layer != null:
			layer.preview_enabled = true
		else:
			_paint_button.set_pressed_no_signal(false)
	update_overlays()


func _toggle_preview() -> void:
	var layer := _find_layer()
	if layer != null:
		layer.preview_enabled = not layer.preview_enabled
		EditorInterface.mark_scene_as_unsaved()


func _on_scene_changed(_scene: Node) -> void:
	_finish_stroke()
	_paint_button.set_pressed_no_signal(false)
	_has_hover = false
	_update_status()
	update_overlays()


func _update_status() -> void:
	var layer := _find_layer()
	if layer == null:
		_status.text = "Chưa có vùng vẽ trong phòng này."
	else:
		var area := layer.painted_cells.size() * pow(PAINT_LAYER.CELL_SIZE_METERS, 2)
		_status.text = (
			"%d ô · %.1f m² vùng rừng\nTô xong lưu scene để fill cây."
			% [layer.painted_cells.size(), area]
		)
