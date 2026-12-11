@tool
class_name SceneChangeTrigger
extends Area3D
## Choose a destination scene and its exit in the Inspector.

const EXIT_CATALOG := preload("res://world/components/scene_exit_catalog.gd")
## Blocks the player only (CombatLayers.PLAYER_BOUNDARY) while a room hold is active.
const BARRIER_LAYER := CombatLayers.PLAYER_BOUNDARY
const GATE_THICKNESS := 0.6
const GATE_HEIGHT := 2.0
const NUDGE_DEPTH := 3.0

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
		set_physics_process(false)
		_refresh_editor()
		return
	add_to_group("scene_change_triggers")
	body_entered.connect(_on_body_entered)
	_build_barrier()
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
## The barrier follows the hold alone, also while the room's exits are locked, so the lock
## lifting never leaves a moment with the path open.
func _physics_process(_delta: float) -> void:
	# Tool scripts also receive physics callbacks when reloaded in an open scene.
	if Engine.is_editor_hint():
		return
	var held: bool = get_node("/root/GameManager").is_room_travel_held()
	for shape: CollisionShape3D in _barrier.get_children():
		shape.set_deferred("disabled", not held)


func _build_barrier() -> void:
	var host := _path_ground()
	var gate := _gate_on(host)
	_barrier = StaticBody3D.new()
	_barrier.name = "HoldBarrier"
	_barrier.collision_layer = BARRIER_LAYER
	_barrier.collision_mask = 0
	var nudge := Area3D.new()
	nudge.name = "HoldNudge"
	nudge.collision_layer = 0
	nudge.collision_mask = collision_mask
	nudge.monitorable = false
	var parent: Node3D = host if host != null else self
	parent.add_child(_barrier)
	parent.add_child(nudge)
	var shape := CollisionShape3D.new()
	shape.shape = gate.box
	shape.transform = gate.at
	shape.disabled = true
	_barrier.add_child(shape)
	var hint_shape := CollisionShape3D.new()
	hint_shape.shape = gate.hint
	hint_shape.transform = gate.hint_at
	nudge.add_child(hint_shape)
	nudge.body_entered.connect(_on_nudge_entered)


## The path piece's own walkway body: a long, narrow walkway plus a wide landing where it
## meets the room. Null for triggers that are not part of such a path.
func _path_ground() -> StaticBody3D:
	var ground := get_parent().get_node_or_null("StaticBody3D") as StaticBody3D
	if ground == null:
		return null
	var boxes := 0
	for child in ground.get_children():
		var part := child as CollisionShape3D
		if part != null and part.shape is BoxShape3D:
			boxes += 1
	return ground if boxes >= 2 else null


## The gate is a thin wall across the landing's room-side edge, so the whole path stays out of
## reach, not only its far end. Without a path body it falls back to the trigger's own volume.
func _gate_on(ground: StaticBody3D) -> Dictionary:
	if ground == null:
		var source := get_node("CollisionShape3D") as CollisionShape3D
		return {
			"box": source.shape, "at": source.transform,
			"hint": source.shape, "hint_at": source.transform,
		}
	var walkway: CollisionShape3D
	var landing: CollisionShape3D
	for child in ground.get_children():
		var part := child as CollisionShape3D
		if part == null or not part.shape is BoxShape3D:
			continue
		if walkway == null or (part.shape as BoxShape3D).size.z > (walkway.shape as BoxShape3D).size.z:
			landing = walkway
			walkway = part
		elif landing == null:
			landing = part
	var size := (landing.shape as BoxShape3D).size
	# The landing lies on the side of the walkway that faces the room.
	var toward_room := signf(landing.position.z - walkway.position.z)
	var edge_z := landing.position.z + toward_room * size.z * 0.5
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, GATE_HEIGHT, GATE_THICKNESS)
	var hint := BoxShape3D.new()
	hint.size = Vector3(size.x, GATE_HEIGHT, NUDGE_DEPTH)
	var centre := Vector3(landing.position.x, GATE_HEIGHT * 0.5, edge_z)
	var hint_centre := centre + Vector3(0.0, 0.0, toward_room * NUDGE_DEPTH * 0.5)
	return {
		"box": box, "at": Transform3D(Basis.IDENTITY, centre),
		"hint": hint, "hint_at": Transform3D(Basis.IDENTITY, hint_centre),
	}


func _on_nudge_entered(body: Node3D) -> void:
	var session := get_node("/root/GameManager")
	if enabled and body is Player and session.is_room_travel_held():
		session.room_travel_held.emit()
