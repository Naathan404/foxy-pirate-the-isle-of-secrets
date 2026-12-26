extends Node
## Global hardware pointer; cosmetic feedback never consumes gameplay or GUI input.

enum Style { NORMAL, UI, FRIENDLY, ENEMY, BLOCKED, DRAG }

const EFFECTS := preload("res://ui/cursor/cursor_feedback.gd")
const BASE_SIZE_PIXELS := Vector2i(32, 40)
const PERCENT_DIVISOR := 100.0
const TEXTURES: Array[Texture2D] = [
	preload("res://assets/ui/cursor/normal.svg"),
	preload("res://assets/ui/cursor/ui.svg"),
	preload("res://assets/ui/cursor/friendly.svg"),
	preload("res://assets/ui/cursor/enemy.svg"),
	preload("res://assets/ui/cursor/blocked.svg"),
	preload("res://assets/ui/cursor/drag.svg"),
]
const HOTSPOT := Vector2(3, 3)
const CURSOR_SHAPE_COUNT := 17
const RAY_LENGTH_UNITS := 500.0
const PICK_MASK := CombatLayers.WORLD | CombatLayers.ENEMY_BODY | CombatLayers.ENEMY_HURTBOX
const STYLE_COLORS: Array[Color] = [
	# Inventory theme: BodyLabel, HeadingLabel and MutedLabel colors.
	Color(0.96, 0.89, 0.77),
	Color(0.96, 0.89, 0.77),
	Color(0.96, 0.89, 0.77),
	Color(0.85, 0.27, 0.29),
	Color(0.77, 0.61, 0.53),
	Color(0.85, 0.27, 0.29),
]

## The style each native shape was last given. Only the shape on screen is kept up to date: the
## system builds a new cursor for each one, and the style changes whenever the pointer passes over
## an enemy or a button.
var _shape_styles: Array[Style] = []
var _world_style: Style = Style.NORMAL
var _feedback := EFFECTS.new()
var _focused := true
## Images, because the engine reads a texture back from the graphics card at every change.
var _scaled_images: Array[Image] = []
var _scaled_hotspot := HOTSPOT


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var canvas := CanvasLayer.new()
	canvas.layer = 128
	canvas.name = "CursorFeedback"
	add_child(canvas)
	canvas.add_child(_feedback)
	_shape_styles.resize(CURSOR_SHAPE_COUNT)
	_shape_styles.fill(Style.NORMAL)
	var preferences := get_node("/root/GameSettings")
	preferences.cursor_size_changed.connect(_resize_cursor)
	_resize_cursor(preferences.cursor_size_percent)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_focused = false
		if is_instance_valid(_feedback):
			_feedback.clear()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_focused = true


func _exit_tree() -> void:
	# Release native cursor image references before the engine shuts down.
	for shape in CURSOR_SHAPE_COUNT:
		Input.set_custom_mouse_cursor(null, shape)
	_scaled_images.clear()


func _input(event: InputEvent) -> void:
	if not _pointer_visible():
		return
	var button := event as InputEventMouseButton
	if (
		button != null
		and button.pressed
		and (
			button.button_index
			in [
				MOUSE_BUTTON_LEFT,
				MOUSE_BUTTON_RIGHT,
				MOUSE_BUTTON_MIDDLE,
			]
		)
	):
		_feedback.pulse(button.position, STYLE_COLORS[_resolve_style()])


func _process(_delta: float) -> void:
	_feedback.visible = _pointer_visible()
	if not _feedback.visible:
		_feedback.clear()
		return
	var style := _resolve_style()
	var held := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	held = held or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	held = held or Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE)
	_feedback.update_pointer(get_viewport().get_mouse_position(), held, style == Style.DRAG)
	_feedback.accent = STYLE_COLORS[style]
	_apply_style(style)


func _physics_process(_delta: float) -> void:
	_world_style = Style.NORMAL
	if not _pointer_visible() or get_tree().paused:
		return
	var viewport := get_viewport()
	if viewport.gui_get_hovered_control() != null:
		return
	var camera := viewport.get_camera_3d()
	if camera == null:
		return
	var mouse := viewport.get_mouse_position()
	var origin := camera.project_ray_origin(mouse)
	var end := origin + camera.project_ray_normal(mouse) * RAY_LENGTH_UNITS
	var query := PhysicsRayQueryParameters3D.create(origin, end, PICK_MASK)
	query.collide_with_areas = true
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	var target := hit.get("collider") as Node
	if target is HurtBox:
		target = (target as HurtBox).actor
	var interactions := get_tree().get_nodes_in_group(NpcInteractionArea.CURSOR_GROUP)
	while is_instance_valid(target):
		if target is EnemyBase:
			if not (target as EnemyBase).dead and (target as EnemyBase).is_visible_in_tree():
				_world_style = Style.ENEMY
			return
		if target is BossBase:
			if not (target as BossBase).dead and (target as BossBase).is_visible_in_tree():
				_world_style = Style.ENEMY
			return
		for area in interactions:
			if area.get_parent() == target and area.is_cursor_interaction_available():
				_world_style = Style.FRIENDLY
				return
		target = target.get_parent()
	# Campfires and other interaction-only objects have no body to raycast against.
	# Their compact footprint must be in front of the nearest world obstruction.
	var direction := camera.project_ray_normal(mouse)
	var nearest := RAY_LENGTH_UNITS
	if not hit.is_empty():
		nearest = origin.distance_to(hit["position"])
	for area: NpcInteractionArea in interactions:
		if not area.is_cursor_interaction_available():
			continue
		if not area.get_cursor_screen_rect(camera).has_point(mouse):
			continue
		var anchor := area.global_position + Vector3.UP * area.cursor_hover_size_units.y * 0.5
		var depth := (anchor - origin).dot(direction)
		if depth > 0.0 and depth < nearest:
			nearest = depth
			_world_style = Style.FRIENDLY


func _pointer_visible() -> bool:
	return (
		_focused
		and Input.mouse_mode in [Input.MOUSE_MODE_VISIBLE, Input.MOUSE_MODE_CONFINED]
		and get_viewport().get_visible_rect().has_point(get_viewport().get_mouse_position())
	)


func _resolve_style() -> Style:
	var viewport := get_viewport()
	if viewport.gui_is_dragging():
		return (
			Style.BLOCKED
			if Input.get_current_cursor_shape() == Input.CURSOR_FORBIDDEN
			else Style.DRAG
		)
	var control := viewport.gui_get_hovered_control()
	if control == null:
		return _world_style
	# Walk past decorative children to the button/slider that owns the interaction.
	while control != null:
		if control is BaseButton:
			return Style.BLOCKED if (control as BaseButton).disabled else Style.UI
		if control is Slider or control is ScrollBar or control is SpinBox:
			return Style.UI
		if control is LineEdit:
			return Style.UI if (control as LineEdit).editable else Style.NORMAL
		if control is TextEdit:
			return Style.UI if (control as TextEdit).editable else Style.NORMAL
		match control.mouse_default_cursor_shape:
			Control.CURSOR_DRAG, Control.CURSOR_CAN_DROP, Control.CURSOR_MOVE:
				return Style.DRAG
			Control.CURSOR_FORBIDDEN:
				return Style.BLOCKED
			Control.CURSOR_POINTING_HAND:
				return Style.UI
		control = control.get_parent_control()
	return Style.NORMAL


func _resize_cursor(percent: int) -> void:
	var size_scale := float(percent) / PERCENT_DIVISOR
	var pixel_size := Vector2i(Vector2(BASE_SIZE_PIXELS) * size_scale)
	_scaled_images.clear()
	# SVGs import at 300%; all selectable sizes are downsampled, never enlarged bitmaps.
	for texture in TEXTURES:
		var bitmap := texture.get_image()
		bitmap.resize(pixel_size.x, pixel_size.y, Image.INTERPOLATE_LANCZOS)
		_scaled_images.append(bitmap)
	_scaled_hotspot = (HOTSPOT * size_scale).round()
	_feedback.size_scale = size_scale
	# GUI controls choose their own native shape; every shape keeps the arrow silhouette.
	for shape in CURSOR_SHAPE_COUNT:
		_set_shape_style(shape, _shape_styles[shape])


func _apply_style(style: Style) -> void:
	var shape := Input.get_current_cursor_shape()
	if _shape_styles[shape] != style:
		_set_shape_style(shape, style)


func _set_shape_style(shape: int, style: Style) -> void:
	_shape_styles[shape] = style
	Input.set_custom_mouse_cursor(_scaled_images[style], shape, _scaled_hotspot)
