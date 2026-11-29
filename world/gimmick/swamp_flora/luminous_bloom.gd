class_name LuminousBloom
extends SwampFloraPlant
## Beneficial LoL Scryer-Bloom style plant: grants Mist-Sight directly to the striking player
## and clears nearby dense fog clouds on impact.

const LIGHT_PULSE_BASE_ENERGY: float = 1.25
const LIGHT_PULSE_AMPLITUDE: float = 0.35
const PLAYER_REVEAL_RADIUS_SCALE: float = 0.85

@export_group("Mist Vision")
@export_range(1.0, 60.0, 0.5, "suffix:s") var vision_duration_seconds: float = 14.0
@export_range(0.0, 14.0, 0.25, "suffix:m") var local_reveal_radius_meters: float = 5.5

@onready var _glow_light: OmniLight3D = get_node_or_null("GlowLight")


func _apply_flora_effect(target_player: Player, _damage: DamageContext) -> void:
	target_player.apply_mist_vision(vision_duration_seconds)
	if local_reveal_radius_meters <= 0.0 or not is_inside_tree():
		return
	var reveal_around_player := (
		target_player.global_position.distance_squared_to(global_position) > 0.25
	)
	for node in get_tree().get_nodes_in_group(DenseFogZone.FOG_ZONE_GROUP):
		var zone := node as DenseFogZone
		if not is_instance_valid(zone) or not zone.visible:
			continue
		zone.reveal_burst_at_world_point(global_position, local_reveal_radius_meters)
		if reveal_around_player:
			(
				zone
				. reveal_burst_at_world_point(
					target_player.global_position,
					local_reveal_radius_meters * PLAYER_REVEAL_RADIUS_SCALE,
				)
			)


func _set_idle_fx_active(active: bool) -> void:
	super._set_idle_fx_active(active)
	if is_instance_valid(_glow_light):
		_glow_light.visible = active


func _update_idle_motion(delta: float) -> void:
	super._update_idle_motion(delta)
	if is_instance_valid(_glow_light) and _glow_light.visible:
		_glow_light.light_energy = (
			LIGHT_PULSE_BASE_ENERGY + sin(_elapsed_seconds * 2.8) * LIGHT_PULSE_AMPLITUDE
		)
