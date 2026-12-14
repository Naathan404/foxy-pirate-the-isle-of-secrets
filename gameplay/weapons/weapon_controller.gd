# gdlint: disable=max-public-methods,max-file-lines
# Public combat and collection entrypoints remain compatible with existing gameplay callers.
class_name WeaponController
extends Node

# Báo đánh xong hoặc bị ngắt để Player thoát state Attack
signal attack_finished
signal attack_started(context: AttackContext)
signal attack_released(context: AttackContext)
signal charge_released(context: AttackContext)
signal weapon_changed(weapon: WeaponInstance)
signal collection_changed
signal damage_dealt(damage: DamageContext, target: Node, applied_hp: float)

# Các giai đoạn của 1 đòn đánh
enum Phase { WINDUP, ACTIVE, RECOVERY, CHARGING, AIMING }

const Teams := preload("res://gameplay/combat/combat_teams.gd")
const AIM_TELEGRAPH: PackedScene = preload("res://assets/vfx/aim_telegraph/Aim_Telegraph.tscn")
const NORMAL_TARGET_HEIGHT_UNITS := 0.9
const NORMAL_TARGET_DISTANCE_WEIGHT := 0.25
const INTERRUPTED_SKILL_CHAOS_RATIO := 0.5

@export var default_weapon: WeaponData
## Optional initial forge; null preserves the unmodified starting weapon.
@export var default_forge: WeaponForge
@export_enum("None:0", "Player:1", "Enemy:2") var team: int = Teams.PLAYER

@export_group("Weapon Collection")
## Initial player flags; copied per controller during setup. Remote Inspector edits apply live.
@export var collection: Array[WeaponCollectionEntry] = []

var equipped: WeaponInstance
# Đang đánh thì không nhận đòn mới hoặc đổi vũ khí
var busy: bool = false
var actor: Node3D
var stamina: StaminaComponent
var ammo: AmmoComponent
var chaos: ChaosComponent
## Reload rules and signals for magazine weapons; read by HUD and Player input.
var magazine := WeaponMagazine.new()
# Giảm cooldown cả những vũ khí không được trang bị
var _owned: Array[WeaponInstance] = []
var _debug_collection = preload("res://gameplay/weapons/debug_weapon_collection.gd").new()
# Hiệu ứng vũ khí đang trang bị
var _effect: WeaponEffect
# Scene đòn đánh hiện tại
var _execution: WeaponAttack
# Chỉ số đã chốt cho đòn đánh, đổi vũ khí không sửa lại context này
var _context: AttackContext
var _phase: Phase = Phase.WINDUP
# Thời gian còn lại của giai đoạn hiện tại
var _remaining: float = 0.0
# Thời gian sau khi tính thuộc tính rèn
var _windup: float = 0.0
var _active: float = 0.0
var _recovery: float = 0.0
var _animation_prefix: String = ""
var _next_attack_id: int = 0
var _charging_attack: AttackData
var _charge_elapsed: float = 0.0
var _aim_elapsed: float = 0.0
var _charge_spent: float = 0.0
var _charge_budget: float = 0.0
var _aim_telegraph: AimTelegraph
var _combo_index: int = 0
var _combo_remaining: float = 0.0
var _queued_attack: AttackContext
var _buffer_remaining: float = 0.0
var _equip_revision: int = 0


# Setup nhân vật, SP, đạn và vũ khí khởi đầu
func setup(
	owner_actor: Node3D,
	stamina_component: StaminaComponent = null,
	ammo_component: AmmoComponent = null
) -> bool:
	if is_instance_valid(actor) or not is_instance_valid(owner_actor):
		return false
	if not _validate_collection():
		return false
	actor = owner_actor
	stamina = stamina_component
	ammo = ammo_component
	magazine.ammo = ammo_component
	if actor.has_signal("dash_started"):
		actor.connect("dash_started", _on_dash_started)
	if actor.has_signal("dash_finished"):
		actor.connect("dash_finished", _on_dash_finished)
	_initialize_collection()
	if default_weapon != null:
		var entry := _find_collection_entry(default_weapon.weapon_id)
		if entry != null:
			if entry.owned:
				return equip(_find_owned_weapon(default_weapon.weapon_id))
			# Explicit ownership flags take precedence over the preferred starting weapon.
			return equip(_owned[0]) if not _owned.is_empty() else true
		var starter := WeaponInstance.new()
		starter.definition = default_weapon
		starter.forge = default_forge
		return equip(starter)
	return equip(_owned[0]) if not _owned.is_empty() else true


# Kiểm tra vũ khí mới trước, lỗi thì giữ vũ khí cũ
func equip(weapon: WeaponInstance) -> bool:
	if (
		busy
		or not is_instance_valid(actor)
		or weapon == null
		or weapon.definition == null
		or (weapon.forge != null and not weapon.forge.is_valid())
	):
		return false
	if actor.has_method("can_equip_weapon") and not bool(actor.call("can_equip_weapon")):
		return false
	var definition := weapon.definition
	if not is_finite(definition.stagger_damage) or definition.stagger_damage < 0.0:
		return false
	if not is_finite(definition.chaos_per_hit) or definition.chaos_per_hit < 0.0:
		return false
	if definition.normal_attack == null or not definition.normal_attack.is_valid():
		return false
	if not _has_animation(definition.normal_attack.animation_prefix):
		return false
	if definition.secondary_attack != null:
		if (
			not definition.secondary_attack.is_valid()
			or not _has_animation(definition.secondary_attack.animation_prefix)
		):
			return false
	var next_effect: WeaponEffect
	if definition.equipped_effect_scene != null:
		var effect_node := definition.equipped_effect_scene.instantiate()
		next_effect = effect_node as WeaponEffect
		if next_effect == null:
			effect_node.free()
			return false
	if is_instance_valid(_effect):
		_effect.on_unequip()
		_effect.queue_free()
	_effect = next_effect
	var weapon_changed_now: bool = equipped != weapon
	if weapon_changed_now:
		magazine.cancel_reload(equipped)
	equipped = weapon
	if weapon_changed_now:
		_reset_weapon_chaos()
	reset_combo()
	if not _debug_collection.weapons.has(weapon):
		if not _owned.has(weapon):
			_owned.append(weapon)
		_mark_weapon_owned(weapon)
		_debug_collection.persistent_equipped = weapon
	if is_instance_valid(_effect):
		_effect.actor = actor
		_effect.weapon = weapon
		add_child(_effect)
		_effect.on_equip()
	weapon_changed.emit(weapon)
	collection_changed.emit()
	return true


func _reset_weapon_chaos() -> void:
	_equip_revision += 1
	if is_instance_valid(chaos):
		chaos.consume(chaos.current)
		chaos.notify_combat_activity()


func _has_animation(prefix: String) -> bool:
	return (
		not actor.has_method("has_attack_animation")
		or bool(actor.call("has_attack_animation", prefix))
	)


func get_aim_mode(action: StringName = &"normal") -> AttackData.AimMode:
	var attack := equipped.get_attack(action) if equipped != null else null
	return attack.aim_mode if attack != null else AttackData.AimMode.FACING


## Return a snapshot of the owned collection, without exposing its mutable array.
func get_owned_weapons() -> Array[WeaponInstance]:
	return _debug_collection.available_weapons(_owned)


## Temporary instances never change collection ownership or blueprint progression.
func debug_set_all_weapons(granted: bool) -> void:
	_debug_collection.set_granted(self, granted)


func debug_all_weapons_granted() -> bool:
	return _debug_collection.enabled


func get_persistent_equipped_weapon() -> WeaponInstance:
	if not _debug_collection.weapons.has(equipped):
		return equipped
	return _debug_collection.get_persistent_equipped(_owned)


func is_blueprint_unlocked(weapon_id: StringName) -> bool:
	var entry := _find_collection_entry(weapon_id)
	return entry != null and entry.blueprint_unlocked


func has_weapon_definition(weapon_id: StringName) -> bool:
	return _find_collection_entry(weapon_id) != null


func is_weapon_owned(weapon_id: StringName) -> bool:
	return _find_owned_weapon(weapon_id) != null


func set_blueprint_unlocked(weapon_id: StringName, unlocked: bool) -> bool:
	var entry := _find_collection_entry(weapon_id)
	if entry == null:
		return false
	entry.blueprint_unlocked = unlocked
	return true


func set_weapon_owned(weapon_id: StringName, owned: bool) -> bool:
	var entry := _find_collection_entry(weapon_id)
	if entry == null:
		return false
	entry.owned = owned
	return true


## Grants an owned weapon without equipping it. Merchants and rewards must not
## reach into the collection or _owned list directly.
func grant_weapon(weapon_id: StringName) -> bool:
	if weapon_id.is_empty() or is_weapon_owned(weapon_id):
		return false
	return set_weapon_owned(weapon_id, true) and is_weapon_owned(weapon_id)


## Grants a freshly crafted weapon without inheriting a configured Forge.
func grant_unforged_weapon(weapon_id: StringName) -> bool:
	if weapon_id.is_empty() or is_weapon_owned(weapon_id):
		return false
	var entry := _find_collection_entry(weapon_id)
	if entry == null:
		return false
	entry.forge = null
	return set_weapon_owned(weapon_id, true) and is_weapon_owned(weapon_id)


## Replace the sole forge on an owned instance. Combat reads it on the next attack.
func set_weapon_forge(weapon_id: StringName, new_forge: WeaponForge) -> bool:
	var weapon := _find_owned_weapon(weapon_id)
	var entry := _find_collection_entry(weapon_id)
	if weapon == null or entry == null or (new_forge != null and not new_forge.is_valid()):
		return false
	weapon.forge = new_forge
	entry.forge = new_forge
	collection_changed.emit()
	if equipped == weapon:
		weapon_changed.emit(weapon)
	return true


func _validate_collection() -> bool:
	var ids: Dictionary[StringName, bool] = {}
	for entry: WeaponCollectionEntry in collection:
		if entry == null or entry.definition == null or entry.definition.weapon_id.is_empty():
			push_error("Weapon collection entry requires a weapon definition and stable ID")
			return false
		if (
			ids.has(entry.definition.weapon_id)
			or (entry.forge != null and not entry.forge.is_valid())
		):
			push_error("Weapon collection has a duplicate ID or invalid forge")
			return false
		ids[entry.definition.weapon_id] = true
	return true


func _initialize_collection() -> void:
	var initial := collection.duplicate()
	collection = []
	for configured: WeaponCollectionEntry in initial:
		var entry := configured.duplicate() as WeaponCollectionEntry
		collection.append(entry)
		entry.changed.connect(_on_collection_entry_changed.bind(entry))
		_sync_entry_ownership(entry)
	notify_property_list_changed()


func _find_collection_entry(weapon_id: StringName) -> WeaponCollectionEntry:
	for entry: WeaponCollectionEntry in collection:
		if entry != null and entry.definition != null and entry.definition.weapon_id == weapon_id:
			return entry
	return null


func _find_owned_weapon(weapon_id: StringName) -> WeaponInstance:
	for weapon: WeaponInstance in _owned:
		if weapon.definition != null and weapon.definition.weapon_id == weapon_id:
			return weapon
	return null


## Existing equip callers can still grant loot directly; blueprint permission is independent.
func _mark_weapon_owned(weapon: WeaponInstance) -> void:
	var entry := _find_collection_entry(weapon.definition.weapon_id)
	if entry == null:
		entry = WeaponCollectionEntry.new()
		entry.definition = weapon.definition
		entry.forge = weapon.forge
		collection.append(entry)
		entry.changed.connect(_on_collection_entry_changed.bind(entry))
	entry.owned = true


func _on_collection_entry_changed(entry: WeaponCollectionEntry) -> void:
	_sync_entry_ownership(entry)
	collection_changed.emit()


func _sync_entry_ownership(entry: WeaponCollectionEntry) -> void:
	if entry.definition == null:
		return
	var id := entry.definition.weapon_id
	if entry.owned:
		if _find_owned_weapon(id) == null:
			var weapon := WeaponInstance.new()
			weapon.definition = entry.definition
			weapon.forge = entry.forge
			_owned.append(weapon)
		return
	var removing_equipped := equipped != null and equipped.definition.weapon_id == id
	if removing_equipped:
		cancel()
	for index in range(_owned.size() - 1, -1, -1):
		if _owned[index].definition.weapon_id == id:
			_owned.remove_at(index)
	if removing_equipped:
		if is_instance_valid(_effect):
			_effect.on_unequip()
			_effect.queue_free()
		_effect = null
		equipped = null
		_reset_weapon_chaos()
		reset_combo()
		weapon_changed.emit(null)


func get_attack_animation_prefix() -> String:
	return _animation_prefix


# Tổng thời gian để Player chỉnh tốc độ animation
func get_attack_duration() -> float:
	return _windup + _active + _recovery


func is_charging() -> bool:
	return busy and _phase == Phase.CHARGING


func is_aiming() -> bool:
	return busy and _phase in [Phase.AIMING, Phase.CHARGING]


func holds_chaos() -> bool:
	return is_aiming() and _context.action == &"secondary"


func get_attack_windup_duration() -> float:
	return _windup


func get_attack_phase_name() -> StringName:
	if is_aiming():
		return &"aim"
	match _phase:
		Phase.WINDUP:
			return &"windup"
		Phase.ACTIVE:
			return &"active"
		Phase.RECOVERY:
			return &"recovery"
	return &""


func get_attack_phase_progress() -> float:
	if is_aiming():
		return clampf(_aim_elapsed / _windup, 0.0, 1.0) if _windup > 0.0 else 1.0
	var duration := _windup
	if _phase == Phase.ACTIVE:
		duration = _active
	elif _phase == Phase.RECOVERY:
		duration = _recovery
	return clampf(1.0 - _remaining / duration, 0.0, 1.0) if duration > 0.0 else 1.0


func aim_charge(request: AttackContext) -> void:
	if not is_aiming() or request == null:
		return
	var direction := Vector3(request.direction.x, 0.0, request.direction.z)
	if direction.is_zero_approx():
		return
	_context.direction = direction.normalized()
	_context.target_position = request.target_position
	_context.has_target = request.has_target
	_update_aim_telegraph()


func release_aim() -> bool:
	if is_charging():
		return release_charge()
	if not is_aiming():
		return false
	var current := _context
	var attack := _charging_attack
	var cost := attack.stamina_cost
	var speed := _get_attack_speed_multiplier()
	if equipped.forge != null:
		cost *= maxf(0.0, equipped.forge.stamina_cost_multiplier)
	if not _can_pay_attack_cost(attack, cost):
		cancel()
		return false
	if current.action == &"secondary" and (not is_instance_valid(chaos) or not chaos.is_full()):
		cancel()
		return false
	var paid := true
	if cost > 0.0:
		paid = stamina.try_consume(cost)
	elif attack.ammo_cost > 0:
		paid = ammo.try_consume(attack.ammo_id, attack.ammo_cost)
	if not is_aiming() or _context != current:
		return false
	if not paid or (current.action == &"secondary" and not chaos.try_consume_full()):
		cancel()
		return false
	if not is_aiming() or _context != current:
		return false
	if cost <= 0.0 and attack.ammo_cost > 0 and current.action == &"normal":
		magazine.spend_round(current.weapon)
	equipped.cooldowns[current.action] = attack.cooldown_seconds / speed
	_begin_aimed_release()
	return true


func _begin_aimed_release() -> void:
	_hide_aim_telegraph()
	_context.origin = actor.global_position
	_execution.global_position = _context.origin
	_phase = Phase.WINDUP
	# Holding prepares the forged startup; an early release must finish what remains.
	_remaining = maxf(0.0, _windup - _aim_elapsed)
	var released := _context
	charge_released.emit(released)
	if busy and _context == released and _remaining <= 0.0:
		_advance_phase()


func _show_aim_telegraph() -> void:
	_hide_aim_telegraph()
	_aim_telegraph = AIM_TELEGRAPH.instantiate() as AimTelegraph
	add_child(_aim_telegraph)
	_aim_telegraph.setup(actor, _context.direction, _context.range_units)


func _hide_aim_telegraph() -> void:
	if is_instance_valid(_aim_telegraph):
		_aim_telegraph.hide()
		_aim_telegraph.queue_free()
	_aim_telegraph = null


# Charge attacks fill over charge_seconds; others fill as their forged startup completes.
func _update_aim_telegraph() -> void:
	if not is_instance_valid(_aim_telegraph):
		return
	var fill := _context.charge_progress if is_charging() else get_attack_phase_progress()
	_aim_telegraph.set_aim(_context.direction, fill)


func release_charge() -> bool:
	if not is_charging():
		return false
	var attack := _charging_attack
	var charging_context := _context
	var count := 1 + floori(_context.charge_progress * (attack.max_projectiles - 1) + 0.00001)
	if attack.ammo_cost > 0:
		count = mini(count, floori(float(ammo.get_amount(attack.ammo_id)) / attack.ammo_cost))
		if count <= 0 or not ammo.try_consume(attack.ammo_id, count * attack.ammo_cost):
			cancel()
			return false
	# Resource callbacks may interrupt the charge. Never release a cancelled execution.
	if not is_charging() or _context != charging_context:
		return false
	_context.projectile_count = count
	var speed := _get_attack_speed_multiplier()
	equipped.cooldowns[_context.action] = attack.cooldown_seconds / maxf(0.01, speed)
	_begin_aimed_release()
	return true


func _tick_charge(delta: float) -> void:
	var current := _context
	_charge_elapsed = minf(_charging_attack.charge_seconds, _charge_elapsed + maxf(0.0, delta))
	var progress := _charge_elapsed / _charging_attack.charge_seconds
	_context.charge_progress = progress
	# Cumulative t² expenditure gives a linearly accelerating CP drain.
	var desired_spent := _charge_budget * progress * progress
	_charge_spent += chaos.consume(maxf(0.0, desired_spent - _charge_spent))
	if not is_charging() or _context != current:
		return
	_execution.update_charge(progress)
	if not is_charging() or _context != current:
		return
	_update_aim_telegraph()


func queue_attack(request: AttackContext) -> bool:
	if request == null:
		return false
	if not busy or _context == null or _context.action != &"normal" or request.action != &"normal":
		return false
	# A single slot: repeated presses never extend its lifetime or queue an entire chain.
	if _queued_attack != null:
		return true
	_queued_attack = request
	_buffer_remaining = equipped.definition.normal_attack.input_buffer_seconds
	return true


func clear_attack_buffer() -> void:
	_queued_attack = null
	_buffer_remaining = 0.0


func reset_combo() -> void:
	_combo_index = 0
	_combo_remaining = 0.0
	clear_attack_buffer()


func can_dash_cancel() -> bool:
	if not busy or _context == null:
		return false
	var step := _context.combo_step
	if step == null:
		if _phase != Phase.RECOVERY:
			return false
		return (
			_context.action == &"normal"
			or not _context.weapon.get_attack(_context.action).lock_input_during_cast
		)
	if _phase == Phase.WINDUP:
		return _windup - _remaining < _windup * step.windup_cancel_fraction
	return (
		_phase == Phase.RECOVERY and _recovery - _remaining >= _recovery * step.dash_cancel_fraction
	)


# Nhận đòn thì trả true, chỉ trừ SP hoặc đạn 1 lần
func try_attack(request: AttackContext) -> bool:
	if busy or request == null or not is_instance_valid(actor) or equipped == null:
		return false
	if not actor.is_inside_tree() or actor.get_parent() == null:
		return false
	if (
		actor.has_method("can_start_weapon_attack")
		and not bool(actor.call("can_start_weapon_attack"))
	):
		return false
	var attack := equipped.get_attack(request.action)
	if (
		attack == null
		or not attack.is_valid()
		or not _has_animation(attack.animation_prefix)
		or (attack.hold_to_charge and request.action != &"secondary")
		or (equipped.forge != null and not equipped.forge.is_valid())
	):
		return false
	if request.action == &"secondary" and (not is_instance_valid(chaos) or not chaos.is_full()):
		return false
	if (
		equipped.unavailable_seconds > 0.0
		or equipped.cooldowns.get(request.action, 0.0) > 0.0
		or (request.action == &"normal" and magazine.blocks_attack(equipped))
	):
		return false
	if request.action != &"normal" or _combo_remaining <= 0.0:
		_combo_index = 0
	var snapshot := _make_context(request, attack)
	if snapshot == null:
		return false
	var cost := attack.stamina_cost
	var speed := _get_attack_speed_multiplier()
	var cooldown := attack.cooldown_seconds
	var aiming := (
		attack.hold_to_charge
		or (attack.release_to_fire and attack.delivery_type == AttackData.DeliveryType.PROJECTILE)
	)
	if equipped.forge != null:
		cost *= maxf(0.0, equipped.forge.stamina_cost_multiplier)
	if not _can_pay_attack_cost(attack, cost):
		return false
	# Validate scene trước khi trừ SP hoặc đạn
	var execution_node := attack.attack_scene.instantiate()
	var execution := execution_node as WeaponAttack
	if execution == null or not execution.validate():
		if is_instance_valid(execution_node):
			execution_node.free()
		return false
	_windup = attack.windup_seconds / speed
	_active = attack.active_seconds / speed
	_recovery = attack.recovery_seconds / speed
	_animation_prefix = attack.animation_prefix
	if snapshot.combo_step != null:
		var step := snapshot.combo_step
		_windup = step.windup_seconds / speed
		_active = step.active_seconds / speed
		_recovery = step.recovery_seconds / speed
		if not step.animation_prefix.is_empty():
			_animation_prefix = step.animation_prefix
	if equipped.forge != null:
		_windup *= maxf(0.01, equipped.forge.windup_multiplier)
		_recovery *= maxf(0.01, equipped.forge.recovery_multiplier)
	snapshot.active_seconds = _active
	_next_attack_id += 1
	snapshot.attack_id = _next_attack_id
	# Chỉ bind vũ khí, bind context sẽ tạo vòng tham chiếu
	snapshot.damage_prepared.connect(_on_damage_prepared)
	snapshot.damage_applied.connect(
		_on_damage_applied.bind(snapshot.weapon, snapshot.weapon.get_chaos_gain(), _equip_revision)
	)
	_context = snapshot
	_execution = execution
	execution.context = snapshot
	_phase = Phase.CHARGING if attack.hold_to_charge else Phase.WINDUP
	if aiming and not attack.hold_to_charge:
		_phase = Phase.AIMING
	_remaining = _windup
	_charging_attack = attack if aiming else null
	_charge_elapsed = 0.0
	_aim_elapsed = 0.0
	_charge_spent = 0.0
	_charge_budget = chaos.maximum if attack.hold_to_charge else 0.0
	# Khóa nhận đòn trước khi signal SP hoặc đạn được phát
	busy = true
	# Gắn đòn vào thế giới để đạn, phép không chạy theo nhân vật
	if aiming and not attack.hold_to_charge:
		execution.hide()
		execution.process_mode = Node.PROCESS_MODE_DISABLED
	actor.get_parent().add_child(execution)
	execution.global_position = snapshot.origin
	var paid := true
	if cost > 0.0 and not aiming:
		paid = stamina.try_consume(cost)
	elif attack.ammo_cost > 0 and not aiming:
		paid = ammo.try_consume(attack.ammo_id, attack.ammo_cost)
	if not paid:
		cancel()
		return false
	if attack.ammo_cost > 0 and not aiming and cost <= 0.0 and snapshot.action == &"normal":
		magazine.spend_round(snapshot.weapon)
	if snapshot.action == &"secondary" and not aiming and not chaos.try_consume_full():
		cancel()
		return false
	if not aiming:
		snapshot.weapon.cooldowns[snapshot.action] = cooldown / speed
	clear_attack_buffer()
	if (is_aiming() or attack.show_aim_telegraph) and busy and _context == snapshot:
		_show_aim_telegraph()
	if busy and _context == snapshot:
		if not is_aiming():
			_execution.begin_windup()
		attack_started.emit(snapshot)
	if is_charging() and _context == snapshot:
		_execution.update_charge(0.0)
	# Signal trừ tài nguyên có thể hủy đòn, kiểm tra lại trước khi chạy tiếp
	if busy and not is_aiming() and _context == snapshot and _remaining <= 0.0:
		_advance_phase()
	return true


# Kiểm tra chi phí đã tính sau forge trước khi tạo scene và trừ tài nguyên.
func _get_attack_speed_multiplier() -> float:
	var speed := equipped.get_attack_speed_multiplier()
	var manager := actor.get("charm_socket_manager") as CharmSocketManager
	if is_instance_valid(manager) and is_instance_valid(manager.registry):
		var stats: Dictionary[StringName, float] = {}
		manager.registry.modify_stats(stats)
		speed *= stats.get(CharmConstants.ATTACK_SPEED_MULTIPLIER, 1.0)
	return speed


func _can_pay_attack_cost(attack: AttackData, stamina_cost: float) -> bool:
	if (
		stamina_cost > 0.0
		and (not is_instance_valid(stamina) or not stamina.can_consume(stamina_cost))
	):
		if is_instance_valid(stamina):
			stamina.report_shortage()
		return false
	if (
		attack.ammo_cost > 0
		and (not is_instance_valid(ammo) or not ammo.can_consume(attack.ammo_id, attack.ammo_cost))
	):
		return false
	return true


# Chốt hướng, mục tiêu và chỉ số sau khi rèn, không sửa data gốc
func _make_context(request: AttackContext, attack: AttackData) -> AttackContext:
	var result := AttackContext.new()
	result.actor = actor
	result.team = team
	result.action = request.action
	result.weapon = equipped
	result.weapon_category = equipped.definition.category
	result.delivery_type = attack.delivery_type
	result.origin = actor.global_position
	result.direction = Vector3(request.direction.x, 0, request.direction.z)
	result.target_position = request.target_position
	result.has_target = request.has_target
	result.damage_hp = attack.damage_hp
	result.critical_rate = clampf(equipped.definition.critical_rate, 0.0, 1.0)
	result.critical_damage_multiplier = equipped.definition.critical_damage_multiplier
	result.stagger_damage = equipped.definition.stagger_damage * attack.stagger_multiplier
	if request.action == &"normal" and not attack.combo_steps.is_empty():
		result.combo_index = _combo_index % attack.combo_steps.size()
		result.combo_step = attack.combo_steps[result.combo_index]
		result.stagger_damage *= result.combo_step.stagger_multiplier
		if not result.combo_step.animation_prefix.is_empty():
			if not _has_animation(result.combo_step.animation_prefix):
				return null
		result.damage_hp = maxf(0.0, attack.damage_hp * result.combo_step.damage_multiplier)
	result.range_units = attack.range_units
	result.projectile_count = attack.pellet_count
	if equipped.forge != null:
		result.damage_hp = equipped.get_forged_damage(result.damage_hp, attack)
		if request.action == &"secondary":
			result.damage_hp *= equipped.forge.skill_damage_multiplier
		result.stagger_damage *= equipped.forge.stagger_multiplier
		result.critical_damage_multiplier = maxf(
			1.0,
			(
				result.critical_damage_multiplier * equipped.forge.critical_damage_multiplier
				+ equipped.forge.critical_damage_bonus
			)
		)
		result.critical_rate = clampf(
			result.critical_rate + equipped.forge.critical_rate_bonus, 0.0, 1.0
		)
		result.projectile_speed_multiplier = equipped.forge.projectile_speed_multiplier
		result.range_units *= maxf(0.01, equipped.forge.range_multiplier)
		result.hitbox_multiplier = maxf(0.01, equipped.forge.hitbox_multiplier)
		result.knockback_multiplier = equipped.forge.knockback_multiplier
		if attack.delivery_type == AttackData.DeliveryType.MELEE:
			result.hitbox_multiplier *= maxf(0.01, equipped.forge.melee_hitbox_multiplier)
		elif attack.delivery_type == AttackData.DeliveryType.PROJECTILE:
			result.range_units *= maxf(0.01, equipped.forge.projectile_range_multiplier)
			result.knockback_multiplier *= equipped.forge.projectile_knockback_multiplier
	var charm_manager := actor.get("charm_socket_manager") as CharmSocketManager
	if is_instance_valid(charm_manager):
		result.damage_hp = charm_manager.modify_attack_damage(result.damage_hp, result)
	if attack.aim_mode != AttackData.AimMode.FACING:
		if not request.has_target:
			return null
		var offset := request.target_position - result.origin
		offset.y = 0.0
		result.direction = offset
		result.target_position = (
			request.target_position
			if attack.target_cursor_without_range_limit
			else result.origin + offset.limit_length(result.range_units)
		)
	if result.direction.is_zero_approx():
		return null
	result.direction = result.direction.normalized()
	if request.action == &"normal" and attack.auto_target_cone_degrees > 0.0:
		_assist_normal_target(result, attack)
	# Trả hướng đánh về Player để animation nhìn đúng hướng
	request.direction = result.direction
	return result


func _assist_normal_target(snapshot: AttackContext, attack: AttackData) -> void:
	var best: Node3D
	var best_score := INF
	var minimum_dot := cos(deg_to_rad(attack.auto_target_cone_degrees * 0.5))
	var origin := snapshot.origin + Vector3.UP * NORMAL_TARGET_HEIGHT_UNITS
	for candidate in get_tree().get_nodes_in_group(&"enemy"):
		var enemy := candidate as Node3D
		if enemy == null or enemy.is_queued_for_deletion() or not enemy.is_inside_tree():
			continue
		if enemy is EnemyBase:
			if enemy.dead or enemy.team == team:
				continue
		elif enemy is BossBase:
			if enemy.dead or team == Teams.ENEMY:
				continue
		else:
			continue
		var offset := enemy.global_position - snapshot.origin
		offset.y = 0.0
		var distance := offset.length()
		if distance <= 0.01 or distance > snapshot.range_units:
			continue
		var alignment := offset.normalized().dot(snapshot.direction)
		if alignment < minimum_dot:
			continue
		var obstruction := HarpoonThrust.solid_hit(
			actor.get_world_3d().direct_space_state,
			origin,
			enemy.global_position + Vector3.UP * NORMAL_TARGET_HEIGHT_UNITS
		)
		if not obstruction.is_empty():
			continue
		# Prefer heading alignment, then proximity. Never retarget behind the shot.
		var score := 1.0 - alignment
		score += distance / snapshot.range_units * NORMAL_TARGET_DISTANCE_WEIGHT
		if score < best_score:
			best = enemy
			best_score = score
	if best != null:
		snapshot.target_position = best.global_position
		snapshot.has_target = true
		snapshot.direction = (best.global_position - snapshot.origin).slide(Vector3.UP).normalized()


func _physics_process(delta: float) -> void:
	if get_node("/root/HitstopController").is_frozen(actor):
		return
	for weapon: WeaponInstance in _owned:
		weapon.advance(delta)
	for weapon: WeaponInstance in _debug_collection.weapons:
		weapon.advance(delta)
	if equipped != null:
		magazine.tick(equipped, delta, busy)
	if not busy:
		_combo_remaining = maxf(0.0, _combo_remaining - delta)
		return
	if (
		not is_instance_valid(actor)
		or not is_instance_valid(_execution)
		or _execution.is_queued_for_deletion()
	):
		cancel()
		return
	if is_aiming():
		_aim_elapsed = minf(_windup, _aim_elapsed + maxf(0.0, delta))
		if is_charging():
			_tick_charge(delta)
		else:
			_update_aim_telegraph()
		return
	var budget := delta
	# Chia delta cho từng giai đoạn để frame chậm không làm mất nhịp đánh
	while busy and budget > 0.0:
		var step := minf(budget, _remaining)
		_buffer_remaining = maxf(0.0, _buffer_remaining - step)
		if _buffer_remaining <= 0.0:
			clear_attack_buffer()
		var current := _context
		if _phase == Phase.ACTIVE:
			_execution.tick_active(step)
		elif _phase == Phase.WINDUP:
			_execution.tick_windup(step)
		# Gây damage có thể hủy đòn, không update tiếp context cũ
		if not busy or _context != current:
			return
		_remaining -= step
		budget -= step
		if _phase == Phase.WINDUP:
			_update_aim_telegraph()
		if _phase == Phase.ACTIVE and _execution.has_finished_active():
			_remaining = 0.0
		if _remaining <= 0.000001:
			_advance_phase()
		if not is_physics_processing() or get_node("/root/HitstopController").is_frozen(actor):
			return


# Chuyển giai đoạn, bật và tắt đòn đánh
func _advance_phase() -> void:
	if not busy:
		return
	match _phase:
		Phase.WINDUP:
			_phase = Phase.ACTIVE
			_remaining = _active
			_hide_aim_telegraph()
			if _charging_attack != null and not _charging_attack.hold_to_charge:
				# Keep an unlaunched projectile hidden and suspended throughout startup.
				_execution.process_mode = Node.PROCESS_MODE_INHERIT
				_execution.show()
			attack_released.emit(_context)
			_execution.activate()
		Phase.ACTIVE:
			_phase = Phase.RECOVERY
			_remaining = _recovery
			_execution.deactivate()
			if busy and _remaining <= 0.0:
				_finish(false)
		Phase.RECOVERY:
			_finish(false)


# Hủy đòn hiện tại, đạn hoặc phép đã phóng có vòng đời riêng
func cancel() -> void:
	reset_combo()
	_finish(true)


# Xóa trạng thái trước khi báo xong để signal có thể yêu cầu đòn mới
func _finish(interrupted: bool) -> void:
	if not busy:
		return
	_hide_aim_telegraph()
	var execution := _execution
	var completed_context := _context
	var queued := _queued_attack if not interrupted else null
	var player := actor as Player
	if (
		not interrupted
		and queued == null
		and completed_context.action == &"normal"
		and completed_context.weapon.definition.normal_attack.repeat_while_held
		and is_instance_valid(player)
		and player.attack_held
		and not player.is_gameplay_input_blocked()
	):
		queued = player.build_attack_context()
		queued.action = &"normal"
	if not interrupted and completed_context.combo_step != null:
		var attack := completed_context.weapon.definition.normal_attack
		_combo_index = (completed_context.combo_index + 1) % attack.combo_steps.size()
		_combo_remaining = attack.combo_reset_seconds
	clear_attack_buffer()
	busy = false
	_execution = null
	_context = null
	_charging_attack = null
	if is_instance_valid(execution):
		if interrupted:
			execution.cancel()
		else:
			execution.release()
	if interrupted and completed_context.action == &"secondary":
		_settle_interrupted_skill_chaos()
	if queued != null and try_attack(queued):
		return
	attack_finished.emit()


## A cancelled skill leaves half a bar, including charges that paid only part of their CP.
func _settle_interrupted_skill_chaos() -> void:
	if not is_instance_valid(chaos):
		return
	var retained := chaos.maximum * INTERRUPTED_SKILL_CHAOS_RATIO
	chaos.notify_combat_activity()
	if chaos.current > retained:
		chaos.consume(chaos.current - retained)
	else:
		chaos.gain(retained - chaos.current)


# Xử lý phòng thủ trước khi trừ máu
func modify_incoming_damage(amount_hp: float, damage: DamageContext) -> float:
	if is_instance_valid(_effect):
		return maxf(0.0, _effect.modify_incoming_damage(amount_hp, damage))
	return amount_hp


func is_attack_invulnerable() -> bool:
	return (
		busy
		and _phase == Phase.ACTIVE
		and is_instance_valid(_execution)
		and _execution.is_invulnerable()
	)


func _on_damage_prepared(damage: DamageContext, target: Node) -> void:
	if damage == null or damage.source != actor or not is_instance_valid(target):
		return
	damage.target = target
	damage.resolve_critical()
	var charm_manager := actor.get("charm_socket_manager") as CharmSocketManager
	if is_instance_valid(charm_manager):
		damage.amount_hp = charm_manager.modify_outgoing_damage(damage.amount_hp, damage)


func _on_damage_applied(
	damage: DamageContext,
	target: Node,
	applied_hp: float,
	source_weapon: WeaponInstance,
	chaos_gain: float = 0.0,
	equip_revision: int = -1
) -> void:
	if damage == null or applied_hp <= 0:
		return
	damage.target = target
	# Old projectiles cannot refill a new weapon, even after switching back to the old one.
	var earns_chaos := (
		damage.grants_chaos and source_weapon == equipped and equip_revision == _equip_revision
	)
	damage.chaos_gain = chaos_gain if earns_chaos else 0.0
	damage.target_defeated = _is_target_defeated(target)
	# Chỉ kích hoạt hiệu ứng nếu vũ khí gây damage vẫn đang được trang bị
	if source_weapon == equipped and is_instance_valid(_effect):
		_effect.on_damage_dealt(damage, target, applied_hp)
	damage_dealt.emit(damage, target, applied_hp)
	var charm_manager := actor.get("charm_socket_manager") as CharmSocketManager
	if is_instance_valid(charm_manager):
		charm_manager.dispatch_event(&"damage_dealt", [damage, target, applied_hp])
		if damage.target_defeated:
			charm_manager.dispatch_event(&"target_defeated", [target, damage])


func _is_target_defeated(target: Node) -> bool:
	if not is_instance_valid(target):
		return false
	if target is EnemyBase:
		return (target as EnemyBase).dead
	if target.has_method("is_defeated"):
		return bool(target.call("is_defeated"))
	return false


func _on_dash_started() -> void:
	reset_combo()
	if is_instance_valid(_effect):
		_effect.on_dash_started()


func _on_dash_finished(interrupted: bool) -> void:
	if is_instance_valid(_effect):
		_effect.on_dash_finished(interrupted)


# Nhân vật bị xóa thì hủy đòn và gỡ hiệu ứng trang bị
func _exit_tree() -> void:
	cancel()
	if is_instance_valid(_effect):
		_effect.on_unequip()
