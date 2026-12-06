extends RefCounted
## Session-only weapon instances. Collection entries remain the source of saved ownership.

var weapons: Array[WeaponInstance] = []
var enabled: bool = false
var persistent_equipped: WeaponInstance


func available_weapons(owned: Array[WeaponInstance]) -> Array[WeaponInstance]:
	var available := owned.duplicate()
	for temporary: WeaponInstance in weapons:
		var already_owned := false
		for real: WeaponInstance in owned:
			if real.definition.weapon_id == temporary.definition.weapon_id:
				already_owned = true
				break
		if not already_owned:
			available.append(temporary)
	return available


func set_granted(controller: Node, granted: bool) -> void:
	if not OS.has_feature("editor") or not OS.is_debug_build() or granted == enabled:
		return
	if granted:
		for entry: WeaponCollectionEntry in controller.collection:
			if entry.owned:
				continue
			var weapon := WeaponInstance.new()
			weapon.definition = entry.definition
			weapons.append(weapon)
	else:
		if weapons.has(controller.equipped):
			controller.cancel()
			var fallback: WeaponInstance = controller.get_persistent_equipped_weapon()
			if fallback == null or not controller.equip(fallback):
				return
		weapons.clear()
	enabled = granted
	controller.collection_changed.emit()


func get_persistent_equipped(owned: Array[WeaponInstance]) -> WeaponInstance:
	if persistent_equipped != null and owned.has(persistent_equipped):
		return persistent_equipped
	return owned[0] if not owned.is_empty() else null
