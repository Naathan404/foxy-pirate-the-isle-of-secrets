extends CanvasItem
## A slow, uneven flicker: two sines at unrelated rates read as a flame, not a pulse.

@export_range(0.0, 1.0, 0.01) var min_alpha: float = 0.55
@export_range(0.0, 1.0, 0.01) var max_alpha: float = 0.9
@export_range(0.1, 10.0, 0.1, "suffix:Hz") var flicker_hz: float = 1.7

var _time: float = 0.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	var phase := _time * flicker_hz * TAU
	var flicker := 0.5 + 0.35 * sin(phase) + 0.15 * sin(phase * 2.7 + 1.3)
	modulate.a = lerpf(min_alpha, max_alpha, flicker)
