class_name CroakUpgrade
extends Resource
## A permanent brew with a fixed number of levels. Each level adds `amount`.

enum Kind { MAX_HP, MAX_SP, POTION_CAPACITY }

@export var id: StringName
@export var kind: Kind = Kind.MAX_HP
## Only read by POTION_CAPACITY.
@export var potion_kind: Potion.Kind = Potion.Kind.HEALTH
@export_range(1, 1000, 1) var amount: int = 1
@export var title: String
## Translation source with one %d for `amount`.
@export var effect: String
@export var icon: Texture2D
@export var steps: Array[CroakUpgradeStep] = []


func is_valid() -> bool:
	return not id.is_empty() and amount > 0 and not steps.is_empty()
