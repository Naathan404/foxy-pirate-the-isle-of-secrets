class_name WornStrawHat
extends Sprite3D
## The straw hat on Foxy's head while she carries it. The room owns it, not Foxy, so leaving the
## room always takes it off her.

@export_range(0.0, 5.0, 0.01, "suffix:m") var head_height_meters: float = 2.0

@onready var _session: Node = get_node("/root/GameManager")


func _ready() -> void:
	hide()
	set_process(false)


func _process(_delta: float) -> void:
	var foxy := _session.player as Player
	if not is_instance_valid(foxy) or foxy.dead:
		take_off()
		return
	var feet := foxy.get_global_transform_interpolated().origin
	global_position = feet + Vector3.UP * head_height_meters


func put_on() -> void:
	show()
	set_process(true)


func take_off() -> void:
	hide()
	set_process(false)
