class_name DifficultyProfile
extends Resource
## Per-run balance. Shared profiles are read-only during play.

@export var name_key: StringName
@export var description_key: StringName
@export_range(0.1, 3.0, 0.05) var received_damage_multiplier: float = 1.0
@export_range(0.1, 3.0, 0.05) var enemy_health_multiplier: float = 1.0
