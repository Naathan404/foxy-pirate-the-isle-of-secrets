extends RefCounted
## Return String consistently, including inside conditional expressions and static formatters.


static func text(message: String) -> String:
	return TranslationServer.translate(message)
