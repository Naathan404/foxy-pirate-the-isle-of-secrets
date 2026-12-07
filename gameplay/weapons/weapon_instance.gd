class_name WeaponInstance
extends Resource

### Instance của vũ khí chứa data, khả năng sử dụng, forge rèn

# data vũ khí cụ thể người chơi sở hữu, chứa chỉ số gốc
@export var definition: WeaponData
# thuộc tính rèn của vũ khí
@export var forge: WeaponForge
# khóa toàn bô vũ khí
# lúc dagger ném đi và chưa nhạt lại
var unavailable_seconds: float = 0.0
# thời gian cooldown cho đòn đánh thường và đòn phụ
var cooldowns: Dictionary[StringName, float] = {}
## Rounds chambered in the normal attack's magazine; -1 means a fresh, full magazine.
## WeaponController owns reload rules; the inventory still holds the actual ammo items.
var loaded_rounds: int = -1
## Seconds left on the running reload; 0 when not reloading.
var reload_remaining: float = 0.0
var reload_duration: float = 0.0
## Seconds since the last shot, for idle top-up reloads.
var seconds_since_shot: float = 0.0


func get_attack_speed_multiplier() -> float:
	var speed := definition.attack_speed_multiplier if definition != null else 1.0
	if forge != null:
		speed *= forge.attack_speed_multiplier
	return maxf(0.01, speed)


func get_forged_damage(amount_hp: float, attack: AttackData) -> float:
	if forge == null:
		return amount_hp
	var multiplier := forge.damage_multiplier
	if attack.stamina_cost > 0.0 and forge.stamina_cost_multiplier > 0.0:
		multiplier *= forge.stamina_damage_multiplier
	return maxf(0.0, amount_hp * multiplier + forge.flat_damage)


func get_magazine_capacity() -> int:
	if definition == null or definition.normal_attack == null:
		return 0
	return definition.normal_attack.magazine_capacity


## Chambered rounds, before clamping to the ammo actually left in the inventory.
func get_chambered_rounds() -> int:
	var capacity := get_magazine_capacity()
	if capacity <= 0:
		return 0
	if loaded_rounds < 0 or loaded_rounds > capacity:
		loaded_rounds = capacity
	return loaded_rounds


func is_reloading() -> bool:
	return reload_remaining > 0.0


func get_chaos_gain() -> float:
	if definition == null:
		return 0.0
	var multiplier: float = forge.chaos_gain_multiplier if forge != null else 1.0
	var amount: float = definition.chaos_per_hit * multiplier
	return amount if is_finite(amount) and amount >= 0.0 else 0.0


## Replaces the single forge without stacking or mutating shared WeaponData.
## The caller owns when reforging is allowed and any blacksmith payment/UI.
func reforge(pool: WeaponForgePool, random: RandomNumberGenerator) -> bool:
	if definition == null or pool == null:
		return false
	var rolled := pool.roll(random)
	if rolled == null:
		return false
	forge = rolled
	return true


# Gọi advance cho tất cả vũ khí, vũ khí không được trang bị thời gian vẫn được giảm
func advance(delta: float) -> void:
	unavailable_seconds = maxf(0.0, unavailable_seconds - delta)
	for action: StringName in cooldowns:
		cooldowns[action] = maxf(0.0, cooldowns[action] - delta)


# Lấy cấu hinh đòn đánh được request
# null nếu vũ khí không có đòn đánh
func get_attack(action: StringName) -> AttackData:
	if definition == null:
		return null
	if action == &"normal":
		return definition.normal_attack
	if action == &"secondary":
		return definition.secondary_attack
	return null
