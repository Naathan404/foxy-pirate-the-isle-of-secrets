extends CharmEffect

const TEXT := preload("res://ui/localization/game_text.gd")


func modify_incoming_damage(amount_hp: float, damage: DamageContext) -> float:
	if (
		amount_hp <= 0.0
		or damage == null
		or damage.is_indirect_damage()
		or damage.source_team != CombatTeams.ENEMY
		or runtime.cooldown_remaining > 0.0
	):
		return amount_hp
	var wallet: GoldWallet = actor.get_node("/root/GameManager").gold_wallet
	var cost := definition.get_param_int(&"gold_cost")
	if not wallet.try_spend(cost):
		return amount_hp
	runtime.start_cooldown()
	CharmVfx.spawn(actor.get_parent(), actor.global_position, CharmVfx.GOLD, 0.9)
	runtime.proc_triggered.emit(TEXT.text("CHARM_DAMAGE_BLOCKED"), CharmVfx.GOLD)
	return maxf(0.0, amount_hp - definition.get_param_float(&"absorb_hp"))
