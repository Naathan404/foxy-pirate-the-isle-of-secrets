class_name WeaponData
extends Resource

enum WeaponCategory { MELEE, RANGED, STAFF }

@export var weapon_id: StringName = &"dagger"
@export var display_name: String = "Dagger"
@export var icon: Texture2D
## Crafting plan artwork used by the inventory's Blueprint view.
@export var blueprint_icon: Texture2D
@export_multiline var description: String = ""
@export var category: WeaponCategory = WeaponCategory.MELEE
@export_range(0.1, 3.0, 0.05) var attack_speed_multiplier: float = 1.0
@export_range(0.0, 1.0, 0.01) var critical_rate: float = 0.05
@export_range(1.0, 5.0, 0.05) var critical_damage_multiplier: float = 1.5
## Independent of HP damage and critical hits; attacks and combo steps can scale this value.
@export_range(0.0, 10000.0, 1.0) var stagger_damage: float = 20.0
## CP per confirmed enemy hit, before the forge's Chaos Gain modifier.
@export_range(0.0, 1000.0, 0.1) var chaos_per_hit: float = 5.0
# Đòn chính
@export var normal_attack: AttackData
# Đòn phụ, trống nếu vũ khí không có
@export var secondary_attack: AttackData

# Hiệu ứng vũ khí khi người hcoiw đang trang bị vũ khi
@export var equipped_effect_scene: PackedScene


## Sustained normal-attack rate, averaged over the full combo, before hitstop/input pauses.
func get_normal_attacks_per_second(forge: WeaponForge = null) -> float:
	if normal_attack == null:
		return 0.0
	var speed := attack_speed_multiplier
	var windup_multiplier := 1.0
	var recovery_multiplier := 1.0
	if forge != null:
		speed *= forge.attack_speed_multiplier
		windup_multiplier = maxf(0.01, forge.windup_multiplier)
		recovery_multiplier = maxf(0.01, forge.recovery_multiplier)
	speed = maxf(0.01, speed)
	var count := maxi(1, normal_attack.combo_steps.size())
	var total_seconds := 0.0
	for index in count:
		var windup := normal_attack.windup_seconds
		var active := normal_attack.active_seconds
		var recovery := normal_attack.recovery_seconds
		if not normal_attack.combo_steps.is_empty():
			var step := normal_attack.combo_steps[index]
			if step == null:
				return 0.0
			windup = step.windup_seconds
			active = step.active_seconds
			recovery = step.recovery_seconds
		var duration := windup * windup_multiplier + active + recovery * recovery_multiplier
		total_seconds += maxf(duration, normal_attack.cooldown_seconds) / speed
	if normal_attack.uses_magazine() and total_seconds > 0.0:
		# A magazine cycle is every chambered shot plus one reload.
		var shots := float(normal_attack.magazine_capacity)
		total_seconds = total_seconds / count * shots + normal_attack.reload_seconds / speed
		return shots / total_seconds
	return float(count) / total_seconds if total_seconds > 0.0 else 0.0
