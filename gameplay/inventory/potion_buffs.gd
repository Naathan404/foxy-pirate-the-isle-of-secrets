class_name PotionBuffs
extends Node
## Temporary effects run on game time: menus freeze them, room transitions preserve them.

signal changed

const KINDS: Array[Potion.Kind] = [
	Potion.Kind.IRONSKIN,
	Potion.Kind.HASTE,
	Potion.Kind.FRUGALITY,
	Potion.Kind.REJUVENATION,
]

var _active: Dictionary[Potion.Kind, Dictionary] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	set_physics_process(not _active.is_empty())


func _physics_process(delta: float) -> void:
	for kind: Potion.Kind in _active.keys():
		_active[kind].remaining = maxf(0.0, _active[kind].remaining - delta)
		if _active[kind].remaining <= 0.0:
			_active.erase(kind)
			changed.emit()
	set_physics_process(not _active.is_empty())


func can_apply(potion: BuffPotion) -> bool:
	return (
		potion != null
		and potion.potion_kind in KINDS
		and strength(potion.potion_kind) <= potion.strength_percent
	)


func apply(potion: BuffPotion) -> bool:
	if not can_apply(potion):
		return false
	_active[potion.potion_kind] = {"potion": potion, "remaining": potion.duration_seconds}
	set_physics_process(true)
	changed.emit()
	return true


func clear() -> void:
	_active.clear()
	set_physics_process(false)
	changed.emit()


func strength(kind: Potion.Kind) -> int:
	var potion := active_potion(kind)
	return potion.strength_percent if potion != null else 0


func remaining(kind: Potion.Kind) -> float:
	return float(_active[kind].remaining) if _active.has(kind) else 0.0


func active_potion(kind: Potion.Kind) -> BuffPotion:
	return _active[kind].potion as BuffPotion if _active.has(kind) else null


func movement_multiplier() -> float:
	return 1.0 + float(strength(Potion.Kind.HASTE)) / 100.0


func damage_multiplier() -> float:
	return 1.0 - float(strength(Potion.Kind.IRONSKIN)) / 100.0


func snapshot() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for kind: Potion.Kind in _active:
		result.append({"item": active_potion(kind).item_id, "remaining": remaining(kind)})
	return result


func restore(saved: Array) -> void:
	clear()
	for entry: Dictionary in saved:
		var potion := SaveContentCatalog.find_item(String(entry.item)) as BuffPotion
		if potion != null and apply(potion):
			_active[potion.potion_kind].remaining = minf(
				float(entry.remaining), potion.duration_seconds
			)
	changed.emit()
