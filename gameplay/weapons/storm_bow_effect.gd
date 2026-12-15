class_name StormBowEffect
extends WeaponEffect
## Storm Points of the Storm Bow. Every normal arrow that hurts a creature earns one point.
## At the maximum, the next normal arrow spends them all and hits harder. Stormstring instead
## spends whatever points exist and adds one free arrow per point. Points are lost on unequip.

signal storm_points_changed(points: int)

const FULL_SOUND: AudioStream = preload("res://assets/audio/combat/storm_bow_charge_tick.wav")
const EARN_ACTION := &"normal"
const SPEND_ACTION := &"secondary"
const FULL_SOUND_VOLUME_DB := -18.0
const FULL_SOUND_PITCH := 1.6

@export_range(1, 10, 1) var max_points: int = 5
## Added to the damage multiplier of the normal arrow that spends a full set (0.5 = +50 %).
@export_range(0.0, 2.0, 0.01) var empowered_damage_bonus: float = 0.5
## Free arrows added to Stormstring for each point spent; ammo is charged for the base fan only.
@export_range(0, 3, 1) var skill_arrows_per_point: int = 1

var points: int = 0

var _controller: WeaponController


func on_equip() -> void:
	_controller = get_parent() as WeaponController
	if _controller != null:
		_controller.attack_started.connect(_on_attack_started)
		_controller.charge_released.connect(_on_charge_released)


func on_unequip() -> void:
	if is_instance_valid(_controller):
		if _controller.attack_started.is_connected(_on_attack_started):
			_controller.attack_started.disconnect(_on_attack_started)
		if _controller.charge_released.is_connected(_on_charge_released):
			_controller.charge_released.disconnect(_on_charge_released)
	points = 0


func on_damage_dealt(damage: DamageContext, target: Node, _applied_hp: float) -> void:
	if (
		points >= max_points
		or damage.tag != EARN_ACTION
		or damage.weapon_id != weapon.definition.weapon_id
		or not _is_storm_target(target)
	):
		return
	_set_points(points + 1)
	if points == max_points:
		get_node("/root/AudioManager").play_sfx_3d(
			FULL_SOUND, actor.global_position, FULL_SOUND_VOLUME_DB, FULL_SOUND_PITCH
		)


# The context is built before the arrow flies, so the bonus lands on this very shot.
func _on_attack_started(context: AttackContext) -> void:
	if context.action != EARN_ACTION or context.weapon != weapon or points < max_points:
		return
	context.damage_hp *= 1.0 + empowered_damage_bonus
	context.storm_empowered = true
	_set_points(0)


# The controller has already charged ammo for the base fan, so extra arrows are free.
func _on_charge_released(context: AttackContext) -> void:
	if context.action != SPEND_ACTION or context.weapon != weapon or points == 0:
		return
	context.projectile_count += points * skill_arrows_per_point
	_set_points(0)


func _set_points(value: int) -> void:
	points = value
	storm_points_changed.emit(points)


# Breakable scenery does not feed the storm; enemies, bosses and the training dummy do.
func _is_storm_target(target: Node) -> bool:
	return (
		is_instance_valid(target)
		and (target is EnemyBase or target is BossBase or target is TrainingDummy)
	)
