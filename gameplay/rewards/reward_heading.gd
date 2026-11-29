class_name RewardHeading
extends Control
## Title of a reward reveal on the Inventory's red brush banner, between its two diamonds.

@onready var _eyebrow: Label = %Eyebrow
@onready var _title: Label = %Title


func setup(eyebrow: String, title: String) -> void:
	_eyebrow.text = eyebrow
	_title.text = title
