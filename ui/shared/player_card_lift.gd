class_name PlayerCardLift
extends RefCounted
## Raises a card pinned to something in the world so it never hides Foxy's face when she stands
## behind the thing it names. Keep one per card: it eases the card up and back down.

const GAP_PIXELS := 8.0
## The space Foxy takes up on screen.
const FOXY_HEIGHT_METERS := 2.1
const FOXY_HALF_WIDTH_METERS := 0.7
const PIXELS_PER_SECOND := 900.0

var _pixels := 0.0


## How far up to draw `card` this frame. `at_once` skips the easing, for a card just appearing.
func advance(
	camera: Camera3D, player: Player, card: Rect2, delta: float, at_once: bool = false
) -> float:
	if player == null:
		return _pixels
	var target := _pixels_to_clear(camera, player, card)
	_pixels = target if at_once else move_toward(_pixels, target, PIXELS_PER_SECOND * delta)
	return _pixels


func _pixels_to_clear(camera: Camera3D, player: Player, card: Rect2) -> float:
	var feet := camera.unproject_position(player.global_position)
	var head := camera.unproject_position(player.global_position + Vector3.UP * FOXY_HEIGHT_METERS)
	var half_width := (feet.y - head.y) * FOXY_HALF_WIDTH_METERS / FOXY_HEIGHT_METERS
	var foxy := Rect2(head.x - half_width, head.y, half_width * 2.0, feet.y - head.y)
	if not card.grow(GAP_PIXELS).intersects(foxy):
		return 0.0
	return maxf(card.end.y + GAP_PIXELS - foxy.position.y, 0.0)
