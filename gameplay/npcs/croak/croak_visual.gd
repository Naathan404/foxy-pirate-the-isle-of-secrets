class_name CroakVisual
extends NpcVisual
## Fixed-foot sprite animation for Madame Croak's idle and conversation poses.

const IDLE_CLIP := &"idle"
const TALK_CLIP := &"talk"

var _talking := false


func _ready() -> void:
	set_process(false)
	set_talking(false)


func set_talking(talking: bool) -> void:
	_talking = talking
	var clip := TALK_CLIP if _talking else IDLE_CLIP
	if animation_player.assigned_animation != clip or not animation_player.is_playing():
		animation_player.play(clip)


func play_directional(_action: StringName, direction: Vector3, _restart: bool = false) -> bool:
	set_facing(direction)
	return true
