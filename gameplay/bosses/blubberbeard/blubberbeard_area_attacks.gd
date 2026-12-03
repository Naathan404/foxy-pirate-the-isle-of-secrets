class_name BlubberbeardAreaAttacks
extends Node
## The movable sphere hitbox behind the boss's area attacks: one-shot bursts and the lingering
## spiky body.

const THORN_DAMAGE_RATIO := 0.65
const THORN_KNOCKBACK := 1.6

var _boss: BossBase
var _hitbox: HitBox
var _shape: SphereShape3D


func setup(owner_boss: BossBase, initial_radius: float, on_damage_applied: Callable) -> void:
	_boss = owner_boss
	_hitbox = HitBox.new()
	_hitbox.name = "AoeHitBox"
	_hitbox.top_level = true
	_hitbox.actor = _boss
	_hitbox.team = CombatTeams.ENEMY
	_hitbox.collision_layer = CombatLayers.ENEMY_ATTACK
	_hitbox.collision_mask = CombatLayers.PLAYER_HURTBOX
	_hitbox.damage_applied.connect(on_damage_applied)
	var collider := CollisionShape3D.new()
	_shape = SphereShape3D.new()
	_shape.radius = initial_radius
	collider.shape = _shape
	_hitbox.add_child(collider)
	add_child(_hitbox)


func burst(
	at: Vector3, radius: float, amount: float, tag: StringName, knockback: float = 1.4
) -> void:
	if not is_instance_valid(_hitbox) or amount <= 0.0:
		return
	_hitbox.global_position = at
	_shape.radius = maxf(0.1, radius)
	_hitbox.begin_attack_with_context(
		_context(at, amount, tag, knockback), HitBox.RehitPolicy.ONCE_PER_ATTACK
	)
	_hitbox.sample_shape()
	_hitbox.end_attack()


## The spiked body hurts on every new contact until `stop()`.
func begin_thorns(burst_damage: float, radius: float) -> void:
	if not is_instance_valid(_hitbox):
		return
	_hitbox.global_position = _boss.global_position
	_shape.radius = radius
	_hitbox.begin_attack_with_context(
		_context(
			_boss.global_position,
			burst_damage * THORN_DAMAGE_RATIO,
			&"boss_spiky_burst",
			THORN_KNOCKBACK
		),
		HitBox.RehitPolicy.ONCE_PER_CONTACT
	)


func stop() -> void:
	if is_instance_valid(_hitbox):
		_hitbox.end_attack()


func _context(at: Vector3, amount: float, tag: StringName, knockback: float) -> DamageContext:
	var context := DamageContext.new()
	context.source = _boss
	context.source_team = CombatTeams.ENEMY
	context.base_amount_hp = amount
	context.amount_hp = amount
	context.tag = tag
	context.origin = at
	context.knockback_multiplier = knockback
	return context
