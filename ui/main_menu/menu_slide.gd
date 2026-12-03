class_name MenuSlide
extends RefCounted
## Staggered slide-to-the-left transition between two groups of menu controls. It moves the
## offset transform only, so containers keep their layout while their children travel.

const DISTANCE_PIXELS := 120.0
const OUT_SECONDS := 0.2
const IN_SECONDS := 0.34
const FADE_IN_RATIO := 0.6
const STEP_SECONDS := 0.05
const TWEEN_META := &"_menu_slide_tween"


## Slides the controls out one after another and returns how long that takes.
static func leave(controls: Array[Control]) -> float:
	for index: int in controls.size():
		var control := controls[index]
		var tween := _restart(control)
		control.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var delay := index * STEP_SECONDS
		var move := tween.tween_property(
			control, "offset_transform_position:x", -DISTANCE_PIXELS, OUT_SECONDS
		)
		move.set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tween.tween_property(control, "modulate:a", 0.0, OUT_SECONDS).set_delay(delay)
	return OUT_SECONDS + maxi(controls.size() - 1, 0) * STEP_SECONDS


## Brings the controls in from the left after `delay_seconds` and returns when they settle.
## Each ignores the mouse until its own turn starts.
static func enter(controls: Array[Control], delay_seconds: float = 0.0) -> float:
	for index: int in controls.size():
		var control := controls[index]
		var tween := _restart(control)
		control.mouse_filter = Control.MOUSE_FILTER_IGNORE
		control.offset_transform_position.x = -DISTANCE_PIXELS
		control.modulate.a = 0.0
		var delay := delay_seconds + index * STEP_SECONDS
		var move := tween.tween_property(control, "offset_transform_position:x", 0.0, IN_SECONDS)
		move.set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(control, "modulate:a", 1.0, IN_SECONDS * FADE_IN_RATIO).set_delay(
			delay
		)
		var accept := control.set.bind(&"mouse_filter", Control.MOUSE_FILTER_STOP)
		tween.tween_callback(accept).set_delay(delay)
	return delay_seconds + IN_SECONDS + maxi(controls.size() - 1, 0) * STEP_SECONDS


static func _restart(control: Control) -> Tween:
	# A pop-in still running would fight this transition for the same alpha.
	for key: StringName in [TWEEN_META, InventoryMenuFx.POP_TWEEN_META]:
		if control.has_meta(key):
			var previous := control.get_meta(key) as Tween
			if previous != null and previous.is_valid():
				previous.kill()
	control.scale = Vector2.ONE
	control.offset_transform_enabled = true
	var tween := control.create_tween().set_parallel().set_ignore_time_scale(true)
	control.set_meta(TWEEN_META, tween)
	return tween
