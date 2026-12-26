extends RefCounted
## Shared input artwork. Layout sizes and input bindings stay with each consuming UI.

const KEY_W := preload("res://assets/ui/HUD_Fox/Keys/key_w.svg")
const KEY_A := preload("res://assets/ui/HUD_Fox/Keys/key_a.svg")
const KEY_S := preload("res://assets/ui/HUD_Fox/Keys/key_s.svg")
const KEY_D := preload("res://assets/ui/HUD_Fox/Keys/key_d.svg")
const KEY_Q := preload("res://assets/ui/HUD_Fox/Keys/key_q.svg")
const KEY_E := preload("res://assets/ui/HUD_Fox/Keys/key_e.svg")
const KEY_R := preload("res://assets/ui/HUD_Fox/Keys/key_r.svg")
const KEY_M := preload("res://assets/ui/HUD_Fox/Keys/key_m.svg")
const KEY_F := preload("res://assets/ui/HUD_Fox/Keys/key_f.svg")
const KEY_T := preload("res://assets/ui/HUD_Fox/Keys/key_t.svg")
const KEY_F3 := preload("res://assets/ui/HUD_Fox/Keys/key_f3.svg")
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
	"q": KEY_Q,
	"e": KEY_E,
	"r": KEY_R,
	"m": KEY_M,
	"f": KEY_F,
	"t": KEY_T,
	"f3": KEY_F3,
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

const MOUSE_TAGS := {"LMB": "mouse_left", "RMB": "mouse_right"}


## Returns the original artwork for a displayed key or mouse binding when one exists.
static func binding_image(label: String) -> Texture2D:
	return KEY_TEXTURES.get(MOUSE_TAGS.get(label, label.to_lower()))


## Converts tutorial-style [key=w] tags without changing the image's aspect ratio.
static func with_key_images(text: String, height_pixels: int) -> String:
	for key: String in KEY_TEXTURES:
		text = text.replace("[key=%s]" % key, _image_tag(KEY_TEXTURES[key], height_pixels))
	return text


static func binding_hint(label: String, height_pixels: int) -> String:
	var texture := binding_image(label)
	if texture != null:
		return _image_tag(texture, height_pixels)
	return "[color=#f5d59b][lb]%s[rb][/color]" % label


static func _image_tag(texture: Texture2D, height_pixels: int) -> String:
	var width := roundi(height_pixels * texture.get_width() / float(texture.get_height()))
	return "[img=%dx%d]%s[/img]" % [width, height_pixels, texture.resource_path]
