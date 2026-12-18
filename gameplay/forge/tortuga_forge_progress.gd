extends Control
## Glowing bar over the action button while Tortuga works, so the wait never looks like a
## frozen game: it fills, a shine keeps running along it and every hammer blow flares it up.

const TROUGH_COLOR := Color(0.1, 0.05, 0.045)
const BORDER_COLOR := Color(0.77, 0.61, 0.53)
const COOL_COLOR := Color(0.62, 0.17, 0.08)
const HOT_COLOR := Color(1.0, 0.6, 0.2)
const SHINE_COLOR := Color(1.0, 0.9, 0.62, 0.4)
const FLARE_COLOR := Color(1.0, 0.95, 0.8)
const BORDER_PIXELS := 2.0
const INSET_PIXELS := 5.0
const SHINE_WIDTH_PIXELS := 46.0
const SHINE_PERIOD_SECONDS := 0.9
const FLARE_FADE_PER_SECOND := 3.5

var _progress := 0.0
var _clock_seconds := 0.0
var _flare := 0.0


func _ready() -> void:
	hide()
	set_process(false)


func start() -> void:
	_progress = 0.0
	_clock_seconds = 0.0
	_flare = 0.0
	show()
	set_process(true)


func stop() -> void:
	hide()
	set_process(false)


func set_progress(value: float) -> void:
	_progress = value


func flare() -> void:
	_flare = 1.0


func _process(delta: float) -> void:
	_clock_seconds += delta
	_flare = move_toward(_flare, 0.0, FLARE_FADE_PER_SECOND * delta)
	queue_redraw()


func _draw() -> void:
	var frame := Rect2(Vector2.ZERO, size)
	draw_rect(frame, TROUGH_COLOR)
	draw_rect(frame.grow(-BORDER_PIXELS * 0.5), BORDER_COLOR, false, BORDER_PIXELS)
	var trough := frame.grow(-INSET_PIXELS)
	var width := trough.size.x * _progress
	if width <= 0.0:
		return
	var left := COOL_COLOR.lerp(FLARE_COLOR, _flare)
	var right := COOL_COLOR.lerp(HOT_COLOR, _progress).lerp(FLARE_COLOR, _flare)
	var fill := Rect2(trough.position, Vector2(width, trough.size.y))
	_draw_gradient(fill, left, right)
	var travel := fmod(_clock_seconds, SHINE_PERIOD_SECONDS) / SHINE_PERIOD_SECONDS
	var start := trough.position.x + travel * (width + SHINE_WIDTH_PIXELS) - SHINE_WIDTH_PIXELS
	var shine := Rect2(start, trough.position.y, SHINE_WIDTH_PIXELS, trough.size.y)
	_draw_gradient(shine.intersection(fill), Color(SHINE_COLOR, 0.0), SHINE_COLOR)


func _draw_gradient(rect: Rect2, left: Color, right: Color) -> void:
	if not rect.has_area():
		return
	var corners := PackedVector2Array(
		[
			rect.position,
			Vector2(rect.end.x, rect.position.y),
			rect.end,
			Vector2(rect.position.x, rect.end.y),
		]
	)
	draw_polygon(corners, PackedColorArray([left, right, right, left]))
