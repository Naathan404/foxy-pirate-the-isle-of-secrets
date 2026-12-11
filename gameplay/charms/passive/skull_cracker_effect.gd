extends CharmEffect

const MARK_SCENE := preload("res://gameplay/charms/passive/skull_cracker_mark.tscn")

var _marks: Dictionary[int, SkullCrackerMark] = {}


func on_damage_dealt(damage: DamageContext, target: Node, applied_hp: float) -> void:
	if (
		applied_hp <= 0.0
		or damage == null
		or damage.source != actor
		or not damage.is_normal_attack()
		or not (target is EnemyBase or target is TrainingDummy)
	):
		return
	var enemy := target as EnemyBase
	if (
		target.is_queued_for_deletion()
		or (enemy != null and (enemy.dead or enemy.is_in_group(&"boss")))
	):
		return
	var target_3d := target as Node3D
	if not _get_or_create_mark(target_3d).record_hit():
		return
	target.call(&"apply_charm_stun", definition.get_param_float(&"stun_seconds"))
	CharmVfx.heavy_impact(actor.get_parent(), target_3d.global_position, CharmVfx.GOLD)
	runtime.proc_triggered.emit("STUN", CharmVfx.GOLD)


func cancel_active() -> void:
	for mark: SkullCrackerMark in _marks.values():
		if is_instance_valid(mark):
			mark.clear()
	_marks.clear()


func _get_or_create_mark(target: Node3D) -> SkullCrackerMark:
	var id := target.get_instance_id()
	var mark: SkullCrackerMark = _marks.get(id)
	if is_instance_valid(mark) and not mark.is_queued_for_deletion():
		return mark
	mark = MARK_SCENE.instantiate() as SkullCrackerMark
	mark.configure(
		actor,
		definition.get_param_int(&"hit_threshold"),
		definition.get_param_float(&"stack_timeout_seconds")
	)
	_marks[id] = mark
	mark.tree_exiting.connect(_on_mark_exited.bind(id, mark), CONNECT_ONE_SHOT)
	target.add_child(mark)
	return mark


func _on_mark_exited(id: int, mark: SkullCrackerMark) -> void:
	if _marks.get(id) == mark:
		_marks.erase(id)
