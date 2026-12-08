extends RaidGroundSpawner
## Keeps both planned and fallback raid spawns on dry ground.

@export var mud_zone: MudZone
@export var shallow_water: ShallowWaterRegion


func _usable_point(candidate: Vector3) -> Variant:
	var point: Variant = super(candidate)
	if (
		point is Vector3
		and (mud_zone.contains_world_point(point) or shallow_water.contains_world_point(point))
	):
		return null
	return point
