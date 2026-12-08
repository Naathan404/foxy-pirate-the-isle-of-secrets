class_name VoyageChart
extends Control
## Painted miniature voyage: PNG shores and ship; chart ink tracks real loading progress.

const TEXT := preload("res://ui/localization/game_text.gd")
const DEPARTURE := preload("res://assets/ui/loading/departure_island.png")
const LANDFALL := preload("res://assets/ui/loading/landfall_island.png")
const SHIP := preload("res://assets/ui/loading/voyage_ship.png")
const PAPER := Color(0.96, 0.85, 0.66)
const BRASS := Color(0.69, 0.48, 0.34)
const RED := Color(0.73, 0.25, 0.27)
const DEPARTURE_CENTER := Vector2(300, 190)
const LANDFALL_CENTER := Vector2(820, 145)
const DEPARTURE_BOX := Vector2(220, 180)
const LANDFALL_BOX := Vector2(250, 190)
const SHIP_BOX := Vector2(118, 118)
const SHIP_BOW_RATIO := Vector2(0.88, 0.68)
const ROUTE_START := DEPARTURE_CENTER + Vector2(12, 22)
const ROUTE_END := LANDFALL_CENTER + Vector2(18, 25)
const ROUTE_CONTROL_A := Vector2(470, 10)
const ROUTE_CONTROL_B := Vector2(620, 265)
const ROUTE_SEGMENTS := 180
const COMPASS_CENTER := Vector2(108, 145)
const SHORE_ALPHA_THRESHOLD := 0.35
const CHART_PARALLAX_PIXELS := 5.0

var _clock := 0.0
var _progress := 0.0
var _pointer := Vector2.ZERO
var _departure_ratio := 0.0
var _arrival_ratio := 1.0
var _panel := StyleBoxFlat.new()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_panel.bg_color = Color(0.07, 0.065, 0.095, 0.83)
	_panel.border_color = Color(BRASS, 0.38)
	_panel.set_border_width_all(1)
	_panel.set_corner_radius_all(22)
	# Clip against actual painted alpha: depart at the shore, stop on first landfall.
	var departure_image := DEPARTURE.get_image()
	var landfall_image := LANDFALL.get_image()
	var departure_rect := _art_rect(DEPARTURE, DEPARTURE_CENTER, DEPARTURE_BOX)
	var landfall_rect := _art_rect(LANDFALL, LANDFALL_CENTER, LANDFALL_BOX)
	var left_shore := false
	for step in ROUTE_SEGMENTS + 1:
		var ratio := float(step) / ROUTE_SEGMENTS
		var point := _raw_route_point(ratio)
		if not left_shore and not _hits_paint(departure_image, departure_rect, point):
			_departure_ratio = ratio
			left_shore = true
		if left_shore and _hits_paint(landfall_image, landfall_rect, point):
			_arrival_ratio = ratio
			break


func animate(clock_seconds: float, progress: float, pointer: Vector2) -> void:
	_clock = clock_seconds
	_progress = clampf(progress, 0.0, 1.0)
	_pointer = pointer
	queue_redraw()


func _draw() -> void:
	draw_style_box(_panel, Rect2(Vector2.ZERO, size))
	draw_set_transform(_pointer * CHART_PARALLAX_PIXELS)
	_draw_sea()
	_draw_compass()
	draw_texture_rect(DEPARTURE, _art_rect(DEPARTURE, DEPARTURE_CENTER, DEPARTURE_BOX), false)
	draw_texture_rect(LANDFALL, _art_rect(LANDFALL, LANDFALL_CENTER, LANDFALL_BOX), false)
	_draw_route()
	_draw_boat()
	_draw_caption(DEPARTURE_CENTER + Vector2(0, 93), TEXT.text("GAME_TEXT_0283"), 18, PAPER)
	_draw_caption(LANDFALL_CENTER + Vector2(0, 108), TEXT.text("GAME_TEXT_0458"), 18, PAPER)
	draw_set_transform(Vector2.ZERO)


func _draw_sea() -> void:
	for row in 4:
		for column in 12:
			var origin := Vector2(210 + column * 64, 45 + row * 64)
			var points := PackedVector2Array()
			for step in 16:
				var x := float(step) * 2.6
				var y := sin(x * 0.1 + _clock * 0.6 + column + row) * 2.2
				points.append(origin + Vector2(x, y))
			draw_polyline(points, Color(BRASS, 0.10), 1.0, true)


func _draw_compass() -> void:
	draw_arc(COMPASS_CENTER, 67, 0, TAU, 96, Color(BRASS, 0.35), 1.0, true)
	draw_arc(COMPASS_CENTER, 57, 0, TAU, 96, Color(BRASS, 0.65), 1.0, true)
	for index in 32:
		var direction := Vector2.UP.rotated(index * TAU / 32.0)
		var inner := 62.0 if index % 4 == 0 else 65.0
		draw_line(
			COMPASS_CENTER + direction * inner, COMPASS_CENTER + direction * 69.0, BRASS, 1.0, true
		)
	for index in 8:
		var direction := Vector2.UP.rotated(index * TAU / 8.0)
		var length := 49.0 if index % 2 == 0 else 30.0
		var side := direction.orthogonal() * 7.0
		var tip := COMPASS_CENTER + direction * length
		draw_colored_polygon(
			PackedVector2Array([COMPASS_CENTER, COMPASS_CENTER + side, tip]),
			RED if index % 2 == 0 else BRASS
		)
		draw_colored_polygon(
			PackedVector2Array([COMPASS_CENTER, COMPASS_CENTER - side, tip]), PAPER
		)
	var needle := Vector2.UP.rotated(_pointer.x * 0.3 + sin(_clock * 0.7) * 0.06)
	draw_line(COMPASS_CENTER - needle * 20.0, COMPASS_CENTER + needle * 43.0, RED, 3, true)
	draw_circle(COMPASS_CENTER, 4, PAPER)
	_draw_caption(COMPASS_CENTER + Vector2(-5, -78), "N", 18, PAPER)
	_draw_caption(COMPASS_CENTER + Vector2(-4, 92), "S", 15, BRASS)
	_draw_caption(COMPASS_CENTER + Vector2(-87, 5), "W", 15, BRASS)
	_draw_caption(COMPASS_CENTER + Vector2(79, 5), "E", 15, BRASS)


func _draw_route() -> void:
	for index in ROUTE_SEGMENTS:
		var from_ratio := float(index) / ROUTE_SEGMENTS
		var to_ratio := float(index + 1) / ROUTE_SEGMENTS
		var start := _route_point(from_ratio)
		var end := _route_point(to_ratio)
		if to_ratio <= _progress:
			draw_line(start, end, Color(RED, 0.08), 7.0, true)
			draw_line(start, end, Color(RED, 0.8), 2.0, true)
		elif index % 9 < 4:
			draw_line(start, end, Color(PAPER, 0.35), 1.4, true)
	for endpoint in [_route_point(0.0), _route_point(1.0)]:
		draw_circle(endpoint, 3.5, PAPER)
		draw_arc(endpoint, 7, 0, TAU, 32, Color(BRASS, 0.7), 1.0, true)


func _draw_boat() -> void:
	var bow := _route_point(_progress)
	bow.y += sin(_clock * 2.0) * 2.0
	# Short curved wakes fade behind the stern instead of expanding rigid circles.
	for stream in [-1.0, 1.0]:
		for segment in 16:
			var ratio := float(segment) / 16.0
			var at := bow + Vector2(-95 + ratio * 60.0, stream * (12 - ratio * 6.0))
			at.y += sin(ratio * PI + _clock * 2.0) * 2.0
			draw_line(at, at + Vector2(4.0, 0), Color(PAPER, ratio * 0.15), 1.3, true)
	var extent := _art_rect(SHIP, Vector2.ZERO, SHIP_BOX).size
	draw_set_transform(bow + _pointer * CHART_PARALLAX_PIXELS, sin(_clock * 1.7) * 0.025)
	draw_texture_rect(SHIP, Rect2(-extent * SHIP_BOW_RATIO, extent), false)
	draw_set_transform(_pointer * CHART_PARALLAX_PIXELS)


func _art_rect(texture: Texture2D, center: Vector2, box: Vector2) -> Rect2:
	var extent := texture.get_size()
	extent *= minf(box.x / extent.x, box.y / extent.y)
	return Rect2(center - extent * 0.5, extent)


func _hits_paint(image: Image, rect: Rect2, point: Vector2) -> bool:
	if not rect.has_point(point):
		return false
	var uv := (point - rect.position) / rect.size
	var pixel := Vector2i(uv * Vector2(image.get_size()))
	pixel = pixel.clamp(Vector2i.ZERO, image.get_size() - Vector2i.ONE)
	return image.get_pixelv(pixel).a >= SHORE_ALPHA_THRESHOLD


func _raw_route_point(ratio: float) -> Vector2:
	return ROUTE_START.bezier_interpolate(ROUTE_CONTROL_A, ROUTE_CONTROL_B, ROUTE_END, ratio)


func _route_point(ratio: float) -> Vector2:
	return _raw_route_point(lerpf(_departure_ratio, _arrival_ratio, ratio))


func _draw_caption(at: Vector2, text: String, font_size: int, color: Color) -> void:
	text = tr(text)
	var font := get_theme_font("font")
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(
		font, at - Vector2(width * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color
	)
