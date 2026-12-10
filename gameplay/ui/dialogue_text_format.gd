extends RefCounted
## Resolve gameplay bindings after translation, for both Pico and Dialogic.

const INPUT_ICONS := preload("res://ui/shared/input_icons.gd")
const KEY_HEIGHT_PIXELS := 30

static var _action_pattern := RegEx.create_from_string("\\[action=(\\w+)\\]")


static func format(text: String, key_height := KEY_HEIGHT_PIXELS) -> String:
	for match_result in _action_pattern.search_all(text):
		var action := StringName(match_result.get_string(1))
		var binding := InventoryMenuFormat.action_key(action)
		text = text.replace(
			match_result.get_string(), INPUT_ICONS.binding_hint(binding, key_height)
		)
	return INPUT_ICONS.with_key_images(text, key_height)
