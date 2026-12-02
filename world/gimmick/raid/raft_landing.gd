class_name RaftLanding
extends Node
## Raid staging: a wave comes ashore by raft. When the stage starts wave N, the raft listed for
## it sails from its offshore marker (route marker 0) to its landing marker (route marker 1)
## during the wave's lead-in rumble, so the wave rises in front of a freshly beached raft and
## the player can read where the attack lands. The raft pushes off again after `stay_seconds`.
## Pure staging: the raid's waves, spawns and clearing stay with `RaidStage`.

const OFFSHORE_MARKER := 0
const LANDING_MARKER := 1

@export var stage: RaidStage
## Each raft is a two-marker route platform: offshore first, landing second.
@export var rafts: Array[MovingPlatform] = []
## Per wave, in order: index into `rafts`, or -1 for a wave that does not land by raft.
@export var raft_for_wave: Array[int] = []
@export_range(0.0, 30.0, 0.5, "suffix:s") var stay_seconds: float = 7.0


func _ready() -> void:
	if stage == null:
		push_error("RaftLanding: assign the raid stage whose waves land by raft.")
		return
	stage.wave_started.connect(_on_wave_started)


func _on_wave_started(number: int) -> void:
	var wave_index := number - 1
	if wave_index < 0 or wave_index >= raft_for_wave.size():
		return
	var raft_index := raft_for_wave[wave_index]
	if raft_index < 0 or raft_index >= rafts.size() or not is_instance_valid(rafts[raft_index]):
		return
	var raft := rafts[raft_index]
	if not raft.request_route_marker(LANDING_MARKER):
		return
	await get_tree().create_timer(stay_seconds, false).timeout
	# A raft still beaching (long lead-in) refuses; it simply stays ashore.
	if is_instance_valid(raft):
		raft.request_route_marker(OFFSHORE_MARKER)
