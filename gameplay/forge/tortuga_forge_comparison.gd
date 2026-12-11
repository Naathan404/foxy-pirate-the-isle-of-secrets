class_name TortugaForgeComparison
extends RefCounted
## Builds the "now -> after" stat rows of one Forge result. Row titles are translation keys,
## so icons and layout never depend on the active language.

const BASE_MULTIPLIER := 1.0
const PERCENT_SCALE := 100.0
const PERCENT_FORMAT := "%.0f%%"
## Multipliers are shown as percentages of the unforged value.
const MULTIPLIER_FORMAT := "multiplier"
const CHANGE_FORMAT := "%+.0f%%"
const HIT_DAMAGE := "GAME_TEXT_0428"
const ATTACK_SPEED := "GAME_TEXT_0139"
const CRIT_CHANCE := "GAME_TEXT_0269"
const CRIT_DAMAGE := "GAME_TEXT_0270"
const ATTACK_RANGE := "GAME_TEXT_0639"
const STAGGER := "GAME_TEXT_0766"
const CHAOS_GAIN := "GAME_TEXT_0205"
const KNOCKBACK := "GAME_TEXT_0455"
const SKILL_DAMAGE := "GAME_TEXT_0744"
const WINDUP := "GAME_TEXT_0926"
const RECOVERY := "GAME_TEXT_0647"
const HIT_AREA := "GAME_TEXT_0427"
const MELEE_AREA := "GAME_TEXT_0496"
const SHOT_SPEED := "GAME_TEXT_0721"
const SHOT_KNOCKBACK := "GAME_TEXT_0720"
const STAMINA_COST := "GAME_TEXT_0770"
const STAMINA_POWER := "GAME_TEXT_0771"
## Icon of the Inventory weapon page each comparison line borrows; related stats share one.
const STAT_ICONS := {
	HIT_DAMAGE: InventoryWeaponsTab.Stat.DAMAGE,
	SKILL_DAMAGE: InventoryWeaponsTab.Stat.DAMAGE,
	ATTACK_SPEED: InventoryWeaponsTab.Stat.ATTACK_SPEED,
	WINDUP: InventoryWeaponsTab.Stat.ATTACK_SPEED,
	RECOVERY: InventoryWeaponsTab.Stat.ATTACK_SPEED,
	SHOT_SPEED: InventoryWeaponsTab.Stat.ATTACK_SPEED,
	CRIT_CHANCE: InventoryWeaponsTab.Stat.CRIT_RATE,
	CRIT_DAMAGE: InventoryWeaponsTab.Stat.CRIT_DAMAGE,
	CHAOS_GAIN: InventoryWeaponsTab.Stat.CHAOS_GAIN,
	STAMINA_COST: InventoryWeaponsTab.Stat.CHAOS_GAIN,
	ATTACK_RANGE: InventoryWeaponsTab.Stat.RANGE,
	HIT_AREA: InventoryWeaponsTab.Stat.RANGE,
	MELEE_AREA: InventoryWeaponsTab.Stat.RANGE,
	KNOCKBACK: InventoryWeaponsTab.Stat.KNOCKBACK,
	SHOT_KNOCKBACK: InventoryWeaponsTab.Stat.KNOCKBACK,
	STAGGER: InventoryWeaponsTab.Stat.STAGGER,
	STAMINA_POWER: InventoryWeaponsTab.Stat.STAGGER,
}


## Rows are {title, before, after, change, trend}; trend is +1 better, -1 worse, 0 unchanged.
static func rows(weapon: WeaponInstance, chosen: WeaponForge) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var data := weapon.definition
	var attack := data.normal_attack
	var old := weapon.forge
	var projectile := attack.delivery_type == AttackData.DeliveryType.PROJECTILE
	_add_metric(
		result, HIT_DAMAGE, _normal_damage(attack, old), _normal_damage(attack, chosen), "%.1f"
	)
	_add_metric(
		result,
		ATTACK_SPEED,
		data.get_normal_attacks_per_second(old),
		data.get_normal_attacks_per_second(chosen),
		"%.2f/s"
	)
	_add_metric(
		result,
		CRIT_CHANCE,
		clampf(data.critical_rate + _bonus(old, "critical_rate_bonus"), 0.0, 1.0) * PERCENT_SCALE,
		clampf(data.critical_rate + chosen.critical_rate_bonus, 0.0, 1.0) * PERCENT_SCALE,
		PERCENT_FORMAT
	)
	var old_crit := (
		data.critical_damage_multiplier * _value(old, "critical_damage_multiplier")
		+ _bonus(old, "critical_damage_bonus")
	)
	var new_crit := (
		data.critical_damage_multiplier * chosen.critical_damage_multiplier
		+ chosen.critical_damage_bonus
	)
	_add_metric(result, CRIT_DAMAGE, maxf(1.0, old_crit), maxf(1.0, new_crit), MULTIPLIER_FORMAT)
	var old_range := attack.range_units * _value(old, "range_multiplier")
	var new_range := attack.range_units * chosen.range_multiplier
	if projectile:
		old_range *= _value(old, "projectile_range_multiplier")
		new_range *= chosen.projectile_range_multiplier
	_add_metric(result, ATTACK_RANGE, old_range, new_range, "%.2f")
	var stagger := data.stagger_damage * attack.stagger_multiplier
	_add_metric(
		result,
		STAGGER,
		stagger * _value(old, "stagger_multiplier"),
		stagger * chosen.stagger_multiplier,
		"%.1f"
	)
	_add_metric(
		result,
		CHAOS_GAIN,
		data.chaos_per_hit * _value(old, "chaos_gain_multiplier"),
		data.chaos_per_hit * chosen.chaos_gain_multiplier,
		"%.1f"
	)
	var old_knockback := _value(old, "knockback_multiplier")
	var new_knockback := chosen.knockback_multiplier
	if projectile:
		old_knockback *= _value(old, "projectile_knockback_multiplier")
		new_knockback *= chosen.projectile_knockback_multiplier
	_add_metric(result, KNOCKBACK, old_knockback, new_knockback, MULTIPLIER_FORMAT)
	if data.secondary_attack != null:
		_add_multiplier(result, SKILL_DAMAGE, old, chosen, "skill_damage_multiplier")
	elif chosen.skill_damage_multiplier != BASE_MULTIPLIER:
		_add_na(result, SKILL_DAMAGE)
	_add_multiplier(result, WINDUP, old, chosen, "windup_multiplier", true)
	_add_multiplier(result, RECOVERY, old, chosen, "recovery_multiplier", true)
	_add_multiplier(result, HIT_AREA, old, chosen, "hitbox_multiplier")
	if attack.delivery_type == AttackData.DeliveryType.MELEE:
		_add_multiplier(result, MELEE_AREA, old, chosen, "melee_hitbox_multiplier")
	elif chosen.melee_hitbox_multiplier != BASE_MULTIPLIER:
		_add_na(result, MELEE_AREA)
	if projectile:
		_add_multiplier(result, SHOT_SPEED, old, chosen, "projectile_speed_multiplier")
		_add_multiplier(result, SHOT_KNOCKBACK, old, chosen, "projectile_knockback_multiplier")
	elif chosen.projectile_speed_multiplier != BASE_MULTIPLIER:
		_add_na(result, SHOT_SPEED)
	if attack.stamina_cost > 0.0:
		_add_metric(
			result,
			STAMINA_COST,
			attack.stamina_cost * _value(old, "stamina_cost_multiplier"),
			attack.stamina_cost * chosen.stamina_cost_multiplier,
			"%.1f",
			true
		)
		_add_multiplier(result, STAMINA_POWER, old, chosen, "stamina_damage_multiplier")
	elif chosen.stamina_damage_multiplier != BASE_MULTIPLIER:
		_add_na(result, STAMINA_POWER)
	return result


static func _normal_damage(attack: AttackData, forge: WeaponForge) -> float:
	if forge == null:
		return attack.damage_hp
	var multiplier := forge.damage_multiplier
	if attack.stamina_cost > 0.0 and forge.stamina_cost_multiplier > 0.0:
		multiplier *= forge.stamina_damage_multiplier
	return maxf(0.0, attack.damage_hp * multiplier + forge.flat_damage)


static func _add_multiplier(
	result: Array[Dictionary],
	title: String,
	old: WeaponForge,
	chosen: WeaponForge,
	property: String,
	lower_is_better := false
) -> void:
	_add_metric(
		result,
		title,
		_value(old, property),
		float(chosen.get(property)),
		MULTIPLIER_FORMAT,
		lower_is_better
	)


## Lower values are better for wind-up, recovery and Stamina cost. Percentages report how many
## points they move; plain numbers report their relative change.
static func _add_metric(
	result: Array[Dictionary],
	title: String,
	before: float,
	after: float,
	format: String,
	lower_is_better := false
) -> void:
	var is_percent := format == PERCENT_FORMAT
	if format == MULTIPLIER_FORMAT:
		format = PERCENT_FORMAT
		before *= PERCENT_SCALE
		after *= PERCENT_SCALE
		is_percent = true
	var before_text := format % before
	var after_text := format % after
	var trend := 0
	var change := ""
	# A difference too small to show is not worth calling better or worse.
	if before_text != after_text:
		trend = 1 if (after < before if lower_is_better else after > before) else -1
		if is_percent:
			change = CHANGE_FORMAT % (after - before)
		elif not is_zero_approx(before):
			change = CHANGE_FORMAT % ((after - before) / before * PERCENT_SCALE)
	result.append(
		{
			"title": title,
			"before": before_text,
			"after": after_text,
			"change": change,
			"trend": trend
		}
	)


static func _add_na(result: Array[Dictionary], title: String) -> void:
	result.append({"title": title, "before": "-", "after": "-", "change": "", "trend": 0})


static func _value(forge: WeaponForge, property: String) -> float:
	return float(forge.get(property)) if forge != null else BASE_MULTIPLIER


static func _bonus(forge: WeaponForge, property: String) -> float:
	return float(forge.get(property)) if forge != null else 0.0
