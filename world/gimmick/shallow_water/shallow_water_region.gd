class_name ShallowWaterRegion
extends Node3D
## Detects walkable water without changing movement, Dash, or collision.

signal player_entered(player_node: Player)
signal player_exited(player_node: Player)

const DEBUG_WATER_TEXT := "Trên nước"
const DEBUG_GROUND_TEXT := "Trên đất"
const DEBUG_FONT_SIZE_PIXELS := 20
const DEBUG_LABEL_RECT_PIXELS := Rect2(-110.0, 18.0, 220.0, 32.0)
const STEP_EFFECTS_SCRIPT := preload(
	"res://world/gimmick/shallow_water/shallow_water_step_effects.gd"
)
const TELEPORT_DISTANCE_METERS := 3.0
const WATER_CELL_RUN_STRIDE := 3
const ELITE_ENEMY_GROUP := &"elite_enemy"
## Every region joins this group so props can ask whether they stand in water.
const GROUP := &"shallow_water_region"

@export var enabled: bool = true
@export var player: Player
@export_range(0.1, 2.0, 0.05, "suffix:m") var cell_size_meters: float = 0.25
@export_range(0.1, 3.0, 0.1, "suffix:m") var floor_tolerance_meters: float = 1.2
@export_storage var water_cells := PackedVector2Array()
## Each run stores z, first x, and last x inclusive in the local cell grid.
@export_storage var water_cell_runs := PackedInt32Array()
@export var show_player_state: bool = false
@export_group("Water Footsteps")
@export var step_effects: STEP_EFFECTS_SCRIPT
@export var footsteps_enabled: bool = true
@export_range(0.3, 2.0, 0.05, "suffix:m") var step_stride_meters: float = 1.0
@export_range(0.1, 0.4, 0.01, "suffix:s") var minimum_step_interval_seconds: float = 0.16
@export_range(0.0, 0.3, 0.01, "suffix:m") var foot_offset_meters: float = 0.16

var _water_lookup: Dictionary[Vector2i, bool] = {}
var _player_inside: bool = false
var _debug_label: Label
var _player_steps := FootstepTravel.new()
var _enemy_steps: Dictionary[int, FootstepTravel] = {}


func _ready() -> void:
	add_to_group(GROUP)
	var surface_cells := water_cells
	if not water_cell_runs.is_empty():
		surface_cells = _expand_water_cell_runs()
	for cell: Vector2 in surface_cells:
		_water_lookup[Vector2i(cell)] = true
	if is_instance_valid(step_effects):
		step_effects.configure_surface(surface_cells, cell_size_meters, global_transform)
	if show_player_state:
		_create_debug_label()
	_update_debug_label()


func _physics_process(delta: float) -> void:
	var inside := false
	if enabled and is_instance_valid(player) and not player.dead:
		inside = contains_world_point(player.global_position)
	if inside != _player_inside:
		_player_inside = inside
		_update_debug_label()
		if inside:
			player_entered.emit(player)
		else:
			player_exited.emit(player)
	if not enabled or not footsteps_enabled or not is_instance_valid(step_effects):
		_player_steps.has_previous_position = false
		_player_steps.distance_meters = 0.0
		_enemy_steps.clear()
		return
	_update_footsteps(player, _player_steps, delta, inside, STEP_EFFECTS_SCRIPT.StepKind.PLAYER)
	_update_enemy_footsteps(delta)


func _exit_tree() -> void:
	if _player_inside and is_instance_valid(player):
		player_exited.emit(player)
	_player_inside = false


func contains_world_point(world_point: Vector3) -> bool:
	if not enabled:
		return false
	var local_point := to_local(world_point)
	if absf(local_point.y) > floor_tolerance_meters:
		return false
	var cell := Vector2i(
		floori(local_point.x / cell_size_meters),
		floori(local_point.z / cell_size_meters),
	)
	return _water_lookup.has(cell)


func is_player_inside() -> bool:
	return _player_inside


func emit_enemy_ripple_at(world_point: Vector3, is_elite: bool = false) -> bool:
	if not enabled or not footsteps_enabled or not is_instance_valid(step_effects):
		return false
	if not contains_world_point(world_point):
		return false
	var step_point := world_point
	step_point.y = global_position.y
	var kind := (
		STEP_EFFECTS_SCRIPT.StepKind.ELITE if is_elite else STEP_EFFECTS_SCRIPT.StepKind.ENEMY
	)
	step_effects.spawn_step(step_point, kind)
	return true


func _expand_water_cell_runs() -> PackedVector2Array:
	var cells := PackedVector2Array()
	for index in range(0, water_cell_runs.size() - 2, WATER_CELL_RUN_STRIDE):
		var z := water_cell_runs[index]
		var first_x := water_cell_runs[index + 1]
		var last_x := water_cell_runs[index + 2]
		for x in range(first_x, last_x + 1):
			cells.append(Vector2(x, z))
	return cells


func _update_enemy_footsteps(delta: float) -> void:
	if _water_lookup.is_empty():
		return
	var wet_enemies: Dictionary[int, FootstepTravel] = {}
	for node: Node in get_tree().get_nodes_in_group(&"enemy"):
		var enemy := node as EnemyBase
		if (
			enemy == null
			or not enemy.can_leave_water_steps()
			or not contains_world_point(enemy.global_position)
		):
			continue
		var actor_id := enemy.get_instance_id()
		var travel: FootstepTravel = _enemy_steps.get(actor_id)
		if travel == null:
			travel = FootstepTravel.new()
		wet_enemies[actor_id] = travel
		var kind := STEP_EFFECTS_SCRIPT.StepKind.ENEMY
		if enemy.is_in_group(ELITE_ENEMY_GROUP):
			kind = STEP_EFFECTS_SCRIPT.StepKind.ELITE
		_update_footsteps(enemy, travel, delta, true, kind)
	_enemy_steps = wet_enemies


func _update_footsteps(
	actor: CharacterBody3D,
	travel: FootstepTravel,
	delta: float,
	inside: bool,
	kind: STEP_EFFECTS_SCRIPT.StepKind,
) -> void:
	travel.seconds_since_step += delta
	if not is_instance_valid(actor):
		travel.has_previous_position = false
		travel.distance_meters = 0.0
		return
	var current_position := actor.global_position
	var displacement := current_position - travel.previous_position
	travel.previous_position = current_position
	if not travel.has_previous_position:
		travel.has_previous_position = true
		return
	displacement.y = 0.0
	var distance_meters := displacement.length()
	if not inside or not actor.is_on_floor() or distance_meters > TELEPORT_DISTANCE_METERS:
		travel.distance_meters = 0.0
		return
	travel.distance_meters += distance_meters
	if (
		distance_meters <= 0.0
		or travel.distance_meters < step_stride_meters
		or travel.seconds_since_step < minimum_step_interval_seconds
	):
		return
	travel.distance_meters = fmod(travel.distance_meters, step_stride_meters)
	travel.seconds_since_step = 0.0
	var direction := displacement / distance_meters
	var step_position := current_position
	if kind == STEP_EFFECTS_SCRIPT.StepKind.PLAYER:
		step_position = _project_visual_foot_to_surface()
	step_position += direction.cross(Vector3.UP) * foot_offset_meters * travel.foot_side
	travel.foot_side = -travel.foot_side
	if not contains_world_point(step_position):
		step_position = current_position
	step_position.y = global_position.y
	step_effects.spawn_step(step_position, kind)


func _project_visual_foot_to_surface() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	if not is_instance_valid(camera) or not is_instance_valid(player.visual):
		return player.global_position
	# The camera-facing artwork's feet sit above the collider's ground contact.
	# Project that visible anchor onto the surface so ripples meet the drawn feet.
	var screen_position := camera.unproject_position(player.visual.get_foot_world_position())
	var origin := camera.project_ray_origin(screen_position)
	var direction := camera.project_ray_normal(screen_position)
	var surface := Plane(Vector3.UP, global_position.y)
	var intersection: Variant = surface.intersects_ray(origin, direction)
	return intersection if intersection != null else player.global_position


func _create_debug_label() -> void:
	var layer := CanvasLayer.new()
	layer.name = "WaterStatePreview"
	add_child(layer)
	_debug_label = Label.new()
	_debug_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_debug_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_debug_label.add_theme_font_size_override("font_size", DEBUG_FONT_SIZE_PIXELS)
	_debug_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	layer.add_child(_debug_label)
	_debug_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_debug_label.offset_left = DEBUG_LABEL_RECT_PIXELS.position.x
	_debug_label.offset_top = DEBUG_LABEL_RECT_PIXELS.position.y
	_debug_label.offset_right = DEBUG_LABEL_RECT_PIXELS.end.x
	_debug_label.offset_bottom = DEBUG_LABEL_RECT_PIXELS.end.y


func _update_debug_label() -> void:
	if not is_instance_valid(_debug_label):
		return
	_debug_label.visible = show_player_state
	_debug_label.text = DEBUG_WATER_TEXT if _player_inside else DEBUG_GROUND_TEXT


class FootstepTravel:
	var has_previous_position: bool = false
	var previous_position := Vector3.ZERO
	var distance_meters: float = 0.0
	var seconds_since_step: float = 0.0
	var foot_side: float = 1.0
