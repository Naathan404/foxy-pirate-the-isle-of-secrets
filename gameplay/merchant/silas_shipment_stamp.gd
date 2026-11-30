class_name SilasShipmentStamp
extends Label
## A brief ink stamp for stock the player has not seen, separate from the purchase UI.

const ARRIVAL_SCALE := 1.08

@export_range(1.0, 8.0, 0.1, "suffix:s") var hold_seconds := 3.5
@export_range(0.1, 1.0, 0.05, "suffix:s") var fade_seconds := 0.35

var _tween: Tween


func _ready() -> void:
	hide()
	pivot_offset = size * 0.5


func _exit_tree() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()


func present(changed: bool) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	visible = changed
	modulate.a = 1.0
	scale = Vector2.ONE * ARRIVAL_SCALE
	if not changed:
		return
	_tween = create_tween().set_ignore_time_scale(true)
	_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_property(self, "scale", Vector2.ONE, fade_seconds).set_trans(Tween.TRANS_BACK)
	_tween.tween_interval(hold_seconds)
	_tween.tween_property(self, "modulate:a", 0.0, fade_seconds)
	_tween.tween_callback(hide)
