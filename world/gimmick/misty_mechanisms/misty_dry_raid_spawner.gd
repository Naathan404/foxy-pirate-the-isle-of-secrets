extends RaidGroundSpawner
## Keeps both planned and fallback raid spawns inside the playable dry arena.

@export var mud_zone: MudZone
@export var shallow_water: ShallowWaterRegion
@export var limit_to_spawn_extents := false


func _usable_point(candidate: Vector3) -> Variant:
	if limit_to_spawn_extents:
		var local := to_local(candidate)
		var half_extents := spawn_extents_meters * 0.5
		if absf(local.x) > half_extents.x or absf(local.z) > half_extents.y:
			return null
	var point: Variant = super(candidate)
	if (
		point is Vector3
		and (mud_zone.contains_world_point(point) or shallow_water.contains_world_point(point))
	):
		return null
	return point
