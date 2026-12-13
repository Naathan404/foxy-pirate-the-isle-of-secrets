class_name PotionText
extends RefCounted
## Show the same recovery amounts that drinking applies, including permanent bonuses.

const TEXT := preload("res://ui/localization/game_text.gd")


static func description(potion: Potion, multiplier: float = 1.0) -> String:
	if potion is BuffPotion:
		return buff_effect(potion as BuffPotion) + "\n" + TEXT.text("BUFF_REFRESH_RULE")
	var recovery := PotionEffects.amounts(potion, multiplier)
	if potion is DualEssencePotion:
		return (
			TEXT.text("POTION_RECOVERY_DUAL")
			% [
				InventoryMenuFormat.number(recovery.x),
				InventoryMenuFormat.number(recovery.y),
			]
		)
	if potion is HealingPotion:
		return TEXT.text("POTION_RECOVERY_HP") % InventoryMenuFormat.number(recovery.x)
	return TEXT.text("POTION_RECOVERY_SP") % InventoryMenuFormat.number(recovery.y)


static func buff_effect(potion: BuffPotion) -> String:
	var keys := {
		Potion.Kind.IRONSKIN: "BUFF_IRONSKIN_EFFECT",
		Potion.Kind.HASTE: "BUFF_HASTE_EFFECT",
		Potion.Kind.FRUGALITY: "BUFF_FRUGALITY_EFFECT",
		Potion.Kind.REJUVENATION: "BUFF_REJUVENATION_EFFECT",
	}
	var key: String = keys[potion.potion_kind]
	return (
		TEXT.text(key)
		% [
			potion.strength_percent,
			InventoryMenuFormat.number(potion.duration_seconds),
		]
	)
