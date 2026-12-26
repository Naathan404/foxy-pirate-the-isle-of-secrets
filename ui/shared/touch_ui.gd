extends RefCounted
## Single answer to "is this a touch device?", shared by every screen with a touch variant.
## The player can switch in the settings; `-- --mobile-controls` starts a computer on touch.

const PREVIEW_ARGUMENT := "--mobile-controls"
const TOUCH_SUFFIX := "_TOUCH"
const TOUCH_FEATURES: Array[String] = ["mobile", "web_android", "web_ios"]
const TAP_WORD := "MOBILE_TAP"
const TAP_ICON := preload("res://assets/ui/mobile/tap.svg")
const BACK_ICON := preload("res://assets/ui/mobile/back.svg")
## Catalog keys of the on-screen buttons that stand in for key bindings.
const ACTION_LABELS := {
	&"dash": "MOBILE_DASH",
	&"normal_attack": "MOBILE_ATTACK",
	&"secondary_attack": "MOBILE_SECONDARY_ATTACK",
	&"potion": "MOBILE_POTION",
	&"swap_potion": "MOBILE_SWAP_POTION",
	&"inventory": "Inventory",
	&"open_world_map": "MOBILE_MAP",
	&"interact": "MOBILE_INTERACT",
	&"ui_cancel": "Back",
	&"charm_slot_q": "MOBILE_CHARM_SLOT_1",
	&"charm_slot_e": "MOBILE_CHARM_SLOT_2",
	&"charm_slot_space": "MOBILE_CHARM_SLOT_3",
}
## Menus name a charm socket by the number drawn on its touch button.
const SOCKET_NUMBERS := {&"charm_slot_q": "1", &"charm_slot_e": "2", &"charm_slot_space": "3"}

static var _enabled := -1


## A phone or tablet, whatever controls the player is looking at.
static func is_native() -> bool:
	for feature in TOUCH_FEATURES:
		if OS.has_feature(feature):
			return true
	return false


## Whether the touch controls are the ones on screen.
static func enabled() -> bool:
	if _enabled < 0:
		_enabled = int(is_native() or PREVIEW_ARGUMENT in OS.get_cmdline_user_args())
	return _enabled == 1


static func set_enabled(value: bool) -> void:
	_enabled = int(value)


## Touch controls shown on a computer, where the mouse stands in for a finger.
static func is_simulated() -> bool:
	return enabled() and not is_native()


## Looking at the other device's controls: they show, but hardware input does not drive Foxy.
static func is_preview() -> bool:
	return enabled() != is_native()


## The touch wording of a catalog key when this is a touch device and one exists.
static func key(source: String) -> String:
	if not enabled():
		return source
	var touch_key := source + TOUCH_SUFFIX
	return touch_key if String(TranslationServer.translate(touch_key)) != touch_key else source


## Name of the button for `action`, or an empty string when the action has none.
static func action_label(action: StringName) -> String:
	if not ACTION_LABELS.has(action):
		return ""
	return TranslationServer.translate(ACTION_LABELS[action])


## Short form for menu labels, where a socket is just its number.
static func menu_label(action: StringName) -> String:
	return SOCKET_NUMBERS.get(action, action_label(action))


## A finger landing on the screen; the desktop preview also accepts the left mouse button.
static func is_tap(event: InputEvent) -> bool:
	if not enabled():
		return false
	var touch := event as InputEventScreenTouch
	if touch != null:
		return touch.pressed and not touch.canceled
	var click := event as InputEventMouseButton
	return (
		not is_native()
		and click != null
		and click.pressed
		and click.button_index == MOUSE_BUTTON_LEFT
		and click.device != InputEvent.DEVICE_ID_EMULATION
	)


## A tap stands in for the confirm key on screens that wait for one.
static func confirm_event(event: InputEvent, keycode: Key) -> InputEvent:
	if not is_tap(event):
		return event
	var press := InputEventKey.new()
	press.keycode = keycode
	press.pressed = true
	return press


## The word printed on a drawn keycap: "Tap" replaces the key name on touch devices.
static func confirm_label(key_name: String) -> String:
	return String(TranslationServer.translate(TAP_WORD)) if enabled() else key_name
