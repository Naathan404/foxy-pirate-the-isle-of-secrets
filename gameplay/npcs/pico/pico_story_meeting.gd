class_name PicoStoryMeeting
extends Node
## A story talk with Pico on the road: once Foxy is free to be interrupted, the camera closes
## in, Pico flies down, the two talk and he leaves. It plays once per run (`done_flag`).
##
## Start it with `begin()`, or give it a `seal` to start when that exit opens. A seal already
## open on arrival (a loaded game) starts it again until the talk has been finished.

signal finished

const UI := preload("res://gameplay/npcs/pico/pico_tutorial_ui.gd")
const CUTSCENE_STAGE := preload("res://world/biomes/coral_valley/boss_arena/boss_cutscene_stage.gd")
const FLIGHT_SECONDS := 2.0
const ARRIVAL_OFFSET := Vector3(-12.0, 8.0, 4.0)
const PERCH_OFFSET := Vector3(-2.4, 0.0, -0.8)
const DEPARTURE_OFFSET := Vector3(14.0, 16.0, -24.0)
const CAMERA_FOV_SCALE := 0.82
const CAMERA_SECONDS := 1.0
const RELEASE_CAMERA_SECONDS := 0.7

@export var room: BaseRoom
@export var pico_scene: PackedScene
## Story flag set once the talk is over.
@export var done_flag: StringName = &""
## Dialogue keys in order; keys starting with FOXY_ are spoken by Foxy.
@export var lines: PackedStringArray = []
## Optional: opening this exit starts the talk.
@export var seal: ExitSeal
## Optional boss encounter id: once that boss is down the warning would come too late.
@export var skip_after_boss: StringName = &""
## Free moment before taking over, so what triggered the talk can be seen.
@export_range(0.0, 5.0, 0.1, "suffix:s") var settle_seconds: float = 1.6

var _waited_seconds: float = 0.0
var _player: Player
var _stage: CUTSCENE_STAGE
var _ui: CanvasLayer
var _pico: Node3D
var _owns_control: bool = false
var _old_tutorial_active: bool = false
var _old_tutorial_actions := PackedStringArray()

@onready var _session: Node = get_node("/root/GameManager")


func _ready() -> void:
	set_physics_process(false)
	if room == null or pico_scene == null or done_flag.is_empty() or lines.is_empty():
		push_error("PicoStoryMeeting: assign the room, Pico, a done flag and the lines.")
		return
	if is_done() or _is_too_late():
		return
	# Built now so the dialogue box is warm before the first line.
	_stage = CUTSCENE_STAGE.new()
	add_child(_stage)
	if seal == null:
		return
	seal.opened.connect(begin)
	if seal.is_open():
		begin()


func _physics_process(delta: float) -> void:
	var player := _session.player as Player
	if not _can_take_over(player):
		_waited_seconds = 0.0
		return
	_waited_seconds += delta
	if _waited_seconds >= settle_seconds:
		set_physics_process(false)
		_play(player)


func _exit_tree() -> void:
	_restore_control()


func is_done() -> bool:
	return get_node("/root/GameManager").has_story_flag(done_flag)


## Queues the talk; it starts after `settle_seconds` of Foxy being free.
func begin() -> void:
	if is_done() or _is_too_late() or _owns_control or _stage == null:
		return
	_waited_seconds = 0.0
	set_physics_process(true)


## The lines of this talk; subclasses add reminders that depend on what Foxy carries.
func _compose_lines(_player_now: Player) -> PackedStringArray:
	return lines


func _is_too_late() -> bool:
	if skip_after_boss.is_empty():
		return false
	var encounters: Dictionary = get_node("/root/GameManager").boss_encounters
	return bool(encounters.get(skip_after_boss, {}).get("defeated", false))


# Waits out the room fade, menus, falls and any dialogue already on screen.
func _can_take_over(player: Player) -> bool:
	if not is_instance_valid(player) or player.dead or player.blocked:
		return false
	if player.is_gameplay_input_blocked() or not player.is_on_floor():
		return false
	if _session.state != _session.State.PLAYING:
		return false
	var dialogic := get_node_or_null("/root/Dialogic")
	return dialogic == null or dialogic.get("current_timeline") == null


func _play(player: Player) -> void:
	_take_control(player)
	_ui = UI.new()
	_ui.starts_with_closed_eyes = false
	_ui.watched_node = player
	add_child(_ui)
	_pico = pico_scene.instantiate()
	_pico.start_airborne = true
	room.add_child(_pico)
	_pico.global_position = player.global_position + ARRIVAL_OFFSET
	_ui.speech_changed.connect(_pico.set_speaking)
	var perch := player.global_position + PERCH_OFFSET
	_stage.frame_camera(player.global_position.lerp(perch, 0.5), CAMERA_FOV_SCALE, CAMERA_SECONDS)
	_pico.fly_to(perch, FLIGHT_SECONDS)
	await _pico.landed
	_pico.face_toward(player.global_position)
	_ui.say(_compose_lines(player))
	await _ui.dialogue_finished
	_session.set_story_flag(done_flag)
	_restore_control()
	_ui.queue_free()
	_pico.fly_to(_pico.global_position + DEPARTURE_OFFSET, FLIGHT_SECONDS)
	await _pico.landed
	_pico.queue_free()
	finished.emit()


func _take_control(player: Player) -> void:
	_player = player
	_old_tutorial_active = player.tutorial_active
	_old_tutorial_actions = player.tutorial_actions.duplicate()
	_stage.begin(player)
	player.tutorial_active = true
	player.tutorial_actions = PackedStringArray()
	room.set_exits_locked(true)
	_owns_control = true


func _restore_control() -> void:
	if not _owns_control:
		return
	_owns_control = false
	if is_instance_valid(_stage):
		_stage.finish(RELEASE_CAMERA_SECONDS)
	if is_instance_valid(_player):
		_player.clear_gameplay_input()
		_player.tutorial_active = _old_tutorial_active
		_player.tutorial_actions = _old_tutorial_actions
	if is_instance_valid(room):
		room.set_exits_locked(false)
