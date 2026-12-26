class_name SettingsMenu
extends Control
## Shared settings overlay. The caller retains ownership of the main or paused menu.

signal closed

enum Page { GENERAL, AUDIO, GRAPHICS, CONTROLS }

const SETTINGS_SCRIPT := preload("res://core/autoload/game_settings.gd")
const INPUT_ICONS := preload("res://ui/shared/input_icons.gd")
const KEY_ICON_SIZE_PIXELS := 32
const REVEAL_SECONDS := 0.32
const PANEL_LIFT_PIXELS := 22.0
const ROW_HEIGHT_PIXELS := 44.0
const AUDIO_ROW_HEIGHT_PIXELS := 36.0
const CONTROL_WIDTH_PIXELS := 208.0
const SLIDER_WIDTH_PIXELS := 280.0
const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")
const LAYOUT_EDITOR := preload("res://ui/settings/touch_layout_editor.gd")
const CAPTURING_TEXT := "SETTINGS_CAPTURE"
const DEFAULT_INFO := "SETTINGS_BIND_INFO"
const DISPLAY_INFO := "SETTINGS_BROWSER"
const QUALITY_INFO := "SETTINGS_QUALITY_INFO"
const POP_SCALE := 0.97

var _page := Page.GENERAL
var _capture_action := &""
var _binding_buttons: Dictionary[StringName, Button] = {}
var _dragging_volume := false
var _reveal: Tween

@onready var _preferences: SETTINGS_SCRIPT = get_node("/root/GameSettings")
@onready var _audio := get_node("/root/AudioManager")
@onready var _tabs: Array[Button] = [%General, %Audio, %Graphics, %Controls]
@onready var _paper: Control = %Paper
@onready var _scroll: ScrollContainer = %Scroll
@onready var _rows: VBoxContainer = %Rows
@onready var _status: Label = %Status
@onready var _back: Button = %Back
@onready var _defaults: Button = %Defaults
@onready var _ink: TextureRect = %Ink
@onready var _heading: Label = %Heading
@onready var _effects: Control = %Effects


func _ready() -> void:
	SETTINGS_SCRIPT.MENU_TRANSLATIONS.apply_theme(self)
	for index in _tabs.size():
		var tab := _tabs[index]
		_decorate_button(tab)
		tab.pressed.connect(_show_page.bind(index))
	_decorate_button(_back)
	_decorate_button(_defaults)
	_back.pressed.connect(close)
	_defaults.pressed.connect(_reset_page)
	hide()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _capture_action != &"":
		_cancel_capture()
	elif what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		SETTINGS_SCRIPT.MENU_TRANSLATIONS.apply_theme(self)
		if visible:
			_refresh_language.call_deferred()


func _refresh_language() -> void:
	if not visible:
		return
	_show_page(_page)
	_tabs[_page].grab_focus()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		if _capture_action != &"":
			_cancel_capture()
		else:
			close()
	elif _capture_action != &"" and (event is InputEventKey or event is InputEventMouseButton):
		get_viewport().set_input_as_handled()
		_capture(event)


func open() -> void:
	show()
	_show_page(Page.GENERAL)
	_save_preferences()
	_tabs[Page.GENERAL].grab_focus()
	_paper.pivot_offset = _paper.size * Vector2(0.5, 0.0)
	_paper.scale = Vector2.ONE * POP_SCALE
	_paper.offset_transform_position.y = PANEL_LIFT_PIXELS
	_paper.modulate.a = 0.0
	_set_ink(0.0)
	_reveal = create_tween().set_parallel().set_ignore_time_scale(true)
	_reveal.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_reveal.tween_method(_set_ink, 0.0, 1.0, REVEAL_SECONDS)
	_reveal.tween_property(_paper, "offset_transform_position:y", 0.0, REVEAL_SECONDS)
	_reveal.tween_property(_paper, "scale", Vector2.ONE, REVEAL_SECONDS)
	_reveal.tween_property(_paper, "modulate:a", 1.0, REVEAL_SECONDS)
	_reveal.chain().tween_callback(InventoryMenuFx.burst.bind(_heading, _effects))


func close() -> void:
	if not visible:
		return
	_dragging_volume = false
	_save_preferences()
	if _reveal != null:
		_reveal.kill()
	_capture_action = &""
	_audio.play_menu_cue(_audio.MenuCue.BACK)
	hide()
	closed.emit()


func _show_page(page: Page) -> void:
	var volume_drag_interrupted := _dragging_volume
	_dragging_volume = false
	_page = page
	if page == Page.AUDIO:
		_rows.add_theme_constant_override("separation", 0)
	else:
		_rows.remove_theme_constant_override("separation")
	_capture_action = &""
	_binding_buttons.clear()
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	for index in _tabs.size():
		_tabs[index].set_pressed_no_signal(index == page)
	_status.text = ""
	match page:
		Page.GENERAL:
			_add_language()
			_add_options(
				"SETTINGS_SHOW_FPS",
				["SETTINGS_OFF", "SETTINGS_ON"],
				int(_preferences.show_fps),
				func(index: int) -> void: _preferences.show_fps = index == 1
			)
			_add_cursor_size()
			_add_camera_shake()
		Page.AUDIO:
			for bus in SETTINGS_SCRIPT.BUSES:
				_add_volume(bus)
			_add_options(
				"SETTINGS_CHARM_READY_SOUND",
				["SETTINGS_OFF", "SETTINGS_ON"],
				int(_preferences.charm_ready_sound),
				func(index: int) -> void: _preferences.charm_ready_sound = index == 1
			)
		Page.GRAPHICS:
			_add_graphics()
		Page.CONTROLS:
			_add_controls()
	_scroll.set_deferred("scroll_vertical", 0)
	if volume_drag_interrupted:
		_save_preferences()


func _add_language() -> void:
	_add_options(
		"SETTINGS_LANGUAGE",
		["English", "Tiếng Việt"],
		SETTINGS_SCRIPT.MENU_TRANSLATIONS.LOCALES.find(_preferences.get_locale()),
		func(index: int) -> void:
			_preferences.set_locale(SETTINGS_SCRIPT.MENU_TRANSLATIONS.LOCALES[index])
	)
	_status.text = "SETTINGS_PILOT"


func _add_cursor_size() -> void:
	var choices: Array[String] = []
	for percent in SETTINGS_SCRIPT.CURSOR_SIZE_PERCENTAGES:
		choices.append(
			(
				"SETTINGS_CURSOR_SIZE_DEFAULT"
				if percent == SETTINGS_SCRIPT.DEFAULT_CURSOR_SIZE_PERCENT
				else "%d%%" % percent
			)
		)
	_add_options(
		"SETTINGS_CURSOR_SIZE",
		choices,
		SETTINGS_SCRIPT.CURSOR_SIZE_PERCENTAGES.find(_preferences.cursor_size_percent),
		func(index: int) -> void:
			_preferences.cursor_size_percent = SETTINGS_SCRIPT.CURSOR_SIZE_PERCENTAGES[index]
	)


func _add_camera_shake() -> void:
	var choices: Array[String] = []
	for percent in SETTINGS_SCRIPT.SHAKE_PERCENTAGES:
		choices.append("SETTINGS_OFF" if percent == 0 else "%d%%" % percent)
	_add_options(
		"SETTINGS_SHAKE",
		choices,
		SETTINGS_SCRIPT.SHAKE_PERCENTAGES.find(_preferences.camera_shake_percent),
		func(index: int) -> void:
			_preferences.camera_shake_percent = SETTINGS_SCRIPT.SHAKE_PERCENTAGES[index]
	)


func _add_volume(bus: StringName) -> void:
	var row := _make_row("SETTINGS_BUS_" + String(bus).to_upper())
	var slider := HSlider.new()
	slider.custom_minimum_size.x = SLIDER_WIDTH_PIXELS
	slider.max_value = SETTINGS_SCRIPT.MAX_VOLUME_PERCENT
	slider.step = 1.0
	slider.value = _preferences.get_volume(bus)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	var readout := Label.new()
	readout.theme_type_variation = &"BodyLabel"
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	readout.custom_minimum_size.x = 64.0
	readout.text = "%d%%" % slider.value
	row.add_child(readout)
	slider.drag_started.connect(_begin_volume_drag)
	slider.drag_ended.connect(_end_volume_drag)
	slider.value_changed.connect(_change_volume.bind(bus, readout))


func _add_graphics() -> void:
	var web := OS.has_feature("web")
	_add_options(
		"SETTINGS_QUALITY",
		["SETTINGS_QUALITY_HIGH", "SETTINGS_QUALITY_MEDIUM", "SETTINGS_QUALITY_LOW"],
		_preferences.get_quality(),
		func(index: int) -> void: _preferences.set_quality(index as SETTINGS_SCRIPT.Quality)
	)
	_add_options(
		"SETTINGS_WINDOW",
		["SETTINGS_WINDOWED", "SETTINGS_FULLSCREEN"],
		int(_preferences.get_fullscreen()),
		func(index: int) -> void: _preferences.set_fullscreen(index == 1),
		web
	)
	_add_options(
		"SETTINGS_VSYNC",
		["SETTINGS_OFF", "SETTINGS_ON"],
		int(_preferences.get_vsync()),
		func(index: int) -> void: _preferences.set_vsync(index == 1),
		web
	)
	var limits: Array[String] = []
	for limit in SETTINGS_SCRIPT.FRAME_LIMITS:
		limits.append("SETTINGS_UNLIMITED" if limit == 0 else "%d FPS" % limit)
	_add_options(
		"SETTINGS_FRAME_LIMIT",
		limits,
		SETTINGS_SCRIPT.FRAME_LIMITS.find(_preferences.get_frame_limit()),
		_set_frame_limit
	)
	_add_options(
		"SETTINGS_MSAA",
		["SETTINGS_OFF", "MSAA 2×", "MSAA 4×", "MSAA 8×"],
		_preferences.get_msaa(),
		_preferences.set_msaa
	)
	_status.text = tr(DISPLAY_INFO if web else QUALITY_INFO)


func _add_options(
	title: String, choices: Array[String], selected: int, apply: Callable, disabled := false
) -> void:
	var row := _make_row(title)
	var options := OptionButton.new()
	options.custom_minimum_size.x = CONTROL_WIDTH_PIXELS
	for style in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		options.add_theme_stylebox_override(style, get_theme_stylebox(style, &"CardButton"))
	for choice in choices:
		options.add_item(tr(choice))
	options.select(selected)
	options.disabled = disabled
	options.item_selected.connect(_change_option.bind(apply))
	row.add_child(options)
	_audio.bind_menu_focus(options)


## The switch, then the settings that belong to whichever controls are on screen.
func _add_controls() -> void:
	_add_options(
		"SETTINGS_SCHEME",
		["SETTINGS_SCHEME_PC", "SETTINGS_SCHEME_MOBILE"],
		int(_preferences.touch_controls),
		_set_touch_controls
	)
	if TOUCH_UI.enabled():
		_add_touch_layout()
		_status.text = tr(TOUCH_UI.key(DEFAULT_INFO))
	else:
		_status.text = tr(DEFAULT_INFO)
		for action: StringName in SETTINGS_SCRIPT.ACTIONS:
			_add_binding(action)
	if TOUCH_UI.is_preview():
		var preview := "SETTINGS_PREVIEW_PC" if TOUCH_UI.is_native() else "SETTINGS_PREVIEW_MOBILE"
		_status.text = tr(preview)


func _set_touch_controls(index: int) -> void:
	_preferences.touch_controls = index == 1
	# The page is rebuilt after the option list has finished sending its signal.
	_show_page.call_deferred(Page.CONTROLS)


## Phones have no keys to rebind; they arrange the on-screen buttons instead.
func _add_touch_layout() -> void:
	var row := _make_row("MOBILE_LAYOUT_ROW")
	var button := Button.new()
	button.custom_minimum_size.x = CONTROL_WIDTH_PIXELS
	button.theme_type_variation = &"CardButton"
	button.text = tr("MOBILE_LAYOUT_OPEN")
	button.pressed.connect(func() -> void: add_child(LAYOUT_EDITOR.new()))
	row.add_child(button)
	_audio.bind_menu_focus(button)


func _add_binding(action: StringName) -> void:
	var row := _make_row("SETTINGS_ACTION_" + String(action).to_upper())
	var button := Button.new()
	button.custom_minimum_size.x = CONTROL_WIDTH_PIXELS
	button.theme_type_variation = &"CardButton"
	_present_binding(button, action)
	button.pressed.connect(_begin_capture.bind(action))
	row.add_child(button)
	_binding_buttons[action] = button
	_audio.bind_menu_focus(button)


func _present_binding(button: Button, action: StringName) -> void:
	var key := InventoryMenuFormat.key_name(action)
	button.icon = INPUT_ICONS.binding_image(key)
	button.text = key if button.icon == null else ""
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", KEY_ICON_SIZE_PIXELS)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _make_row(title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = (
		AUDIO_ROW_HEIGHT_PIXELS if _page == Page.AUDIO else ROW_HEIGHT_PIXELS
	)
	row.add_theme_constant_override("separation", 12)
	_rows.add_child(row)
	var label := Label.new()
	label.text = tr(title)
	label.theme_type_variation = &"BodyLabel"
	label.add_theme_font_size_override("font_size", 24)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	return row


func _decorate_button(button: Button) -> void:
	InventoryHoverFeedback.attach(button)
	_audio.bind_menu_focus(button)


func _begin_volume_drag() -> void:
	_dragging_volume = true


func _end_volume_drag(_changed: bool) -> void:
	_dragging_volume = false
	_save_preferences()


func _change_volume(value: float, bus: StringName, readout: Label) -> void:
	_preferences.set_volume(bus, roundi(value))
	readout.text = "%d%%" % value
	if not _dragging_volume:
		_save_preferences()


func _change_option(index: int, apply: Callable) -> void:
	apply.call(index)
	_save_preferences()


func _set_frame_limit(index: int) -> void:
	_preferences.set_frame_limit(SETTINGS_SCRIPT.FRAME_LIMITS[index])


func _begin_capture(action: StringName) -> void:
	_capture_action = action
	_binding_buttons[action].icon = null
	_binding_buttons[action].text = tr("SETTINGS_LISTENING")
	_status.text = tr(CAPTURING_TEXT)


func _cancel_capture() -> void:
	_present_binding(_binding_buttons[_capture_action], _capture_action)
	_capture_action = &""
	_status.text = tr(DEFAULT_INFO)


func _capture(event: InputEvent) -> void:
	var issue := _preferences.rebind(_capture_action, event)
	if not issue.is_empty():
		_status.text = tr("SETTINGS_CANCEL_CAPTURE") % issue
		_audio.play_menu_cue(_audio.MenuCue.ERROR)
		return
	var button := _binding_buttons[_capture_action]
	_cancel_capture()
	if _save_preferences():
		_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
		InventoryMenuFx.burst(button, _effects)


func _reset_page() -> void:
	match _page:
		Page.GENERAL:
			_preferences.set_locale(SETTINGS_SCRIPT.DEFAULT_LOCALE)
			_preferences.show_fps = SETTINGS_SCRIPT.DEFAULT_SHOW_FPS
			_preferences.camera_shake_percent = SETTINGS_SCRIPT.DEFAULT_SHAKE_PERCENT
			_preferences.cursor_size_percent = SETTINGS_SCRIPT.DEFAULT_CURSOR_SIZE_PERCENT
		Page.AUDIO:
			_preferences.reset_audio()
		Page.GRAPHICS:
			_preferences.reset_graphics()
		Page.CONTROLS:
			if TOUCH_UI.enabled():
				_preferences.touch_layout = {}
			else:
				_preferences.reset_bindings()
	_show_page(_page)
	if _save_preferences():
		_status.text = "SETTINGS_RESTORED"
		_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
		InventoryMenuFx.burst(_defaults, _effects)


func _save_preferences() -> bool:
	var error := _preferences.save_preferences()
	if error == OK:
		return true
	_status.text = tr("SETTINGS_SAVE_ERROR") % error_string(error)
	_audio.play_menu_cue(_audio.MenuCue.ERROR)
	return false


func _set_ink(progress: float) -> void:
	(_ink.material as ShaderMaterial).set_shader_parameter(&"progress", progress)
