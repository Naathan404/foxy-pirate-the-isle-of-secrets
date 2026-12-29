extends Control
## Screen-space tidal rings and motes, driven by the pearl presentation's timeline.

const RING_SEGMENTS := 80
const MOTE_COUNT := 28
const RAY_COUNT := 12
const TRAIL_STEPS := 20
const GOLDEN_ANGLE := 2.399963
const HALO_LAYERS := 8
const HALO_ALPHA := 0.018
const MOTE_RADIUS_PIXELS := 110.0
const RAY_LENGTH_PIXELS := 38.0
const FLIGHT_ARC_PIXELS := 65.0
const IMPACT_RADIUS_PIXELS := 145.0

@export var accent := Color("8cf3e4")
@export var core := Color("fff0d3")

var center := Vector2.ZERO
var destination := Vector2.ZERO
var reveal := 0.0
var flight := 0.0
var impact := -1.0
var opacity := 0.0
var clock := 0.0


func _draw() -> void:
	if opacity > 0.0:
		_draw_halo()
		_draw_rings()
		_draw_motes()
		if flight > 0.0 and flight < 1.0:
			_draw_trail()
	if impact >= 0.0 and impact < 1.0:
		_draw_impact()


func flight_point(progress: float) -> Vector2:
	var point := center.lerp(destination, progress)
	point.y -= sin(progress * PI) * FLIGHT_ARC_PIXELS
	return point


func _draw_halo() -> void:
	var point := flight_point(flight)
	for layer_index in range(HALO_LAYERS, 0, -1):
		var radius := float(layer_index) * 15.0 * (1.0 - flight * 0.6)
		draw_circle(point, radius, Color(accent, opacity * HALO_ALPHA))
	for index in RAY_COUNT:
		var angle := TAU * index / RAY_COUNT + clock * 0.12
		var direction := Vector2.from_angle(angle)
		var inner := direction * 70.0
		var outer := direction * (70.0 + RAY_LENGTH_PIXELS * reveal)
		draw_line(center + inner, center + outer, Color(core, opacity * 0.28), 1.5, true)


func _draw_rings() -> void:
	for index in 3:
		var radius := lerpf(30.0, 105.0 + index * 13.0, reveal)
		var ring := PackedVector2Array()
		for step in RING_SEGMENTS + 1:
			var angle := TAU * step / RING_SEGMENTS
			var ripple := sin(angle * 5.0 + clock * 2.0 + index) * 3.0
			ring.append(center + Vector2.from_angle(angle) * (radius + ripple))
		draw_polyline(ring, Color(accent, opacity * (0.42 - index * 0.1)), 1.5, true)


func _draw_motes() -> void:
	for index in MOTE_COUNT:
		var phase := fposmod(clock * 0.22 + float(index) / MOTE_COUNT, 1.0)
		var angle := index * GOLDEN_ANGLE + clock * 0.45
		var radius := MOTE_RADIUS_PIXELS * (1.0 - phase * 0.65)
		var point := center + Vector2.from_angle(angle) * radius * reveal
		point.y -= phase * 45.0
		point = point.lerp(flight_point(flight), flight)
		var alpha := sin(phase * PI) * opacity
		var arm := Vector2(3.0, 0.0)
		draw_line(point - arm, point + arm, Color(core, alpha), 1.2, true)
		draw_line(
			point - arm.orthogonal(), point + arm.orthogonal(), Color(accent, alpha), 1.2, true
		)


func _draw_trail() -> void:
	for index in TRAIL_STEPS:
		var fraction := float(index) / TRAIL_STEPS
		var progress := maxf(0.0, flight - fraction * 0.22)
		draw_circle(
			flight_point(progress),
			lerpf(6.0, 1.0, fraction),
			Color(accent, opacity * (1.0 - fraction) * 0.35)
		)


func _draw_impact() -> void:
	var alpha := 1.0 - impact
	for index in 2:
		var radius := maxf(1.0, impact * IMPACT_RADIUS_PIXELS - index * 24.0)
		draw_arc(
			destination, radius, 0.0, TAU, RING_SEGMENTS, Color(accent, alpha * 0.7), 2.0, true
		)
	for index in RAY_COUNT:
		var direction := Vector2.from_angle(TAU * index / RAY_COUNT)
		var point := destination + direction * impact * IMPACT_RADIUS_PIXELS
		draw_line(point, point + direction * 14.0 * alpha, Color(core, alpha), 2.0, true)
