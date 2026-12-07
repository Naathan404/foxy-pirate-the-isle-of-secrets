extends CharmEffect

const TEXT := preload("res://ui/localization/game_text.gd")
const SHIELD_COLOR := Color(1.0, 0.41, 0.2)


func modify_incoming_damage(amount_hp: float, damage: DamageContext) -> float:
	if amount_hp <= 0.0 or damage == null:
		return amount_hp
	if damage.tag == DamageContext.POISON_CONTACT_TAG:
		damage.suppresses_poison = true
	if not damage.is_indirect_damage():
		return amount_hp
	runtime.proc_triggered.emit(TEXT.text("CHARM_DAMAGE_BLOCKED"), SHIELD_COLOR)
	return 0.0
