extends RefCounted
## Return String consistently, including inside conditional expressions and static formatters.
## Touch devices get the `_TOUCH` wording of a key whenever the catalog has one.

const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")


static func text(message: String) -> String:
	return TranslationServer.translate(TOUCH_UI.key(message))
