# gdlint: disable=max-public-methods
class_name EnemyBase
extends CharacterBody3D

## Setup: assign EnemyData, HealthComponent, Direction/HurtBox, FSM and an initial state.
## Keep facing-sensitive nodes under Direction. Add an optional root TargetDetector,
## HitBox and patrol rays only when that enemy needs them; its scene owns the collider shapes,
## animations and behavior states.

signal target_changed(target: Node3D)
signal damaged(applied_hp: float)
## Fired for accepted DamageContexts, including damage outside weapon attacks.
signal damage_received(damage: DamageContext)
signal died

enum InitialFacing {
	DOWN,
	UP,
	LEFT,
	RIGHT,
}

## Meta a hiding place sets on the player: enemies ignore that body as a target.
const HIDDEN_META := &"hidden_from_enemies"
const Teams := preload("res://gameplay/combat/combat_teams.gd")

const ITEM_PICKUP_PATH := "res://gameplay/inventory/item_pickup.tscn"
const DAMAGE_POPUP = preload("res://gameplay/combat/damage_popup_presenter.gd")
const LOOT_SPREAD_ANGLE: float = 2.39996323  # Golden angle separates successive drops.
## Loot of an enemy lost to the void lands this far back from where it last stood, away from
## the edge it went over.
const VOID_LOOT_INSET_METERS: float = 0.8
const HIT_SOUND: AudioStream = preload("res://assets/audio/combat/enemy_hit.wav")
const DEATH_SOUND: AudioStream = preload("res://assets/audio/enemies/death_cue.wav")
const HIT_VOLUME_DB := -18.0
const DEATH_VOLUME_DB := -12.0
const TELEGRAPH_VOLUME_DB := -10.0
const ALERT_VOLUME_DB := -19.0
const ATTACK_VOLUME_DB := -10.0

@export var data: EnemyData
@export var initial_state_name: StringName = &"Idle"
@export var initial_facing: InitialFacing = InitialFacing.DOWN
@export var destroy_on_death: bool = false
@export var charm_grapple_large: bool = false
@export var alert_sound: AudioStream
@export var attack_sound: AudioStream
@export var death_sound: AudioStream = DEATH_SOUND

@export_group("Journal")
## Bestiary entry learned the first time one of these dies. Boss entries are ignored here:
## only their diary pickup reveals them.
@export var journal_entry: MonsterNote

@export_group("Damage Popup")
## Minimum world-space height above the enemy origin.
@export_range(0.0, 20.0, 0.1, "suffix:m") var damage_popup_min_height: float = 1.4
## Extra clearance above the sprite, in world units.
@export_range(0.0, 5.0, 0.05, "suffix:m") var damage_popup_headroom: float = 0.3
@export_range(0.25, 4.0, 0.05) var damage_popup_size_multiplier: float = 1.25

@export_group("External Push")
## Tốc độ giảm của lực đẩy không gây sát thương.
@export_range(0.1, 100.0, 0.1) var external_push_deceleration: float = 20.0

var team: int = Teams.ENEMY
var target_group: StringName = &"player"
var target: Node3D
var move_direction: Vector3 = Vector3.ZERO
var last_facing_direction: Vector3 = Vector3.BACK
var dead: bool = false
## Whether dropping with nothing below kills this enemy. Fliers turn it off; the room's
## lowest height still applies to them.
var dies_falling_over_void: bool = true
var pending_hit_direction: Vector3 = Vector3.ZERO
var pending_knockback_multiplier: float = 1.0
## Scales every hit this enemy takes (a Misty dye splash marks it to take more). 1 = normal.
var damage_taken_multiplier: float = 1.0
var pending_charm_stun_seconds: float = 0.0
var stagger_amount: float = 0.0
var _defense_objective: Node3D
var _defense_acquire_seconds: float
var _defense_release_seconds: float
var _defense_switch_elapsed: float
var _charm_stun_remaining := 0.0
var _resume_animation := false
var _stagger_decay_remaining: float = 0.0
var _stagger_immunity_remaining: float = 0.0
var _charm_grapple_tween: Tween
var _external_push_velocity: Vector3 = Vector3.ZERO
var _loot_direction_angle: float = 0.0
var _loot_drop_index: int = 0
var _damage_source: Node
var _last_ground_position := Vector3.INF
var _telegraph: EnemyTelegraph
## Where loot drops instead of at the body; INF means at the body.
var _loot_origin_override := Vector3.INF

@onready var hp: HealthComponent = $HealthComponent
@onready var hurtbox: HurtBox = $Direction/HurtBox
@onready var active_hitbox: HitBox = get_node_or_null(^"Direction/ActiveHitBox") as HitBox
@onready var contact_hitbox: HitBox = get_node_or_null(^"Direction/ContactHitBox") as HitBox
@onready var target_detector: Area3D = get_node_or_null(^"TargetDetector") as Area3D
@onready var visual: EnemyVisual = $Visual
@onready var direction_pivot: Node3D = $Direction
@onready var front_ray: RayCast3D = $Direction/FrontRayCast3D
@onready var ground_ray: RayCast3D = $Direction/GroundRayCast3D
@onready var fsm: Fsm = $FSM
@onready var initial_state: FsmState = (
	get_node_or_null(NodePath("States/" + String(initial_state_name))) as FsmState
)


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group("enemy")
	if not _validate_components():
		set_physics_process(false)
		return
	_prepare_loot_pools.call_deferred()
	_setup_stats()
	_setup_combat()
	_setup_direction_checks()
	_setup_target_detector()
	face_direction(_get_initial_facing_direction())
	_refresh_direction_checks()
	var state_parent := initial_state.get_parent()
	if not fsm.setup(self, state_parent, initial_state):
		set_physics_process(false)
		return
	fsm.state_changed.connect(_on_audio_state_changed)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var hitstop_controller := get_node_or_null("/root/HitstopController")
	if (
		hitstop_controller != null
		and hitstop_controller.has_method("is_frozen")
		and bool(hitstop_controller.call("is_frozen", self))
	):
		return
	if _charm_stun_remaining > 0.0 and not dead:
		_charm_stun_remaining = maxf(0.0, _charm_stun_remaining - delta)
		if _charm_stun_remaining <= 0.0:
			_resume_stunned_animation()
		else:
			return
	_update_stagger(delta)
	_update_defense_target(delta)
	fsm._update(delta)
	if dead:
		return
	if _telegraph != null:
		_telegraph.advance(delta)
	if not is_on_floor():
		velocity += get_gravity() * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0
	move_and_slide()
	if is_on_floor():
		_last_ground_position = global_position
	if not _external_push_velocity.is_zero_approx():
		move_and_collide(_external_push_velocity * maxf(0.0, delta))
		_external_push_velocity = _external_push_velocity.move_toward(
			Vector3.ZERO, external_push_deceleration * maxf(0.0, delta)
		)


## Hidden enemies can suppress their health strip without changing its hit/fade timer.
func can_show_health_bar() -> bool:
	return not dead


func can_leave_water_steps() -> bool:
	return not dead and is_on_floor()


func _apply_external_push(push_velocity: Vector3) -> void:
	apply_external_push(push_velocity)


## Throws the enemy back with the knockback of the hit it just took, even without a stagger.
## Bosses and unmovable enemies stay put.
func shove_from_last_hit(speed_scale: float = 1.0) -> void:
	if dead:
		return
	_apply_external_push(consume_hit_knockback_velocity() * speed_scale)
	# A stagger from the same hit enters Hit on the next tick and must not shove a second time.
	pending_knockback_multiplier = 0.0


## Adds a physical shove without damage or replacing the enemy's current behavior.
func apply_external_push(push_velocity: Vector3) -> void:
	if dead:
		return
	_external_push_velocity += Vector3(push_velocity.x, 0.0, push_velocity.z)


## Starts the shared attack warning for a hit landing in `seconds`; see `EnemyTelegraph`.
func telegraph_attack(seconds: float, pose: bool = true) -> EnemyTelegraph:
	if _telegraph == null:
		_telegraph = EnemyTelegraph.new()
		add_child(_telegraph)
	_telegraph.begin(self, seconds, pose)
	return _telegraph


## Removes the warning of an attack that will not land.
func cancel_telegraph() -> void:
	if _telegraph != null:
		_telegraph.cancel()


func move_in_direction(direction: Vector3, delta: float, speed_scale: float = 1.0) -> void:
	if dead or data == null:
		return
	move_direction = Vector3(direction.x, 0.0, direction.z)
	if not move_direction.is_zero_approx():
		move_direction = move_direction.normalized()
		face_direction(move_direction)

	var target_velocity := move_direction * data.move_speed * maxf(0.0, speed_scale)
	var change_speed := data.deceleration
	if not move_direction.is_zero_approx():
		change_speed = data.acceleration
	var horizontal_velocity := Vector3(velocity.x, 0.0, velocity.z)
	horizontal_velocity = horizontal_velocity.move_toward(
		target_velocity, change_speed * maxf(delta, 0.0)
	)
	_set_horizontal_velocity(horizontal_velocity)


func move_forward(delta: float, speed_scale: float = 1.0) -> void:
	move_in_direction(last_facing_direction, delta, speed_scale)


func move_toward_target(delta: float, stop_distance: float = 0.0) -> bool:
	if not has_target():
		stop_movement(delta)
		return false
	var direction := target.global_position - global_position
	direction.y = 0.0
	if direction.length_squared() <= stop_distance * stop_distance:
		stop_movement(delta)
		return false
	move_in_direction(direction, delta)
	return true


func stop_movement(delta: float = 0.0) -> void:
	move_in_direction(Vector3.ZERO, delta)


func _set_horizontal_velocity(value: Vector3) -> void:
	velocity.x = value.x
	velocity.z = value.z


func _damp_horizontal_velocity(delta: float, deceleration: float) -> void:
	var horizontal_velocity := Vector3(velocity.x, 0.0, velocity.z)
	horizontal_velocity = horizontal_velocity.move_toward(
		Vector3.ZERO, maxf(0.0, deceleration) * maxf(0.0, delta)
	)
	_set_horizontal_velocity(horizontal_velocity)


func face_direction(direction: Vector3) -> void:
	var horizontal := Vector3(direction.x, 0.0, direction.z)
	if horizontal.is_zero_approx():
		return
	last_facing_direction = horizontal.normalized()
	if is_instance_valid(visual):
		visual.set_facing(last_facing_direction)
	if is_instance_valid(direction_pivot):
		direction_pivot.look_at(
			direction_pivot.global_position + last_facing_direction, Vector3.UP, true
		)


func _get_initial_facing_direction() -> Vector3:
	match initial_facing:
		InitialFacing.UP:
			return Vector3.FORWARD
		InitialFacing.LEFT:
			return Vector3.LEFT
		InitialFacing.RIGHT:
			return Vector3.RIGHT
		_:
			return Vector3.BACK


func face_target() -> bool:
	if not has_target():
		return false
	face_direction(target.global_position - global_position)
	return true


func turn_around() -> void:
	face_direction(-last_facing_direction)


func play_directional_animation(action: StringName, restart: bool = false) -> bool:
	if not is_instance_valid(visual):
		return false
	return visual.play_directional(action, last_facing_direction, restart)


func has_target() -> bool:
	return is_instance_valid(target) and not dead


func _distance_to_target() -> float:
	if not has_target():
		return INF
	var direction := target.global_position - global_position
	direction.y = 0.0
	return direction.length()


func is_front_blocked() -> bool:
	return is_instance_valid(front_ray) and front_ray.enabled and front_ray.is_colliding()


func is_ground_ahead() -> bool:
	return not is_instance_valid(ground_ray) or not ground_ray.enabled or ground_ray.is_colliding()


func begin_active_attack(attack_id: int = 0, tag: StringName = &"normal") -> bool:
	if data == null:
		return false
	return _begin_active_attack_with_damage(data.attack_damage, attack_id, tag)


func _begin_active_attack_with_damage(
	amount_hp: float, attack_id: int = 0, tag: StringName = &"normal"
) -> bool:
	if dead or amount_hp <= 0 or not is_instance_valid(active_hitbox):
		return false
	var started := active_hitbox.begin_attack(amount_hp, attack_id, tag)
	if started and attack_sound != null:
		get_node("/root/AudioManager").play_sfx_3d(
			attack_sound, active_hitbox.global_position, ATTACK_VOLUME_DB, randf_range(0.94, 1.06)
		)
	return started


func end_active_attack() -> void:
	if is_instance_valid(active_hitbox):
		active_hitbox.end_attack()


func _start_contact_damage() -> bool:
	if dead or data == null or not is_instance_valid(contact_hitbox):
		return false
	contact_hitbox.actor = self
	contact_hitbox.team = team
	return contact_hitbox.begin_attack(
		data.attack_damage, 0, &"contact", HitBox.RehitPolicy.ONCE_PER_CONTACT
	)


func _stop_contact_damage() -> void:
	if is_instance_valid(contact_hitbox):
		contact_hitbox.end_attack()


func take_damage(amount: float) -> float:
	var damage := DamageContext.new()
	damage.amount_hp = amount
	return receive_damage(damage)


func receive_damage(damage: DamageContext) -> float:
	if dead or not is_instance_valid(hp):
		return 0
	if damage == null or damage.amount_hp <= 0:
		return 0
	if damage.source == self or damage.source_team == team:
		return 0
	pending_hit_direction = _get_hit_direction(damage.source)
	if damage.charm_push or damage.is_melee_normal_attack():
		var direction := Vector3(damage.direction.x, 0.0, damage.direction.z)
		if not direction.is_zero_approx():
			pending_hit_direction = direction.normalized()
	pending_knockback_multiplier = maxf(0.0, damage.knockback_multiplier)
	var previous_source := _damage_source
	_damage_source = damage.source
	var applied_hp := hp.take_damage(damage.amount_hp * damage_taken_multiplier)
	_damage_source = previous_source
	if applied_hp > 0.0:
		if not dead and hp.is_alive():
			get_node("/root/AudioManager").play_sfx_3d(
				HIT_SOUND, global_position, HIT_VOLUME_DB, randf_range(0.95, 1.05)
			)
		if is_instance_valid(damage.source) and damage.source.has_signal("combat_activity"):
			damage.source.emit_signal("combat_activity")
		if not dead and hp.is_alive():
			if damage.charm_push:
				_apply_external_push(consume_hit_knockback_velocity())
			_accumulate_stagger(damage.stagger_damage)
		DAMAGE_POPUP.show_damage(
			get_parent(), _damage_popup_position(), damage, applied_hp, damage_popup_size_multiplier
		)
		damage_received.emit(damage)
	return applied_hp


func _damage_popup_position() -> Vector3:
	var position := global_position + Vector3.UP * damage_popup_min_height
	var top: float = visual.get_top_y() if is_instance_valid(visual) else NAN
	if not is_nan(top):
		position.y = maxf(position.y, top + damage_popup_headroom)
	return position


## Hit and fatal recoil share forge scaling, resistance and boss immunity.
func consume_hit_knockback_velocity() -> Vector3:
	var multiplier := pending_knockback_multiplier
	pending_knockback_multiplier = 1.0
	if data == null or is_in_group("boss"):
		return Vector3.ZERO
	var direction := pending_hit_direction
	if direction.is_zero_approx():
		direction = -last_facing_direction
	var speed := data.hit_knockback_speed * maxf(0.0, multiplier)
	speed *= 1.0 - data.knockback_resistance
	return direction.normalized() * speed


func apply_charm_stun(seconds: float) -> void:
	if dead or is_in_group(&"boss") or seconds <= 0.0:
		return
	if _charm_stun_remaining <= 0.0:
		end_active_attack()
		_stop_contact_damage()
		if _telegraph != null:
			_telegraph.reset()
		request_state(&"hit", 60)
		var animation := visual.animation_player
		_resume_animation = is_instance_valid(animation) and animation.is_playing()
		if _resume_animation:
			animation.pause()
	_charm_stun_remaining = maxf(_charm_stun_remaining, seconds)


func _resume_stunned_animation() -> void:
	if _resume_animation and is_instance_valid(visual.animation_player):
		visual.animation_player.play()
	_resume_animation = false


func apply_charm_grapple(
	source: Node3D, stop_distance: float, pull_speed_units_per_second: float, stun_seconds: float
) -> StringName:
	if dead or not is_instance_valid(source):
		return &"miss"
	if charm_grapple_large or is_in_group("boss"):
		if not source.has_method("apply_charm_grapple_pull"):
			return &"miss"
		var pulled := bool(
			source.call(
				"apply_charm_grapple_pull",
				global_position,
				stop_distance,
				pull_speed_units_per_second
			)
		)
		if not pulled:
			return &"miss"
		return &"actor_pulled_boss" if is_in_group("boss") else &"actor_pulled_large"
	var direction := global_position - source.global_position
	direction.y = 0.0
	if direction.is_zero_approx():
		return &"target_hit"
	pending_hit_direction = direction.normalized()
	pending_charm_stun_seconds = maxf(pending_charm_stun_seconds, stun_seconds)
	if not request_state(&"hit", 60):
		pending_charm_stun_seconds = 0.0
		return &"target_hit"
	var destination := source.global_position + direction.normalized() * maxf(0.0, stop_distance)
	var travel_distance := global_position.distance_to(destination)
	if _charm_grapple_tween != null and _charm_grapple_tween.is_valid():
		_charm_grapple_tween.kill()
	if travel_distance <= 0.001:
		global_position = destination
		return &"target_pulled"
	var duration := travel_distance / maxf(0.01, pull_speed_units_per_second)
	# Physics steps keep the pull in step with physics interpolation (no judder mid-pull).
	_charm_grapple_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_charm_grapple_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_charm_grapple_tween.tween_property(self, "global_position", destination, duration)
	_charm_grapple_tween.tween_callback(_on_charm_grapple_finished)
	return &"target_pulled"


func _notify_hit() -> void:
	if dead:
		return
	if is_instance_valid(fsm.current_state) and fsm.current_state.name == &"Hit":
		return
	request_state(&"hit", 50)


func _accumulate_stagger(amount: float) -> void:
	if data == null or not is_finite(amount) or amount <= 0.0:
		return
	if _stagger_immunity_remaining > 0.0:
		return
	for state: FsmState in [fsm.current_state, fsm.next_state]:
		if is_instance_valid(state) and state.name == &"Hit":
			return
	stagger_amount += amount
	_stagger_decay_remaining = data.stagger_decay_delay
	if stagger_amount >= data.stagger_threshold:
		stagger_amount = 0.0
		_notify_hit()


func _update_stagger(delta: float) -> void:
	if dead or data == null:
		return
	var elapsed := maxf(0.0, delta)
	_stagger_immunity_remaining = maxf(0.0, _stagger_immunity_remaining - elapsed)
	var decay_time := maxf(0.0, elapsed - _stagger_decay_remaining)
	_stagger_decay_remaining = maxf(0.0, _stagger_decay_remaining - elapsed)
	stagger_amount = maxf(0.0, stagger_amount - data.stagger_decay_per_second * decay_time)


func _on_hit_recovery_finished() -> void:
	stagger_amount = 0.0
	pending_charm_stun_seconds = 0.0
	if data != null:
		_stagger_immunity_remaining = data.stagger_immunity_duration


func die() -> void:
	if dead:
		return
	dead = true
	get_node("/root/AudioManager").play_sfx_3d(death_sound, global_position, DEATH_VOLUME_DB)
	_resume_stunned_animation()
	if _telegraph != null:
		_telegraph.reset()
	_loot_direction_angle = randf() * TAU
	_loot_drop_index = 0
	_drop_loot.call_deferred()
	var gold_multiplier := 1.0
	if is_instance_valid(_damage_source) and _damage_source is Player:
		var player := _damage_source as Player
		if not player.dead and is_instance_valid(player.charm_registry):
			gold_multiplier = player.charm_registry.reward_enemy_defeat()
	_drop_gold.call_deferred(gold_multiplier)
	_record_in_journal()
	get_node("/root/GameManager").quest_board.record_enemy_defeated(journal_entry)
	if _charm_grapple_tween != null and _charm_grapple_tween.is_valid():
		_charm_grapple_tween.kill()
	_charm_grapple_tween = null
	if not request_state(&"death", 100):
		push_error("EnemyBase: dead enemy could not enter Death state")
	died.emit()


## True while Tide Grapple is pulling this enemy, often through the air over a gap.
func is_grapple_pulled() -> bool:
	return _charm_grapple_tween != null and _charm_grapple_tween.is_valid()


## Lost over an edge: the enemy dies as usual (raids and waves count it), but its loot lands
## back where it last stood so the rewards are not lost with it.
func die_in_void() -> void:
	if dead:
		return
	if _last_ground_position.is_finite():
		var back := _last_ground_position - global_position
		back.y = 0.0
		_loot_origin_override = _last_ground_position + back.normalized() * VOID_LOOT_INSET_METERS
	die()


func _loot_origin() -> Vector3:
	return _loot_origin_override if _loot_origin_override.is_finite() else global_position


func request_state(state_name: StringName, priority: int = 0) -> bool:
	if not is_instance_valid(fsm):
		return false
	return fsm.change_state(fsm.states.get(String(state_name).to_lower()) as FsmState, priority)


func set_target(next_target: Node3D) -> void:
	if target == next_target:
		return
	if (
		not dead
		and not is_instance_valid(target)
		and is_instance_valid(next_target)
		and alert_sound != null
	):
		get_node("/root/AudioManager").play_sfx_3d(
			alert_sound, global_position, ALERT_VOLUME_DB, 1.15
		)
	target = next_target
	target_changed.emit(target)


func follow_defense_objective(
	objective: Node3D, acquire_seconds: float, release_seconds: float
) -> void:
	_defense_objective = objective
	_defense_acquire_seconds = acquire_seconds
	_defense_release_seconds = release_seconds
	_defense_switch_elapsed = 0.0
	if is_instance_valid(target_detector):
		target_detector.set_deferred("monitoring", false)
	set_target(objective)


func has_defense_objective() -> bool:
	return is_instance_valid(_defense_objective)


func is_targeting_defense_objective() -> bool:
	return has_defense_objective() and target == _defense_objective


func _defense_player_range_meters() -> float:
	return 0.0


func _can_switch_defense_target() -> bool:
	return true


func _update_defense_target(delta: float) -> void:
	if dead or not has_defense_objective():
		return
	var player := get_tree().get_first_node_in_group(target_group) as Player
	var player_in_range := false
	if is_instance_valid(player) and not player.dead:
		var offset := player.global_position - global_position
		var chase_range := _defense_player_range_meters()
		player_in_range = (
			Vector2(offset.x, offset.z).length_squared() <= chase_range * chase_range
		)
	var next_target: Node3D = player if player_in_range else _defense_objective
	if target == next_target:
		_defense_switch_elapsed = 0.0
		return
	_defense_switch_elapsed += delta
	var delay := _defense_acquire_seconds if player_in_range else _defense_release_seconds
	if _defense_switch_elapsed >= delay and _can_switch_defense_target():
		set_target(next_target)
		_defense_switch_elapsed = 0.0


func _on_audio_state_changed(_previous: FsmState, next: FsmState) -> void:
	var state := next as EnemyState
	if dead or state == null or state.enter_sound == null or state != fsm.next_state:
		return
	get_node("/root/AudioManager").play_sfx_3d(
		state.enter_sound, global_position, TELEGRAPH_VOLUME_DB, randf_range(0.93, 1.07)
	)


func _validate_components() -> bool:
	if data == null:
		push_error("EnemyBase: EnemyData must be assigned")
		return false
	if not is_instance_valid(direction_pivot):
		push_error("EnemyBase: Direction is required")
		return false
	if not is_instance_valid(hp) or not is_instance_valid(hurtbox):
		push_error("EnemyBase: HealthComponent and HurtBox are required")
		return false
	if not is_instance_valid(fsm) or not is_instance_valid(initial_state):
		push_error("EnemyBase: FSM and an initial state are required")
		return false
	if not _validate_required_states():
		return false
	if not _validate_directional_components():
		return false
	return true


func _validate_required_states() -> bool:
	var state_parent := initial_state.get_parent()
	if not is_instance_valid(state_parent):
		push_error("EnemyBase: initial state must belong to a state parent")
		return false
	for state_name: StringName in [&"Hit", &"Death"]:
		if state_parent.get_node_or_null(NodePath(state_name)) is FsmState:
			continue
		push_error("EnemyBase: shared %s state is required" % state_name)
		return false
	return true


func _validate_directional_components() -> bool:
	return (
		_validate_directional_node(hurtbox, &"HurtBox")
		and _validate_directional_node(active_hitbox, &"ActiveHitBox")
		and _validate_directional_node(contact_hitbox, &"ContactHitBox")
		and _validate_directional_node(front_ray, &"FrontRayCast3D")
		and _validate_directional_node(ground_ray, &"GroundRayCast3D")
	)


func _validate_directional_node(node: Node, component_name: StringName) -> bool:
	if node == null:
		return true
	if direction_pivot.is_ancestor_of(node):
		return true
	push_error(
		"EnemyBase: %s must be a child of Direction so it rotates with facing" % component_name
	)
	return false


func _setup_stats() -> void:
	hp.damaged.connect(_on_damaged)
	hp.died.connect(die)
	var profile: DifficultyProfile = get_node("/root/GameManager").get_difficulty_profile()
	var multiplier := profile.enemy_health_multiplier
	hp.init(data.max_hp * multiplier)


func _setup_combat() -> void:
	collision_layer = CombatLayers.ENEMY_BODY
	collision_mask = CombatLayers.ENEMY_BODY_MASK
	hurtbox.actor = self
	hurtbox.team = team
	hurtbox.collision_layer = CombatLayers.ENEMY_HURTBOX
	hurtbox.collision_mask = CombatLayers.PLAYER_ATTACK
	for damage_hitbox: HitBox in [active_hitbox, contact_hitbox]:
		if not is_instance_valid(damage_hitbox):
			continue
		damage_hitbox.actor = self
		damage_hitbox.team = team
		damage_hitbox.collision_layer = CombatLayers.ENEMY_ATTACK
		damage_hitbox.collision_mask = CombatLayers.PLAYER_HURTBOX


func _disable_combat_collision() -> void:
	collision_layer = 0
	collision_mask = 0
	if is_instance_valid(hurtbox):
		hurtbox.enabled = false
		hurtbox.collision_layer = 0
		hurtbox.collision_mask = 0
	if is_instance_valid(target_detector):
		target_detector.monitoring = false
	set_target(null)


func _setup_target_detector() -> void:
	if not is_instance_valid(target_detector):
		return
	target_detector.collision_layer = CombatLayers.TARGET_DETECTOR
	target_detector.collision_mask = CombatLayers.PLAYER_BODY
	target_detector.body_entered.connect(_on_target_body_entered)
	target_detector.body_exited.connect(_on_target_body_exited)
	_refresh_target()


func _setup_direction_checks() -> void:
	if is_instance_valid(front_ray):
		front_ray.collision_mask = CombatLayers.ENEMY_FRONT_OBSTACLE_MASK
	if is_instance_valid(ground_ray):
		ground_ray.collision_mask = CombatLayers.WORLD


func _refresh_direction_checks() -> void:
	for ray: RayCast3D in [front_ray, ground_ray]:
		if is_instance_valid(ray) and ray.enabled:
			ray.force_raycast_update()


func _refresh_target() -> void:
	# Disabling the detector during death can still deliver a queued body_exited callback.
	if dead or has_defense_objective() or not is_instance_valid(target_detector):
		return
	if not target_detector.monitoring:
		return
	var nearest_target: Node3D = null
	var nearest_distance := INF
	for body: Node3D in target_detector.get_overlapping_bodies():
		if not _is_target_candidate(body):
			continue
		var distance := global_position.distance_squared_to(body.global_position)
		if distance < nearest_distance:
			nearest_target = body
			nearest_distance = distance
	set_target(nearest_target)


func _is_target_candidate(candidate: Node3D) -> bool:
	# HIDDEN_META: a hiding place (Misty haystacks) keeps the player out of sight.
	return (
		candidate != self
		and candidate.is_in_group(target_group)
		and not candidate.has_meta(HIDDEN_META)
	)


func _on_target_body_entered(body: Node3D) -> void:
	if _is_target_candidate(body):
		_refresh_target()


func _on_target_body_exited(body: Node3D) -> void:
	if body == target:
		_refresh_target()


func _on_damaged(applied_hp: float) -> void:
	damaged.emit(applied_hp)
	if hp.is_alive() and is_instance_valid(visual):
		visual.play_hit_feedback()


func _get_hit_direction(source: Node) -> Vector3:
	if not source is Node3D:
		return Vector3.ZERO
	var direction := global_position - (source as Node3D).global_position
	direction.y = 0.0
	if direction.is_zero_approx():
		return -last_facing_direction
	return direction.normalized()


func _on_charm_grapple_finished() -> void:
	_charm_grapple_tween = null


func _drop_gold(multiplier: float) -> void:
	if (
		data == null
		or data.min_gold_amount < 0
		or data.max_gold_amount <= 0
		or data.max_gold_amount < data.min_gold_amount
		or data.gold_drop_chance <= 0.0
	):
		return
	if not is_inside_tree():
		return
	var loot_parent := get_parent()
	if loot_parent == null or loot_parent.is_queued_for_deletion():
		return
	if data.gold_drop_chance < 1.0 and randf() >= data.gold_drop_chance:
		return
	var pool := GoldPickupPool.for_scene(self)
	if pool != null:
		var amount: int = randi_range(data.min_gold_amount, data.max_gold_amount)
		amount = roundi(amount * multiplier)
		pool.spawn_gold(_loot_origin(), amount, _next_loot_direction())


func _prepare_loot_pools() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	LootTrailPool.for_scene(self)
	if (
		data != null
		and data.min_gold_amount >= 0
		and data.max_gold_amount > 0
		and data.max_gold_amount >= data.min_gold_amount
		and data.gold_drop_chance > 0.0
	):
		GoldPickupPool.for_scene(self)


# drop itemmm =========
func _drop_loot() -> void:
	if data == null or not is_inside_tree():
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var multiplier := _loot_multiplier(player)
	if data.drop_item != null and data.drop_quantity > 0:
		_roll_item_pickup(data.drop_item, data.drop_quantity, data.drop_chance, multiplier)
	if data.bonus_drop_item != null:
		var quantity := randi_range(
			data.bonus_drop_min, maxi(data.bonus_drop_min, data.bonus_drop_max)
		)
		_roll_item_pickup(data.bonus_drop_item, quantity, data.bonus_drop_chance, multiplier)


func _loot_multiplier(player: Player) -> float:
	var stats: Dictionary[StringName, float] = {}
	if is_instance_valid(player) and is_instance_valid(player.charm_registry):
		player.charm_registry.modify_stats(stats)
	return stats.get(&"item_drop_multiplier", 1.0)


func _roll_item_pickup(item: BaseItem, quantity: int, chance: float, multiplier: float) -> void:
	# Charms are acquired through shops, gifts and fixed rewards only.
	if item == null or item.charm != null:
		return
	var loot_parent := get_parent()
	if chance <= 0.0 or loot_parent == null or loot_parent.is_queued_for_deletion():
		return
	var roll := randf()
	if not CharmAcquisitionService.is_item_drop(roll, chance, multiplier):
		return
	# Pickups reference enemy-facing reward flows; load after actor scripts have initialized.
	var pickup_scene := load(ITEM_PICKUP_PATH) as PackedScene
	var pickup := pickup_scene.instantiate() as ItemPickup
	pickup.item = item
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if (
		item.type == GlobalConstants.ItemType.MATERIAL
		and is_instance_valid(player)
		and not player.dead
		and is_instance_valid(player.charm_registry)
	):
		quantity = player.charm_registry.modify_material_drop_quantity(quantity)
	pickup.quantity = quantity
	loot_parent.add_child(pickup)
	pickup.global_position = _loot_origin()
	pickup.play_drop_animation(_next_loot_direction())
	if roll >= chance and chance < 1.0:
		CharmVfx.spawn(loot_parent, _loot_origin(), Color.SPRING_GREEN, 0.8)


func _record_in_journal() -> void:
	if journal_entry == null or journal_entry.layout == MonsterNote.Layout.BOSS:
		return
	var progress := get_node_or_null("/root/NoteProgress")
	if progress != null:
		progress.discover(journal_entry)


func _next_loot_direction() -> Vector3:
	var angle := _loot_direction_angle + _loot_drop_index * LOOT_SPREAD_ANGLE
	_loot_drop_index += 1
	return Vector3(cos(angle), 0.0, sin(angle))
