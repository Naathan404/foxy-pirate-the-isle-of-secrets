@tool
class_name SceneChangeTrigger
extends Area3D
## Choose a destination scene and its exit in the Inspector.

const EXIT_CATALOG := preload("res://world/components/scene_exit_catalog.gd")
## Blocks the player only (CombatLayers.PLAYER_BOUNDARY) while a room hold is active.
const BARRIER_LAYER := CombatLayers.PLAYER_BOUNDARY
const NUDGE_SCALE := 1.6

@export var trigger_id: StringName = &"":
	set(value):
		if trigger_id == value:
			return
		trigger_id = value
		_refresh_editor()
## Drag a .tscn from FileSystem here, then choose its saved exit below.
@export_file("*.tscn") var destination_scene: String = "":
	set(value):
		if destination_scene == value:
			return
		destination_scene = value
		_refresh_editor()
## Empty means the destination scene's default player spawn.
@export var destination_trigger_id: StringName = &"":
	set(value):
		if destination_trigger_id == value:
			return
		destination_trigger_id = value
		_refresh_editor()
@export var enabled: bool = true:
	set(value):
		if enabled == value:
			return
		enabled = value
		_refresh_editor()
@export_tool_button("Refresh destination exits", "Reload") var refresh_exits: Callable:
	get:
		return _refresh_editor

var _barrier: StaticBody3D

@onready var _exit_position: Marker3D = $ExitPosition


func _ready() -> void:
	if Engine.is_editor_hint():
		_refresh_editor()
		return
	add_to_group("scene_change_triggers")
	body_entered.connect(_on_body_entered)
	_build_barrier()
	_build_nudge()
	set_physics_process(true)


func get_exit_position() -> Vector3:
	return _exit_position.global_position


func _on_body_entered(body: Node3D) -> void:
	var player := body as Player
	if not enabled or player == null or player.dead or destination_scene.is_empty():
		return
	var session := get_node("/root/GameManager")
	if session.is_room_travel_held() and not session.room_travel_released.is_connected(
		_retry_held_exit
	):
		session.room_travel_released.connect(_retry_held_exit, CONNECT_ONE_SHOT)
	session.change_scene(destination_scene, destination_trigger_id)


func _retry_held_exit() -> void:
	var player := get_node("/root/GameManager").player as Player
	if is_instance_valid(player) and overlaps_body(player):
		_on_body_entered(player)


func _refresh_editor() -> void:
	if Engine.is_editor_hint() and is_inside_tree():
		notify_property_list_changed()
		update_configuration_warnings()


func _validate_property(property: Dictionary) -> void:
	if Engine.is_editor_hint() and property.name == "destination_trigger_id":
		EXIT_CATALOG.configure_dropdown(property, destination_scene, destination_trigger_id)


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if not enabled:
		return warnings
	if trigger_id.is_empty():
		warnings.append("Set a unique Trigger Id so other rooms can arrive here.")
	var warning := EXIT_CATALOG.destination_warning(destination_scene, destination_trigger_id)
	if not warning.is_empty():
		warnings.append(warning)
	return warnings


## While a hold is active (a dialogue that must finish in this room), the path itself is
## closed, so Foxy cannot walk out of view; the trigger alone would only stop the scene change.
func _physics_process(_delta: float) -> void:
	var held: bool = enabled and get_node("/root/GameManager").is_room_travel_held()
	for shape: CollisionShape3D in _barrier.get_children():
		shape.set_deferred("disabled", not held)


func _build_barrier() -> void:
	_barrier = StaticBody3D.new()
	_barrier.name = "HoldBarrier"
	_barrier.collision_layer = BARRIER_LAYER
	_barrier.collision_mask = 0
	add_child(_barrier)
	for child in get_children():
		var source := child as CollisionShape3D
		if source == null:
			continue
		var shape := CollisionShape3D.new()
		shape.shape = source.shape
		shape.transform = source.transform
		shape.disabled = true
		_barrier.add_child(shape)


## A slightly larger twin of the trigger, so the player gets the "finish first" hint on touching
## the closed path rather than only on crossing it.
func _build_nudge() -> void:
	var nudge := Area3D.new()
	nudge.name = "HoldNudge"
	nudge.collision_layer = 0
	nudge.collision_mask = collision_mask
	nudge.monitorable = false
	nudge.scale = Vector3(NUDGE_SCALE, 1.0, NUDGE_SCALE)
	add_child(nudge)
	for child in get_children():
		var source := child as CollisionShape3D
		if source == null:
			continue
		var shape := CollisionShape3D.new()
		shape.shape = source.shape
		shape.transform = source.transform
		nudge.add_child(shape)
	nudge.body_entered.connect(_on_nudge_entered)


func _on_nudge_entered(body: Node3D) -> void:
	var session := get_node("/root/GameManager")
	if enabled and body is Player and session.is_room_travel_held():
		session.room_travel_held.emit()
