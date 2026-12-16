class_name BlastGourd
extends SwampFloraPlant
## Cannon plant: one strike tears the gourd off its stem and flings it along the strike. It
## explodes on the first wall or monster it meets, or at the end of its flight.

const SHOT := preload("res://world/gimmick/swamp_flora/blast_gourd_shot.gd")
const LAUNCH_HEIGHT_METERS := 0.9

@export_group("Blast Gourd")
@export_range(1.0, 30.0, 0.5, "suffix:m/s") var flight_speed_mps: float = 14.0
@export_range(1.0, 30.0, 0.5, "suffix:m") var flight_range_meters: float = 10.0
@export_range(0.5, 8.0, 0.25, "suffix:m") var blast_radius_meters: float = 3.0
@export_range(0.0, 100.0, 0.5, "suffix:HP") var blast_damage_hp: float = 6.0


## A regrowing plant must never be saved as a destroyed prop.
func should_record_destruction() -> bool:
	return false


func _apply_flora_effect(target_player: Player, damage: DamageContext) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var shot := SHOT.new()
	shot.configure(
		target_player,
		_resolve_launch_direction(target_player, damage),
		flight_speed_mps,
		flight_range_meters,
		blast_radius_meters,
		blast_damage_hp,
		[_movement_body_rid()]
	)
	parent.add_child(shot)
	shot.global_position = global_position + Vector3.UP * LAUNCH_HEIGHT_METERS


func _resolve_launch_direction(target_player: Player, damage: DamageContext) -> Vector3:
	if damage != null:
		var strike := Vector3(damage.direction.x, 0.0, damage.direction.z)
		if not strike.is_zero_approx():
			return strike.normalized()
	var from_player := global_position - target_player.global_position
	from_player.y = 0.0
	return from_player.normalized() if not from_player.is_zero_approx() else Vector3.FORWARD


func _movement_body_rid() -> RID:
	return ($MovementBody as StaticBody3D).get_rid()
