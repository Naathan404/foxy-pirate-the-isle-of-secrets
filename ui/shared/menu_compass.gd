extends Control
## Brass chart engraving and a slow glint, shared by the pause and settings panels.

const BRASS := Color("#c89162")
const PAPER := Color("#f9dfae")
const TICKS := 48
const RING_SEGMENTS := 96
const GLINT_PERIOD_SECONDS := 7.0

var _elapsed_seconds := 0.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_elapsed_seconds += delta
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(center.x, center.y) * 0.88
	if radius <= 0:
		return
	var engraving := Color(BRASS, 0.24)
	draw_arc(center, radius, 0, TAU, RING_SEGMENTS, engraving, 1.0, true)
	draw_arc(center, radius * 0.9, 0, TAU, RING_SEGMENTS, engraving, 1.0, true)
	for tick in TICKS:
		var ray := Vector2.from_angle(tick * TAU / TICKS)
		var inner := 0.91 if tick % 6 == 0 else 0.96
		draw_line(center + ray * radius * inner, center + ray * radius, engraving, 1.0, true)

	for point in 8:
		var ray := Vector2.from_angle(point * TAU / 8)
		var reach := radius * (0.77 if point % 2 == 0 else 0.45)
		var shoulder := ray.orthogonal() * radius * 0.105
		var tip := center + ray * reach
		draw_colored_polygon(
			PackedVector2Array([center, center + shoulder, tip]), Color(BRASS, 0.21)
		)
		draw_colored_polygon(
			PackedVector2Array([center, center - shoulder, tip]), Color(PAPER, 0.12)
		)
	draw_circle(center, radius * 0.07, Color(BRASS, 0.45), false, 1.0, true)

	for index in 3:
		var phase := fposmod(_elapsed_seconds / GLINT_PERIOD_SECONDS + index / 3.0, 1.0)
		var point := center + Vector2.from_angle(phase * TAU) * radius
		var light := pow(sin(phase * PI), 4.0)
		var extent := radius * 0.065 * light
		draw_circle(point, extent * 1.7, Color(BRASS, light * 0.075), true, -1.0, true)
		draw_line(
			point - Vector2.RIGHT * extent,
			point + Vector2.RIGHT * extent,
			Color(PAPER, light * 0.55),
			1.0,
			true
		)
		draw_line(
			point - Vector2.DOWN * extent,
			point + Vector2.DOWN * extent,
			Color(PAPER, light * 0.55),
			1.0,
			true
		)
