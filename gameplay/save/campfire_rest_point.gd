class_name CampfireRestPoint
extends Node3D
## Rest interaction of a campfire. Interacting opens a menu with REST, REST and SAVE and
## QUIT. In a room whose `safe_room` flag is on, resting refills HP and SP, makes this the
## respawn point and resets the visited rooms (enemies and breakables return, layouts
## reshuffle); REST and SAVE also writes the save afterwards. Elsewhere the campfire
## explains that it cannot be used and changes nothing. Entering a room never saves.
## A rest that restored HP ends with a meal: Foxy eats, stands up, and only then is it over.

## Emitted once the rest fade and the meal have finished, before the menu closes or shows a save
## result.
signal rested(player: Player)
signal save_finished(error: Error)
signal rest_started(player: Player)

const TEXT := preload("res://ui/localization/game_text.gd")
const REST_CAMERA_SCALE := 0.87
const CAMERA_BLEND_SECONDS := 0.85

@export var choice_message: String = "Rest by the fire to restore HP and stamina."
@export var unsafe_message: String = "This fire is too exposed. You cannot rest or save here."
@export var saved_message: String = "Game saved."
@export var rested_toast: String = "Rested · HP and stamina restored"
@export var resting_caption: String = "Foxy dozes beside the fire..."
@export var saving_caption: String = "Foxy writes the voyage into the log..."

var _resting_player: Player
var _saved_requested := false
var _save_error: Error = OK
var _presentation_active := false
var _eating := false
## The meal already ended with Foxy on her feet.
var _stood_up := false
var _visual_process_mode: Node.ProcessMode
var _camera_process_mode: Node.ProcessMode
var _interaction_process_mode: Node.ProcessMode
var _rest_camera: BoundedFollowCamera3D
var _camera_distance_scale := 1.0

@onready var _interaction: NpcInteractionArea = $InteractionArea
@onready var _spawn: Marker3D = $Spawn
@onready var _menu: RestMenu = $RestMenu


func _ready() -> void:
	_interaction.interaction_requested.connect(_on_interaction_requested)
	_menu.rest_requested.connect(choose_rest.bind(false))
	_menu.rest_and_save_requested.connect(choose_rest.bind(true))
	_menu.close_requested.connect(close_menu)


func _exit_tree() -> void:
	_end_presentation(true)
	if _menu.is_open() or _menu.is_fading():
		_menu.close()
		# No-op while GameManager is mid-transition: it resumes the tree itself.
		get_node("/root/GameManager").exit_rest_menu()


## The nearest room that owns this campfire, or null outside a room.
func get_room() -> BaseRoom:
	return BaseRoom.find_room(self)


## Stable reference used by saves and respawns: room scene plus path from the room root.
func get_location() -> Dictionary:
	var room := get_room()
	if room == null:
		return {}
	return {"scene": room.scene_file_path, "rest_point": String(room.get_path_to(self))}


## The room's `safe_room` flag is the only source of the save permission.
func is_save_allowed() -> bool:
	var room := get_room()
	return room != null and room.safe_room


## Where a loaded game places Foxy: beside the fire, clear of its collision.
func get_spawn_position() -> Vector3:
	return _spawn.global_position


func is_menu_open() -> bool:
	return _menu.is_open()


## True while the rest fade or the meal after it is running.
func is_resting() -> bool:
	return _menu.is_fading() or _eating


## Same path as pressing the interact key next to the fire: opens the choice menu.
func rest(player: Player) -> bool:
	if _menu.is_open() or _menu.is_fading() or not _can_player_interact(player):
		return false
	if not get_node("/root/GameManager").enter_rest_menu():
		return false
	_interaction.set_interaction_enabled(false)
	_resting_player = player
	_begin_presentation(player)
	_present_traveller(player)
	if not is_save_allowed():
		_menu.open_unavailable(unsafe_message)
		return true
	_menu.open_choices(choice_message, _describe_slot())
	get_node("/root/GameManager").quest_board.record_campfire(get_room().scene_file_path)
	return true


## Picks REST (`save` false) or REST and SAVE (`save` true) from the open menu.
func choose_rest(save: bool) -> bool:
	if not _menu.are_rest_choices_available() or is_resting():
		return false
	if is_instance_valid(_rest_camera):
		_rest_camera.zoom_follow_distance(
			_camera_distance_scale * REST_CAMERA_SCALE, CAMERA_BLEND_SECONDS
		)
	rest_started.emit(_resting_player)
	# The rest itself happens while the screen is black.
	_menu.play_rest_fade(
		_restore_while_dark.bind(_resting_player, save),
		_on_rest_finished.bind(_resting_player),
		saving_caption if save else resting_caption
	)
	return true


func close_menu() -> void:
	if not _menu.is_open() or _eating:
		return
	_menu.close()
	_end_presentation()
	_resting_player = null
	_interaction.set_interaction_enabled(true)
	get_node("/root/GameManager").exit_rest_menu()


func _restore_while_dark(player: Player, save: bool) -> void:
	get_node("/root/GameManager").room_states.begin_new_cycle(get_location())
	if is_instance_valid(player):
		if player.hp.get_current_hp() < player.hp.get_max_hp():
			_start_meal(player)
		player.hp.set_current_hp(player.hp.get_max_hp())
		player.stamina.set_current_sp(player.stamina.get_max_sp())
	_save_error = _write_save() if save else OK
	_saved_requested = save


## Starts in the dark, so the fire comes back into view with the fish in Foxy's hands.
func _start_meal(player: Player) -> void:
	if not is_instance_valid(player.performance) or not player.performance.eat_and_stand_up():
		return
	_eating = true
	player.visual.performance_ended.connect(_on_meal_finished.bind(player), CONNECT_ONE_SHOT)


func _on_meal_finished(player: Player) -> void:
	_eating = false
	_stood_up = true
	if _presentation_active and not _menu.is_fading():
		_complete_rest(player)


func _on_rest_finished(player: Player) -> void:
	if not _eating:
		_complete_rest(player)


func _complete_rest(player: Player) -> void:
	if is_instance_valid(_rest_camera):
		_rest_camera.zoom_follow_distance(_camera_distance_scale, CAMERA_BLEND_SECONDS)
	rested.emit(player)
	if not _saved_requested:
		close_menu()
		_menu.show_toast(rested_toast)
		return
	_present_traveller(player)
	var message := saved_message
	var slot_text: String = _read_slot().describe()
	if _save_error != OK:
		message = TEXT.text("GAME_TEXT_0695") % error_string(_save_error)
		slot_text = _read_slot().describe_for_overwrite()
	_menu.show_save_result(message, slot_text)
	save_finished.emit(_save_error)


# Saves the state after the refill, so the file holds the restored HP and SP.
func _write_save() -> Error:
	return get_node("/root/GameManager").save_game(self)


func _can_player_interact(player: Player) -> bool:
	return (
		is_instance_valid(player)
		and not player.dead
		and not player.is_gameplay_input_blocked()
		and not player.is_charm_casting()
	)


func _describe_slot() -> String:
	return _read_slot().describe_for_overwrite()


func _read_slot() -> SaveGameFile.ReadResult:
	return get_node("/root/GameManager").save_slot.read()


func _present_traveller(player: Player) -> void:
	var location := get_location()
	var place := SaveGameFile.describe_place(String(location.get("scene", "")))
	_menu.present_traveller(place, get_node("/root/GameManager").save_slot.number, player)


func _on_interaction_requested(interactor: Player) -> void:
	rest(interactor)


func _begin_presentation(player: Player) -> void:
	# Keep only art and camera alive while the world and gameplay remain paused.
	player.weapon_controller.cancel()
	var facing := global_position - player.global_position
	facing.y = 0.0
	if not facing.is_zero_approx():
		player.last_facing_direction = facing.normalized()
	player.hold_for_dialogue()
	player.play_directional_animation("idle")
	if is_instance_valid(player.performance):
		player.performance.sit_down(is_save_allowed())
	_interaction_process_mode = _interaction.process_mode
	_interaction.process_mode = Node.PROCESS_MODE_ALWAYS
	_visual_process_mode = player.visual.process_mode
	player.visual.process_mode = Node.PROCESS_MODE_ALWAYS
	_rest_camera = player.camera as BoundedFollowCamera3D
	if is_instance_valid(_rest_camera):
		_camera_process_mode = _rest_camera.process_mode
		_camera_distance_scale = _rest_camera.follow_distance_scale
		_rest_camera.process_mode = Node.PROCESS_MODE_ALWAYS
	_stood_up = false
	_presentation_active = true


func _end_presentation(immediate: bool = false) -> void:
	if not _presentation_active:
		return
	_presentation_active = false
	_eating = false
	_interaction.process_mode = _interaction_process_mode
	if is_instance_valid(_resting_player) and is_instance_valid(_resting_player.visual):
		_resting_player.visual.process_mode = _visual_process_mode
		var must_stand := not immediate and not _stood_up
		if must_stand and is_instance_valid(_resting_player.performance):
			_resting_player.performance.stand_up()
	if is_instance_valid(_rest_camera):
		_rest_camera.zoom_follow_distance(
			_camera_distance_scale, 0.0 if immediate else CAMERA_BLEND_SECONDS
		)
		_rest_camera.process_mode = _camera_process_mode
	_rest_camera = null
