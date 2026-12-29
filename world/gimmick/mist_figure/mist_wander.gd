class_name MistWander
extends Node
## Lets a figure of mist roam the room around the spot where its parent was placed, stopping now
## and then as if looking for someone. It waits for Foxy once she comes near, so she can talk to
## it. The owner starts and stops it. The art must face right.

## Room for the figure beside trees, walls and the shore.
const BODY_RADIUS_METERS := 0.7
const BODY_HEIGHT_METERS := 1.1
const SHORTEST_WALK_METERS := 2.0
const PICK_ATTEMPTS := 8
const BOB_METERS := 0.09
const BOB_CYCLES_PER_METER := 0.7

@export var figure: Sprite3D
@export_range(1.0, 15.0, 0.5, "suffix:m") var roam_radius_meters: float = 7.0
@export_range(0.2, 4.0, 0.1, "suffix:m/s") var speed_mps: float = 0.9
## Shortest and longest stop between two walks.
@export var rest_seconds := Vector2(1.0, 2.8)
@export_range(1.0, 8.0, 0.1, "suffix:m") var wait_distance_meters: float = 4.0

var _home := Vector3.ZERO
var _target := Vector3.ZERO
var _rest_left := 0.0
var _walked_meters := 0.0

@onready var _body := get_parent() as Node3D
@onready var _session: Node = get_node("/root/GameManager")


func _ready() -> void:
	set_physics_process(false)


func start() -> void:
	_home = _body.global_position
	_target = _home
	_rest()
	set_physics_process(true)


func stop() -> void:
	set_physics_process(false)
	figure.position.y = 0.0


func _physics_process(delta: float) -> void:
	if _is_foxy_near():
		return
	if _rest_left > 0.0:
		_rest_left -= delta
		if _rest_left <= 0.0:
			_pick_target()
		return
	var from := _body.global_position
	_body.global_position = from.move_toward(_target, speed_mps * delta)
	_walked_meters += speed_mps * delta
	figure.position.y = absf(sin(_walked_meters * BOB_CYCLES_PER_METER * PI)) * BOB_METERS
	if _body.global_position.is_equal_approx(_target):
		_rest()


func _is_foxy_near() -> bool:
	var foxy := _session.player as Player
	if not is_instance_valid(foxy):
		return false
	return foxy.global_position.distance_to(_body.global_position) < wait_distance_meters


func _rest() -> void:
	_rest_left = randf_range(rest_seconds.x, rest_seconds.y)


## Walks straight to a random spot nothing stands in the way of; rests again if none is found.
func _pick_target() -> void:
	for attempt: int in PICK_ATTEMPTS:
		var way := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
		var spot := _home + way * randf_range(0.0, roam_radius_meters)
		var is_far_enough := spot.distance_to(_body.global_position) >= SHORTEST_WALK_METERS
		if is_far_enough and _is_way_clear(spot):
			_target = spot
			figure.flip_h = spot.x < _body.global_position.x
			return
	_rest()


func _is_way_clear(spot: Vector3) -> bool:
	var shape := SphereShape3D.new()
	shape.radius = BODY_RADIUS_METERS
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = CombatLayers.WORLD | CombatLayers.PLAYER_BOUNDARY
	query.transform.origin = _body.global_position + Vector3.UP * BODY_HEIGHT_METERS
	query.motion = spot - _body.global_position
	return _body.get_world_3d().direct_space_state.cast_motion(query)[0] >= 1.0
