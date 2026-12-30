extends RaidGroundSpawner
## Keeps both planned and fallback raid spawns inside the playable dry arena: out of the
## shallow water and out of every MudZone of the room.

@export var shallow_water: ShallowWaterRegion
@export var limit_to_spawn_extents := false


func _usable_point(candidate: Vector3) -> Variant:
	if limit_to_spawn_extents:
		var local := to_local(candidate)
		var half_extents := spawn_extents_meters * 0.5
		if absf(local.x) > half_extents.x or absf(local.z) > half_extents.y:
			return null
	var point: Variant = super(candidate)
	if point is Vector3 and _is_wet(point):
		return null
	return point


func _is_wet(point: Vector3) -> bool:
	for node: Node in get_tree().get_nodes_in_group(MudZone.MUD_ZONE_GROUP):
		var mud := node as MudZone
		if mud != null and mud.contains_world_point(point):
			return true
	return shallow_water.contains_world_point(point)
