extends Control
## The ring a held aim button opens: the knob follows the finger, and how far it is pulled
## says how far the Charm goes. It only draws; the overlay owns the finger.

## Finger travel that reaches the far edge of the aim.
const RADIUS_PIXELS := 120.0
const KNOB_RADIUS_PIXELS := 34.0
const RING_SEGMENTS := 72
const FILL := Color(0.09, 0.07, 0.10, 0.42)
const RIM := Color("#ffd36b")
const INK := Color(0.08, 0.03, 0.05, 0.8)
const KNOB := Color("#ffe1a6")

var _pull := Vector2.ZERO


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 4
	visible = false


func _draw() -> void:
	draw_circle(Vector2.ZERO, RADIUS_PIXELS, FILL, true, -1, true)
	draw_arc(Vector2.ZERO, RADIUS_PIXELS, 0, TAU, RING_SEGMENTS, INK, 7.0, true)
	draw_arc(Vector2.ZERO, RADIUS_PIXELS, 0, TAU, RING_SEGMENTS, RIM, 3.0, true)
	var knob := _pull * RADIUS_PIXELS
	draw_line(Vector2.ZERO, knob, Color(RIM, 0.6), 4.0, true)
	draw_circle(knob, KNOB_RADIUS_PIXELS, INK, true, -1, true)
	draw_circle(knob, KNOB_RADIUS_PIXELS - 5.0, KNOB, true, -1, true)


## Opens around `center`, moved inward so the whole ring stays inside `area`.
func open(center: Vector2, area: Vector2) -> void:
	var half := Vector2.ONE * RADIUS_PIXELS
	position = center.clamp(half, (area - half).max(half))
	_pull = Vector2.ZERO
	visible = true
	queue_redraw()


## `drag` is the finger's travel since it landed; returns it as a share of the ring.
func pull(drag: Vector2) -> Vector2:
	_pull = (drag / RADIUS_PIXELS).limit_length()
	queue_redraw()
	return _pull


func close() -> void:
	visible = false
