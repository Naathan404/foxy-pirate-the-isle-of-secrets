class_name BlubberbeardPlayerReading
extends RefCounted
## Tracks Foxy's recent velocity for the landing markers of aimed attacks.

const VELOCITY_SMOOTHING_PER_SECOND := 9.0
const MAX_TRACKED_SPEED := 14.0
const MAX_LEAD_METERS := 4.0
var velocity := Vector3.ZERO

var _last_position := Vector3.ZERO
var _has_position := false


func reset() -> void:
	velocity = Vector3.ZERO
	_has_position = false


func observe(delta: float, player_position: Vector3) -> void:
	if delta <= 0.0:
		return
	if not _has_position:
		_last_position = player_position
		_has_position = true
		return
	var sample := (player_position - _last_position) / delta
	sample.y = 0.0
	_last_position = player_position
	var blend := 1.0 - exp(-VELOCITY_SMOOTHING_PER_SECOND * delta)
	velocity = velocity.lerp(sample.limit_length(MAX_TRACKED_SPEED), blend)


## Horizontal offset from Foxy to where she will be in `seconds` if she keeps going.
func lead_offset(seconds: float) -> Vector3:
	return (velocity * maxf(0.0, seconds)).limit_length(MAX_LEAD_METERS)
