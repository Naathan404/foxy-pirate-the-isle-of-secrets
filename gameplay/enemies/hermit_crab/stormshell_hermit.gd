class_name StormshellHermit
extends HermitCrab
## A Hermit Crab with a broken lightning rod on its shell. When it stops stunned after a dash,
## its `StormRod` calls bolts down around it: closing in is safe, backing off is not.

@onready var storm_rod: StormRod = $StormRod


func on_dash_stun_started() -> void:
	storm_rod.call_triangle()
