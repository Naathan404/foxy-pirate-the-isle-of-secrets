class_name CroakRecipe
extends Resource
## One bottle Madame Croak brews from materials, plus a small gold fee.

@export var id: StringName
@export var potion: Potion
@export_range(0, 9999, 1) var gold_cost: int = 0
@export var materials: Dictionary[BaseItem, int] = {}


func is_valid() -> bool:
	return not id.is_empty() and potion != null and gold_cost >= 0
