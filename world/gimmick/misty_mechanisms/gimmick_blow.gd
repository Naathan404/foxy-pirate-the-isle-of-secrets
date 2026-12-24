class_name GimmickBlow
extends RefCounted
## Tells one swing from the next. A hit box keeps hitting a target that takes no damage, once
## every physics frame, so a gimmick that answers 0.0 must count swings, not hits.

var _attack_id := 0


## True the first time a swing lands. A hit without an attack id always counts.
func is_new(damage: DamageContext) -> bool:
	if damage.attack_id != 0 and damage.attack_id == _attack_id:
		return false
	_attack_id = damage.attack_id
	return true
