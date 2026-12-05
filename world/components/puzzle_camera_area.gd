extends Area3D
## Keeps the puzzle in view while Foxy operates its levers or rides its platforms.

@export var focus: Marker3D
@export_range(1.0, 4.0, 0.05) var distance_scale: float = 1.4
@export_range(0.0, 3.0, 0.05, "suffix:s") var blend_seconds: float = 0.8

var _camera: BoundedFollowCamera3D


func _ready() -> void:
	collision_layer = 0
	collision_mask = CombatLayers.PLAYER_BODY
	monitorable = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _exit_tree() -> void:
	if is_instance_valid(_camera):
		_camera.end_area_framing(self, 0.0)


func _on_body_entered(body: Node3D) -> void:
	var player := body as Player
	if player == null or not is_instance_valid(focus):
		return
	_camera = player.camera as BoundedFollowCamera3D
	if is_instance_valid(_camera):
		_camera.begin_area_framing(self, focus.global_position, distance_scale, blend_seconds)


func _on_body_exited(body: Node3D) -> void:
	var player := body as Player
	if player == null or player.camera != _camera:
		return
	if is_instance_valid(_camera):
		_camera.end_area_framing(self, blend_seconds)
	_camera = null
