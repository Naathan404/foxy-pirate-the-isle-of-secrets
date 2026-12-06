class_name AttackData
extends Resource

enum AimMode { FACING, CURSOR_DIRECTION, CURSON_POSITION }
enum DeliveryType { MELEE, PROJECTILE, AREA }

# Phần prefix của tên animation
@export var animation_prefix: String = "attack_dagger"
## Optional Spine clip for this attack; empty keeps the normal animation mapping.
@export var spine_animation: String = ""
@export var spine_skin: String = "G1"
## HUD artwork for this skill; secondary attacks supply the player's weapon skill icon.
@export var skill_icon: Texture2D
@export var display_name: String = ""
@export_multiline var description: String = ""
# scene thực hiện đòn đnahs
@export var attack_scene: PackedScene
@export var aim_mode: AimMode = AimMode.FACING
## Describes this attack, independently of the owning weapon's category.
@export var delivery_type: DeliveryType = DeliveryType.MELEE
## Holding prepares projectile startup; early release completes the remaining startup.
@export var release_to_fire: bool = true
## Shows the aim telegraph through windup for a directional attack that is not aimed by holding.
## Held aiming and charging attacks always show it.
@export var show_aim_telegraph: bool = false
## Fit anticipation/strike/recovery poses to their actual forged phase durations.
@export var phase_driven_animation: bool = false
@export var lock_input_during_cast: bool = false
## Locomotion retained during the attack, independently of forward melee steps.
@export_range(0.0, 1.0, 0.05) var movement_speed_multiplier: float = 0.0
## Disable for planted strikes; skill-controlled dashes use their own movement.
@export var forward_step_enabled: bool = true
## Holding normal attack starts the next shot when the current shot is ready.
@export var repeat_while_held: bool = false
## Optional normal-shot assistance inside this forward cone; zero disables it.
@export_range(0.0, 180.0, 1.0) var auto_target_cone_degrees: float = 0.0
@export_range(0.01, 1000.0, 0.01) var damage_hp: float = 1.0
@export_range(0.0, 5.0, 0.05) var stagger_multiplier: float = 1.0
### Cấu hình mốc thời gain của đòn đánh
# Chuẩn bị ra đòn -> không dmg
@export_range(0.0, 10.0, 0.001) var windup_seconds: float = 0.125
# Ra đòn -> gây dmg
@export_range(0.001, 10.0, 0.001) var active_seconds: float = 0.125
# Hồi phục sau khi ra đòn
@export_range(0.0, 10.0, 0.001) var recovery_seconds: float = 0.125
#
@export_range(0.0, 60.0, 0.01) var cooldown_seconds: float = 0.0
#### Config tầm nhấm và thầm bay. Cận chieenns chỉnh trực tiếp oewr hitbox
@export_range(0.01, 100.0, 0.01) var range_units: float = 1.5
## Let cursor area spells land beyond the normal weapon range.
@export var target_cursor_without_range_limit: bool = false
@export_range(0.0, 10000.0, 1.0) var stamina_cost: float = 0.0
@export var ammo_id: StringName = &""
@export_range(0, 100, 1) var ammo_cost: int = 0

@export_group("Hold Charge")
@export var hold_to_charge: bool = false
@export_range(0.1, 5.0, 0.05) var charge_seconds: float = 1.8
@export_range(1, 12, 1) var max_projectiles: int = 6
## Legacy serialized field. Forged windup_seconds now determines held startup.
@export_storage var tap_seconds: float = 0.12

@export_group("Magazine")
## Shots chambered before a reload; 0 draws every shot straight from the ammo supply.
## Each shot still consumes ammo_cost from the inventory; the magazine only gates timing.
@export_range(0, 12, 1) var magazine_capacity: int = 0
## Time to refill a whole empty magazine, before attack speed; partial reloads scale by rounds.
@export_range(0.05, 10.0, 0.05, "suffix:s") var reload_seconds: float = 1.2
## Tops up a partly spent magazine after this long without firing; 0 reloads only when empty.
@export_range(0.0, 30.0, 0.1, "suffix:s") var idle_reload_seconds: float = 0.0

@export_group("Spread Shot")
## Pellets fired by one shot; each pellet hits on its own, so close targets take more of them.
@export_range(1, 32, 1) var pellet_count: int = 1

@export_group("Melee Combo")
@export var combo_steps: Array[MeleeComboStep] = []
@export_range(0.0, 1.0, 0.01) var combo_reset_seconds: float = 0.22
@export_range(0.01, 1.0, 0.01) var input_buffer_seconds: float = 0.32


func is_valid() -> bool:
	for step in combo_steps:
		if step == null or not step.is_valid():
			return false
	return (
		attack_scene != null
		and delivery_type in DeliveryType.values()
		and not animation_prefix.is_empty()
		and is_finite(damage_hp)
		and damage_hp > 0.0
		and is_finite(stagger_multiplier)
		and stagger_multiplier >= 0.0
		and is_finite(movement_speed_multiplier)
		and movement_speed_multiplier >= 0.0
		and movement_speed_multiplier <= 1.0
		and is_finite(auto_target_cone_degrees)
		and auto_target_cone_degrees >= 0.0
		and auto_target_cone_degrees <= 180.0
		and windup_seconds >= 0.0
		and active_seconds > 0.0
		and recovery_seconds >= 0.0
		and cooldown_seconds >= 0.0
		and range_units > 0.0
		and stamina_cost >= 0.0
		and ammo_cost >= 0
		and (ammo_cost == 0 or not ammo_id.is_empty())
		and not (stamina_cost > 0.0 and ammo_cost > 0)
		and (
			not hold_to_charge
			or (charge_seconds > 0.0 and max_projectiles > 0 and stamina_cost == 0.0)
		)
		and pellet_count > 0
		and (magazine_capacity == 0 or (ammo_cost > 0 and reload_seconds > 0.0))
		and idle_reload_seconds >= 0.0
	)


func uses_magazine() -> bool:
	return magazine_capacity > 0
