class_name MarketShopper
extends Sprite3D
## A hooded customer of a Misty black market. It thins into the mist when Foxy comes near and
## gathers again once she has walked away. Scenery only: no collision, no talk.

@export_range(1.0, 10.0, 0.1, "suffix:m") var shy_meters: float = 3.4
@export_range(1.0, 15.0, 0.1, "suffix:m") var return_meters: float = 6.0
@export_range(0.1, 3.0, 0.05, "suffix:s") var fade_seconds: float = 0.7

var _is_hidden := false
var _fade: Tween


func _physics_process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return
	var offset := player.global_position - global_position
	var distance := Vector2(offset.x, offset.z).length()
	if _is_hidden and distance > return_meters:
		_set_hidden(false)
	elif not _is_hidden and distance < shy_meters:
		_set_hidden(true)


func _set_hidden(is_hidden: bool) -> void:
	_is_hidden = is_hidden
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	if not is_hidden:
		_fade.tween_callback(show)
	_fade.tween_property(self, ^"modulate:a", 0.0 if is_hidden else 1.0, fade_seconds)
	if is_hidden:
		_fade.tween_callback(hide)
