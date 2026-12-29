extends Control
## One round touch button. The overlay routes fingers to it and sets its state; this only draws.
## The icon sits in its own holder so CharmProcFeedback can punch it like a desktop charm socket.

const UI_FONTS := preload("res://ui/shared/ui_fonts.gd")
const HIT_RADIUS_SCALE := 1.08
const ICON_SCALE := 0.52
const PRESSED_SCALE := 0.92
const PRESSED_TINT := Color(1.25, 1.18, 1.05)
const DIMMED_TINT := Color(0.55, 0.52, 0.56)
const PAPER := Color("#ffe9c0")
const INK := Color(0.08, 0.03, 0.05, 0.95)
const SHADE := Color(0.03, 0.01, 0.03, 0.72)
const CHARGE_COLOR := Color("#c58cff")
const RING_TRACK := Color(0.1, 0.04, 0.12, 0.85)
const RING_WIDTH_PIXELS := 6.0
const RING_SEGMENTS := 48
const AIM_HINT_COLOR := Color(0.95, 0.82, 0.55, 0.85)
const AIM_HINT_GAP_PIXELS := 5.0
const AIM_ARROW_PIXELS := 5.0
const CAPTION_FONT_SIZE := 18
const BADGE_FONT_SIZE := 19
const COOLDOWN_FONT_SIZE := 28
const OUTLINE_SIZE := 6

var frame: Texture2D
var icon: Texture2D:
	set(value):
		if icon != value:
			icon = value
			if icon_rect != null:
				icon_rect.texture = value
var icon_scale := ICON_SCALE
## Translated word under the button; empty draws none.
var caption := "":
	set(value):
		if caption != value:
			caption = value
			_redraw()
## Short count in the lower right corner, such as potions or arrows.
var badge := "":
	set(value):
		if badge != value:
			badge = value
			_redraw()
## Small glyph in the upper right corner that keeps the button's purpose readable.
var corner_icon: Texture2D:
	set(value):
		if corner_icon != value:
			corner_icon = value
			_redraw()
var held := false:
	set(value):
		if held != value:
			held = value
			_redraw()
var dimmed := false:
	set(value):
		if dimmed != value:
			dimmed = value
			_redraw()
## Charge ring around the button from 0 to 1; negative draws none.
var ring_fraction := -1.0:
	set(value):
		if not is_equal_approx(ring_fraction, value):
			ring_fraction = value
			_redraw()
var ring_color := CHARGE_COLOR
## A button that can be dragged to aim carries an outer ring with four arrows.
var aimable := false:
	set(value):
		if aimable != value:
			aimable = value
			_redraw()
var icon_rect: TextureRect

var _cooldown_fraction := 0.0
var _cooldown_seconds := 0.0
var _holder: Control
var _overlay: Control


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _ready() -> void:
	_holder = Control.new()
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_holder)
	icon_rect = TextureRect.new()
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.texture = icon
	_holder.add_child(icon_rect)
	_overlay = Control.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.z_index = 2
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	resized.connect(_layout)
	_layout()


func set_cooldown(remaining_seconds: float, total_seconds: float) -> void:
	var seconds := maxf(0.0, remaining_seconds)
	var fraction := clampf(seconds / total_seconds, 0.0, 1.0) if total_seconds > 0.0 else 0.0
	if is_equal_approx(fraction, _cooldown_fraction):
		return
	_cooldown_fraction = fraction
	_cooldown_seconds = seconds
	_redraw()


## Round hit area, so neighbouring buttons on the arc do not steal each other's corners.
func covers(point: Vector2) -> bool:
	var rect := get_global_rect()
	return point.distance_to(rect.get_center()) <= rect.size.x * 0.5 * HIT_RADIUS_SCALE


func _draw() -> void:
	if frame == null:
		return
	var center := size * 0.5
	draw_set_transform(center, 0.0, Vector2.ONE * (PRESSED_SCALE if held else 1.0))
	draw_texture_rect(frame, Rect2(-center, size), false, _tint())
	draw_set_transform(Vector2.ZERO)


func _layout() -> void:
	_holder.size = size
	_overlay.size = size
	var side := Vector2.ONE * size.x * icon_scale
	icon_rect.size = side
	icon_rect.position = (size - side) * 0.5
	icon_rect.pivot_offset = side * 0.5
	_redraw()


func _redraw() -> void:
	if icon_rect == null:
		return
	icon_rect.self_modulate = _tint()
	queue_redraw()
	_overlay.queue_redraw()


func _tint() -> Color:
	if held:
		return PRESSED_TINT
	return DIMMED_TINT if dimmed else Color.WHITE


func _draw_overlay() -> void:
	var radius := size.x * 0.5
	_overlay.draw_set_transform(size * 0.5)
	if _cooldown_fraction > 0.0:
		_draw_cooldown(radius)
	if ring_fraction >= 0.0:
		_draw_ring(radius)
	if aimable and not held:
		_draw_aim_hint(radius)
	if corner_icon != null:
		var side := Vector2.ONE * radius * 0.85
		var corner := Rect2(Vector2(radius * 0.2, -radius * 1.1), side)
		_overlay.draw_texture_rect(corner_icon, corner, false)
	if not badge.is_empty():
		_draw_text(badge, Vector2(radius * 0.58, radius * 0.88), BADGE_FONT_SIZE)
	if not caption.is_empty():
		_draw_text(caption, Vector2(0.0, radius + CAPTION_FONT_SIZE * 0.55), CAPTION_FONT_SIZE)


func _draw_cooldown(radius: float) -> void:
	var points := PackedVector2Array([Vector2.ZERO])
	var steps := maxi(2, ceili(RING_SEGMENTS * _cooldown_fraction))
	for index in steps + 1:
		var angle := -PI * 0.5 - TAU * _cooldown_fraction * (1.0 - float(index) / steps)
		points.append(Vector2.from_angle(angle) * radius * 0.82)
	_overlay.draw_colored_polygon(points, SHADE)
	var baseline := Vector2(0.0, COOLDOWN_FONT_SIZE * 0.35)
	_draw_text(str(ceili(_cooldown_seconds)), baseline, COOLDOWN_FONT_SIZE)


func _draw_ring(radius: float) -> void:
	var span := radius + RING_WIDTH_PIXELS * 0.5
	_overlay.draw_arc(
		Vector2.ZERO, span, 0, TAU, RING_SEGMENTS, RING_TRACK, RING_WIDTH_PIXELS, true
	)
	if ring_fraction <= 0.0:
		return
	var start := -PI * 0.5
	var end := start + TAU * minf(ring_fraction, 1.0)
	_overlay.draw_arc(
		Vector2.ZERO, span, start, end, RING_SEGMENTS, ring_color, RING_WIDTH_PIXELS, true
	)


func _draw_aim_hint(radius: float) -> void:
	var span := radius + AIM_HINT_GAP_PIXELS
	_overlay.draw_arc(Vector2.ZERO, span, 0, TAU, RING_SEGMENTS, AIM_HINT_COLOR, 2.0, true)
	for index in 4:
		var ray := Vector2.from_angle(index * TAU / 4.0)
		var side := ray.orthogonal() * AIM_ARROW_PIXELS
		var tip := ray * (span + AIM_ARROW_PIXELS)
		var arrow := PackedVector2Array([tip, ray * span + side, ray * span - side])
		_overlay.draw_colored_polygon(arrow, AIM_HINT_COLOR)


## Centred on `at.x`, with `at.y` on the baseline.
func _draw_text(text: String, at: Vector2, font_size: int) -> void:
	var font: Font = UI_FONTS.HANDWRITING
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var origin := at - Vector2(width * 0.5, 0.0)
	_overlay.draw_string_outline(
		font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, OUTLINE_SIZE, INK
	)
	_overlay.draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, PAPER)
