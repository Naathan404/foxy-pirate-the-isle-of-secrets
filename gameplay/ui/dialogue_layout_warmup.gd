extends RefCounted
## Builds the shared Dialogic layout ahead of the first conversation. Creating it costs about
## 100-150 ms on a fast machine, so callers run this while a room loads instead of when a
## dialogue starts. The layout lives under the root and stays hidden between conversations,
## so later calls only re-apply the settings.

const UI_STYLES := preload("res://ui/shared/ui_styles.gd")
const TEXT_FORMAT := preload("res://gameplay/ui/dialogue_text_format.gd")
const DIALOGIC_TEXT := preload("res://addons/dialogic/Modules/Text/subsystem_text.gd")
const DIALOGUE_LAYOUT_KEEP_HIDDEN := 1
const INPUT_PARSE_ORDER := 40


static func prepare(dialogic: Node) -> void:
	if dialogic == null:
		return
	_register_input_hints(dialogic)
	ProjectSettings.set_setting("dialogic/layout/default_style", UI_STYLES.DIALOGUE_STYLE_PATH)
	ProjectSettings.set_setting("dialogic/layout/end_behaviour", DIALOGUE_LAYOUT_KEEP_HIDDEN)
	var styles: Node = dialogic.call(&"get_subsystem", "Styles")
	# A running timeline already owns a layout; swapping it now would interrupt that dialogue.
	if not is_instance_valid(styles) or dialogic.get("current_timeline") != null:
		return
	styles.call(&"preload_style", UI_STYLES.DIALOGUE_STYLE_PATH)
	var layout := styles.call(&"change_style", UI_STYLES.DIALOGUE_STYLE_PATH) as Node
	if is_instance_valid(layout) and layout.has_method(&"hide"):
		layout.call(&"hide")


static func _register_input_hints(dialogic: Node) -> void:
	var text: Node = dialogic.call(&"get_subsystem", "Text")
	var parser := TEXT_FORMAT.format
	for modifier: Dictionary in text.text_modifiers:
		if modifier.method == parser:
			return
	text.text_modifiers.append(
		{"method": parser, "type": DIALOGIC_TEXT.ParserModes.ALL, "order": INPUT_PARSE_ORDER}
	)
	text.load_parse_stack()
