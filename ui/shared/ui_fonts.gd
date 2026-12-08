extends RefCounted
## Font resources only; consumers own their font size, colour and layout.

const BODY := preload("res://dialog/ui/dialogue_body_font.tres")
const TITLE := preload("res://dialog/ui/dialogue_title_font.tres")
const HANDWRITING := preload("res://assets/fonts/PatrickHand-Regular.ttf")
const HANDWRITTEN_TITLE := preload("res://assets/fonts/ShadowsIntoLight-Regular.ttf")
const BEAST_CALLOUT := preload("res://assets/fonts/MarkoftheBeastBB.ttf")
## Vietnamese stand-in for the scratched Mark of the Beast lettering.
const BEAST_CALLOUT_VIETNAMESE := preload("res://assets/fonts/ProtestRevolution-Regular.ttf")


static func callout_font() -> Font:
	var vietnamese := TranslationServer.get_locale().begins_with("vi")
	return BEAST_CALLOUT_VIETNAMESE if vietnamese else BEAST_CALLOUT
