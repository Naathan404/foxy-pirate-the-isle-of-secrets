class_name BlubberbeardAreaAttacks
extends Node
## The movable sphere hitbox behind the boss's area attacks: one-shot bursts and the lingering
## spiky body.

const THORN_DAMAGE_RATIO := 0.65
const THORN_KNOCKBACK := 1.6
const SLAM_TRIGGER_CHANCE := 0.22
const SLAM_WARNING_LIFT_METERS := 0.05

var _boss: BossBase
var _hitbox: HitBox
var _shape: SphereShape3D
var _slam_position := Vector3.ZERO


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


## The Anchor Slam is a close-range answer outside the phase's skill list.
func wants_slam() -> bool:
	var boss := _boss as BlubberbeardBoss
	if not boss.anchor_slam_enabled or boss._anchor_slam_cooldown_left > 0.0:
		return false
	# His anchor is in the sand.
	if boss.patterns.is_wheel_active():
		return false
	if not is_instance_valid(boss.target):
		return false
	if boss._is_position_near_boundary(boss.target.global_position, boss.ai_boundary_margin):
		return false
	var close := boss._flat_distance_to_target() <= boss.anchor_slam_trigger_range
	return close and randf() < SLAM_TRIGGER_CHANCE


func begin_slam() -> void:
	var boss := _boss as BlubberbeardBoss
	boss._anchor_slam_active = true
	boss.state = BlubberbeardBoss.State.WINDUP
	boss.timer = _slam_windup_seconds()
	boss.visual.moving = false
	var at := boss.global_position + Vector3.BACK
	if is_instance_valid(boss.target):
		at = boss.target.global_position
	boss.aim_direction = boss._flat_direction_to(at)
	boss.visual.face_direction(boss.aim_direction)
	boss.visual.begin_windup(BlubberbeardSkillData.Kind.ANCHOR_SLAM)
	var forward := boss.anchor_slam_forward_offset * boss._current_damage_size_scale()
	_slam_position = boss.global_position + boss.aim_direction * forward
	_slam_position.y = boss.get_ground_y() + SLAM_WARNING_LIFT_METERS
	boss._show_aoe_warning(_slam_position, _slam_radius())
	boss.feedback.emit_skill_cue(&"anchor_windup", boss.global_position)


func update_slam_windup() -> void:
	var boss := _boss as BlubberbeardBoss
	var windup := maxf(0.05, _slam_windup_seconds())
	var progress := 1.0 - clampf(boss.timer / windup, 0.0, 1.0)
	boss.visual.windup_progress = progress
	boss.feedback.update_slam_warning(progress)
	if boss.timer > 0.0:
		return
	boss.feedback.hide_slam_warning()
	boss._anchor_slam_cooldown_left = boss.anchor_slam_cooldown
	var damage := (
		boss.anchor_slam_enraged_damage if boss.phase_index > 0 else boss.anchor_slam_damage
	)
	var radius := _slam_radius()
	burst(_slam_position, radius, damage, &"boss_anchor_slam", 1.35)
	boss.visual.impact(0.3, 0.3)
	boss.feedback.anchor_slam(_slam_position, radius)
	boss.finish_attack()


func _slam_windup_seconds() -> float:
	var boss := _boss as BlubberbeardBoss
	var windup := boss.anchor_slam_windup
	if boss.phase_index > 0:
		windup = boss.anchor_slam_enraged_windup
	return windup + (boss.final_slam_windup_bonus if boss.is_final_phase() else 0.0)


func _slam_radius() -> float:
	var boss := _boss as BlubberbeardBoss
	return boss.anchor_slam_radius * boss._current_damage_size_scale() * boss._reach_scale()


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
