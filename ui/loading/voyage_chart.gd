class_name VoyageChart
extends Control
## Ink chart artwork: the boat follows real loading progress; the sea keeps moving.

const INK := Color(0.14, 0.08, 0.11)
const PAPER := Color(0.96, 0.85, 0.66)
const BRASS := Color(0.69, 0.48, 0.34)
const RED := Color(0.73, 0.18, 0.22)
const ROUTE_START := Vector2(280, 170)
const ROUTE_END := Vector2(690, 112)
const ROUTE_CONTROL_A := Vector2(390, -12)
const ROUTE_CONTROL_B := Vector2(540, 272)
const ROUTE_SEGMENTS := 90
const COMPASS_CENTER := Vector2(106, 138)

var _clock: float = 0.0
var _progress: float = 0.0
var _pointer := Vector2.ZERO


func animate(clock_seconds: float, progress: float, pointer: Vector2) -> void:
	_clock = clock_seconds
	_progress = clampf(progress, 0.0, 1.0)
	_pointer = pointer
	queue_redraw()


func _draw() -> void:
	_draw_sea()
	_draw_compass()
	_draw_island(ROUTE_START + Vector2(-8, 20), 0.72)
	_draw_island(ROUTE_END + Vector2(16, 24), 1.0)
	_draw_route()
	_draw_boat()
	var flag := ROUTE_END + Vector2(24, -15)
	draw_line(flag, flag + Vector2(0, 40), PAPER, 2.0, true)
	draw_colored_polygon(
		PackedVector2Array([flag, flag + Vector2(28, 7), flag + Vector2(0, 16)]), RED
	)
	_draw_caption(Vector2(240, 236), "DEPARTURE", 14, BRASS)
	_draw_caption(Vector2(650, 205), "LANDFALL", 14, BRASS)


func _draw_sea() -> void:
	for row in 5:
		for column in 9:
			var origin := Vector2(196 + column * 69, 34 + row * 47)
			origin += _pointer * 4.0
			var points := PackedVector2Array()
			for step in 12:
				var x := float(step) * 3.0
				var y := sin(x * 0.16 + _clock * 1.3 + column + row) * 2.4
				points.append(origin + Vector2(x, y))
			draw_polyline(points, Color(BRASS, 0.19), 1.0, true)
	# Tiny drifting flecks echo the menu's embers without allocating particles per frame.
	for index in 18:
		var x := fposmod(index * 97.0 + _clock * 5.0, 780.0) + 20.0
		var y := fposmod(index * 61.0 - _clock * 3.0, 242.0) + 8.0
		var alpha := (sin(_clock + index) + 1.0) * 0.12
		draw_circle(Vector2(x, y), 1.2, Color(PAPER, alpha))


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


func _draw_island(center: Vector2, island_scale: float) -> void:
	var coast := PackedVector2Array()
	for index in 49:
		var angle := index * TAU / 48.0
		var radius := 1.0 + sin(angle * 5.0) * 0.14 + cos(angle * 7.0) * 0.1
		coast.append(center + Vector2(cos(angle) * 50, sin(angle) * 23) * radius * island_scale)
	draw_colored_polygon(coast, INK)
	draw_polyline(coast, BRASS, 1.5, true)
	var tide := 1.12 + sin(_clock * 1.5) * 0.04
	var ring := PackedVector2Array()
	for point in coast:
		ring.append(center + (point - center) * tide)
	draw_polyline(ring, Color(BRASS, 0.22), 1.0, true)
	# A small hand-inked palm on each coast.
	var base := center + Vector2(-12, 0) * island_scale
	var crown := base + Vector2(7, -38) * island_scale
	draw_line(base, crown, BRASS, 3 * island_scale, true)
	for index in 5:
		var angle := -PI + index * PI / 4.0
		var tip := crown + Vector2(cos(angle) * 23, sin(angle) * 13 + 6) * island_scale
		draw_line(crown, tip, PAPER, 2 * island_scale, true)


func _draw_route() -> void:
	for index in ROUTE_SEGMENTS:
		var from_ratio := float(index) / ROUTE_SEGMENTS
		var to_ratio := float(index + 1) / ROUTE_SEGMENTS
		var from := _route_point(from_ratio)
		var to := _route_point(to_ratio)
		if to_ratio <= _progress:
			draw_line(from, to, Color(RED, 0.14), 9.0, true)
			draw_line(from, to, RED, 2.0, true)
		elif index % 5 < 2:
			draw_line(from, to, Color(PAPER, 0.35), 1.5, true)
	for endpoint in [ROUTE_START, ROUTE_END]:
		draw_arc(endpoint, 5, 0, TAU, 24, PAPER, 1.5, true)


func _draw_boat() -> void:
	var boat := _route_point(lerpf(0.04, 0.95, _progress))
	boat.y += sin(_clock * 2.5) * 3.0
	for index in 3:
		var ripple := fposmod(_clock * 0.5 + index / 3.0, 1.0)
		draw_arc(
			boat + Vector2(0, 11),
			12 + ripple * 21,
			0.15,
			PI - 0.15,
			24,
			Color(BRASS, (1.0 - ripple) * 0.4),
			1.0,
			true
		)
	draw_set_transform(boat, sin(_clock * 2.0) * 0.035)
	var hull := PackedVector2Array(
		[Vector2(-28, 1), Vector2(30, 1), Vector2(17, 16), Vector2(-17, 16)]
	)
	draw_colored_polygon(hull, RED)
	hull.append(hull[0])
	draw_polyline(hull, PAPER, 1.5, true)
	draw_line(Vector2(0, 2), Vector2(0, -56), BRASS, 2.5, true)
	var billow := sin(_clock * 2.0) * 2.0
	var sail := PackedVector2Array(
		[Vector2(-3, -51), Vector2(-3, -7), Vector2(-34 - billow, -7), Vector2(-27, -25)]
	)
	draw_colored_polygon(sail, PAPER)
	draw_colored_polygon(
		PackedVector2Array([Vector2(4, -45), Vector2(4, -9), Vector2(27 + billow, -9)]),
		Color(0.76, 0.55, 0.4)
	)
	draw_colored_polygon(
		PackedVector2Array([Vector2(0, -57), Vector2(19, -52), Vector2(0, -47)]), RED
	)
	draw_set_transform(Vector2.ZERO)


func _route_point(ratio: float) -> Vector2:
	return ROUTE_START.bezier_interpolate(ROUTE_CONTROL_A, ROUTE_CONTROL_B, ROUTE_END, ratio)


func _draw_caption(at: Vector2, text: String, font_size: int, color: Color) -> void:
	draw_string(get_theme_font("font"), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
