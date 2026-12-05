extends DestructibleProp
## Pico's driftwood scarecrow. Practice cuts flash, puff and show damage without wearing it
## down, so a rookie can keep swinging. The tutorial breaks it with `break_from_impact()` once
## the combo lesson has been learned.

const DAMAGE_POPUP = preload("res://gameplay/combat/damage_popup_presenter.gd")

@export_group("Practice Feedback")
## Height above the scarecrow origin in local units, before the prop's own scale.
@export_range(0.0, 10.0, 0.1, "suffix:m") var damage_popup_height: float = 3.0


func receive_damage(damage: DamageContext) -> float:
	if (
		damage == null
		or damage.source_team != CombatTeams.PLAYER
		or not is_finite(damage.amount_hp)
		or damage.amount_hp <= 0.0
	):
		return 0.0
	var amount := damage.amount_hp
	damaged.emit(amount)
	_play_material_sound(false)
	_play_hit_feedback()
	_spawn_smoke(hit_smoke_amount)
	DAMAGE_POPUP.show_damage(
		get_parent(), to_global(Vector3.UP * damage_popup_height), damage, amount
	)
	return amount
