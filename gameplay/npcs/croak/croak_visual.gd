class_name CroakVisual
extends NpcVisual
## Placeholder presentation until Madame Croak has real animation: one billboard that
## breathes slowly and quickens while she talks.

@export_range(0.0, 0.1, 0.005) var breath_amount: float = 0.025
@export_range(0.05, 3.0, 0.05, "suffix:Hz") var idle_breath_hz: float = 0.55
@export_range(0.05, 5.0, 0.05, "suffix:Hz") var talk_breath_hz: float = 2.2

var _time: float = 0.0
var _rate: float = 0.0


func _ready() -> void:
	_rate = idle_breath_hz


func _process(delta: float) -> void:
	if not is_instance_valid(sprite):
		return
	_time = fmod(_time + delta * _rate, 1.0)
	var swell := sin(_time * TAU) * breath_amount
	sprite.scale = Vector3(1.0 - swell, 1.0 + swell, 1.0)


func set_talking(talking: bool) -> void:
	_rate = talk_breath_hz if talking else idle_breath_hz


func play_directional(_action: StringName, direction: Vector3, _restart: bool = false) -> bool:
	set_facing(direction)
	return true
