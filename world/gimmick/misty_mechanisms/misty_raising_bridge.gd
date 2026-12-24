class_name MistyRaisingBridge
extends Node3D
## A plank bridge sunk under a deep-water channel. It rises when its Sync pillar completes and
## stays up for the rest of the run (`open_flag`). While sunk, `Blocker` closes the gap the
## deep-water posts leave for it, so nobody walks across the water on the floor below.

const RISE_SECONDS := 1.2
const SUNK_DEPTH_METERS := 0.45

@export var sync_pillar: MistySyncPillar
@export var open_flag: StringName

@onready var _visual: Node3D = $Visual
@onready var _blocker_shape: CollisionShape3D = $Blocker/CollisionShape3D
@onready var _game_manager := get_node("/root/GameManager")


func _ready() -> void:
	if open_flag.is_empty():
		push_error("MistyRaisingBridge needs an open flag.")
		return
	if is_open():
		_set_raised(true)
		return
	_set_raised(false)
	if sync_pillar != null:
		sync_pillar.completed.connect(raise, CONNECT_ONE_SHOT)


func is_open() -> bool:
	return _game_manager.has_story_flag(open_flag)


func raise() -> void:
	if is_open():
		return
	_game_manager.set_story_flag(open_flag)
	_visual.visible = true
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_visual, "position:y", 0.0, RISE_SECONDS)
	_blocker_shape.set_deferred("disabled", true)
	var notice := get_node_or_null("OpenNotice") as Label3D
	if notice != null:
		notice.show()
		_send_open_signal()
		tween.chain().tween_interval(2.2)
		tween.tween_callback(notice.hide)


func _send_open_signal() -> void:
	if sync_pillar == null:
		return
	var pulse := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.25
	mesh.height = 0.5
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1, 0.78, 0.4)
	mesh.material = material
	pulse.mesh = mesh
	add_child(pulse)
	pulse.global_position = sync_pillar.global_position + Vector3.UP
	var flight := pulse.create_tween()
	flight.tween_property(pulse, "position", Vector3.UP * 0.55, RISE_SECONDS * 0.65)
	flight.tween_callback(pulse.queue_free)


func _set_raised(raised: bool) -> void:
	_visual.position.y = 0.0 if raised else -SUNK_DEPTH_METERS
	_visual.visible = raised
	_blocker_shape.disabled = raised
