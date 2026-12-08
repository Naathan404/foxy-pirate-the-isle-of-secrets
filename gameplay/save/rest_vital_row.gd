class_name RestVitalRow
extends HBoxContainer
## One vital in the campfire sheet: the solid bar is what Foxy has, the breathing pale bar
## behind it is what resting restores.

const TEXT := preload("res://ui/localization/game_text.gd")
const PULSE_SECONDS := 0.9
const PULSE_LOW_ALPHA := 0.25
const PULSE_HIGH_ALPHA := 0.6

var _pulse: Tween

@onready var _preview: ProgressBar = $Bars/Preview
@onready var _current: ProgressBar = $Bars/Current
@onready var _value: Label = $Value


func present(current: float, maximum: float) -> void:
	for bar: ProgressBar in [_preview, _current]:
		bar.max_value = maxf(maximum, 1.0)
	_preview.value = maximum
	_current.value = current
	var missing := current < maximum
	var full_text := InventoryMenuFormat.number(maximum)
	_value.text = (
		"%s → %s" % [InventoryMenuFormat.number(current), full_text]
		if missing
		else TEXT.text("GAME_TEXT_0051") % full_text
	)
	if _pulse != null and _pulse.is_valid():
		_pulse.kill()
	_preview.visible = true
	_preview.self_modulate.a = PULSE_LOW_ALPHA
	if not missing:
		return
	_pulse = create_tween().set_loops().set_ignore_time_scale(true)
	_pulse.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_pulse.tween_property(_preview, "self_modulate:a", PULSE_HIGH_ALPHA, PULSE_SECONDS)
	_pulse.tween_property(_preview, "self_modulate:a", PULSE_LOW_ALPHA, PULSE_SECONDS)
