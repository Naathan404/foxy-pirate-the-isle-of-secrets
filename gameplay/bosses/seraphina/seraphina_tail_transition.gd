class_name SeraphinaTailTransition
extends RefCounted
## Blends body joints into a new pose while leaving the head under attack control.

const DURATION_SECONDS := 0.55
const TAIL_DELAY_SECONDS := 0.16

var _source := PackedVector3Array()
var _elapsed_seconds := 0.0


func begin(points: PackedVector3Array) -> void:
	_source = points.duplicate()
	_elapsed_seconds = 0.0


func reset() -> void:
	_source.clear()
	_elapsed_seconds = 0.0


func apply(points: PackedVector3Array, delta: float) -> PackedVector3Array:
	if _source.size() != points.size() or points.is_empty():
		reset()
		return points
	_elapsed_seconds += maxf(delta, 0.0)
	if _elapsed_seconds >= DURATION_SECONDS + TAIL_DELAY_SECONDS:
		reset()
		return points
	var adjusted := points.duplicate()
	var head_shift := points[0] - _source[0]
	for i: int in range(1, points.size()):
		var fraction := float(i) / float(points.size() - 1)
		var progress := clampf(
			(_elapsed_seconds - fraction * TAIL_DELAY_SECONDS) / DURATION_SECONDS, 0.0, 1.0
		)
		adjusted[i] = (_source[i] + head_shift).lerp(points[i], smoothstep(0.0, 1.0, progress))
	return adjusted
