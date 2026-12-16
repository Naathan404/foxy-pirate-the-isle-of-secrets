class_name BuildingSite
extends Node3D

const TEXT := preload("res://ui/localization/game_text.gd")
const MENU: PackedScene = preload("res://gameplay/buildings/building_menu.tscn")
const REPAIR_MARKER := preload("res://gameplay/buildings/repair_marker.gd")
const EXIT_CATALOG := preload("res://world/components/scene_exit_catalog.gd")
const WAYSTONES := [
	preload("res://data/buildings/hub_waystone.tres"),
	preload("res://data/buildings/coral_crossroads_waystone.tres"),
	preload("res://data/buildings/coral_last_camp_waystone.tres"),
	preload("res://data/buildings/coral_redoubt_waystone.tres"),
	preload("res://data/buildings/coral_blubberbeard_waystone.tres"),
	preload("res://data/buildings/swamp_waystone.tres"),
]
const ART_SHADER: Shader = preload("res://world/effects/camera_facing_art.gdshader")
const GROUND_SHADOW_SHADER: Shader = preload(
	"res://world/objects/destructible_ground_shadow.gdshader"
)
const BUILT_FRAME := 1
const RUINED_FRAME := 0
const REACH_MARGIN_METERS := Vector3(4.0, 1.0, 4.0)
const PROMPT_CLEARANCE_METERS := 0.45
const SHADOW_BOUNDS_MARGIN_METERS := 0.1

@export var definition: BuildingDefinition
@export var artwork: Texture2D
@export_range(0.2, 12.0, 0.1) var height_meters := 3.5
@export var footprint_meters := Vector2(2.4, 1.2)
@export var show_repair_marker := false
@export_group("Ground Shadow")
@export var shadow_offset_per_meter := Vector2(0.8, -0.6)
@export var shadow_color := Color(0.04, 0.05, 0.08, 0.6)

var _menu: BuildingMenu
var _player: Player
var _busy := false
var _previous_mouse_mode: Input.MouseMode
var _shadow_material: ShaderMaterial
var _repair_marker: REPAIR_MARKER
var _route_request_id := 0
var _route_scene_cache: Dictionary[String, PackedScene] = {}
var _available_routes: Array[BuildingDefinition] = []

@onready var _session := get_node("/root/GameManager")
@onready var _art: Sprite3D = $Art
@onready var _body_shape: CollisionShape3D = $MovementBody/CollisionShape3D
@onready var _reach: NpcInteractionArea = $InteractionArea
@onready var _reach_shape: CollisionShape3D = $InteractionArea/CollisionShape3D
@onready var _fx: RepairEffect = $RepairEffect
@onready var _arrival: SceneChangeTrigger = $Arrival


func _ready() -> void:
	# The ground hides whatever art sits below it, and the waystone plinth reaches the very
	# bottom of its image, so it cannot be sunk like the other buildings.
	if not definition.travel_scene.is_empty():
		_art.position.y = maxf(_art.position.y, 0.0)
	_art.texture = artwork
	_art.pixel_size = height_meters / artwork.get_height()
	_art.offset.y = artwork.get_height() * 0.5
	var material := ShaderMaterial.new()
	material.shader = ART_SHADER
	material.set_shader_parameter("sprite_texture", artwork)
	material.set_shader_parameter("billboard", true)
	material.set_shader_parameter("sort_at_foot", true)
	_art.material_override = material
	_configure_ground_shadow()
	var body := BoxShape3D.new()
	body.size = Vector3(footprint_meters.x, height_meters, footprint_meters.y)
	_body_shape.shape = body
	_body_shape.position.y = height_meters * 0.5
	var reach := BoxShape3D.new()
	reach.size = body.size + REACH_MARGIN_METERS
	_reach_shape.shape = reach
	_reach_shape.position.y = _body_shape.position.y
	_arrival.trigger_id = definition.flag
	_reach.set_prompt_text(TEXT.text(definition.display_name()))
	_reach.prompt_height = height_meters + PROMPT_CLEARANCE_METERS
	_reach.interaction_requested.connect(_inspect)
	_session.story_flag_set.connect(_on_story_flag_set)
	if show_repair_marker:
		_repair_marker = REPAIR_MARKER.new()
		_repair_marker.configure(_art, _reach)
		add_child(_repair_marker)
	_show_state()


func _exit_tree() -> void:
	if is_instance_valid(_menu):
		Input.mouse_mode = _previous_mouse_mode
		_session.exit_facility_menu()


func _inspect(player: Player) -> void:
	if _busy or player.dead or player.is_gameplay_input_blocked() or player.is_charm_casting():
		return
	if not _session.enter_facility_menu():
		return
	_player = player
	_previous_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_reach.hide_prompt_immediately()
	if _repair_marker != null:
		_repair_marker.set_active(false)
	_menu = MENU.instantiate() as BuildingMenu
	add_child(_menu)
	_menu.close_requested.connect(_close)
	_menu.repair_requested.connect(_repair)
	_menu.travel_requested.connect(_travel)
	if definition.is_restored(_session) and not definition.travel_scene.is_empty():
		_menu.enable_direct_travel()
	_present()


func _present() -> void:
	_route_request_id += 1
	_available_routes.clear()
	var candidates: Array[BuildingDefinition] = []
	var current_room := get_tree().current_scene as BaseRoom
	if (
		definition.is_restored(_session)
		and is_instance_valid(current_room)
		and current_room.safe_room
		and not _session.is_room_travel_held()
	):
		for destination: BuildingDefinition in WAYSTONES:
			if (
				destination.flag != definition.flag
				and not destination.travel_scene.is_empty()
				and destination.travel_scene != _session.map_progress.current_room
				and _session.map_progress.has_visited(destination.travel_scene)
				and ResourceLoader.exists(destination.travel_scene, "PackedScene")
				and destination.is_restored(_session)
			):
				candidates.append(destination)
	var routes: Array[BuildingDefinition] = []
	_menu.present(definition, artwork, _session, routes, not candidates.is_empty())
	if not candidates.is_empty():
		_validate_routes(candidates, _route_request_id)


func _validate_routes(candidates: Array[BuildingDefinition], request_id: int) -> void:
	var pending: Array[BuildingDefinition] = []
	var routes: Array[BuildingDefinition] = []
	for destination: BuildingDefinition in candidates:
		var cached: PackedScene = _route_scene_cache.get(destination.travel_scene)
		if cached != null:
			if EXIT_CATALOG.has_waystone_arrival(cached, destination.flag):
				routes.append(destination)
			continue
		var error := ResourceLoader.load_threaded_request(destination.travel_scene, "PackedScene")
		if error == OK or error == ERR_BUSY:
			pending.append(destination)
	while not pending.is_empty():
		for destination: BuildingDefinition in pending.duplicate():
			var status := ResourceLoader.load_threaded_get_status(destination.travel_scene)
			if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				continue
			pending.erase(destination)
			var target: PackedScene
			if status == ResourceLoader.THREAD_LOAD_LOADED:
				target = ResourceLoader.load_threaded_get(destination.travel_scene) as PackedScene
			elif ResourceLoader.has_cached(destination.travel_scene):
				# A neighbour preload may have collected this shared request first.
				target = load(destination.travel_scene) as PackedScene
			if target != null:
				_route_scene_cache[destination.travel_scene] = target
				if EXIT_CATALOG.has_waystone_arrival(target, destination.flag):
					routes.append(destination)
		if not pending.is_empty():
			await get_tree().process_frame
	if request_id == _route_request_id and is_instance_valid(_menu):
		routes.sort_custom(
			func(a: BuildingDefinition, b: BuildingDefinition) -> bool:
				return candidates.find(a) < candidates.find(b)
		)
		_available_routes = routes
		_menu.present(definition, artwork, _session, routes)


func _repair() -> void:
	if _busy:
		return
	_busy = true
	if definition.repair(_session):
		if _repair_marker != null:
			_repair_marker.set_active(false)
		_menu.hide()
		await _fx.play(_art, _show_state, TEXT.text(definition.display_name()), _player)
		# The finished building is shown, not its menu: the player returns to the room.
		_busy = false
		_close()
		return
	_busy = false
	_present()


func _travel(destination: BuildingDefinition) -> void:
	if _menu == null or _busy or not definition.is_restored(_session):
		return
	if (
		not _available_routes.has(destination)
		or not _session.map_progress.has_visited(destination.travel_scene)
		or not destination.is_restored(_session)
	):
		_present()
		_menu.show_travel_failure()
		return
	if not _session.travel_by_waystone(destination.travel_scene, destination.flag):
		_present()
		_menu.show_travel_failure()
		return
	_busy = true
	_menu.hide()
	_session.scene_transition_finished.connect(_on_travel_finished, CONNECT_ONE_SHOT)


func _on_travel_finished() -> void:
	# A successful trip removes this site with its room before the signal is emitted.
	_busy = false
	_menu.show()
	_present()
	_menu.show_travel_failure()


func _close() -> void:
	if _busy:
		return
	_route_request_id += 1
	_menu.hide()
	_menu.queue_free()
	_menu = null
	_player = null
	Input.mouse_mode = _previous_mouse_mode
	_reach.set_interaction_enabled(true)
	_session.exit_facility_menu()
	_update_repair_marker()


func _show_state() -> void:
	_art.frame = BUILT_FRAME if definition.is_restored(_session) else RUINED_FRAME
	_update_repair_marker()
	_shadow_material.set_shader_parameter(
		"frame_uv", Vector4(float(_art.frame) / _art.hframes, 0.0, 1.0 / _art.hframes, 1.0)
	)


func _update_repair_marker() -> void:
	if _repair_marker != null:
		_repair_marker.set_active(
			not definition.is_restored(_session) and _menu == null and not _busy
		)


func _configure_ground_shadow() -> void:
	# Shadow maps billboard toward the light instead of the camera, detaching the silhouette.
	_art.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var frame_pixels := Vector2(artwork.get_size()) / Vector2(_art.hframes, _art.vframes)
	var size_meters := frame_pixels * _art.pixel_size
	var corner := (_art.offset - frame_pixels * 0.5) * _art.pixel_size
	_shadow_material = ShaderMaterial.new()
	_shadow_material.shader = GROUND_SHADOW_SHADER
	_shadow_material.set_shader_parameter("sprite_texture", artwork)
	_shadow_material.set_shader_parameter(
		"sprite_rect", Vector4(corner.x, corner.y, size_meters.x, size_meters.y)
	)
	_shadow_material.set_shader_parameter("shadow_offset_per_meter", shadow_offset_per_meter)
	_shadow_material.set_shader_parameter("shadow_color", shadow_color)
	var shadow := MeshInstance3D.new()
	shadow.name = "GroundShadow"
	shadow.mesh = QuadMesh.new()
	shadow.material_override = _shadow_material
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bounds := AABB(Vector3(corner.x, 0.0, 0.0), Vector3(size_meters.x, 0.0, 0.0))
	for height: float in [corner.y, corner.y + size_meters.y]:
		var shift := shadow_offset_per_meter * height
		bounds = bounds.merge(
			AABB(Vector3(corner.x + shift.x, 0.0, shift.y), Vector3(size_meters.x, 0.0, 0.0))
		)
	shadow.custom_aabb = bounds.grow(SHADOW_BOUNDS_MARGIN_METERS)
	# Inherit source visibility so no intact shadow remains while fragments float in the air.
	_art.add_child(shadow)


func _on_story_flag_set(flag: StringName) -> void:
	# A paid repair reveals the new art only after all fragments have assembled.
	if flag == definition.flag and not _busy:
		_show_state()
