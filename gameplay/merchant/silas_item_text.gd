extends RefCounted
## Localized descriptions and effect summaries used by the merchant item details.

const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")


static func description(item: BaseItem, recovery_multiplier: float = 1.0) -> String:
	if item is Potion:
		return PotionText.description(item as Potion, recovery_multiplier)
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


static func effect(item: BaseItem, ammunition: bool, recovery_multiplier: float = 1.0) -> String:
	if item.charm != null:
		return charm_effect(item.charm)
	if item is Potion:
		return PotionText.description(item as Potion, recovery_multiplier)
	if ammunition:
		return TranslationServer.translate("GAME_TEXT_0964")
	if item.type == GlobalConstants.ItemType.MATERIAL:
		return TranslationServer.translate("GAME_TEXT_0959")
	return ""


## Weapon blurbs can describe inputs, so touch devices get their own wording.
static func offer_description(offer: MerchantOffer, is_weapon: bool) -> String:
	if is_weapon:
		return TranslationServer.translate(TOUCH_UI.key(offer.weapon.description))
	return description(offer.item)
