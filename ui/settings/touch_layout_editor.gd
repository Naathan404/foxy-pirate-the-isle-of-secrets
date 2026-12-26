extends CanvasLayer
## MOBA style editor for the touch controls: drag one to move it and tap it to resize or fade
## it alone, or change all of them while none is selected. Nothing is stored until Save.

signal closed

const MOBILE_LAYOUT := preload("res://gameplay/player/hud/mobile_layout.gd")
const MENU_TRANSLATIONS := preload("res://ui/localization/menu_translations.gd")
const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")
const THEME := preload("res://gameplay/inventory/menu/inventory_menu_theme.tres")
const PANEL_STYLE := preload("res://ui/shared/menu_chart_panel.tres")

## Above the pause and settings menus, below the scene loading screen.
const CANVAS_LAYER := 90
const DIM_COLOR := Color(0.03, 0.02, 0.04, 0.82)
const MARKER_COLOR := Color("#7fe0ff")
const MARKER_WIDTH_PIXELS := 3.0
const MARKER_GAP_PIXELS := 5.0
const MARKER_SEGMENTS := 48
const HIT_RADIUS_SCALE := 1.08
const PERCENT := 100.0
const STEP_PERCENT := 5.0
const PANEL_WIDTH_PIXELS := 540.0
const TITLE_FONT_SIZE := 30
const SLIDER_SIZE_PIXELS := Vector2(260.0, 40.0)
const CAPTION_WIDTH_PIXELS := 110.0
const READOUT_WIDTH_PIXELS := 70.0
const BUTTON_SIZE_PIXELS := Vector2(150.0, 52.0)

var _root: Control
var _area: Control
var _marker: Control
var _selected_label: Label
var _sliders: Dictionary[String, HSlider] = {}
var _readouts: Dictionary[String, Label] = {}
var _controls: Dictionary[StringName, Control] = {}
var _entries: Dictionary[StringName, Dictionary] = {}
var _selected := &""
var _dragged := &""
var _grab_offset := Vector2.ZERO

@onready var _preferences := get_node("/root/GameSettings")
@onready var _audio := get_node("/root/AudioManager")


func _ready() -> void:
	layer = CANVAS_LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.theme = THEME
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	MENU_TRANSLATIONS.apply_theme(_root)
	var dim := ColorRect.new()
	dim.color = DIM_COLOR
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(_on_background_input)
	_root.add_child(dim)
	_build_panel()
	_area = Control.new()
	_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_area)
	for id: StringName in MOBILE_LAYOUT.DEFAULTS:
		_entries[id] = MOBILE_LAYOUT.entry(_preferences, id)
		var control := MOBILE_LAYOUT.create(id)
		_controls[id] = control
		_area.add_child(control)
		if id in MOBILE_LAYOUT.CHARM_IDS:
			control.set("badge", str(MOBILE_LAYOUT.CHARM_IDS.find(id) + 1))
	_marker = Control.new()
	_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marker.draw.connect(_draw_marker)
	_area.add_child(_marker)
	get_viewport().size_changed.connect(_layout)
	_layout()
	_select(&"")


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
		return
	# Touches reach this screen as emulated mouse events, which also drive the sliders.
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			var id := _control_at(button.position)
			if id.is_empty():
				return
			_select(id)
			_dragged = id
			_grab_offset = _controls[id].get_global_rect().get_center() - button.position
		elif _dragged.is_empty():
			return
		else:
			_dragged = &""
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and not _dragged.is_empty():
		_move_dragged(event.position + _grab_offset)
		get_viewport().set_input_as_handled()


func _build_panel() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", PANEL_STYLE)
	panel.custom_minimum_size.x = PANEL_WIDTH_PIXELS
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.offset_top = MOBILE_LAYOUT.EDGE_MARGIN_PIXELS
	_root.add_child(panel)
	var margin := MarginContainer.new()
	for side: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, int(MOBILE_LAYOUT.EDGE_MARGIN_PIXELS))
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 8)
	margin.add_child(column)
	var title := _add_label(column, "MOBILE_LAYOUT_TITLE", &"BodyLabel")
	title.add_theme_font_size_override(&"font_size", TITLE_FONT_SIZE)
	var hint := _add_label(column, "MOBILE_LAYOUT_HINT", &"MutedLabel")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_selected_label = _add_label(column, "", &"BodyLabel")
	_add_slider(column, "scale", "MOBILE_LAYOUT_SIZE", MOBILE_LAYOUT.SCALE_RANGE)
	_add_slider(column, "opacity", "MOBILE_LAYOUT_OPACITY", MOBILE_LAYOUT.OPACITY_RANGE)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override(&"separation", 12)
	column.add_child(actions)
	_add_action(actions, "SETTINGS_DEFAULTS", &"CardButton", _reset)
	_add_action(actions, "MOBILE_LAYOUT_CANCEL", &"CardButton", _close)
	_add_action(actions, "MOBILE_LAYOUT_SAVE", &"ActionButton", _save)


func _add_label(parent: Control, text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label


func _add_slider(parent: Control, field: String, caption: String, limits: Vector2) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	parent.add_child(row)
	var label := _add_label(row, caption, &"BodyLabel")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.custom_minimum_size.x = CAPTION_WIDTH_PIXELS
	var slider := HSlider.new()
	slider.custom_minimum_size = SLIDER_SIZE_PIXELS
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.focus_mode = Control.FOCUS_NONE
	slider.min_value = limits.x * PERCENT
	slider.max_value = limits.y * PERCENT
	slider.step = STEP_PERCENT
	slider.value_changed.connect(_change_value.bind(field))
	row.add_child(slider)
	_sliders[field] = slider
	var readout := _add_label(row, "", &"BodyLabel")
	readout.custom_minimum_size.x = READOUT_WIDTH_PIXELS
	_readouts[field] = readout


func _add_action(parent: Control, text: String, variation: StringName, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = variation
	button.custom_minimum_size = BUTTON_SIZE_PIXELS
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	parent.add_child(button)


func _layout() -> void:
	var bounds := MOBILE_LAYOUT.safe_bounds(self, _is_preview())
	_area.position = bounds.position
	_area.size = bounds.size
	_marker.size = bounds.size
	for id: StringName in _controls:
		MOBILE_LAYOUT.apply(_controls[id], id, _entries[id], _area.size)
	_marker.queue_redraw()


func _is_preview() -> bool:
	return TOUCH_UI.PREVIEW_ARGUMENT in OS.get_cmdline_user_args()


func _control_at(point: Vector2) -> StringName:
	var best := &""
	var best_distance := INF
	for id: StringName in _controls:
		var rect := _controls[id].get_global_rect()
		var distance := point.distance_to(rect.get_center())
		if distance <= rect.size.x * 0.5 * HIT_RADIUS_SCALE and distance < best_distance:
			best = id
			best_distance = distance
	return best


func _move_dragged(point: Vector2) -> void:
	var anchor: Vector2 = MOBILE_LAYOUT.DEFAULTS[_dragged][0]
	var half := _controls[_dragged].size * 0.5
	var center := (point - _area.position).clamp(half, _area.size - half)
	_entries[_dragged].center = center - anchor * _area.size
	MOBILE_LAYOUT.apply(_controls[_dragged], _dragged, _entries[_dragged], _area.size)
	_marker.queue_redraw()


func _select(id: StringName) -> void:
	_selected = id
	var title: String = tr("MOBILE_LAYOUT_ALL")
	if not id.is_empty():
		var control_name := tr(MOBILE_LAYOUT.NAMES[id])
		title = control_name.left(1).to_upper() + control_name.substr(1)
	_selected_label.text = title
	# With nothing selected the sliders speak for every control; show the attack button's.
	var shown: Dictionary = _entries[id if not id.is_empty() else MOBILE_LAYOUT.ATTACK]
	for field: String in _sliders:
		_sliders[field].set_value_no_signal(shown[field] * PERCENT)
		_readouts[field].text = "%d%%" % roundi(_sliders[field].value)
	_marker.queue_redraw()


func _change_value(percent: float, field: String) -> void:
	_readouts[field].text = "%d%%" % roundi(percent)
	for id: StringName in _controls:
		if _selected.is_empty() or id == _selected:
			_entries[id][field] = percent / PERCENT
			MOBILE_LAYOUT.apply(_controls[id], id, _entries[id], _area.size)
	_marker.queue_redraw()


func _draw_marker() -> void:
	if _selected.is_empty():
		return
	var control := _controls[_selected]
	_marker.draw_arc(
		control.position + control.size * 0.5,
		control.size.x * 0.5 + MARKER_GAP_PIXELS,
		0.0,
		TAU,
		MARKER_SEGMENTS,
		MARKER_COLOR,
		MARKER_WIDTH_PIXELS,
		true
	)


func _on_background_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		_select(&"")


func _reset() -> void:
	for id: StringName in _entries:
		_entries[id] = MOBILE_LAYOUT.default_entry(id)
	_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
	_layout()
	_select(_selected)


func _save() -> void:
	var changed: Dictionary[StringName, Dictionary] = {}
	for id: StringName in _entries:
		if _entries[id] != MOBILE_LAYOUT.default_entry(id):
			changed[id] = _entries[id]
	_preferences.touch_layout = changed
	_preferences.save_preferences()
	_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
	_finish()


func _close() -> void:
	_audio.play_menu_cue(_audio.MenuCue.BACK)
	_finish()


func _finish() -> void:
	closed.emit()
	queue_free()
