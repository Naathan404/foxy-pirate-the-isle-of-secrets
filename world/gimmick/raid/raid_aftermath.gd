extends Node3D
## Stragglers that move into a raid room after it has been won, so it is not empty on later
## visits. They appear when the room is built, never during or right after the fight, and
## behave like hand-placed enemies: dead until the next rest. They give no raid reward.

@export var lockdown: RaidLockdown
## One enemy each, at `offset_meters` (x = east, y = south) from this node. Anchor, delay and
## elite settings of the raid waves are not used here.
@export var residents: Array[RaidSpawnSpec] = []


func _ready() -> void:
	if lockdown == null or residents.is_empty():
		push_error("RaidAftermath: assign the lockdown and at least one resident.")
		return
	if not lockdown.is_cleared():
		return
	# Added before the room is ready, so the room tracks them like any placed enemy.
	for index in residents.size():
		var spec := residents[index]
		if spec == null or spec.scene == null:
			push_error("RaidAftermath: every resident needs an enemy scene.")
			continue
		var enemy := spec.scene.instantiate() as Node3D
		# Stable names: the room remembers a dead resident by its path.
		enemy.name = "Resident%d" % index
		enemy.position = Vector3(spec.offset_meters.x, 0.0, spec.offset_meters.y)
		add_child(enemy)
