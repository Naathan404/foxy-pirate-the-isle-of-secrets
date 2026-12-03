@tool
extends Control
## Ink, compass engraving and quiet glints behind the menu wordmark.

const INK := Color("67232e")
const INK_SHADOW := Color("310f1b")
const BRASS := Color("bc8660")
const PAPER := Color("f5dfaf")
const COMPASS_CENTER := Vector2(210, 105)
const COMPASS_RADIUS_PIXELS := 94.0
const SPARK_COUNT := 12
const SPARK_CYCLE_SECONDS := 5.5
const BANNER_REVEAL_START_SECONDS := 0.2
const BANNER_REVEAL_END_SECONDS := 0.9
const SUBTITLE_REVEAL_START_SECONDS := 0.7
const SUBTITLE_REVEAL_END_SECONDS := 1.4
const SPARK_POSITIONS := [Vector2(64, 93), Vector2(354, 121), Vector2(210, 17)]

var _clock_seconds := 0.0

@onready var _pirate: Label = %Pirate
@onready var _subtitle: Label = $Subtitle


func _ready() -> void:
	if not Engine.is_editor_hint():
		_pirate.modulate.a = 0
		_subtitle.modulate.a = 0


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_clock_seconds += delta
	_pirate.modulate.a = _banner_reveal()
	_subtitle.modulate.a = smoothstep(
		SUBTITLE_REVEAL_START_SECONDS, SUBTITLE_REVEAL_END_SECONDS, _clock_seconds
	)
	queue_redraw()


func _draw() -> void:
	_draw_compass()
	_draw_banner()
	_draw_dividers()
	_draw_sparks()


func _draw_compass() -> void:
	var engraving := Color(BRASS, 0.22)
	draw_arc(COMPASS_CENTER, COMPASS_RADIUS_PIXELS, 0, TAU, 128, engraving, 1, true)
	draw_arc(COMPASS_CENTER, 86, PI * 1.03, PI * 1.97, 64, Color(BRASS, 0.36), 1, true)
	for tick in range(32):
		var direction := Vector2.from_angle(TAU * tick / 32.0)
		var tick_length := 8.0 if tick % 4 == 0 else 3.0
		draw_line(
			COMPASS_CENTER + direction * (COMPASS_RADIUS_PIXELS + 3),
			COMPASS_CENTER + direction * (COMPASS_RADIUS_PIXELS + 3 + tick_length),
			engraving,
			1,
			true
		)
	# The north point remains visible above the lettering, like a chartmaker's stamp.
	_draw_star(Vector2(210, 17), 15, Color(BRASS, 0.85))


func _draw_banner() -> void:
	var ribbon := PackedVector2Array(
		[
			Vector2(44, 147),
			Vector2(94, 149),
			Vector2(118, 142),
			Vector2(210, 146),
			Vector2(306, 142),
			Vector2(376, 148),
			Vector2(361, 171),
			Vector2(382, 201),
			Vector2(309, 207),
			Vector2(213, 211),
			Vector2(113, 208),
			Vector2(38, 201),
			Vector2(57, 177),
		]
	)
	var reveal_scale := Vector2(_banner_reveal(), 1)
	var reveal_origin := Vector2(size.x * (1 - reveal_scale.x) * 0.5, 0)
	draw_set_transform(reveal_origin + Vector2(0, 5), 0, reveal_scale)
	draw_colored_polygon(ribbon, INK_SHADOW)
	draw_set_transform(reveal_origin, 0, reveal_scale)
	draw_colored_polygon(ribbon, INK)
	draw_polyline(
		PackedVector2Array(
			[
				Vector2(67, 151),
				Vector2(115, 147),
				Vector2(210, 151),
				Vector2(307, 147),
				Vector2(351, 151),
			]
		),
		Color(BRASS, 0.55),
		1,
		true
	)
	draw_polyline(
		PackedVector2Array(
			[
				Vector2(65, 199),
				Vector2(114, 203),
				Vector2(213, 206),
				Vector2(309, 202),
				Vector2(350, 198),
			]
		),
		Color(BRASS, 0.38),
		1,
		true
	)

	draw_set_transform(Vector2.ZERO)


func _draw_dividers() -> void:
	for side in [-1.0, 1.0]:
		var center := Vector2(210 + side * 136, 243)
		draw_line(center, center + Vector2(side * 34, 0), Color(BRASS, 0.6), 1, true)
		_draw_star(center + Vector2(side * 42, 0), 4, BRASS)


func _draw_sparks() -> void:
	for index in range(SPARK_COUNT):
		var phase := fposmod(_clock_seconds / SPARK_CYCLE_SECONDS + index * 0.618, 1.0)
		var angle := index * 2.4
		var origin := COMPASS_CENTER + Vector2(cos(angle) * 164, sin(angle) * 90)
		var point := origin + Vector2(sin(phase * PI) * 5, -phase * 24)
		var opacity := sin(phase * PI) * 0.5
		draw_circle(point, 3, Color(BRASS, opacity * 0.06))
		draw_circle(point, 1, Color(PAPER, opacity), true, -1, true)
	for index in range(SPARK_POSITIONS.size()):
		var pulse := pow(maxf(0, sin(_clock_seconds * 1.3 + index * 2.1)), 8)
		var point: Vector2 = SPARK_POSITIONS[index]
		draw_circle(point, 10, Color(BRASS, pulse * 0.035))
		_draw_star(point, 3 + pulse * 4, Color(PAPER, 0.15 + pulse * 0.65))


func _draw_star(center: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(8):
		var length := radius if index % 2 == 0 else radius * 0.22
		points.append(center + Vector2.from_angle(index * TAU / 8 - PI / 2) * length)
	draw_colored_polygon(points, color)


func _banner_reveal() -> float:
	if Engine.is_editor_hint():
		return 1.0
	return smoothstep(BANNER_REVEAL_START_SECONDS, BANNER_REVEAL_END_SECONDS, _clock_seconds)
