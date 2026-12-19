class_name MistyDugout
extends Node3D
## A dugout moored at the lagoon bank (Misty room 34). Interact to board: the boat paddles itself
## along `route` (world points, bank mooring first, islet mooring last) in `trip_seconds` while
## Foxy sits in it, unhurt and out of the enemies' sight. She steps off at the far end; interact
## there to row back. A chest waits on the islet at `chest_position`.

const SEAT_HEIGHT_METERS := 0.15
const TURN_WEIGHT := 0.15
const REWARD_CHEST := preload("res://world/objects/treasure_chest.tscn")

@export var route := PackedVector3Array()
@export_range(2.0, 20.0, 0.5, "suffix:s") var trip_seconds: float = 8.0
## Where Foxy steps ashore at each end.
@export var bank_landing := Vector3.ZERO
@export var islet_landing := Vector3.ZERO
@export var chest_position := Vector3.ZERO
@export var chest_gold_range := Vector2i(15, 30)

var at_islet := false
var _player: Player
var _travel := 0.0
var _lengths: PackedFloat32Array = []

@onready var _area: Node = $InteractionArea
@onready var _visual: Node3D = $Visual


func _ready() -> void:
	_area.interaction_requested.connect(_board)
	var total := 0.0
	_lengths.append(0.0)
	for index in range(1, route.size()):
		total += route[index].distance_to(route[index - 1])
		_lengths.append(total)
	if not route.is_empty():
		global_position = route[0]
		_face(route[1] - route[0] if route.size() > 1 else Vector3.RIGHT)
	_refresh_prompt()
	set_process(false)
	_spawn_chest.call_deferred()


func is_sailing() -> bool:
	return _player != null


func _board(player: Player) -> void:
	if _player != null or player.dead or route.size() < 2:
		return
	_player = player
	_travel = 0.0
	_area.call("set_interaction_enabled", false)
	_area.call("hide_prompt_immediately")
	player.blocked = true
	player.set_meta(EnemyBase.HIDDEN_META, true)
	for enemy: Node in get_tree().current_scene.find_children("*", "EnemyBase", true, false):
		if (enemy as EnemyBase).target == player:
			(enemy as EnemyBase).set_target(null)
	set_process(true)


func _process(delta: float) -> void:
	_travel = minf(_travel + delta / trip_seconds, 1.0)
	var along := _travel if not at_islet else 1.0 - _travel
	var previous := global_position
	global_position = _point_at(along * _lengths[_lengths.size() - 1])
	_face(global_position - previous)
	if is_instance_valid(_player):
		_player.global_position = global_position + Vector3.UP * SEAT_HEIGHT_METERS
	if _travel >= 1.0:
		_arrive()


func _arrive() -> void:
	set_process(false)
	at_islet = not at_islet
	if is_instance_valid(_player):
		_player.global_position = islet_landing if at_islet else bank_landing
		_player.remove_meta(EnemyBase.HIDDEN_META)
		_player.blocked = false
	_player = null
	_refresh_prompt()
	_area.call("set_interaction_enabled", true)


func _point_at(distance: float) -> Vector3:
	for index in range(1, route.size()):
		if distance <= _lengths[index]:
			var span := _lengths[index] - _lengths[index - 1]
			var weight := 0.0 if span <= 0.0 else (distance - _lengths[index - 1]) / span
			return route[index - 1].lerp(route[index], weight)
	return route[route.size() - 1]


func _face(heading: Vector3) -> void:
	if Vector2(heading.x, heading.z).length() < 0.001:
		return
	# The art runs along local X.
	var target := -atan2(heading.z, heading.x)
	_visual.rotation.y = lerp_angle(_visual.rotation.y, target, TURN_WEIGHT if is_sailing() else 1.0)


func _refresh_prompt() -> void:
	_area.call("set_prompt_text", "Row back" if at_islet else "Row to the islet")


func _spawn_chest() -> void:
	var room: Node = get_parent()
	while room != null and not room is BaseRoom:
		room = room.get_parent()
	if room == null:
		return
	var chest := REWARD_CHEST.instantiate() as TreasureChest
	chest.name = &"IsletChest"
	chest.gold_min = chest_gold_range.x
	chest.gold_max = chest_gold_range.y
	room.add_child(chest)
	chest.global_position = chest_position
	(room as BaseRoom).track_object(chest)
