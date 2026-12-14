extends RefCounted
## Matches up up down down left right left right B A, typed one press at a time. The eight
## directions are left to the menu; only the last two presses are taken from it, so a player
## who is merely browsing never loses a key.

enum Result { PASS, CONSUME, COMPLETE }

const STEP_TIMEOUT_MSEC := 2000
const DIRECTION_STEPS := 8
const KEYS: Array[int] = [
	KEY_UP,
	KEY_UP,
	KEY_DOWN,
	KEY_DOWN,
	KEY_LEFT,
	KEY_RIGHT,
	KEY_LEFT,
	KEY_RIGHT,
	KEY_B,
	KEY_A,
]
## East then south by position: B then A on an Xbox pad.
const BUTTONS: Array[int] = [
	JOY_BUTTON_DPAD_UP,
	JOY_BUTTON_DPAD_UP,
	JOY_BUTTON_DPAD_DOWN,
	JOY_BUTTON_DPAD_DOWN,
	JOY_BUTTON_DPAD_LEFT,
	JOY_BUTTON_DPAD_RIGHT,
	JOY_BUTTON_DPAD_LEFT,
	JOY_BUTTON_DPAD_RIGHT,
	JOY_BUTTON_B,
	JOY_BUTTON_A,
]

var _step := 0
var _last_press_msec := 0
var _from_pad := false


func reset() -> void:
	_step = 0


func feed(event: InputEvent) -> Result:
	var from_pad := event is InputEventJoypadButton
	if not from_pad and not event is InputEventKey:
		return Result.PASS
	if not event.is_pressed() or event.is_echo():
		return Result.PASS
	var code: int = (
		(event as InputEventJoypadButton).button_index
		if from_pad
		else (event as InputEventKey).keycode
	)
	var now := Time.get_ticks_msec()
	if from_pad != _from_pad or now - _last_press_msec > STEP_TIMEOUT_MSEC:
		reset()
	_from_pad = from_pad
	_last_press_msec = now

	var sequence := BUTTONS if from_pad else KEYS
	if code != sequence[_step]:
		# A third "up" still leaves two good ones; any other "up" starts over from one.
		if code == sequence[0]:
			_step = 2 if _step == 2 else 1
		else:
			reset()
		return Result.PASS

	_step += 1
	if _step == sequence.size():
		reset()
		return Result.COMPLETE
	return Result.CONSUME if _step > DIRECTION_STEPS else Result.PASS
