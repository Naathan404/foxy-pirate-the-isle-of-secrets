extends CharmEffect

const BLOOD := Color("c82d51")
const MARK_SCENE := preload("res://gameplay/charms/passive/crimson_band_mark.tscn")

var _ticks_left: Dictionary[int, int] = {}
var _until_tick: Dictionary[int, float] = {}
var _marks: Dictionary[int, CrimsonBandMark] = {}


func on_damage_dealt(damage: DamageContext, target: Node, applied_hp: float) -> void:
	if (
		applied_hp <= 0.0
		or damage.source != actor
		or not damage.is_normal_attack()
		or not (target is EnemyBase or target is BossBase or target is TrainingDummy)
		or damage.target_defeated
	):
		return
	var id := target.get_instance_id()
	_ticks_left[id] = definition.get_param_int(&"tick_count")
	if not _until_tick.has(id):
		_until_tick[id] = definition.get_param_float(&"tick_seconds")
		runtime.proc_triggered.emit("BLEED", BLOOD)
	_show_mark(target as Node3D, _ticks_left[id])
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	for id: int in _ticks_left.keys():
		var target := instance_from_id(id) as Node3D if is_instance_id_valid(id) else null
		if is_instance_valid(target) and target.get("dead") != true:
			_until_tick[id] -= delta
			if _until_tick[id] > 0.00001:
				continue
			_until_tick[id] += definition.get_param_float(&"tick_seconds")
			var applied := _damage_target(
				target,
				definition.get_param_float(&"tick_hp"),
				target.global_position,
				0.0,
				&"bleed"
			)
			if applied > 0.0:
				CharmVfx.spawn(actor.get_parent(), target.global_position, BLOOD, 0.4, 0.16)
			_ticks_left[id] -= 1
			if _ticks_left[id] > 0 and target.get("dead") != true:
				_show_mark(target, _ticks_left[id])
				continue
		_end_bleed(id)
	set_physics_process(not _ticks_left.is_empty())


func cancel_active() -> void:
	for id: int in _ticks_left.keys():
		_end_bleed(id)
	set_physics_process(false)


func _show_mark(target: Node3D, seconds_left: int) -> void:
	var id := target.get_instance_id()
	var mark: CrimsonBandMark = _marks.get(id)
	if is_instance_valid(mark) and not mark.is_queued_for_deletion():
		mark.show_time_left(seconds_left)
		return
	mark = MARK_SCENE.instantiate() as CrimsonBandMark
	mark.show_time_left(seconds_left)
	_marks[id] = mark
	target.add_child(mark)


func _end_bleed(id: int) -> void:
	_ticks_left.erase(id)
	_until_tick.erase(id)
	var mark: CrimsonBandMark = _marks.get(id)
	_marks.erase(id)
	if is_instance_valid(mark):
		mark.clear()
