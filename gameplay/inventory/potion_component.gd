class_name PotionComponent
extends Node

signal equipped_potion_changed(potion: Potion)
signal secondary_potion_changed(potion: Potion)
signal potion_used
signal feedback_requested(kind: Feedback, potion: Potion, restored: Vector2)

enum Feedback { SELECTED, BACKUP_SELECTED, SWAPPED, USED, EMPTY, NO_SELECTION, FULL, UNAVAILABLE }

const EQUIP_SOUND: AudioStream = preload("res://assets/audio/ui/potion_equip.wav")
const DRINK_SOUND: AudioStream = preload("res://assets/audio/foley/potion_drink.wav")
const EQUIP_VOLUME_DB := -15.0
const DRINK_VOLUME_DB := -10.0

@export var inventory: Inventory
@export var health: HealthComponent
@export var stamina: StaminaComponent

# loai binh dang duoc su dung vao socket
var equipped_potion: Potion
var secondary_potion: Potion


func equip_potion(potion: Potion) -> bool:
	if not _can_equip(potion):
		return _reject(Feedback.UNAVAILABLE, potion)
	if is_equipped(potion):
		feedback_requested.emit(Feedback.SELECTED, potion, Vector2.ZERO)
		return true
	if is_secondary_equipped(potion):
		return swap_potions()
	var previous: Potion = equipped_potion
	equipped_potion = potion
	secondary_potion = previous
	_play_equip_sound()
	equipped_potion_changed.emit(potion)
	secondary_potion_changed.emit(secondary_potion)
	feedback_requested.emit(Feedback.SELECTED, potion, Vector2.ZERO)
	return true


func equip_secondary_potion(potion: Potion) -> bool:
	if not _can_equip(potion):
		return _reject(Feedback.UNAVAILABLE, potion)
	if is_equipped(potion):
		return swap_potions()
	var changed := not is_secondary_equipped(potion)
	secondary_potion = potion
	if changed:
		_play_equip_sound()
	secondary_potion_changed.emit(potion)
	feedback_requested.emit(Feedback.BACKUP_SELECTED, potion, Vector2.ZERO)
	return true


func _can_equip(potion: Potion) -> bool:
	if potion == null or inventory == null:
		return false
	if potion is HealingPotion and health == null:
		return false
	if potion is StaminaPotion and stamina == null:
		return false
	if potion is DualEssencePotion and (health == null or stamina == null):
		return false

	if not inventory.has_item(potion.item_id):
		return false

	return true


func is_secondary_equipped(potion: Potion) -> bool:
	return (
		potion != null and secondary_potion != null and secondary_potion.item_id == potion.item_id
	)


func unequip_secondary_potion() -> bool:
	if secondary_potion == null:
		return false
	secondary_potion = null
	secondary_potion_changed.emit(null)
	return true


## Swap only the two assigned resources, including empty/depleted slots.
func swap_potions() -> bool:
	if equipped_potion == null and secondary_potion == null:
		return _reject(Feedback.NO_SELECTION)
	var previous: Potion = equipped_potion
	equipped_potion = secondary_potion
	secondary_potion = previous
	# Commit both slots before notifying consumers.
	_play_equip_sound()
	equipped_potion_changed.emit(equipped_potion)
	secondary_potion_changed.emit(secondary_potion)
	feedback_requested.emit(Feedback.SWAPPED, equipped_potion, Vector2.ZERO)
	return true


func get_secondary_quantity() -> int:
	if secondary_potion == null or inventory == null:
		return 0
	return inventory.count_item(secondary_potion.item_id)


func is_equipped(potion: Potion) -> bool:
	return potion != null and equipped_potion != null and equipped_potion.item_id == potion.item_id


func unequip_potion() -> bool:
	if equipped_potion == null:
		return false
	equipped_potion = secondary_potion
	secondary_potion = null
	equipped_potion_changed.emit(equipped_potion)
	secondary_potion_changed.emit(null)
	return true


func get_equipped_quantity() -> int:
	if equipped_potion == null or inventory == null:
		return 0

	var count = inventory.count_item(equipped_potion.item_id)
	return count


func use_equipped_potion() -> bool:
	if equipped_potion == null or inventory == null:
		return _reject(Feedback.NO_SELECTION)
	if get_equipped_quantity() <= 0:
		return _reject(Feedback.EMPTY, equipped_potion)
	var restored := Vector2.ZERO

	if equipped_potion is HealingPotion:
		if health == null:
			return _reject(Feedback.UNAVAILABLE, equipped_potion)
		var used_potion = equipped_potion as HealingPotion
		restored.x = health.heal(used_potion.heal_amount)
		if restored.x <= 0:
			var reason := Feedback.FULL if health.is_alive() else Feedback.UNAVAILABLE
			return _reject(reason, equipped_potion)

	elif equipped_potion is StaminaPotion:
		if stamina == null:
			return _reject(Feedback.UNAVAILABLE, equipped_potion)
		var used_potion := equipped_potion as StaminaPotion
		restored.y = stamina.restore(used_potion.restore_amount)
		if restored.y <= 0.0:
			var full := stamina.get_current_sp() >= stamina.get_max_sp()
			return _reject(Feedback.FULL if full else Feedback.UNAVAILABLE, equipped_potion)
	elif equipped_potion is DualEssencePotion:
		restored = _use_dual_essence(equipped_potion as DualEssencePotion)
		if restored.is_zero_approx():
			var full := (
				health != null
				and stamina != null
				and health.is_alive()
				and health.get_current_hp() >= health.get_max_hp()
				and stamina.get_current_sp() >= stamina.get_max_sp()
			)
			return _reject(Feedback.FULL if full else Feedback.UNAVAILABLE, equipped_potion)
	else:
		return _reject(Feedback.UNAVAILABLE, equipped_potion)

	inventory.remove_item(equipped_potion.item_id, 1)
	if is_inside_tree():
		get_node("/root/AudioManager").play_sfx(DRINK_SOUND, DRINK_VOLUME_DB)
	potion_used.emit()
	feedback_requested.emit(Feedback.USED, equipped_potion, restored)
	return true


func _reject(kind: Feedback, potion: Potion = null) -> bool:
	feedback_requested.emit(kind, potion, Vector2.ZERO)
	return false


func _play_equip_sound() -> void:
	if is_inside_tree():
		get_node("/root/AudioManager").play_ui(EQUIP_SOUND, EQUIP_VOLUME_DB)


func _use_dual_essence(potion: DualEssencePotion) -> Vector2:
	if health == null or stamina == null or not health.is_alive():
		return Vector2.ZERO
	# Always attempt both effects; a full bar must not prevent restoring the other.
	var healed: float = health.heal(potion.heal_amount)
	var restored: float = stamina.restore(potion.stamina_amount)
	return Vector2(healed, restored)
