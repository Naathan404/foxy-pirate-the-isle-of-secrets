class_name WarmupBatch
extends RefCounted
## Sizes the batches of first draws made behind a loading screen. A shader the driver has already
## cached draws in a few milliseconds, while an uncompiled one costs about 0.1 s, so batches grow
## while frames stay quick and shrink once they turn slow. Cached runs then finish in a few frames,
## and a first run still lets the loading screen move between batches.

## A batch whose frames each took under this is taken as cached, so the next one doubles.
const QUICK_FRAME_MSEC := 60
## A batch whose frames averaged over this halves the next one.
const SLOW_FRAME_MSEC := 200

var size := 1
var _started_msec := 0


func start() -> void:
	_started_msec = Time.get_ticks_msec()


## `frame_count` is how many frames the batch was drawn for since `start`.
func finish(frame_count: int = 1) -> void:
	var frame_msec := (Time.get_ticks_msec() - _started_msec) / maxi(1, frame_count)
	if frame_msec < QUICK_FRAME_MSEC:
		size *= 2
	elif frame_msec > SLOW_FRAME_MSEC:
		size = maxi(1, size / 2)
