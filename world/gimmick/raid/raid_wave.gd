class_name RaidWave
extends Resource
## A scripted raid wave: a short ground rumble, then each `RaidSpawnSpec` rises in turn.

## Designer note on what the wave is meant to do; not shown in game.
@export_multiline var intent: String = ""
## Rumble before the first crack, so Foxy knows a wave is coming.
@export_range(0.0, 3.0, 0.05, "suffix:s") var lead_in_seconds: float = 0.6
@export var spawns: Array[RaidSpawnSpec] = []
## The tide carries this wave in: it waits until the water has pulled back. Needs the
## stage's `tide`.
@export var arrives_on_ebb: bool = false
## This wave may begin while this many earlier enemies are still alive, so the next one
## is already on its way while Foxy finishes them off. 0 waits for all.
@export_range(0, 10) var enemies_left_to_start: int = 0
