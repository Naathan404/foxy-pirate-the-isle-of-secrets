extends Node
## Device preferences apply at boot and live outside the adventure save slots.

signal bindings_changed
signal fps_visibility_changed(enabled: bool)
signal cursor_size_changed(percent: int)
signal touch_layout_changed

## Order matches the menu choices; the stored value is the index.
enum Quality { HIGH, MEDIUM, LOW }

const PATH := "user://game_settings.cfg"
const TEMP_PATH := "user://game_settings.cfg.tmp"
const MENU_TRANSLATIONS := preload("res://ui/localization/menu_translations.gd")
const GAME_LOCALIZATION := preload("res://ui/localization/game_localization.gd")
const DIALOGUE_TRANSLATIONS: Array[Translation] = [
	preload("res://dialog/localization/dialogue_en.tres"),
	preload("res://dialog/localization/dialogue_vi.tres"),
]
const GENERAL_SECTION := "general"
const LOCALE_KEY := "locale"
const SHOW_FPS_KEY := "show_fps"
const DEFAULT_SHOW_FPS := false
const SHAKE_KEY := "camera_shake_percent"
const SHAKE_PERCENTAGES: Array[int] = [0, 25, 50, 75, 100]
const DEFAULT_SHAKE_PERCENT := 100
const CURSOR_SIZE_KEY := "cursor_size_percent"
const CURSOR_SIZE_PERCENTAGES: Array[int] = [100, 125, 150, 175, 200, 225, 250, 275, 300]
const DEFAULT_CURSOR_SIZE_PERCENT := 150
const FPS_DISPLAY := preload("res://ui/settings/fps_display.gd")
const DEFAULT_LOCALE := "vi"
## Read by the Web loading page (tools/web/loading_shell.template.html) before the game exists.
const WEB_LOCALE_KEY := "foxy_pirate.locale"
const AUDIO_SECTION := "audio"
const CHARM_READY_SOUND_KEY := "charm_ready_sound"
const GRAPHICS_SECTION := "graphics"
const CONTROLS_SECTION := "controls"
const FULLSCREEN_KEY := "fullscreen"
const VSYNC_KEY := "vsync"
const FRAME_LIMIT_KEY := "frame_limit"
const MSAA_KEY := "msaa"
const QUALITY_KEY := "quality"
const TOUCH_LAYOUT_KEY := "touch_layout"
const TOUCH_CONTROLS_KEY := "touch_controls"
const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")
## No hardware reports this device, so a muted binding keeps its hint but never fires.
const MUTED_DEVICE := 127
const AMBIENCE_BUS := &"Ambience"
const BUSES: Array[StringName] = [&"Master", &"Music", &"SFX", &"UI", AMBIENCE_BUS]
const ACTIONS := {
	&"up": "Move up",
	&"left": "Move left",
	&"down": "Move down",
	&"right": "Move right",
	&"dash": "Dash",
	&"normal_attack": "Attack",
	&"secondary_attack": "Weapon skill",
	&"interact": "Interact",
	&"charm_slot_q": "Charm slot 1",
	&"charm_slot_e": "Charm slot 2",
	&"charm_slot_space": "Charm slot 3",
	&"potion": "Drink potion",
	&"swap_potion": "Quick potions",
	&"emote": "Emotes",
	&"inventory": "Inventory",
	&"open_world_map": "World map",
}
const MOUSE_BUTTONS: Array[MouseButton] = [
	MOUSE_BUTTON_LEFT,
	MOUSE_BUTTON_RIGHT,
	MOUSE_BUTTON_MIDDLE,
	MOUSE_BUTTON_XBUTTON1,
	MOUSE_BUTTON_XBUTTON2,
]
const SPACE_ACTIONS: Array[StringName] = [&"interact", &"charm_slot_space"]
const RESERVED_KEYS: Array[Key] = [
	KEY_ESCAPE,
	KEY_ENTER,
	KEY_KP_ENTER,
	KEY_UP,
	KEY_DOWN,
	KEY_LEFT,
	KEY_RIGHT,
	KEY_F1,
]
const FRAME_LIMITS: Array[int] = [0, 30, 60, 120, 144]
## Fraction of the window size the 3D scene is drawn at; UI stays at full size.
const QUALITY_RENDER_SCALES: Array[float] = [1.0, 0.75, 0.67]
## Shadow maps cost a second pass over the room, so only the top two levels keep them.
const QUALITY_SHADOWS: Array[bool] = [true, true, false]
const SHADOW_DEFAULT_META := &"quality_shadow_default"
const DEFAULT_VSYNC := true
const DEFAULT_FULLSCREEN := false
const DEFAULT_FRAME_LIMIT := 0
const DEFAULT_MSAA := Viewport.MSAA_DISABLED
const DEFAULT_QUALITY := Quality.HIGH
const MAX_VOLUME_PERCENT := 100
const DEFAULT_AMBIENCE_PERCENT := 40

var show_fps: bool:
	get:
		var enabled: Variant = _config.get_value(GENERAL_SECTION, SHOW_FPS_KEY, DEFAULT_SHOW_FPS)
		return enabled if enabled is bool else DEFAULT_SHOW_FPS
	set(value):
		if show_fps == value:
			return
		_store_preference(GENERAL_SECTION, SHOW_FPS_KEY, value)
		fps_visibility_changed.emit(value)

var camera_shake_percent: int:
	get:
		var percent := _read_int(GENERAL_SECTION, SHAKE_KEY, DEFAULT_SHAKE_PERCENT)
		return percent if percent in SHAKE_PERCENTAGES else DEFAULT_SHAKE_PERCENT
	set(percent):
		if percent in SHAKE_PERCENTAGES and percent != camera_shake_percent:
			_store_preference(GENERAL_SECTION, SHAKE_KEY, percent)

var camera_shake_scale: float:
	get:
		return float(camera_shake_percent) / DEFAULT_SHAKE_PERCENT

var cursor_size_percent: int:
	get:
		var percent := _read_int(GENERAL_SECTION, CURSOR_SIZE_KEY, DEFAULT_CURSOR_SIZE_PERCENT)
		return percent if percent in CURSOR_SIZE_PERCENTAGES else DEFAULT_CURSOR_SIZE_PERCENT
	set(percent):
		if percent not in CURSOR_SIZE_PERCENTAGES or cursor_size_percent == percent:
			return
		_store_preference(GENERAL_SECTION, CURSOR_SIZE_KEY, percent)
		cursor_size_changed.emit(percent)

var charm_ready_sound: bool:
	get:
		var enabled: Variant = _config.get_value(AUDIO_SECTION, CHARM_READY_SOUND_KEY, true)
		return enabled if enabled is bool else true
	set(value):
		_store_preference(AUDIO_SECTION, CHARM_READY_SOUND_KEY, value)

## The player's changes to the touch controls by id; a missing id keeps the default placement.
var touch_layout: Dictionary:
	get:
		var stored: Variant = _config.get_value(CONTROLS_SECTION, TOUCH_LAYOUT_KEY, {})
		return stored if stored is Dictionary else {}
	set(value):
		_store_preference(CONTROLS_SECTION, TOUCH_LAYOUT_KEY, value)
		touch_layout_changed.emit()

## Which controls are on screen. Choosing the other device's controls is a look-only preview.
var touch_controls: bool:
	get:
		return TOUCH_UI.enabled()
	set(value):
		if value == touch_controls:
			return
		_store_preference(GENERAL_SECTION, TOUCH_CONTROLS_KEY, value)
		TOUCH_UI.set_enabled(value)
		_apply_bindings()
		bindings_changed.emit()

var _config := ConfigFile.new()
var _default_bindings: Dictionary[StringName, Array] = {}
var _needs_save := false


func _ready() -> void:
	for action: StringName in ACTIONS:
		_default_bindings[action] = InputMap.action_get_events(action)
	var error := _config.load(PATH)
	if error != OK and error != ERR_FILE_NOT_FOUND:
		push_warning("Could not load game settings: %s." % error_string(error))
		_config.clear()
	MENU_TRANSLATIONS.register()
	GAME_LOCALIZATION.register()
	for translation in DIALOGUE_TRANSLATIONS:
		TranslationServer.add_translation(translation)
	GAME_LOCALIZATION.apply_fonts(get_locale())
	TranslationServer.set_locale(get_locale())
	_share_locale_with_web_page(get_locale())
	_apply_audio()
	_apply_graphics()
	var stored_touch: Variant = _config.get_value(GENERAL_SECTION, TOUCH_CONTROLS_KEY, false)
	if (
		_config.has_section_key(GENERAL_SECTION, TOUCH_CONTROLS_KEY)
		and stored_touch is bool
		and TOUCH_UI.PREVIEW_ARGUMENT not in OS.get_cmdline_user_args()
	):
		TOUCH_UI.set_enabled(stored_touch)
	_restore_saved_bindings()
	_apply_bindings()
	var fps_display := FPS_DISPLAY.new()
	fps_display.name = "FpsDisplay"
	add_child(fps_display)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_preferences()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		for pressed: bool in [true, false]:
			var event := InputEventAction.new()
			event.action = &"ui_cancel"
			event.pressed = pressed
			Input.parse_input_event(event)


func save_preferences() -> Error:
	if not _needs_save:
		return OK
	var error := _config.save(TEMP_PATH)
	if error == OK:
		error = DirAccess.rename_absolute(TEMP_PATH, PATH)
	if error != OK:
		push_warning("Could not save game settings: %s." % error_string(error))
		return error
	_needs_save = false
	return OK


func get_locale() -> String:
	var locale: Variant = _config.get_value(GENERAL_SECTION, LOCALE_KEY, DEFAULT_LOCALE)
	return locale if locale is String and locale in MENU_TRANSLATIONS.LOCALES else DEFAULT_LOCALE


func set_locale(locale: String) -> void:
	if locale not in MENU_TRANSLATIONS.LOCALES:
		return
	_store_preference(GENERAL_SECTION, LOCALE_KEY, locale)
	GAME_LOCALIZATION.apply_fonts(locale)
	TranslationServer.set_locale(locale)
	_share_locale_with_web_page(locale)


func get_volume(bus: StringName) -> int:
	var default_percent := DEFAULT_AMBIENCE_PERCENT if bus == AMBIENCE_BUS else MAX_VOLUME_PERCENT
	var percent := _read_int(AUDIO_SECTION, bus, default_percent)
	return clampi(percent, 0, MAX_VOLUME_PERCENT)


func set_volume(bus: StringName, percent: int) -> void:
	if not BUSES.has(bus):
		return
	_store_preference(AUDIO_SECTION, bus, clampi(percent, 0, MAX_VOLUME_PERCENT))
	_apply_volume(bus)


func get_fullscreen() -> bool:
	return _read_graphics_toggle(FULLSCREEN_KEY, DEFAULT_FULLSCREEN)


func get_vsync() -> bool:
	return _read_graphics_toggle(VSYNC_KEY, DEFAULT_VSYNC)


func get_frame_limit() -> int:
	var limit := _read_int(GRAPHICS_SECTION, FRAME_LIMIT_KEY, DEFAULT_FRAME_LIMIT)
	return limit if FRAME_LIMITS.has(limit) else DEFAULT_FRAME_LIMIT


func get_msaa() -> Viewport.MSAA:
	var level := _read_int(GRAPHICS_SECTION, MSAA_KEY, DEFAULT_MSAA)
	if level < Viewport.MSAA_DISABLED or level > Viewport.MSAA_8X:
		return DEFAULT_MSAA
	return level as Viewport.MSAA


func get_quality() -> Quality:
	var level := _read_int(GRAPHICS_SECTION, QUALITY_KEY, DEFAULT_QUALITY)
	if level < Quality.HIGH or level > Quality.LOW:
		return DEFAULT_QUALITY
	return level as Quality


func set_fullscreen(enabled: bool) -> void:
	_store_preference(GRAPHICS_SECTION, FULLSCREEN_KEY, enabled)
	_apply_fullscreen()


func set_vsync(enabled: bool) -> void:
	_store_preference(GRAPHICS_SECTION, VSYNC_KEY, enabled)
	_apply_vsync()


func set_frame_limit(limit: int) -> void:
	if FRAME_LIMITS.has(limit):
		_store_preference(GRAPHICS_SECTION, FRAME_LIMIT_KEY, limit)
		Engine.max_fps = limit


func set_msaa(level: Viewport.MSAA) -> void:
	if level >= Viewport.MSAA_DISABLED and level <= Viewport.MSAA_8X:
		_store_preference(GRAPHICS_SECTION, MSAA_KEY, level)
		get_tree().root.msaa_3d = level


func set_quality(level: Quality) -> void:
	if level < Quality.HIGH or level > Quality.LOW:
		return
	_store_preference(GRAPHICS_SECTION, QUALITY_KEY, level)
	_apply_quality()


func rebind(action: StringName, event: InputEvent) -> String:
	var binding := _normalized_binding(action, event)
	if binding == null:
		return tr("SETTINGS_AVAILABLE_INPUT")
	if _uses_binding(action, binding):
		return ""
	var conflict := _find_binding_conflict(action, binding)
	if conflict != &"":
		return tr("SETTINGS_CONFLICT") % tr("SETTINGS_ACTION_" + String(conflict).to_upper())
	_store_preference(CONTROLS_SECTION, action, binding)
	_replace_binding(action, binding)
	bindings_changed.emit()
	return ""


func reset_audio() -> void:
	_erase_preferences(AUDIO_SECTION)
	_apply_audio()


func reset_graphics() -> void:
	_erase_preferences(GRAPHICS_SECTION)
	_apply_graphics()


func reset_bindings() -> void:
	for action: StringName in ACTIONS:
		if _config.has_section_key(CONTROLS_SECTION, action):
			_config.erase_section_key(CONTROLS_SECTION, action)
			_needs_save = true
		_replace_binding(action)
	bindings_changed.emit()


func _share_locale_with_web_page(locale: String) -> void:
	if not OS.has_feature("web"):
		return
	# An embedded frame may block storage; the page then falls back to the default language.
	var script := "try { localStorage.setItem(%s, %s); } catch (error) {}"
	JavaScriptBridge.eval(script % [JSON.stringify(WEB_LOCALE_KEY), JSON.stringify(locale)])


func _store_preference(section: String, key: String, value: Variant) -> void:
	_config.set_value(section, key, value)
	_needs_save = true


func _erase_preferences(section: String) -> void:
	if _config.has_section(section):
		_config.erase_section(section)
		_needs_save = true


func _read_int(section: String, key: String, fallback: int) -> int:
	var value: Variant = _config.get_value(section, key, fallback)
	return value if value is int else fallback


func _read_graphics_toggle(key: String, fallback: bool) -> bool:
	var value: Variant = _config.get_value(GRAPHICS_SECTION, key, fallback)
	return value if value is bool else fallback


func _apply_audio() -> void:
	for bus in BUSES:
		_apply_volume(bus)


func _apply_volume(bus: StringName) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		push_warning("Missing audio bus: %s." % bus)
		return
	var percent := get_volume(bus)
	if percent > 0:
		AudioServer.set_bus_volume_linear(index, float(percent) / MAX_VOLUME_PERCENT)
	AudioServer.set_bus_mute(index, percent == 0)


func _apply_graphics() -> void:
	_apply_fullscreen()
	_apply_vsync()
	Engine.max_fps = get_frame_limit()
	get_tree().root.msaa_3d = get_msaa()
	_apply_quality()


func _apply_quality() -> void:
	var level := get_quality()
	get_tree().root.scaling_3d_scale = QUALITY_RENDER_SCALES[level]
	var tree := get_tree()
	if tree.node_added.is_connected(_apply_light_quality):
		tree.node_added.disconnect(_apply_light_quality)
	if not QUALITY_SHADOWS[level]:
		# Rooms load later, so lights arriving after this call need the same treatment.
		tree.node_added.connect(_apply_light_quality)
	for light in tree.root.find_children("*", "Light3D", true, false):
		_apply_light_quality(light)


func _apply_light_quality(node: Node) -> void:
	var light := node as Light3D
	if light == null:
		return
	if not light.has_meta(SHADOW_DEFAULT_META):
		light.set_meta(SHADOW_DEFAULT_META, light.shadow_enabled)
	var scene_default: bool = light.get_meta(SHADOW_DEFAULT_META)
	light.shadow_enabled = scene_default and QUALITY_SHADOWS[get_quality()]


func _apply_fullscreen() -> void:
	if not OS.has_feature("web") and DisplayServer.get_name() != "headless":
		var mode := (
			DisplayServer.WINDOW_MODE_FULLSCREEN
			if get_fullscreen()
			else (DisplayServer.WINDOW_MODE_WINDOWED)
		)
		DisplayServer.window_set_mode(mode)


func _apply_vsync() -> void:
	if not OS.has_feature("web") and DisplayServer.get_name() != "headless":
		var mode := DisplayServer.VSYNC_ENABLED if get_vsync() else DisplayServer.VSYNC_DISABLED
		DisplayServer.window_set_vsync_mode(mode)


func _restore_saved_bindings() -> void:
	var overrides: Dictionary[StringName, InputEvent] = {}
	for action: StringName in ACTIONS:
		if not _config.has_section_key(CONTROLS_SECTION, action):
			continue
		var stored: Variant = _config.get_value(CONTROLS_SECTION, action)
		var binding: InputEvent
		if stored is InputEvent:
			binding = _normalized_binding(action, stored)
		if binding == null:
			_config.erase_section_key(CONTROLS_SECTION, action)
			continue
		overrides[action] = binding
		_replace_binding(action, binding)

	# Validate the final map so valid swaps do not depend on the order of settings in the file.
	# Recheck after falling back to a default, as that input may now conflict with another override.
	var removed_conflict := true
	while removed_conflict:
		removed_conflict = false
		for action: StringName in overrides.keys():
			if _find_binding_conflict(action, overrides[action]) == &"":
				continue
			overrides.erase(action)
			_config.erase_section_key(CONTROLS_SECTION, action)
			_replace_binding(action)
			removed_conflict = true


func _normalized_binding(action: StringName, event: InputEvent) -> InputEvent:
	if not ACTIONS.has(action):
		return null
	if event is InputEventKey:
		if event.keycode in RESERVED_KEYS or event.physical_keycode in RESERVED_KEYS:
			return null
		if event.physical_keycode == KEY_NONE and event.keycode == KEY_NONE:
			return null
		var key := InputEventKey.new()
		if event.physical_keycode != KEY_NONE:
			key.physical_keycode = event.physical_keycode
		else:
			key.keycode = event.keycode
		return key
	if event is InputEventMouseButton:
		if event.button_index not in MOUSE_BUTTONS:
			return null
		var button := InputEventMouseButton.new()
		button.button_index = event.button_index
		return button
	return null


func _replace_binding(action: StringName, event: InputEvent = null) -> void:
	Input.action_release(action)
	InputMap.action_erase_events(action)
	if event != null:
		_add_binding_event(action, event)
	for default_event: InputEvent in _default_bindings[action]:
		var keyboard_or_mouse := (
			default_event is InputEventKey or default_event is InputEventMouseButton
		)
		if event == null or not keyboard_or_mouse:
			_add_binding_event(action, default_event)


## Touch controls mute the mouse too: a tap also arrives as a left click, which is Attack.
func _add_binding_event(action: StringName, event: InputEvent) -> void:
	if TOUCH_UI.is_preview() or (TOUCH_UI.enabled() and event is InputEventMouseButton):
		event = event.duplicate()
		event.device = MUTED_DEVICE
	InputMap.action_add_event(action, event)


## Rebuilds every action from the saved choices, muted while previewing.
func _apply_bindings() -> void:
	for action: StringName in ACTIONS:
		var binding: InputEvent
		if _config.has_section_key(CONTROLS_SECTION, action):
			var stored: Variant = _config.get_value(CONTROLS_SECTION, action)
			if stored is InputEvent:
				binding = _normalized_binding(action, stored)
		_replace_binding(action, binding)


func _find_binding_conflict(action: StringName, binding: InputEvent) -> StringName:
	for other: StringName in ACTIONS:
		if other == action or not _uses_binding(other, binding):
			continue
		# Player gives proximity interaction priority when the default Space input is shared.
		if (
			action in SPACE_ACTIONS
			and other in SPACE_ACTIONS
			and binding is InputEventKey
			and _logical_keycode(binding) == KEY_SPACE
		):
			continue
		return other
	return &""


func _uses_binding(action: StringName, binding: InputEvent) -> bool:
	for event: InputEvent in InputMap.action_get_events(action):
		if binding is InputEventKey and event is InputEventKey:
			if binding.physical_keycode != KEY_NONE and event.physical_keycode != KEY_NONE:
				if binding.physical_keycode == event.physical_keycode:
					return true
			elif _logical_keycode(binding) == _logical_keycode(event):
				return true
		elif binding is InputEventMouseButton and event is InputEventMouseButton:
			if binding.button_index == event.button_index:
				return true
	return false


func _logical_keycode(event: InputEventKey) -> Key:
	if event.physical_keycode == KEY_NONE:
		return event.keycode
	if DisplayServer.get_name() == "headless":
		return event.physical_keycode
	var key := DisplayServer.keyboard_get_keycode_from_physical(event.physical_keycode)
	return key if key != KEY_NONE else event.physical_keycode
