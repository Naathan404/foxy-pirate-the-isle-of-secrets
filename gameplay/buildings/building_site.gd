class_name BuildingSite
extends Node3D

const MENU: PackedScene = preload("res://gameplay/buildings/building_menu.tscn")
const ART_SHADER: Shader = preload("res://world/effects/camera_facing_art.gdshader")
const BUILT_FRAME := 1
const RUINED_FRAME := 0
const REACH_MARGIN_METERS := Vector3(4.0, 1.0, 4.0)
const PROMPT_CLEARANCE_METERS := 0.45

@export var definition: BuildingDefinition
@export var artwork: Texture2D
@export_range(0.2, 12.0, 0.1) var height_meters := 3.5
@export var footprint_meters := Vector2(2.4, 1.2)
@export var destinations: Array[BuildingDefinition] = []
## A rebuilt checkpoint can always send the player home, including before the Hub pad is paid.
@export var return_to_hub := false

var _menu: BuildingMenu
var _busy := false
var _previous_mouse_mode: Input.MouseMode

@onready var _session := get_node("/root/GameManager")
@onready var _art: Sprite3D = $Art
@onready var _body_shape: CollisionShape3D = $MovementBody/CollisionShape3D
@onready var _reach: NpcInteractionArea = $InteractionArea
@onready var _reach_shape: CollisionShape3D = $InteractionArea/CollisionShape3D
@onready var _fx: RepairEffect = $RepairEffect
@onready var _arrival: SceneChangeTrigger = $Arrival


func _ready() -> void:
	_art.texture = artwork
	_art.pixel_size = height_meters / artwork.get_height()
	_art.offset.y = artwork.get_height() * 0.5
	var material := ShaderMaterial.new()
	material.shader = ART_SHADER
	material.set_shader_parameter("sprite_texture", artwork)
	material.set_shader_parameter("billboard", true)
	_art.material_override = material
	var body := BoxShape3D.new()
	body.size = Vector3(footprint_meters.x, height_meters, footprint_meters.y)
	_body_shape.shape = body
	_body_shape.position.y = height_meters * 0.5
	var reach := BoxShape3D.new()
	reach.size = body.size + REACH_MARGIN_METERS
	_reach_shape.shape = reach
	_reach_shape.position.y = _body_shape.position.y
	_arrival.trigger_id = definition.flag
	_reach.set_prompt_text(definition.title)
	_reach.prompt_height = height_meters + PROMPT_CLEARANCE_METERS
	_reach.interaction_requested.connect(_inspect)
	_session.story_flag_set.connect(_on_story_flag_set)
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
	_previous_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_reach.set_interaction_enabled(false)
	_menu = MENU.instantiate() as BuildingMenu
	add_child(_menu)
	_menu.close_requested.connect(_close)
	_menu.repair_requested.connect(_repair)
	_menu.travel_requested.connect(_travel)
	_present()


func _present() -> void:
	var routes: Array[BuildingDefinition] = []
	if definition.is_restored(_session):
		for destination in destinations:
			if return_to_hub or destination.is_restored(_session):
				routes.append(destination)
	_menu.present(definition, artwork, _session, routes)


func _repair() -> void:
	if _busy:
		return
	_busy = true
	if definition.repair(_session):
		_menu.hide()
		await _fx.play(_art, _show_state)
		_menu.show()
	_busy = false
	_present()


func _travel(destination: BuildingDefinition) -> void:
	if _menu == null or _busy or not definition.is_restored(_session):
		return
	if not destinations.has(destination):
		return
	if not return_to_hub and not destination.is_restored(_session):
		return
	if not _session.travel_by_waystone(destination.travel_scene, destination.flag):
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
	_menu.hide()
	_menu.queue_free()
	_menu = null
	Input.mouse_mode = _previous_mouse_mode
	_reach.set_interaction_enabled(true)
	_session.exit_facility_menu()


func _show_state() -> void:
	_art.frame = BUILT_FRAME if definition.is_restored(_session) else RUINED_FRAME


func _on_story_flag_set(flag: StringName) -> void:
	# A paid repair reveals the new art at the hammer beat.
	if flag == definition.flag and not _busy:
		_show_state()
