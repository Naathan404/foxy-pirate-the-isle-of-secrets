extends RefCounted
## Resolve gameplay bindings after translation, for both Pico and Dialogic.

const INPUT_ICONS := preload("res://ui/shared/input_icons.gd")
const TEXT := preload("res://ui/localization/game_text.gd")
const KEY_HEIGHT_PIXELS := 30
const TOUCH_LABELS := {
	&"dash": "MOBILE_DASH",
	&"normal_attack": "MOBILE_ATTACK",
	&"secondary_attack": "MOBILE_SECONDARY_ATTACK",
	&"potion": "MOBILE_POTION",
	&"swap_potion": "MOBILE_SWAP_POTION",
	&"inventory": "Inventory",
	&"open_world_map": "MOBILE_MAP",
	&"interact": "MOBILE_INTERACT",
	&"charm_slot_q": "MOBILE_CHARM_SLOT",
	&"charm_slot_e": "MOBILE_CHARM_SLOT",
	&"charm_slot_space": "MOBILE_CHARM_SLOT",
}

static var _action_pattern := RegEx.create_from_string("\\[action=(\\w+)\\]")


static func format(text: String, key_height := KEY_HEIGHT_PIXELS) -> String:
	var touch := OS.has_feature("mobile") or "--mobile-controls" in OS.get_cmdline_user_args()
	if touch:
		text = text.replace(
			"[action=up][action=left][action=down][action=right]",
			"[color=#f5d59b]%s[/color]" % TEXT.text("MOBILE_MOVE_STICK")
		)
	for match_result in _action_pattern.search_all(text):
		var action := StringName(match_result.get_string(1))
		if touch and TOUCH_LABELS.has(action):
			var label := TEXT.text(TOUCH_LABELS[action])
			text = text.replace(match_result.get_string(), "[color=#f5d59b]%s[/color]" % label)
			continue
		var binding := InventoryMenuFormat.action_key(action)
		text = text.replace(
			match_result.get_string(), INPUT_ICONS.binding_hint(binding, key_height)
		)
	return INPUT_ICONS.with_key_images(text, key_height)
