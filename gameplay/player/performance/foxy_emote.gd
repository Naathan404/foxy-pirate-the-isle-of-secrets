class_name FoxyEmote
extends Resource
## One entry of the emote wheel: a chain of Spine clips Foxy repeats until she does something else.

## Translation key of the name shown in the middle of the wheel.
@export var name_key: String = ""
@export var icon: Texture2D
@export var clips: Array[StringName] = []
## Clip the chain starts over from; earlier ones, such as changing clothes, play once.
@export_range(0, 8, 1) var loop_from: int = 0
