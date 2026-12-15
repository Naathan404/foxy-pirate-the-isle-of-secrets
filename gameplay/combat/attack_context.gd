class_name AttackContext
extends RefCounted

### Context chứa ngồn đánh, hướng, mục tiêu, damage

# Lượng máu thật sự mất
@warning_ignore("unused_signal")  # Emitted by attack implementations.
signal damage_applied(damage: DamageContext, target: Node, applied_hp: float)
@warning_ignore("unused_signal")  # Emitted by attack implementations.
signal damage_prepared(damage: DamageContext, target: Node)

const Teams := preload("res://gameplay/combat/combat_teams.gd")

var actor: Node3D
var team: int = Teams.NONE
var attack_id: int = 0
var action: StringName = &"normal"
## Same non-zero number on every hit of one Charm use, 0 for anything else (see CharmEffect).
var charm_cast_id: int = 0

# vị trí bắt đầu đòn đánh trong thế giời
var origin: Vector3
var direction: Vector3 = Vector3.BACK
var target_position: Vector3
var has_target: bool = false

var weapon: WeaponInstance
var weapon_category: int = -1
## AttackData.DeliveryType, or -1 when the source has no declared delivery.
var delivery_type: int = -1

# chỉ số sau khi rèn
var damage_hp: float = 1
var critical_rate: float = 0.0
var critical_damage_multiplier: float = 1.5
var stagger_damage: float = 0.0
var projectile_speed_multiplier: float = 1.0
var range_units: float = 1.5
var hitbox_multiplier: float = 1.0
## Forge snapshot; the combo step's authored knockback is applied when building damage.
var charm_push: bool = false
var knockback_multiplier: float = 1.0
var combo_index: int = 0
var combo_step: MeleeComboStep
var active_seconds: float = 0.125
var charge_progress: float = 0.0
var projectile_count: int = 1
## Set by the Storm Bow when this arrow spends a full set of Storm Points.
var storm_empowered: bool = false


# Tạo damage context cho 1 lần gây sát thương
func create_damage_context() -> DamageContext:
	var damage = DamageContext.new()
	damage.source = actor
	damage.source_team = team
	damage.attack_id = attack_id
	damage.base_amount_hp = damage_hp
	damage.amount_hp = damage_hp
	damage.critical_rate = critical_rate
	damage.critical_damage_multiplier = critical_damage_multiplier
	damage.stagger_damage = stagger_damage
	damage.tag = action
	damage.charm_cast_id = charm_cast_id
	if weapon != null and weapon.definition != null:
		damage.weapon_id = weapon.definition.weapon_id
	damage.weapon_category = weapon_category
	damage.delivery_type = delivery_type
	damage.origin = origin
	damage.weapon_range_units = range_units
	damage.direction = direction
	damage.charm_push = charm_push
	damage.knockback_multiplier = knockback_multiplier
	if combo_step != null:
		damage.knockback_multiplier *= combo_step.knockback_multiplier
		damage.emphasize_popup = combo_step.emphasize_damage_popup
	return damage
