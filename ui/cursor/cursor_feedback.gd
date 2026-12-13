extends Node2D
## Small screen-space accents drawn beneath the native arrow, including while paused.

const PULSE_SECONDS := 0.28
const PULSE_RADIUS_PIXELS := 15.0
const MAX_PULSES := 8
const TRAIL_SECONDS := 0.12
const TRAIL_SPACING_PIXELS := 6.0
const MAX_TRAIL_POINTS := 7
const LINE_WIDTH_PIXELS := 1.5
const ARC_SEGMENTS := 24

var accent := Color(0.96, 0.89, 0.77)
var size_scale := 1.0
var _pulses: Array[Vector3] = []
var _trail: Array[Vector3] = []
var _last_trail_position := Vector2.INF


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	for index in range(_pulses.size() - 1, -1, -1):
		_pulses[index].z += delta / PULSE_SECONDS
		if _pulses[index].z >= 1.0:
			_pulses.remove_at(index)
	for index in range(_trail.size() - 1, -1, -1):
		_trail[index].z += delta / TRAIL_SECONDS
		if _trail[index].z >= 1.0:
			_trail.remove_at(index)
	queue_redraw()
	if _pulses.is_empty() and _trail.is_empty():
		set_process(false)


func _draw() -> void:
	for pulse_position in _pulses:
		var color := accent
		color.a = (1.0 - pulse_position.z) * 0.65
		var radius := lerpf(3.0, PULSE_RADIUS_PIXELS, pulse_position.z) * size_scale
		draw_arc(
			Vector2(pulse_position.x, pulse_position.y),
			radius,
			0,
			TAU,
			ARC_SEGMENTS,
			color,
			LINE_WIDTH_PIXELS * size_scale,
			true
		)
	for index in range(1, _trail.size()):
		var color := accent
		color.a = (1.0 - _trail[index].z) * float(index) / MAX_TRAIL_POINTS * 0.4
		var start := Vector2(_trail[index - 1].x, _trail[index - 1].y)
		var end := Vector2(_trail[index].x, _trail[index].y)
		draw_line(start, end, color, LINE_WIDTH_PIXELS * size_scale, true)


func pulse(at: Vector2, color: Color) -> void:
	accent = color
	if _pulses.size() >= MAX_PULSES:
		_pulses.remove_at(0)
	_pulses.append(Vector3(at.x, at.y, 0.0))
	set_process(true)


func update_pointer(at: Vector2, held: bool, dragging: bool) -> void:
	if not dragging or not held:
		_last_trail_position = Vector2.INF
		return
	var spacing := TRAIL_SPACING_PIXELS * size_scale
	if _last_trail_position != Vector2.INF and _last_trail_position.distance_to(at) < spacing:
		return
	# A new drag starts its own stroke, never a line from the previous drag's endpoint.
	if _last_trail_position == Vector2.INF:
		_trail.clear()
	_last_trail_position = at
	_trail.append(Vector3(at.x, at.y, 0.0))
	if _trail.size() > MAX_TRAIL_POINTS:
		_trail.remove_at(0)
	set_process(true)


func clear() -> void:
	_last_trail_position = Vector2.INF
	if _pulses.is_empty() and _trail.is_empty():
		return
	_pulses.clear()
	_trail.clear()
	queue_redraw()
	set_process(false)
