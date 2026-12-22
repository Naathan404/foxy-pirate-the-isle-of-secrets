class_name InventoryCharmDrag
extends Node
## Drag and drop for the Charms page. It only reports what was dropped where; the page passes the
## request to CharmSocketManager, which owns every equip rule.

signal drag_started(charm_id: StringName)
signal drag_ended
signal socket_hovered(socket_id: int)
signal charm_dropped(charm_id: StringName, socket_id: int)
signal charm_returned(socket_id: int)

const OWNER_KEY := "charm_drag"
const CHARM_KEY := "charm_id"
const SOCKET_KEY := "from_socket"
const CENTER_RATIO := 0.5

@export_range(32.0, 128.0, 1.0, "suffix:px") var preview_size_pixels: float = 84.0
@export_range(0.0, 1.0, 0.01) var preview_alpha: float = 0.85

var _dragging: bool = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END and _dragging:
		_dragging = false
		drag_ended.emit()


## `get_charm` returns the CharmData the cell offers right now, or null when it has none to drag.
func bind_cell(cell: Control, get_charm: Callable) -> void:
	cell.set_drag_forwarding(
		_start_drag.bind(cell, get_charm, CharmConstants.SocketId.UNASSIGNED), _can_return, _return
	)


## `is_open` tells whether the socket is unlocked.
func bind_socket(button: Control, socket_id: int, get_charm: Callable, is_open: Callable) -> void:
	button.set_drag_forwarding(
		_start_drag.bind(button, get_charm, socket_id),
		_can_socket.bind(socket_id, is_open),
		_socket.bind(socket_id)
	)


## Dropping a socketed Charm here takes it out of its socket.
func bind_return_area(area: Control) -> void:
	area.set_drag_forwarding(Callable(), _can_return, _return)


func is_dragging() -> bool:
	return _dragging


## Called when the page hides or the menu closes, so an in-flight drag cannot land later.
func cancel() -> void:
	if _dragging:
		get_viewport().gui_cancel_drag()


func _start_drag(
	_at_position: Vector2, source: Control, get_charm: Callable, from_socket: int
) -> Variant:
	var definition := get_charm.call() as CharmData
	if definition == null:
		return null
	source.set_drag_preview(_build_preview(definition.sprite))
	_dragging = true
	drag_started.emit(definition.charm_id)
	return {OWNER_KEY: self, CHARM_KEY: definition.charm_id, SOCKET_KEY: from_socket}


func _build_preview(texture: Texture2D) -> Control:
	var preview := Control.new()
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := TextureRect.new()
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size = Vector2.ONE * preview_size_pixels
	icon.position = -icon.size * CENTER_RATIO
	icon.modulate.a = preview_alpha
	preview.add_child(icon)
	return preview


func _is_own(data: Variant) -> bool:
	return data is Dictionary and data.get(OWNER_KEY) == self


func _can_socket(_at_position: Vector2, data: Variant, socket_id: int, is_open: Callable) -> bool:
	if not _is_own(data) or data[SOCKET_KEY] == socket_id or not bool(is_open.call()):
		return false
	socket_hovered.emit(socket_id)
	return true


func _socket(_at_position: Vector2, data: Variant, socket_id: int) -> void:
	charm_dropped.emit(data[CHARM_KEY], socket_id)


func _can_return(_at_position: Vector2, data: Variant) -> bool:
	return _is_own(data) and data[SOCKET_KEY] != CharmConstants.SocketId.UNASSIGNED


func _return(_at_position: Vector2, data: Variant) -> void:
	charm_returned.emit(data[SOCKET_KEY])
