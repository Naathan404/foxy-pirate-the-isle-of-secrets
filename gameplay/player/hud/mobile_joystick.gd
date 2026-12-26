extends Control
## Compass joystick. The owning overlay places its base and routes the captured finger.

const DEADZONE := 0.16
const RING_SEGMENTS := 64
const RIM := Color("#bd9361")
const PAPER := Color("#ffe1a6")
const INK := Color(0.09, 0.07, 0.10, 0.75)

var direction := Vector2.ZERO:
	set(value):
		if direction != value:
			direction = value
			queue_redraw()


func update_from(point: Vector2) -> void:
	var offset := (point - get_rect().get_center()) / (size.x * 0.35)
	var strength := clampf((offset.length() - DEADZONE) / (1.0 - DEADZONE), 0.0, 1.0)
	direction = offset.normalized() * strength


func _draw() -> void:
	var center := size * 0.5
	var radius := size.x * 0.47
	draw_circle(center + Vector2(0, 3), radius, Color(0, 0, 0, 0.35), true, -1, true)
	draw_circle(center, radius, INK, true, -1, true)
	draw_arc(center, radius, 0, TAU, RING_SEGMENTS, RIM, 2.0, true)
	draw_arc(center, radius * 0.86, 0, TAU, RING_SEGMENTS, Color(RIM, 0.45), 1.0, true)
	for index in 16:
		var ray := Vector2.from_angle(index * TAU / 16)
		var length := 0.58 if index % 4 == 0 else 0.76
		draw_line(center + ray * radius * length, center + ray * radius * 0.84, RIM, 2, true)
	var knob := center + direction * radius * 0.64
	draw_circle(knob, radius * 0.29, Color("#382922"), true, -1, true)
	draw_circle(knob, radius * 0.23, RIM, true, -1, true)
	draw_circle(knob, radius * 0.16, PAPER, false, 1.0, true)
