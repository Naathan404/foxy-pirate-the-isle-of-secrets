extends "res://gameplay/charms/progression/charm_unlock_presentation.gd"
## The Charm reveal opened by a secret code: no pickup in the world, and the code can be typed
## on a gamepad, so the south button confirms as well as Space.

signal finished

## The Charm rises from just above Foxy's head.
const ORIGIN_OFFSET := Vector3(0.0, 1.6, 0.0)
const CONFIRM_BUTTON := JOY_BUTTON_A


func _input(event: InputEvent) -> void:
	if _restored or not event is InputEventJoypadButton:
		super(event)
		return
	var button := event as InputEventJoypadButton
	if phase == Phase.WAITING and button.pressed and button.button_index == CONFIRM_BUTTON:
		phase = Phase.OUTRO
		elapsed = 0.0
		_confirm_sound.play()
	get_viewport().set_input_as_handled()


func begin_secret(gift: CharmData, actor: Player) -> void:
	charm = gift
	_open(actor, actor.global_position + ORIGIN_OFFSET)


func _source_valid() -> bool:
	return true


func _finish(success: bool) -> void:
	if _restored:
		return
	super(success)
	finished.emit()
