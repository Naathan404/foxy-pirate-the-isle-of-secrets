class_name CroakUpgrade
extends Resource
## A permanent brew with a fixed number of levels and an optional first-rank increment.

enum Kind { MAX_HP, MAX_SP, POTION_CAPACITY, MOVE_SPEED, POTION_POWER, STAMINA_REGEN }

enum Group { BODY, ALCHEMY }

@export var id: StringName
@export var kind: Kind = Kind.MAX_HP
## Only read by POTION_CAPACITY.
@export var potion_kind: Potion.Kind = Potion.Kind.HEALTH
@export_range(1, 1000, 1) var amount: int = 1
## Zero uses the regular amount for the first rank as well.
@export_range(0, 1000, 1) var first_amount: int = 0
@export var title: String
## Translation source with one %d for the selected rank's increment.
@export var effect: String
@export var icon: Texture2D
@export var steps: Array[CroakUpgradeStep] = []
## Baseline without temporary effects or charms, used to explain the branch's final value.
@export var base_value: int = 0
@export var branch_title: String
@export var group: Group = Group.BODY


func value_at(rank: int) -> int:
	var reached := clampi(rank, 0, steps.size())
	if reached == 0:
		return base_value
	return base_value + increment_at(1) + amount * (reached - 1)


func increment_at(rank: int) -> int:
	if rank < 1 or rank > steps.size():
		return 0
	return first_amount if rank == 1 and first_amount > 0 else amount


func uses_percent() -> bool:
	return kind in [Kind.MOVE_SPEED, Kind.POTION_POWER, Kind.STAMINA_REGEN]


func is_valid() -> bool:
	return not id.is_empty() and amount > 0 and not steps.is_empty()
