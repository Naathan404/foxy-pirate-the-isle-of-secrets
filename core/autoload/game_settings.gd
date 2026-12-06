extends Node
## Device preferences apply at boot and live outside the adventure save slots.

signal bindings_changed

const PATH := "user://game_settings.cfg"
const AUDIO_SECTION := "audio"
const GRAPHICS_SECTION := "graphics"
const CONTROLS_SECTION := "controls"
const BUSES: Array[StringName] = [&"Master", &"Music", &"SFX", &"UI", &"Ambience"]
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
	&"inventory": "Inventory",
	&"open_world_map": "World map",
}
const MOUSE_ACTIONS: Array[StringName] = [&"normal_attack", &"secondary_attack"]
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
const DEFAULT_VSYNC := true
const DEFAULT_FULLSCREEN := false
const DEFAULT_FRAME_LIMIT := 0
const DEFAULT_MSAA := Viewport.MSAA_DISABLED
const DEFAULT_VOLUME := 100

var _config := ConfigFile.new()
var _defaults: Dictionary[StringName, Array] = {}


func _ready() -> void:
	for action: StringName in ACTIONS:
		_defaults[action] = InputMap.action_get_events(action)
	var error := _config.load(PATH)
	if error != OK and error != ERR_FILE_NOT_FOUND:
		push_warning("GameSettings: %s" % error_string(error))
		_config.clear()
	for bus in BUSES:
		set_volume(bus, get_volume(bus))
	_apply_graphics()
	for action: StringName in ACTIONS:
		if not _config.has_section_key(CONTROLS_SECTION, action):
			continue
		var event: Variant = _config.get_value(CONTROLS_SECTION, action)
		if not event is InputEvent:
			continue
		var binding := _normalized_binding(action, event)
		if binding != null:
			_apply_binding(action, binding)


func save_preferences() -> Error:
	return _config.save(PATH)


func get_volume(bus: StringName) -> int:
	return clampi(_read_int(AUDIO_SECTION, String(bus), DEFAULT_VOLUME), 0, 100)


func set_volume(bus: StringName, percent: int) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0 or not BUSES.has(bus):
		return
	var value := clampi(percent, 0, 100)
	_config.set_value(AUDIO_SECTION, bus, value)
	AudioServer.set_bus_volume_linear(index, value / 100.0)
	AudioServer.set_bus_mute(index, value == 0)


func get_fullscreen() -> bool:
	return _config.get_value(GRAPHICS_SECTION, "fullscreen", DEFAULT_FULLSCREEN) == true


func get_vsync() -> bool:
	return _config.get_value(GRAPHICS_SECTION, "vsync", DEFAULT_VSYNC) == true


func get_frame_limit() -> int:
	var limit := _read_int(GRAPHICS_SECTION, "frame_limit", DEFAULT_FRAME_LIMIT)
	return limit if FRAME_LIMITS.has(limit) else DEFAULT_FRAME_LIMIT


func get_msaa() -> int:
	var level := _read_int(GRAPHICS_SECTION, "msaa", DEFAULT_MSAA)
	return clampi(level, Viewport.MSAA_DISABLED, Viewport.MSAA_8X)


func set_fullscreen(enabled: bool) -> void:
	_config.set_value(GRAPHICS_SECTION, "fullscreen", enabled)
	_apply_fullscreen()


func set_vsync(enabled: bool) -> void:
	_config.set_value(GRAPHICS_SECTION, "vsync", enabled)
	_apply_vsync()


func set_frame_limit(limit: int) -> void:
	_config.set_value(GRAPHICS_SECTION, "frame_limit", limit)
	Engine.max_fps = get_frame_limit()


func set_msaa(level: int) -> void:
	_config.set_value(GRAPHICS_SECTION, "msaa", level)
	get_tree().root.msaa_3d = get_msaa() as Viewport.MSAA


func rebind(action: StringName, event: InputEvent) -> String:
	var binding := _normalized_binding(action, event)
	if binding == null:
		return (
			"Choose an available %s."
			% ("key or mouse button" if action in MOUSE_ACTIONS else "key")
		)
	if _uses_binding(action, binding):
		return ""
	for other: StringName in ACTIONS:
		if other == action or not _uses_binding(other, binding):
			continue
		# The default Space binding is shared. Player gives proximity interaction priority.
		if (
			action in [&"interact", &"charm_slot_space"]
			and other in [&"interact", &"charm_slot_space"]
			and binding is InputEventKey
			and binding.physical_keycode == KEY_SPACE
		):
			continue
		return "%s already uses that input." % ACTIONS[other]
	_config.set_value(CONTROLS_SECTION, action, binding)
	_apply_binding(action, binding)
	bindings_changed.emit()
	return ""


func reset_audio() -> void:
	for bus in BUSES:
		set_volume(bus, DEFAULT_VOLUME)


func reset_graphics() -> void:
	if _config.has_section(GRAPHICS_SECTION):
		_config.erase_section(GRAPHICS_SECTION)
	_apply_graphics()


func reset_bindings() -> void:
	if _config.has_section(CONTROLS_SECTION):
		_config.erase_section(CONTROLS_SECTION)
	for action: StringName in ACTIONS:
		Input.action_release(action)
		InputMap.action_erase_events(action)
		for event: InputEvent in _defaults[action]:
			InputMap.action_add_event(action, event)
	bindings_changed.emit()


func _read_int(section: String, key: String, fallback: int) -> int:
	var value: Variant = _config.get_value(section, key, fallback)
	return value if value is int else fallback


func _apply_graphics() -> void:
	_apply_fullscreen()
	_apply_vsync()
	Engine.max_fps = get_frame_limit()
	get_tree().root.msaa_3d = get_msaa() as Viewport.MSAA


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


func _normalized_binding(action: StringName, event: InputEvent) -> InputEvent:
	if not ACTIONS.has(action):
		return null
	if event is InputEventKey:
		var code: Key = event.physical_keycode if event.physical_keycode else event.keycode
		if code == KEY_NONE or code in RESERVED_KEYS:
			return null
		var key := InputEventKey.new()
		key.physical_keycode = code
		return key
	if event is InputEventMouseButton and action in MOUSE_ACTIONS:
		if (
			event.button_index
			in [
				MOUSE_BUTTON_WHEEL_UP,
				MOUSE_BUTTON_WHEEL_DOWN,
				MOUSE_BUTTON_WHEEL_LEFT,
				MOUSE_BUTTON_WHEEL_RIGHT,
				MOUSE_BUTTON_NONE
			]
		):
			return null
		var button := InputEventMouseButton.new()
		button.button_index = event.button_index
		return button
	return null


func _apply_binding(action: StringName, event: InputEvent) -> void:
	Input.action_release(action)
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, event)
	for default_event: InputEvent in _defaults[action]:
		if not (default_event is InputEventKey or default_event is InputEventMouseButton):
			InputMap.action_add_event(action, default_event)


func _uses_binding(action: StringName, binding: InputEvent) -> bool:
	for event: InputEvent in InputMap.action_get_events(action):
		var normalized := _normalized_binding(action, event)
		if normalized != null and binding.is_match(normalized, true):
			return true
	return false
