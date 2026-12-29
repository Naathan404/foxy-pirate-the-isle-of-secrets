class_name GimmickBlow
extends RefCounted
## Tells one swing or one Charm cast from the next. A swing reaches the same target many times
## (pellets, a rain of arrows, a hit box that stays open), and a gimmick must count it once.

var _last := Vector2i.ZERO


## True the first time a swing or cast lands. A hit that belongs to neither always counts.
func is_new(damage: DamageContext) -> bool:
	# Every arrow or pellet of a Charm has its own attack id, but they are one cast.
	var is_charm := damage.charm_cast_id != 0
	var blow := Vector2i(0 if is_charm else damage.attack_id, damage.charm_cast_id)
	if blow != Vector2i.ZERO and blow == _last:
		return false
	_last = blow
	return true
