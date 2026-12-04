class_name BossCurseLettering
extends Control
## Draws a heavy announcement letter by letter: each one slams in from large, rides a slow
## wave while held and drifts apart as it dissolves. Drop shadow, curse glow and ink rim.

const SLAM_SPAN_RATIO := 0.45
const SLAM_START_SCALE := 2.3
const SLAM_DROP_PIXELS := 34.0
const SLAM_TILT_RADIANS := 0.22
const OVERSHOOT := 1.9
const FLASH_TAIL := 0.35
const WAVE_PIXELS := 2.6
const WAVE_SPEED := 2.4
const WAVE_PHASE_STEP := 0.55
const DISSOLVE_RISE_PIXELS := 70.0
const DISSOLVE_SPREAD_PIXELS := 36.0
const DISSOLVE_STAGGER := 0.4
const SHADOW_OFFSET := Vector2(5.0, 8.0)
const GLOW_SIZES: Array[int] = [30, 20]
const GLOW_ALPHAS: Array[float] = [0.13, 0.24]
const RIM_SIZE := 11
const INNER_RIM_SIZE := 3
const SHADOW_COLOR := Color(0.03, 0.0, 0.06, 0.65)
const RIM_COLOR := Color(0.13, 0.03, 0.2)
const FACE_COLOR := Color(1.0, 0.95, 0.99)

@export var font: Font
@export var font_size := 70

var text := "":
	set(value):
		text = value
		queue_redraw()
var accent := Color("c77dff")
## Progress of the slam-in and of the dissolve, both 0 to 1.
var reveal := 0.0
var dissolve := 0.0

var _clock_seconds := 0.0


func _process(delta: float) -> void:
	_clock_seconds += delta
	queue_redraw()


func _draw() -> void:
	if font == null or text.is_empty():
		return
	var width := _get_width(text.length())
	var fit := minf(1.0, size.x / maxf(width, 1.0))
	var left := (size.x - width * fit) * 0.5
	var baseline := size.y * 0.5 + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	# Whole passes in order, so no letter's glow or rim covers its neighbour's face.
	for pass_index: int in GLOW_SIZES.size() + 3:
		for index: int in text.length():
			_draw_letter(index, pass_index, left, baseline, fit)
	draw_set_transform(Vector2.ZERO)


func _draw_letter(index: int, pass_index: int, left: float, baseline: float, fit: float) -> void:
	var letter := text[index]
	if letter == " ":
		return
	var order := float(index) / maxi(text.length() - 1, 1)
	var raw := clampf((reveal - order * (1.0 - SLAM_SPAN_RATIO)) / SLAM_SPAN_RATIO, 0.0, 1.0)
	if raw <= 0.0:
		return
	var landed := _ease_back(raw)
	var gone := clampf((dissolve - order * DISSOLVE_STAGGER) / (1.0 - DISSOLVE_STAGGER), 0.0, 1.0)
	var alpha := minf(raw * 2.0, 1.0) * (1.0 - gone)
	var advance := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var center := Vector2(left + (_get_width(index) + advance * 0.5) * fit, baseline)
	center.y -= (1.0 - landed) * SLAM_DROP_PIXELS
	center.y += sin(_clock_seconds * WAVE_SPEED - index * WAVE_PHASE_STEP) * WAVE_PIXELS * raw
	center.y -= gone * DISSOLVE_RISE_PIXELS
	center.x += (order - 0.5) * 2.0 * gone * DISSOLVE_SPREAD_PIXELS
	var tilt := (1.0 - raw) * SLAM_TILT_RADIANS * (1.0 if index % 2 == 0 else -1.0)
	var zoom := lerpf(SLAM_START_SCALE, 1.0, landed) * fit
	var offset := SHADOW_OFFSET if pass_index == GLOW_SIZES.size() else Vector2.ZERO
	draw_set_transform(center + offset, tilt, Vector2.ONE * zoom)
	_draw_pass(letter, Vector2(-advance * 0.5, 0.0), pass_index, alpha, 1.0 - raw)


## Passes from back to front: glows, shadow, dark rim, then the shaded face.
func _draw_pass(
	letter: String, origin: Vector2, pass_index: int, alpha: float, heat: float
) -> void:
	var glows := GLOW_SIZES.size()
	if pass_index < glows:
		var glow := Color(accent, GLOW_ALPHAS[pass_index] * alpha)
		_outline(letter, origin, GLOW_SIZES[pass_index], glow)
	elif pass_index == glows:
		_outline(letter, origin, RIM_SIZE, Color(SHADOW_COLOR, SHADOW_COLOR.a * alpha))
	elif pass_index == glows + 1:
		_outline(letter, origin, RIM_SIZE, Color(RIM_COLOR, alpha))
	else:
		_outline(letter, origin, INNER_RIM_SIZE, Color(accent.lightened(0.25), alpha))
		var white_hot := clampf(heat / FLASH_TAIL, 0.0, 1.0)
		var face := FACE_COLOR.lerp(Color.WHITE, white_hot)
		draw_char(font, origin, letter, font_size, Color(face, alpha))


func _outline(letter: String, origin: Vector2, thickness: int, color: Color) -> void:
	draw_char_outline(font, origin, letter, font_size, thickness, color)


func _get_width(length: int) -> float:
	return font.get_string_size(text.left(length), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


func _ease_back(amount: float) -> float:
	var shifted := amount - 1.0
	return 1.0 + shifted * shifted * ((OVERSHOOT + 1.0) * shifted + OVERSHOOT)
