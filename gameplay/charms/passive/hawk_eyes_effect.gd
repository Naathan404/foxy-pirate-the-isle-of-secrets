extends CharmEffect

const MARK_RADIUS_UNITS := 0.65
const MARK_HEIGHT_UNITS := 1.0

var _marks: Dictionary[int, CharmVfx] = {}


func modify_outgoing_damage(amount_hp: float, damage: DamageContext) -> float:
	if amount_hp <= 0.0 or not _qualifies(damage):
		return amount_hp
	var mark := _marks.get(damage.target.get_instance_id()) as CharmVfx
	if not is_instance_valid(mark) or mark.is_queued_for_deletion():
		return amount_hp
	var multiplier := definition.get_param_float(&"damage_multiplier")
	damage.record_proc(definition.charm_id, true, &"weak_point", multiplier)
	return amount_hp * multiplier


func on_damage_dealt(damage: DamageContext, target: Node, applied_hp: float) -> void:
	if applied_hp <= 0.0 or not _qualifies(damage):
		return
	var id := target.get_instance_id()
	if damage.has_proc_result(definition.charm_id):
		_clear_mark(id)
		runtime.proc_triggered.emit("CHARM_HAWK_EYES_PROC", CharmVfx.GOLD)
	elif not damage.target_defeated:
		var enemy := target as Node3D
		var mark := CharmVfx.spawn(
			enemy,
			enemy.global_position + Vector3.UP * MARK_HEIGHT_UNITS,
			CharmVfx.GOLD,
			MARK_RADIUS_UNITS,
			definition.get_param_float(&"mark_seconds"),
			CharmVfx.Style.CHARGE
		)
		_marks[id] = mark
		mark.tree_exiting.connect(_on_mark_exited.bind(id, mark), CONNECT_ONE_SHOT)


func on_target_defeated(target: Node, _damage: DamageContext) -> void:
	_clear_mark(target.get_instance_id())


func cancel_active() -> void:
	for id: int in _marks.keys():
		_clear_mark(id)


func _qualifies(damage: DamageContext) -> bool:
	if (
		damage == null
		or damage.source != actor
		or not damage.is_normal_attack()
		or damage.weapon_category != WeaponData.WeaponCategory.RANGED
		or damage.weapon_range_units <= 0.0
		or not is_instance_valid(damage.target)
	):
		return false
	var target := damage.target as Node3D
	if target == null:
		return false
	if not (target is EnemyBase or target is BossBase or target.is_in_group(&"training_dummy")):
		return false
	var offset := target.global_position - damage.origin
	offset.y = 0.0
	var min_distance := damage.weapon_range_units * definition.get_param_float(&"range_fraction")
	return offset.length_squared() >= min_distance * min_distance


func _clear_mark(id: int) -> void:
	var mark := _marks.get(id) as CharmVfx
	_marks.erase(id)
	if is_instance_valid(mark):
		mark.queue_free()


func _on_mark_exited(id: int, mark: CharmVfx) -> void:
	if _marks.get(id) == mark:
		_marks.erase(id)
