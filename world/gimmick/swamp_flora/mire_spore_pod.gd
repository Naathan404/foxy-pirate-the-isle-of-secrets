class_name MireSporePod
extends SwampFloraPlant
## Harmful swamp plant: bursts toxic spores on impact, inflicting dizzy, snare, light HP
## damage, and a short knockback on the player.

@export_group("Spore Hazard")
@export_range(0.0, 15.0, 0.25, "suffix:s") var debuff_duration_seconds: float = 3.2
@export_range(0.2, 1.0, 0.05) var snare_speed_multiplier: float = 0.45
@export_range(0.0, 5.0, 0.25) var hazard_damage_hp: float = 0.5
@export_range(0.0, 15.0, 0.25, "suffix:m/s") var knockback_speed_mps: float = 0.0
@export_range(0.0, 1.0, 0.02, "suffix:s") var knockback_duration_seconds: float = 0.24
@export var wave_tint_color := Color(0.68, 0.24, 0.96, 1.0)
@export var wave_glow_color := Color(0.95, 0.58, 1.0, 1.0)
@export_range(0.1, 1.0, 0.05) var wave_intensity: float = 0.85


func _apply_flora_effect(target_player: Player, damage: DamageContext) -> void:
	if debuff_duration_seconds > 0.0:
		target_player.apply_dizzy(debuff_duration_seconds)
		target_player.apply_snare(debuff_duration_seconds, snare_speed_multiplier)
		target_player.apply_swamp_spore_wave(
			debuff_duration_seconds, wave_intensity, wave_tint_color, wave_glow_color
		)
	if hazard_damage_hp > 0.0:
		var poison := DamageContext.new()
		poison.source = self
		poison.target = target_player
		poison.source_team = CombatTeams.ENEMY
		poison.amount_hp = hazard_damage_hp
		poison.base_amount_hp = hazard_damage_hp
		poison.tag = &"swamp_spore_poison"
		target_player.receive_damage(poison)
	if knockback_speed_mps > 0.0 and knockback_duration_seconds > 0.0:
		var away := _resolve_away_direction(target_player, damage)
		target_player.apply_environment_knockback(
			away, knockback_speed_mps, knockback_duration_seconds
		)
