class_name BlubberbeardBarrelLayout
extends RefCounted
## Moves a whole symmetric volley to fit the arena, never scatters individual barrels.

const HAZARD := preload("res://gameplay/bosses/blubberbeard/boss_hazard.gd")
const LANE_GAP_METERS := 0.8
const FAN_DEPTH_RATIO := 0.18
const CLEARANCE_METERS := 0.2
const CENTER_OFFSETS: Array[float] = [0.0, 1.0, -1.0, 2.0, -2.0]
const TURN_OFFSETS: Array[float] = [0.0, PI / 6.0, -PI / 6.0, PI / 3.0, -PI / 3.0]


static func pick_spots(
	boss: BlubberbeardBoss, aim: Vector3, direction: Vector3, count: int
) -> Array[Vector3]:
	var skill := boss.skill
	var radius := skill.radius * boss.boss_size_scale
	var spacing := radius * 2.0 + LANE_GAP_METERS
	var feet := Vector3(boss.global_position.x, boss.get_ground_y(), boss.global_position.z)
	aim.y = feet.y
	if aim.distance_to(feet) < skill.barrel_min_boss_distance:
		aim = feet + direction * skill.barrel_min_boss_distance
	var occupied := _occupied_spots(boss)
	# At an edge, reduce the entire fan instead of folding its end points into each other.
	for size in range(count, 0, -1):
		for offset in CENTER_OFFSETS:
			var center := aim + direction * spacing * offset
			for turn in TURN_OFFSETS:
				var forward := direction.rotated(Vector3.UP, turn)
				var side := Vector3(-forward.z, 0.0, forward.x)
				var spots: Array[Vector3] = []
				for index in size:
					var lane := (float(index) - float(size - 1) * 0.5) * spacing
					var spot := center + side * lane + forward * absf(lane) * FAN_DEPTH_RATIO
					if not _valid(boss, spot, radius, occupied, feet):
						break
					spots.append(spot)
				if spots.size() == size:
					return spots
	return []


static func _occupied_spots(boss: BlubberbeardBoss) -> Array[Dictionary]:
	var occupied: Array[Dictionary] = []
	for barrel in boss.get_tree().get_nodes_in_group(HAZARD.BARREL_GROUP):
		if barrel.is_queued_for_deletion() or bool(barrel.get("exploded")):
			continue
		var at: Vector3 = (barrel as Node3D).global_position
		occupied.append({"position": at, "radius": float(barrel.get("radius"))})
	return occupied


static func _valid(
	boss: BlubberbeardBoss, spot: Vector3, radius: float, occupied: Array[Dictionary], feet: Vector3
) -> bool:
	if spot.distance_to(feet) < boss.skill.barrel_min_boss_distance:
		return false
	if boss.crosses_boundary(spot):
		return false
	for edge in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		if boss.crosses_boundary(spot + edge * radius):
			return false
	for other in occupied:
		var at: Vector3 = other["position"]
		var distance := Vector2(spot.x - at.x, spot.z - at.z).length()
		if distance < radius + float(other["radius"]) + CLEARANCE_METERS:
			return false
	return true
