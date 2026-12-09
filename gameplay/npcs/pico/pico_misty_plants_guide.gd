extends Node
## First visit to a Misty Swamp mud room: Pico flies in, warns about the mud and names the Gale
## Bulb as the first swamp plant, then leaves Foxy to try the others herself.

const UI := preload("res://gameplay/npcs/pico/pico_tutorial_ui.gd")
const COMPLETED := &"pico_misty_plants_taught"
const FLIGHT_SECONDS := 2.0
const LINES := [
	"PICO_MISTY_PLANTS_001",
	"PICO_MISTY_PLANTS_002",
	"FOXY_MISTY_PLANTS_003",
	"PICO_MISTY_PLANTS_004",
	"FOXY_MISTY_PLANTS_005",
	"PICO_MISTY_PLANTS_006",
	"FOXY_MISTY_PLANTS_007",
]

@export var room: BaseRoom
@export var player: Player
@export var pico_scene: PackedScene

var _manager: Node
var _ui: CanvasLayer
var _pico: Node3D
var _owns_control := false


func _ready() -> void:
	_manager = get_node("/root/GameManager")
	if _manager.has_story_flag(COMPLETED):
		queue_free()
		return
	if room == null or player == null or pico_scene == null:
		push_error("PicoMistyPlantsGuide: assign room, player and Pico scene.")
		return
	_begin.call_deferred()


func _exit_tree() -> void:
	_restore_control()


func _begin() -> void:
	while _manager.state != _manager.State.PLAYING:
		await _manager.state_changed
		if player.dead:
			return
	if player.dead or _manager.has_story_flag(COMPLETED):
		return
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
	_pico.arrive_beside(player.global_position, FLIGHT_SECONDS)
	await _pico.landed
	_pico.face_toward(player.global_position)
	_ui.say(PackedStringArray(LINES))
	await _ui.dialogue_finished
	_manager.set_story_flag(COMPLETED)
	_restore_control()
	_ui.hide()
	await _pico.depart_from(player.global_position, FLIGHT_SECONDS)
	_pico.queue_free()
	queue_free()


func _restore_control() -> void:
	if not _owns_control:
		return
	_owns_control = false
	if is_instance_valid(player):
		player.clear_gameplay_input()
		player.blocked = false
	if is_instance_valid(room):
		room.set_exits_locked(false)
