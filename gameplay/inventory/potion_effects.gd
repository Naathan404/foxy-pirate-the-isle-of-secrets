class_name PotionEffects
extends RefCounted
## Calculate per-drink recovery without mutating shared item resources.


static func amounts(potion: Potion, multiplier: float = 1.0) -> Vector2:
	var recovery := Vector2.ZERO
	if potion is HealingPotion:
		recovery.x = (potion as HealingPotion).heal_amount
	elif potion is StaminaPotion:
		recovery.y = (potion as StaminaPotion).restore_amount
	elif potion is DualEssencePotion:
		recovery = Vector2(
			(potion as DualEssencePotion).heal_amount, (potion as DualEssencePotion).stamina_amount
		)
	return recovery * multiplier
