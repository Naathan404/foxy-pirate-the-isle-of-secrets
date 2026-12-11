class_name CroakUpgradeStep
extends Resource
## The price of one level of a permanent brew.

@export_range(0, 9999, 1) var gold_cost: int = 0
@export var materials: Dictionary[BaseItem, int] = {}
