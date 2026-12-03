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


func get_attack_speed_multiplier() -> float:
	var speed := definition.attack_speed_multiplier if definition != null else 1.0
	if forge != null:
		speed *= forge.attack_speed_multiplier
	return maxf(0.01, speed)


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
