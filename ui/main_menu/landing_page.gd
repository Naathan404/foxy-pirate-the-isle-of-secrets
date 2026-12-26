class_name MainMenuLanding
extends Control
## First screen of a run, layered over the main menu: tagline and "click any button" prompt.
## It swallows input until a key, mouse, pad or touch press, then reports it and fades away.
## MainMenu owns the logo and buttons underneath; later visits to the menu skip this page.

signal continue_requested

const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")
const BRASS := Color("bc8660")
const PAPER := Color("f5dfaf")
const SHADE := Color(0.05, 0.015, 0.03)
const HALF := 0.5
## Presses before this are swallowed, so a launch click cannot skip the logo intro.
const ARM_SECONDS := 0.6
const REVEAL_START_SECONDS := 1.0
const REVEAL_END_SECONDS := 1.8
const PULSE_PERIOD_SECONDS := 1.8
const PULSE_MIN_ALPHA := 0.6
const PULSE_SCALE := 0.04
const DISMISS_SECONDS := 0.45
const DISMISS_SCALE := 1.2
const SHADE_HEIGHT_RATIO := 0.42
const SHADE_ALPHA := 0.82
const STAR_GAP_PIXELS := 34.0
const STAR_RADIUS_PIXELS := 9.0
const STAR_DRIFT_PIXELS := 6.0
const STAR_INNER_RATIO := 0.22
const STAR_POINTS := 8
const RULE_LENGTH_PIXELS := 90.0
const RULE_GAP_PIXELS := 18.0
const RIPPLE_RADIUS_PIXELS := 150.0
const RIPPLE_WIDTH_PIXELS := 3.0
const RIPPLE_SEGMENTS := 64
const RIPPLE_ECHO_RATIO := 0.6

static var _dismissed_this_run: bool = false

var _clock_seconds: float = 0.0
var _dismissed: bool = false
var _ripple_origin: Vector2
var _ripple_progress: float = 0.0

@onready var _tagline: Label = %Tagline
@onready var _prompt: Label = %Prompt


## Whether the menu being opened is the first one since the game launched.
static func is_pending() -> bool:
	return not _dismissed_this_run


func _ready() -> void:
	_prompt.text = TOUCH_UI.key(_prompt.text)
	_tagline.modulate.a = 0.0
	_prompt.modulate.a = 0.0


func _process(delta: float) -> void:
	_clock_seconds += delta
	if not _dismissed:
		_animate_prompt()
	queue_redraw()


func _input(event: InputEvent) -> void:
	if _dismissed or not _is_press(event):
		return
	get_viewport().set_input_as_handled()
	if _clock_seconds >= ARM_SECONDS:
		_dismiss(event)


func _draw() -> void:
	_draw_shade()
	_draw_ornaments()
	_draw_ripple()


func _is_press(event: InputEvent) -> bool:
	if not event.is_pressed() or event.is_echo():
		return false
	var mouse := event as InputEventMouseButton
	if mouse != null:
		return (
			mouse.button_index < MOUSE_BUTTON_WHEEL_UP
			or mouse.button_index > MOUSE_BUTTON_WHEEL_RIGHT
		)
	return (
		event is InputEventKey or event is InputEventJoypadButton or event is InputEventScreenTouch
	)


func _dismiss(event: InputEvent) -> void:
	_dismissed = true
	_dismissed_this_run = true
	_ripple_origin = _get_press_position(event)
	_prompt.pivot_offset = _prompt.size * HALF
	var tween := create_tween().set_parallel().set_ignore_time_scale(true)
	tween.tween_property(_prompt, "scale", Vector2.ONE * DISMISS_SCALE, DISMISS_SECONDS)
	tween.tween_property(self, "modulate:a", 0.0, DISMISS_SECONDS).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "_ripple_progress", 1.0, DISMISS_SECONDS)
	tween.chain().tween_callback(queue_free)
	continue_requested.emit()


## Mouse and touch ripple where they landed; keys and pads ripple from the prompt.
func _get_press_position(event: InputEvent) -> Vector2:
	var mouse := event as InputEventMouseButton
	if mouse != null:
		return get_global_transform_with_canvas().affine_inverse() * mouse.position
	var touch := event as InputEventScreenTouch
	if touch != null:
		return get_global_transform_with_canvas().affine_inverse() * touch.position
	return _prompt.position + _prompt.size * HALF


func _animate_prompt() -> void:
	var reveal := smoothstep(REVEAL_START_SECONDS, REVEAL_END_SECONDS, _clock_seconds)
	var pulse := _get_pulse()
	_tagline.modulate.a = reveal
	_prompt.modulate.a = reveal * lerpf(PULSE_MIN_ALPHA, 1.0, pulse)
	_prompt.pivot_offset = _prompt.size * HALF
	_prompt.scale = Vector2.ONE * (1.0 + PULSE_SCALE * pulse)


func _get_pulse() -> float:
	return HALF - HALF * cos(TAU * _clock_seconds / PULSE_PERIOD_SECONDS)


## Darkens the sea behind the text so the prompt reads over bright wave art.
func _draw_shade() -> void:
	var top := size.y * (1.0 - SHADE_HEIGHT_RATIO)
	var clear := Color(SHADE, 0.0)
	var solid := Color(SHADE, SHADE_ALPHA)
	draw_polygon(
		PackedVector2Array([Vector2(0, top), Vector2(size.x, top), size, Vector2(0, size.y)]),
		PackedColorArray([clear, clear, solid, solid])
	)


func _draw_ornaments() -> void:
	var alpha := _prompt.modulate.a
	var font := _prompt.get_theme_font(&"font")
	var font_size := _prompt.get_theme_font_size(&"font_size")
	var text_width := (
		font.get_string_size(tr(_prompt.text), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	)
	var center := _prompt.position + _prompt.size * HALF
	var reach := text_width * HALF + STAR_GAP_PIXELS + STAR_DRIFT_PIXELS * _get_pulse()
	for side: float in [-1.0, 1.0]:
		var star := center + Vector2(side * reach, 0)
		_draw_star(star, STAR_RADIUS_PIXELS, Color(PAPER, alpha))
		var rule_start := star + Vector2(side * RULE_GAP_PIXELS, 0)
		var rule_end := rule_start + Vector2(side * RULE_LENGTH_PIXELS, 0)
		draw_line(rule_start, rule_end, Color(BRASS, alpha), 1.0, true)


func _draw_ripple() -> void:
	if not _dismissed:
		return
	var color := Color(PAPER, 1.0 - _ripple_progress)
	for ratio: float in [1.0, RIPPLE_ECHO_RATIO]:
		draw_arc(
			_ripple_origin,
			RIPPLE_RADIUS_PIXELS * _ripple_progress * ratio,
			0.0,
			TAU,
			RIPPLE_SEGMENTS,
			color,
			RIPPLE_WIDTH_PIXELS,
			true
		)


func _draw_star(center: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for index: int in STAR_POINTS:
		var length := radius if index % 2 == 0 else radius * STAR_INNER_RATIO
		points.append(center + Vector2.from_angle(index * TAU / STAR_POINTS - PI * HALF) * length)
	draw_colored_polygon(points, color)
