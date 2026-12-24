class_name GaleBulb
extends SwampFloraPlant
## Beneficial LoL Blast-Cone style plant: launches Foxy via environmental push (bypassing
## dash-locked mud) and grants a temporary Wind Surge speed boost.

enum LaunchMode { AWAY_FROM_PLANT, STRIKE_DIRECTION, PLAYER_FACING }

const GUST_SHAKE_DURATION_SECONDS: float = 0.16
const GUST_SHAKE_PIXELS: float = 2.6

@export_group("Movement Surge")
@export var launch_mode: LaunchMode = LaunchMode.AWAY_FROM_PLANT
@export_range(0.0, 25.0, 0.25, "suffix:m/s") var push_speed_mps: float = 0.0
@export_range(0.0, 1.5, 0.02, "suffix:s") var push_duration_seconds: float = 0.44
@export_range(0.0, 20.0, 0.5, "suffix:s") var speed_boost_duration_seconds: float = 5.0
## Applies to Foxy's normal speed. While the boost lasts, mud, acid and enemy slows are ignored.
@export_range(1.0, 2.5, 0.05) var speed_boost_multiplier: float = 1.3


@onready var _hint := get_node_or_null("FloraHint") as Label3D


func _process(delta: float) -> void:
	super(delta)
	if _hint == null:
		return
	if is_dormant():
		_hint.text = tr(&"MISTY_29_REGROW") % ceili(get_respawn_remaining())
	else:
		var remaining := ceili(_health.get_current_hp())
		_hint.text = tr(&"MISTY_29_BULB") % remaining


func _apply_flora_effect(target_player: Player, damage: DamageContext) -> void:
	var dir := _resolve_launch_direction(target_player, damage)
	if push_speed_mps > 0.0 and push_duration_seconds > 0.0:
		target_player.apply_environment_push(dir, push_speed_mps, push_duration_seconds)
	if speed_boost_duration_seconds > 0.0:
		target_player.apply_speed_boost(speed_boost_duration_seconds, speed_boost_multiplier)
	var shake := get_node_or_null("/root/ScreenShakeController")
	if shake != null and shake.has_method("request"):
		shake.call("request", GUST_SHAKE_PIXELS, GUST_SHAKE_DURATION_SECONDS)


func _resolve_launch_direction(target_player: Player, damage: DamageContext) -> Vector3:
	match launch_mode:
		LaunchMode.STRIKE_DIRECTION:
			if damage != null:
				var strike := Vector3(damage.direction.x, 0.0, damage.direction.z)
				if not strike.is_zero_approx():
					return strike.normalized()
			var to_plant := global_position - target_player.global_position
			to_plant.y = 0.0
			if not to_plant.is_zero_approx():
				return to_plant.normalized()
		LaunchMode.PLAYER_FACING:
			var move_dir := Vector3(
				target_player.move_direction.x, 0.0, target_player.move_direction.z
			)
			if not move_dir.is_zero_approx():
				return move_dir.normalized()
			var facing := Vector3(
				target_player.last_facing_direction.x, 0.0, target_player.last_facing_direction.z
			)
			if not facing.is_zero_approx():
				return facing.normalized()
	return _resolve_away_direction(target_player, damage)
