extends RefCounted
## Shared input artwork. Layout sizes and input bindings stay with each consuming UI.

const KEY_W := preload("res://assets/ui/HUD_Fox/Keys/key_w.svg")
const KEY_A := preload("res://assets/ui/HUD_Fox/Keys/key_a.svg")
const KEY_S := preload("res://assets/ui/HUD_Fox/Keys/key_s.svg")
const KEY_D := preload("res://assets/ui/HUD_Fox/Keys/key_d.svg")
const KEY_R := preload("res://assets/ui/HUD_Fox/Keys/key_r.svg")
const KEY_M := preload("res://assets/ui/HUD_Fox/Keys/key_m.svg")
const KEY_F := preload("res://assets/ui/HUD_Fox/Keys/key_f.svg")
const KEY_SHIFT := preload("res://assets/ui/HUD_Fox/Keys/key_shift.svg")
const KEY_TAB := preload("res://assets/ui/HUD_Fox/Keys/key_tab.svg")
const KEY_ENTER := preload("res://assets/ui/HUD_Fox/Keys/key_enter.svg")
const KEY_SPACE := preload("res://assets/ui/HUD_Fox/Keys/key_space.svg")
const KEY_ESCAPE := preload("res://assets/ui/HUD_Fox/Keys/key_escape.svg")
const KEY_ARROWS := preload("res://assets/ui/HUD_Fox/Keys/key_arrows.svg")
const MOUSE_LEFT := preload("res://assets/ui/HUD_Fox/mouse_left.svg")
const MOUSE_RIGHT := preload("res://assets/ui/HUD_Fox/mouse_right.svg")
const MOUSE_WHEEL := preload("res://assets/ui/HUD_Fox/mouse_wheel.svg")
const MOUSE_DRAG := preload("res://assets/ui/HUD_Fox/mouse_drag.svg")
const KEY_TEXTURES := {
	"w": KEY_W,
	"a": KEY_A,
	"s": KEY_S,
	"d": KEY_D,
	"r": KEY_R,
	"m": KEY_M,
	"f": KEY_F,
	"shift": KEY_SHIFT,
	"tab": KEY_TAB,
	"enter": KEY_ENTER,
	"space": KEY_SPACE,
	"escape": KEY_ESCAPE,
	"arrows": KEY_ARROWS,
	"mouse_left": MOUSE_LEFT,
	"mouse_right": MOUSE_RIGHT,
	"mouse_wheel": MOUSE_WHEEL,
	"mouse_drag": MOUSE_DRAG,
}


## Converts tutorial-style [key=w] tags without changing the image's aspect ratio.
static func with_key_images(text: String, height_pixels: int) -> String:
	for key: String in KEY_TEXTURES:
		var texture: Texture2D = KEY_TEXTURES[key]
		var width := roundi(height_pixels * texture.get_width() / float(texture.get_height()))
		var image_tag := "[img=%dx%d]%s[/img]" % [width, height_pixels, texture.resource_path]
		text = text.replace("[key=%s]" % key, image_tag)
	return text
