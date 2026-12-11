class_name TortugaForgeCardBack
extends Control
## Back of a Forge card, drawn from shared UI art: torn paper, a lattice of alternating hammer
## and anvil marks and a compass medallion holding one of the two.

enum Emblem { HAMMER, ANVIL }

const PAPER := preload("res://assets/ui/HUD_Fox/Rewards/Reward_Card_Paper.png")
const HAMMER := preload("res://assets/ui/HUD_Fox/Shop/Forge_Icon_Selected.png")
const ANVIL := preload("res://assets/ui/HUD_Fox/Shop/Craft_Icon_Selected.png")
const SPARK := preload("res://assets/ui/HUD_Fox/Weapons/Deco_2.png")
const PAPER_TINT := Color(1.22, 1.1, 1.14)
const SHADOW_TINT := Color(0.0, 0.0, 0.0, 0.45)
const SHADOW_OFFSET := Vector2(5, 8)
const CRIMSON := Color(0.6, 0.16, 0.2)
const DEEP_CRIMSON := Color(0.3, 0.07, 0.11)
const BRASS := Color(0.77, 0.61, 0.53)
const CREAM := Color(0.98, 0.91, 0.82)
const LATTICE_ALPHA := 0.24
const FRAME_MARGIN := 11.0
## The paper's torn lower edge needs more room than its other three sides.
const FRAME_BOTTOM_MARGIN := 24.0
const INNER_FRAME_GAP := 6.0
const LATTICE_COLUMNS := 4
const LATTICE_ROWS := 6
## Sizes below are fractions of the card width.
const LATTICE_ICON_RATIO := 0.13
const MEDALLION_RATIO := 0.25
const EMBLEM_RATIO := 0.34
const CORNER_SPARK_RATIO := 0.1
const COMPASS_POINTS := 8
const COMPASS_LONG := 1.42
const COMPASS_SHORT := 1.22
const COMPASS_HALF_WIDTH_RADIANS := 0.13
const ARC_SEGMENTS := 48

var emblem: Emblem = Emblem.HAMMER:
	set(value):
		emblem = value
		queue_redraw()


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
	draw_rect(frame, CRIMSON, false, 3.0)
	draw_rect(frame.grow(-INNER_FRAME_GAP), Color(BRASS, 0.7), false, 1.0)
	var center := frame.get_center()
	var radius := size.x * MEDALLION_RATIO
	_draw_lattice(frame.grow(-INNER_FRAME_GAP * 2.0), center, radius * COMPASS_LONG)
	_draw_medallion(center, radius)
	var spark := Vector2.ONE * size.x * CORNER_SPARK_RATIO
	for corner: Vector2 in [
		frame.position,
		Vector2(frame.end.x, frame.position.y),
		Vector2(frame.position.x, frame.end.y),
		frame.end,
	]:
		draw_texture_rect(SPARK, Rect2(corner - spark * 0.5, spark), false)


func _draw_lattice(area: Rect2, center: Vector2, clear_radius: float) -> void:
	var cell := area.size / Vector2(LATTICE_COLUMNS, LATTICE_ROWS)
	var icon := Vector2.ONE * size.x * LATTICE_ICON_RATIO
	for row in LATTICE_ROWS:
		for column in LATTICE_COLUMNS:
			var point := area.position + cell * (Vector2(column, row) + Vector2.ONE * 0.5)
			if point.distance_to(center) < clear_radius:
				continue
			var hammer := (row + column + int(emblem)) % 2 == 0
			draw_texture_rect(
				HAMMER if hammer else ANVIL,
				Rect2(point - icon * 0.5, icon),
				false,
				Color(BRASS, LATTICE_ALPHA)
			)


func _draw_medallion(center: Vector2, radius: float) -> void:
	for index in COMPASS_POINTS:
		var angle := TAU * index / COMPASS_POINTS - PI * 0.5
		var reach := COMPASS_LONG if index % 2 == 0 else COMPASS_SHORT
		draw_colored_polygon(
			PackedVector2Array(
				[
					center + Vector2.from_angle(angle) * radius * reach,
					center + Vector2.from_angle(angle + COMPASS_HALF_WIDTH_RADIANS) * radius,
					center + Vector2.from_angle(angle - COMPASS_HALF_WIDTH_RADIANS) * radius,
				]
			),
			CRIMSON
		)
	draw_circle(center, radius, DEEP_CRIMSON, true, -1.0, true)
	draw_arc(center, radius, 0.0, TAU, ARC_SEGMENTS, BRASS, 3.0, true)
	draw_arc(center, radius - 6.0, 0.0, TAU, ARC_SEGMENTS, Color(BRASS, 0.55), 1.0, true)
	var icon := Vector2.ONE * size.x * EMBLEM_RATIO
	draw_texture_rect(
		HAMMER if emblem == Emblem.HAMMER else ANVIL, Rect2(center - icon * 0.5, icon), false, CREAM
	)
