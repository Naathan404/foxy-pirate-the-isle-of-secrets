extends Node3D
## Where Madame Croak lives and works in the swamp. Her cauldron stands cold until Foxy has
## brought what the unfinished brew needs, then steams until she has moved to Castaway Cove.

## Read on arrival, like her own check: she never vanishes while Foxy is in the room.
var _is_abandoned := false

@onready var _steam: GPUParticles3D = $Steam
@onready var _glow: OmniLight3D = $Glow


func _ready() -> void:
	_is_abandoned = CroakNpc.has_moved_to_cove(GameManager)
	_glow.visible = not _is_abandoned
	GameManager.story_flag_set.connect(_refresh_steam.unbind(1))
	_refresh_steam()


func _refresh_steam() -> void:
	_steam.emitting = not _is_abandoned and CroakNpc.is_serving(GameManager)
	_steam.visible = _steam.emitting
