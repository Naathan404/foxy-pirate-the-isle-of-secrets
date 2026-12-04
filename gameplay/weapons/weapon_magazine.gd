class_name WeaponMagazine
extends RefCounted
## Magazine rules for normal attacks with AttackData.magazine_capacity > 0, such as the
## Shotgun. Shots still spend ammo from the inventory through the controller; the magazine
## only decides when the next shot may fire. Chambered rounds and the reload timer live on
## each WeaponInstance, so switching weapons keeps what is loaded but abandons a reload.

signal rounds_changed(weapon: WeaponInstance)
signal reload_started(weapon: WeaponInstance, duration_seconds: float)
signal reload_finished(weapon: WeaponInstance)

var ammo: AmmoComponent


func get_capacity(weapon: WeaponInstance) -> int:
	return weapon.get_magazine_capacity() if weapon != null else 0


## Rounds ready to fire: chambered rounds that the inventory can still pay for.
func get_loaded_rounds(weapon: WeaponInstance) -> int:
	if get_capacity(weapon) <= 0:
		return 0
	return mini(weapon.get_chambered_rounds(), get_affordable_shots(weapon))


func get_affordable_shots(weapon: WeaponInstance) -> int:
	var attack := weapon.definition.normal_attack
	if not is_instance_valid(ammo) or attack.ammo_cost <= 0:
		return 0
	return floori(float(ammo.get_amount(attack.ammo_id)) / attack.ammo_cost)


func is_reloading(weapon: WeaponInstance) -> bool:
	return weapon != null and weapon.is_reloading()


## 0 at the start of a reload, 1 when it completes; 0 while not reloading.
func get_reload_progress(weapon: WeaponInstance) -> float:
	if not is_reloading(weapon) or weapon.reload_duration <= 0.0:
		return 0.0
	return clampf(1.0 - weapon.reload_remaining / weapon.reload_duration, 0.0, 1.0)


## True while the normal attack must wait. An empty magazine starts reloading here.
func blocks_attack(weapon: WeaponInstance) -> bool:
	if get_capacity(weapon) <= 0:
		return false
	if weapon.is_reloading():
		return true
	if get_loaded_rounds(weapon) > 0:
		return false
	request_reload(weapon)
	return true


## Starts a reload when the magazine is not full and ammo remains. Returns true if started.
## Reload time scales with the rounds being added; attack speed shortens it as well.
func request_reload(weapon: WeaponInstance) -> bool:
	if get_capacity(weapon) <= 0 or weapon.is_reloading():
		return false
	var affordable := get_affordable_shots(weapon)
	if affordable <= 0 or get_loaded_rounds(weapon) >= mini(get_capacity(weapon), affordable):
		return false
	var attack := weapon.definition.normal_attack
	var rounds_to_load := mini(get_capacity(weapon), affordable) - get_loaded_rounds(weapon)
	var magazine_fraction := float(rounds_to_load) / get_capacity(weapon)
	weapon.reload_duration = (
		attack.reload_seconds * magazine_fraction / weapon.get_attack_speed_multiplier()
	)
	weapon.reload_remaining = weapon.reload_duration
	reload_started.emit(weapon, weapon.reload_duration)
	return true


func cancel_reload(weapon: WeaponInstance) -> void:
	if weapon != null:
		weapon.reload_remaining = 0.0


## Call after the shot's ammo was paid; reloads straight away once the magazine runs dry.
func spend_round(weapon: WeaponInstance) -> void:
	if get_capacity(weapon) <= 0:
		return
	var remaining := mini(weapon.get_chambered_rounds() - 1, get_affordable_shots(weapon))
	weapon.loaded_rounds = maxi(0, remaining)
	weapon.seconds_since_shot = 0.0
	rounds_changed.emit(weapon)
	if weapon.loaded_rounds == 0:
		request_reload(weapon)


## Advances the equipped weapon's reload, or starts one when empty or idle long enough.
func tick(weapon: WeaponInstance, delta: float, attacking: bool) -> void:
	if get_capacity(weapon) <= 0:
		return
	if weapon.is_reloading():
		weapon.reload_remaining = maxf(0.0, weapon.reload_remaining - delta)
		if weapon.reload_remaining > 0.0:
			return
		weapon.loaded_rounds = get_capacity(weapon)
		weapon.seconds_since_shot = 0.0
		reload_finished.emit(weapon)
		rounds_changed.emit(weapon)
		return
	weapon.seconds_since_shot += delta
	var idle_reload := weapon.definition.normal_attack.idle_reload_seconds
	if (
		get_loaded_rounds(weapon) == 0
		or (idle_reload > 0.0 and not attacking and weapon.seconds_since_shot >= idle_reload)
	):
		request_reload(weapon)
