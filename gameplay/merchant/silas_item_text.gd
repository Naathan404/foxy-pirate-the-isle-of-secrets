extends RefCounted
## Localized descriptions and effect summaries used by the merchant item details.


static func description(item: BaseItem) -> String:
	if (
		item.charm != null
		and not TranslationServer.translate(item.charm.description).strip_edges().is_empty()
	):
		return TranslationServer.translate(item.charm.description)
	return TranslationServer.translate(item.description)


## Arrows have no ItemType of their own; any attack that spends the item makes it ammunition.
static func is_ammunition(item: BaseItem, weapons: WeaponController) -> bool:
	if weapons == null:
		return false
	for entry: WeaponCollectionEntry in weapons.collection:
		if entry == null or entry.definition == null:
			continue
		for attack: AttackData in [
			entry.definition.normal_attack, entry.definition.secondary_attack
		]:
			if attack != null and String(attack.ammo_id) == item.item_id:
				return true
	return false


static func category(item: BaseItem, weapons: WeaponController) -> String:
	if item == null:
		return ""
	if item.charm != null:
		return TranslationServer.translate("Charm")
	if is_ammunition(item, weapons):
		return TranslationServer.translate("Ammunition")
	match item.type:
		GlobalConstants.ItemType.CONSUMABLE:
			return TranslationServer.translate("Consumable")
		GlobalConstants.ItemType.EQUIPMENT:
			return TranslationServer.translate("Equipment")
		GlobalConstants.ItemType.QUEST:
			return TranslationServer.translate("Quest Item")
	return TranslationServer.translate("Material")


static func charm_effect(charm: CharmData) -> String:
	var effect := TranslationServer.translate("GAME_TEXT_0960")
	if charm.is_active():
		effect = (
			TranslationServer.translate("✦ Active charm  ·  %s SP")
			% InventoryMenuFormat.number(charm.resource_cost)
		)
	if charm.cooldown_seconds > 0.0:
		effect += (
			TranslationServer.translate("  ·  %s s cooldown")
			% InventoryMenuFormat.number(charm.cooldown_seconds)
		)
	return effect


static func effect(item: BaseItem, ammunition: bool) -> String:
	if item.charm != null:
		return charm_effect(item.charm)
	if item is DualEssencePotion:
		var dual := item as DualEssencePotion
		return (
			TranslationServer.translate("GAME_TEXT_0962")
			% [
				InventoryMenuFormat.number(dual.heal_amount),
				InventoryMenuFormat.number(dual.stamina_amount),
			]
		)
	if item is HealingPotion:
		return (
			TranslationServer.translate("✦ Restores %s HP")
			% InventoryMenuFormat.number((item as HealingPotion).heal_amount)
		)
	if item is StaminaPotion:
		return (
			TranslationServer.translate("✦ Restores %s stamina")
			% InventoryMenuFormat.number((item as StaminaPotion).restore_amount)
		)
	if ammunition:
		return TranslationServer.translate("GAME_TEXT_0964")
	if item.type == GlobalConstants.ItemType.MATERIAL:
		return TranslationServer.translate("GAME_TEXT_0959")
	return ""
