class_name PicoMistyPlantsGuide
extends Node
## First visit to a Misty Swamp mud room: Pico flies in, warns about the mud and points out the
## Gale Bulb. SeraphinaMistWarning calls him in right after its scene; otherwise he comes once
## Foxy nears the plant.

const UI := preload("res://gameplay/npcs/pico/pico_tutorial_ui.gd")
const COMPLETED := &"pico_misty_plants_taught"
const FLIGHT_SECONDS := 2.0
const PLANT_START_SCALE := 0.05
const PLANT_GROW_SECONDS := 0.9
## Right after the shape in the mist has left: he dodges the matter and changes the subject.
const AFTER_WARNING_LINES: PackedStringArray = [
	"PICO_MISTY_MIST_001",
	"FOXY_MISTY_MIST_002",
	"PICO_MISTY_MIST_003",
]
## Runs that never met the shape, or left before Pico came.
const MUD_LINES: PackedStringArray = [
	"PICO_MISTY_PLANTS_001",
	"PICO_MISTY_PLANTS_002",
]
const PLANT_LINES: PackedStringArray = ["PICO_MISTY_MIST_004"]
## Called after Pico while he is already flying off.
const PARTING_LINES: PackedStringArray = ["FOXY_MISTY_MIST_005"]
const PARTING_DELAY_SECONDS := 0.5

@export var room: BaseRoom
@export var player: Player
@export var pico_scene: PackedScene
## The plant stays hidden and untouchable until Pico names it, then grows in.
@export var plant: Node3D
## Pico appears once Foxy walks within this distance of `trigger_position` (world metres).
@export var trigger_position := Vector3.ZERO
@export_range(0.5, 20.0, 0.5, "suffix:m") var trigger_radius_meters: float = 2.5
## Trigger on a band across the whole room (|x - trigger x| <= radius) instead of a circle, so
## Foxy cannot walk around it on the way through a horizontal room.
@export var trigger_across_room := false
## With trigger_across_room, Pico perches no farther than this from trigger_position on z, so
## she lands on dry ground even when Foxy walks along the island edge.
@export_range(0.0, 20.0, 0.5, "suffix:m") var perch_max_z_offset_meters: float = 4.0
## Pico does not cut into a fight: she waits until no enemy is this close to Foxy.
@export_range(0.0, 20.0, 0.5, "suffix:m") var quiet_radius_meters: float = 8.0
## Where Pico perches relative to Foxy: up the screen, so no tree stands in front of her.
@export var perch_offset := Vector3(-2.0, 0.0, -2.5)

var _manager: Node
var _ui: CanvasLayer
var _pico: Node3D
var _owns_control := false
var _has_started := false
var _plant_layers := {}


func _ready() -> void:
	_manager = get_node("/root/GameManager")
	if _manager.has_story_flag(COMPLETED):
		queue_free()
		return
	if room == null or player == null or pico_scene == null:
		push_error("PicoMistyPlantsGuide: assign room, player and Pico scene.")
		return
	_hide_plant()
	_begin.call_deferred()


func _exit_tree() -> void:
	_restore_control()
	_show_plant()


func _begin() -> void:
	# The room can be left (and this guide freed) while either wait is still pending.
	while _manager.state != _manager.State.PLAYING:
		await _manager.state_changed
		if not _can_continue():
			return
	while _can_continue() and not _has_started and not _is_near_plant():
		await get_tree().physics_frame
	while _can_continue() and not _has_started and _is_fighting():
		await get_tree().physics_frame
	if _has_started or not _can_continue():
		return
	await _teach(MUD_LINES, PackedStringArray())


## Pico comes down at once and talks about the shape Foxy has just met. Returns once he is out
## of view and Foxy is free again.
func play_after_warning() -> void:
	if _has_started or not _can_continue():
		return
	await _teach(AFTER_WARNING_LINES, PARTING_LINES)


func _teach(intro_lines: PackedStringArray, parting_lines: PackedStringArray) -> void:
	_has_started = true
	_owns_control = true
	player.hold_for_dialogue()
	player.blocked = true
	room.set_exits_locked(true)
	_ui = UI.new()
	_ui.starts_with_closed_eyes = false
	_ui.watched_node = player
	add_child(_ui)
	_pico = pico_scene.instantiate()
	_pico.set("start_airborne", true)
	room.add_child(_pico)
	_ui.speech_changed.connect(_pico.set_speaking)
	var perch: Vector3 = _pico.find_perch(
		_perch_position() + _pico.PERCH_OFFSET, player.global_position
	)
	_pico.enter_towards(perch, player.global_position)
	_pico.fly_to(perch, FLIGHT_SECONDS)
	await _pico.landed
	_pico.face_toward(player.global_position)
	_ui.say(intro_lines)
	await _ui.dialogue_finished
	await _grow_plant()
	_ui.say(PLANT_LINES)
	await _ui.dialogue_finished
	_manager.set_story_flag(COMPLETED)
	if parting_lines.is_empty():
		_restore_control()
	_send_pico_off()
	if not parting_lines.is_empty():
		await create_tween().tween_interval(PARTING_DELAY_SECONDS).finished
		_ui.say(parting_lines)
		await _ui.dialogue_finished
		_restore_control()
	if is_instance_valid(_pico):
		await _pico.tree_exited
	queue_free()


func _send_pico_off() -> void:
	await _pico.depart_from(player.global_position)
	_pico.queue_free()


func _can_continue() -> bool:
	return is_inside_tree() and is_instance_valid(player) and not player.dead


func _perch_position() -> Vector3:
	var perch := player.global_position + perch_offset
	if trigger_across_room:
		perch.z = clampf(
			perch.z,
			trigger_position.z - perch_max_z_offset_meters,
			trigger_position.z + perch_max_z_offset_meters
		)
	return perch


func _is_near_plant() -> bool:
	var offset := trigger_position - player.global_position
	if trigger_across_room:
		return absf(offset.x) <= trigger_radius_meters
	offset.y = 0.0
	return offset.length() <= trigger_radius_meters


func _is_fighting() -> bool:
	for node in get_tree().get_nodes_in_group(&"enemy"):
		var enemy := node as EnemyBase
		if enemy == null or enemy.dead:
			continue
		if enemy.global_position.distance_to(player.global_position) <= quiet_radius_meters:
			return true
	return false


func _hide_plant() -> void:
	if plant == null:
		return
	plant.visible = false
	for body: CollisionObject3D in plant.find_children("*", "CollisionObject3D", true, false):
		_plant_layers[body] = [body.collision_layer, body.collision_mask]
		body.collision_layer = 0
		body.collision_mask = 0


func _show_plant() -> void:
	if plant == null or not is_instance_valid(plant):
		return
	plant.visible = true
	for body: CollisionObject3D in _plant_layers:
		if is_instance_valid(body):
			body.collision_layer = _plant_layers[body][0]
			body.collision_mask = _plant_layers[body][1]
	_plant_layers.clear()


func _grow_plant() -> void:
	if plant == null:
		return
	var full_scale := plant.scale
	plant.scale = full_scale * PLANT_START_SCALE
	_show_plant()
	var grow := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	grow.tween_property(plant, "scale", full_scale, PLANT_GROW_SECONDS)
	await grow.finished


func _restore_control() -> void:
	if not _owns_control:
		return
	_owns_control = false
	if is_instance_valid(player):
		player.clear_gameplay_input()
		player.blocked = false
	if is_instance_valid(room):
		room.set_exits_locked(false)
