@tool
extends RefCounted
## Owns zoom and pan for both charts. Only a stationary left click can select a room.

signal room_clicked(room: RoomMapData)

const WHEEL_ZOOM_STEP := 1.15
const DRAG_THRESHOLD_PIXELS := 6.0

var scale := 1.0
var offset := Vector2.ZERO
var dragging := false
var _origin := Vector2.ZERO
var _candidate: RoomMapData
var _button := MOUSE_BUTTON_NONE


func reset() -> void:
	scale = 1.0
	offset = Vector2.ZERO
	cancel_drag()


func cancel_drag() -> void:
	dragging = false
	_candidate = null
	_button = MOUSE_BUTTON_NONE


func pan(motion: InputEventMouseMotion, size: Vector2) -> void:
	var movement := motion.relative
	if _candidate != null:
		movement = motion.position - _origin
		if movement.length() < DRAG_THRESHOLD_PIXELS:
			return
		_candidate = null
	offset += movement
	_clamp_view(size)


func handle_button(
	button: InputEventMouseButton, size: Vector2, max_zoom: float, room: RoomMapData
) -> bool:
	match button.button_index:
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			if button.pressed:
				_candidate = null
				var zoom_in := button.button_index == MOUSE_BUTTON_WHEEL_UP
				var factor := WHEEL_ZOOM_STEP if zoom_in else 1.0 / WHEEL_ZOOM_STEP
				var new_scale := clampf(scale * factor, 1.0, max_zoom)
				offset = button.position - (button.position - offset) * (new_scale / scale)
				scale = new_scale
				_clamp_view(size)
		MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE:
			if button.pressed:
				_origin = button.position
				_button = button.button_index
				_candidate = room if _button == MOUSE_BUTTON_LEFT else null
				dragging = true
			elif button.button_index == _button:
				var clicked := (
					not button.canceled
					and room != null
					and room == _candidate
					and button.position.distance_to(_origin) < DRAG_THRESHOLD_PIXELS
				)
				cancel_drag()
				if clicked:
					room_clicked.emit(room)
		_:
			return false
	return true


func _clamp_view(size: Vector2) -> void:
	# Keep the zoomed chart covering the canvas.
	var slack := size * (scale - 1.0)
	offset = offset.clamp(-slack, Vector2.ZERO)
