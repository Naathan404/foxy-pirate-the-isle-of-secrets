class_name GuardedReefWall
extends SecretReefWall
## A secret rockfall that holds until the raid of its room is won: hits do nothing before that,
## and the glints that give it away stay dark, so nobody finds the passage in the middle of a
## fight.

@export var lockdown: RaidLockdown
@export var glints: CPUParticles3D


func _ready() -> void:
	super()
	if lockdown == null or glints == null:
		push_error("GuardedReefWall: assign the raid lockdown and the glints.")
		return
	glints.emitting = _is_unguarded()
	lockdown.raid_cleared.connect(func() -> void: glints.emitting = true)


func can_charm_shatter() -> bool:
	return _is_unguarded()


func _apply_damage(amount_hp: float, damage: DamageContext = null) -> float:
	return super(amount_hp, damage) if _is_unguarded() else 0.0


func _is_unguarded() -> bool:
	return lockdown != null and lockdown.is_cleared()
