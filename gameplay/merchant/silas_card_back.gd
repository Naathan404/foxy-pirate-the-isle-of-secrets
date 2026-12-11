class_name SilasCardBack
extends Control
## Back of a crate card: Silas's own marks. A hermit crab in the medallion, and around it the
## tools of his trade: coin, scales, key, lantern and money sack.

const PAPER := preload("res://assets/ui/HUD_Fox/Rewards/Reward_Card_Paper.png")
const SPARK := preload("res://assets/ui/HUD_Fox/Weapons/Deco_2.png")
const CRAB := preload("res://assets/ui/silas_shop/marks/crab.svg")
const MARKS: Array[Texture2D] = [
	preload("res://assets/ui/silas_shop/marks/coin.svg"),
	preload("res://assets/ui/silas_shop/marks/scales.svg"),
	preload("res://assets/ui/silas_shop/marks/key.svg"),
	preload("res://assets/ui/silas_shop/marks/lantern.svg"),
	preload("res://assets/ui/silas_shop/marks/sack.svg"),
]
const PAPER_TINT := Color(1.18, 1.08, 1.22)
const SHADOW_TINT := Color(0.0, 0.0, 0.0, 0.45)
const SHADOW_OFFSET := Vector2(5, 8)
const GOLD := Color(0.86, 0.65, 0.34)
const PLUM := Color(0.23, 0.11, 0.2)
const CREAM := Color(0.98, 0.91, 0.82)
const FRAME_MARGIN := 11.0
## The paper's torn lower edge needs more room than its other three sides.
const FRAME_BOTTOM_MARGIN := 24.0
## Spacing of the dashed "rope" stitched inside the frame.
const ROPE_GAP := 6.0
const ROPE_DASH := 5.0
const LATTICE_COLUMNS := 4
const LATTICE_ROWS := 6
## Sizes below are fractions of the card width.
const MARK_RATIO := 0.14
const MEDALLION_RATIO := 0.25
const EMBLEM_RATIO := 0.37
const CORNER_SPARK_RATIO := 0.1
const COIN_STUDS := 16
const ARC_SEGMENTS := 48


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var card := Rect2(Vector2.ZERO, size)
	draw_texture_rect(PAPER, Rect2(SHADOW_OFFSET, size), false, SHADOW_TINT)
	draw_texture_rect(PAPER, card, false, PAPER_TINT)
	var frame := Rect2(
		Vector2.ONE * FRAME_MARGIN,
		size - Vector2(FRAME_MARGIN * 2.0, FRAME_MARGIN + FRAME_BOTTOM_MARGIN)
	)
	draw_rect(frame, GOLD, false, 3.0)
	var rope := frame.grow(-ROPE_GAP)
	var corners: Array[Vector2] = [
		rope.position,
		Vector2(rope.end.x, rope.position.y),
		rope.end,
		Vector2(rope.position.x, rope.end.y),
	]
	for index in corners.size():
		draw_dashed_line(
			corners[index], corners[(index + 1) % corners.size()], Color(GOLD, 0.7), 1.5, ROPE_DASH
		)
	var center := frame.get_center()
	var radius := size.x * MEDALLION_RATIO
	_draw_marks(rope.grow(-ROPE_GAP), center, radius * 1.4)
	_draw_medallion(center, radius)
	var spark := Vector2.ONE * size.x * CORNER_SPARK_RATIO
	for corner: Vector2 in [
		frame.position,
		Vector2(frame.end.x, frame.position.y),
		Vector2(frame.position.x, frame.end.y),
		frame.end,
	]:
		draw_texture_rect(SPARK, Rect2(corner - spark * 0.5, spark), false, GOLD)


func _draw_marks(area: Rect2, center: Vector2, clear_radius: float) -> void:
	var cell := area.size / Vector2(LATTICE_COLUMNS, LATTICE_ROWS)
	var mark := Vector2.ONE * size.x * MARK_RATIO
	for row in LATTICE_ROWS:
		for column in LATTICE_COLUMNS:
			var point := area.position + cell * (Vector2(column, row) + Vector2.ONE * 0.5)
			if point.distance_to(center) < clear_radius:
				continue
			var texture := MARKS[(row * 2 + column) % MARKS.size()]
			draw_texture_rect(texture, Rect2(point - mark * 0.5, mark), false, Color(GOLD, 0.34))


## A big coin: studded rim around Silas's crab.
func _draw_medallion(center: Vector2, radius: float) -> void:
	draw_circle(center, radius + 8.0, GOLD, true, -1.0, true)
	for index in COIN_STUDS:
		var point := center + Vector2.from_angle(TAU * index / COIN_STUDS) * (radius + 4.0)
		draw_circle(point, 1.8, PLUM, true, -1.0, true)
	draw_circle(center, radius, PLUM, true, -1.0, true)
	draw_arc(center, radius - 5.0, 0.0, TAU, ARC_SEGMENTS, Color(GOLD, 0.6), 1.0, true)
	var emblem := Vector2.ONE * size.x * EMBLEM_RATIO
	draw_texture_rect(CRAB, Rect2(center - emblem * 0.5, emblem), false, CREAM)
