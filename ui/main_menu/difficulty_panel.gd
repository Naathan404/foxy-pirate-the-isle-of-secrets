class_name DifficultyPanel
extends Control
## Local selection only: backing out never touches the session or any save file.

signal confirmed(id: StringName)
signal back_requested

const EMBLEM := preload("res://ui/shared/difficulty_emblem.gd")
const MENU_TRANSLATIONS := preload("res://ui/localization/menu_translations.gd")
const PANEL_STYLE := preload("res://ui/shared/menu_chart_panel.tres")
const COLUMN_WIDTH := 660.0
const PANEL_MARGIN := 28
const CONTENT_GAP := 12
const OPTION_HEIGHT := 116.0
const EMBLEM_SIZE := Vector2(72.0, 72.0)
const TITLE_SIZE := 36
const NAME_SIZE := 28
const BODY_SIZE := 22

var start_button: Button
var _selected: StringName = DifficultyCatalog.DEFAULT_ID
var _options: Array[Button] = []
var _back_button: Button
var _locked := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	MENU_TRANSLATIONS.apply_theme(self)
	hide()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		MENU_TRANSLATIONS.apply_theme(self)


func _unhandled_input(event: InputEvent) -> void:
	if visible and not _locked and event.is_action_pressed(&"ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		back_requested.emit()


func open() -> void:
	_selected = DifficultyCatalog.DEFAULT_ID
	set_locked(false)
	show()
	_choose(_selected)
	_options[DifficultyCatalog.IDS.find(_selected)].grab_focus()


func set_locked(locked: bool) -> void:
	_locked = locked
	for button: Button in _options + [start_button, _back_button]:
		button.disabled = locked


func _build() -> void:
	var veil := ColorRect.new()
	veil.color = Color(0.025, 0.035, 0.05, 0.94)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(veil)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = COLUMN_WIDTH + PANEL_MARGIN * 2
	panel.add_theme_stylebox_override("panel", PANEL_STYLE)
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, PANEL_MARGIN)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", CONTENT_GAP)
	margin.add_child(column)
	var title := _label("DIFFICULTY_TITLE", TITLE_SIZE, &"NameLabel")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	for id: StringName in DifficultyCatalog.IDS:
		_add_option(column, id)
	var warning := _label("DIFFICULTY_LOCK_WARNING", BODY_SIZE)
	warning.custom_minimum_size.x = COLUMN_WIDTH
	warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(warning)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", CONTENT_GAP)
	column.add_child(actions)
	_back_button = _action("MENU_BACK", actions)
	_back_button.pressed.connect(back_requested.emit)
	start_button = _action("MENU_START", actions)
	start_button.pressed.connect(_confirm)
	for index in _options.size():
		var previous := _options[maxi(0, index - 1)]
		var next: Button = _options[index + 1] if index + 1 < _options.size() else start_button
		_options[index].focus_neighbor_top = _options[index].get_path_to(previous)
		_options[index].focus_neighbor_bottom = _options[index].get_path_to(next)
	start_button.focus_neighbor_top = start_button.get_path_to(_options.back())
	_back_button.focus_neighbor_top = _back_button.get_path_to(_options.back())


func _add_option(column: VBoxContainer, id: StringName) -> void:
	var profile := DifficultyCatalog.get_profile(id)
	var button := Button.new()
	button.name = String(id).capitalize()
	button.custom_minimum_size = Vector2(0.0, OPTION_HEIGHT)
	button.toggle_mode = true
	button.theme_type_variation = &"CardButton"
	var selected_style := StyleBoxFlat.new()
	selected_style.bg_color = Color(0.19, 0.095, 0.11)
	selected_style.border_color = Color(0.99, 0.78, 0.47)
	selected_style.set_border_width_all(2)
	selected_style.set_corner_radius_all(8)
	button.add_theme_stylebox_override("pressed", selected_style)
	column.add_child(button)
	var content := HBoxContainer.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = CONTENT_GAP
	content.offset_right = -CONTENT_GAP
	content.add_theme_constant_override("separation", CONTENT_GAP)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(content)
	var emblem := EMBLEM.new()
	emblem.custom_minimum_size = EMBLEM_SIZE
	emblem.difficulty_id = id
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(emblem)
	var copy := VBoxContainer.new()
	copy.alignment = BoxContainer.ALIGNMENT_CENTER
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(copy)
	copy.add_child(_label(profile.name_key, NAME_SIZE, &"NameLabel"))
	var description := _label(profile.description_key, BODY_SIZE)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.add_child(description)
	_options.append(button)
	button.pressed.connect(_choose.bind(id))
	get_node("/root/AudioManager").bind_menu_focus(button)


func _choose(id: StringName) -> void:
	_selected = id
	for index in _options.size():
		_options[index].set_pressed_no_signal(DifficultyCatalog.IDS[index] == id)


func _confirm() -> void:
	if not _locked:
		confirmed.emit(_selected)


func _label(key: StringName, font_size: int, variation: StringName = &"BodyLabel") -> Label:
	var label := Label.new()
	label.text = key
	label.theme_type_variation = variation
	label.add_theme_font_size_override("font_size", font_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _action(key: StringName, parent: Control) -> Button:
	var button := Button.new()
	button.text = key
	button.custom_minimum_size = Vector2(220.0, 54.0)
	button.theme_type_variation = &"ActionButton"
	parent.add_child(button)
	get_node("/root/AudioManager").bind_menu_focus(button)
	return button
