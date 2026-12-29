# gdlint: disable=max-public-methods
extends Node
## Quản lý trạng thái gameplay và truy cập Player

signal player_changed(active_player: Player)
signal state_changed(new_state: State)
signal story_flag_set(flag: StringName)
signal stone_table_key_changed(key_id: StringName, placed: bool)
signal scene_transition_finished
## Successful travel between scenes, excluding Continue and respawn.
signal room_travel_finished(source_scene: String)
signal room_travel_held
## Foxy is back at a campfire after dying; the screen is about to fade in.
signal player_respawned
signal room_travel_released
## Emitted after a Continue transition settles; `error` is OK only when the saved room,
## campfire and progress were all restored.
signal saved_game_loaded(error: Error)

enum State { PLAYING, INVENTORY, TRANSITION, PAUSE_MENU, WORLD_MAP, REST_MENU, FACILITY_MENU }

const TRANSITION_OVERLAY := preload("res://ui/scene_transition.tscn")
const PLAYER_SCENE_STATE := preload("res://core/autoload/player_scene_state.gd")
const SESSION_ROLLBACK := preload("res://core/autoload/session_rollback.gd")
const UNSAVED_PROGRESS := preload("res://gameplay/save/unsaved_progress.gd")
const DEATH_RECOVERY := preload("res://gameplay/economy/death_gold_recovery.gd")
const ARRIVAL_RENDER := preload("res://core/utils/arrival_render.gd")
const SHADER_CACHE_SEED := preload("res://core/utils/shader_cache_seed.gd")
const EXIT_CATALOG := preload("res://world/components/scene_exit_catalog.gd")
const BACKGROUND_SCENE_LOADER := preload("res://core/autoload/background_scene_loader.gd")
const WAYSTONE_FX := preload("res://gameplay/buildings/waystone_travel_fx.tscn")
const WAYSTONE_FADE := Color(0.023, 0.12, 0.14)
const WAYSTONE_DEPART := preload("res://assets/audio/ui/charm_absorb.wav")
const WAYSTONE_ARRIVE := preload("res://assets/audio/ui/charm_reveal.wav")
## Loaded at runtime: its quest resources name classes that in turn name this autoload.
const STORY_QUEST_TRACKER_PATH := "res://gameplay/quests/story/story_quest_tracker.gd"
const PICO_CORAL_ENCOUNTER_PATH := "res://gameplay/npcs/pico/pico_coral_encounter.tscn"
const PICO_MISTY_ENCOUNTER_PATH := "res://gameplay/npcs/pico/pico_misty_encounter.tscn"
const ROOM_TRAVEL_HOLD_GROUP := &"room_travel_hold"
const SAVE_DIRECTORY := "user://saves"
const SAVE_SLOT_COUNT := 3
const STONE_TABLE_FLAGS := {
	&"key_ember": &"stone_table.ember",
	&"key_tide": &"stone_table.tide",
	&"key_flora": &"stone_table.flora",
	&"key_gale": &"stone_table.gale",
}
const BIOMES_ROOT := "res://world/biomes/"
## Frames that bring a visible chart up to date before the main thread works for longer.
const CHART_UPDATE_FRAMES := 2
const ROOM_RENDER_SWEEP := preload("res://world/biomes/base/room_render_sweep.gd")
## Loaded at runtime: the effect classes it draws name this autoload.
const EFFECT_WARMUP_PATH := "res://gameplay/enemies/enemy_effect_warmup.gd"
const TRANSITION_DEPART: AudioStream = preload("res://assets/audio/ui/scene_depart.wav")
const TRANSITION_ARRIVE: AudioStream = preload("res://assets/audio/ui/scene_arrive.wav")
const TRANSITION_DEPART_VOLUME_DB := -16.0
const TRANSITION_ARRIVE_VOLUME_DB := -19.0

@export_file("*.tscn") var main_menu_scene: String = "res://ui/main_menu/main_menu.tscn"
## Where Foxy respawns before resting at any campfire: its first campfire.
@export_file("*.tscn")
var fallback_rest_scene: String = "res://world/biomes/hub/map/castaway_cove.tscn"
@export_range(0.01, 2.0, 0.01) var fade_out_seconds: float = 0.3
@export_range(0.01, 2.0, 0.01) var fade_in_seconds: float = 0.35
## Travel within one area shows the loading chart only if the room takes longer than this.
@export_range(0.0, 5.0, 0.1, "suffix:s") var chart_delay_seconds: float = 1.5
## A background load whose progress has not moved for this long is finished on the main
## thread: a threaded load has been seen to stay in progress forever.
@export_range(2.0, 120.0, 1.0, "suffix:s") var load_stall_seconds: float = 15.0
## The textures of neighbouring rooms load while the screen is still covered, for at most this
## long: sending them to the GPU on the main thread drops frames once Foxy is playing. The rest
## of those rooms loads in the background after the fade-in.
@export_range(0.0, 5.0, 0.1, "suffix:s") var neighbor_cover_seconds: float = 1.0

var player: Player
var inventory: Inventory
var unsaved_progress: Node
var gold_wallet: GoldWallet = GoldWallet.new()
var death_recovery: Node
var pico_coral_encounter: Node
var pico_misty_encounter: Node
var quest_board := QuestBoardProgress.new()
## Main objectives, side quests and rumors; see `story_quest_tracker.gd`.
var story_quests: Node
var map_progress: MapProgress = MapProgress.new()
## Last map layer viewed in this run; empty means the world chart. Never saved to disk.
var last_world_map_biome_id: StringName = &""
var state: State = State.PLAYING
## Encounter state survives scene changes for the current game session.
var boss_encounters: Dictionary[StringName, Dictionary] = {}
## Set by a rematch request: the next visit of that arena builds the fight again. Never saved.
var rematch_encounter_id: StringName = &""
## Story progress for this session, e.g. which biomes are open. In memory only, like Gold.
var story_flags: Dictionary[StringName, bool] = {}
# Debug-only progression flag. Each map owns a fresh Player scene, so keep the
# HUD grant state on the autoload instead of on the scene-local CharmRegistry.
var debug_all_charms_granted: bool = false
## Every save slot in menu order. Tests swap them for slots in their own directory.
var save_slots: Array[SaveGameFile] = SaveGameFile.create_slots(SAVE_DIRECTORY, SAVE_SLOT_COUNT)
## The slot of the current run: campfires write it and Continue loads it.
var save_slot: SaveGameFile = save_slots[0]
## The slot whose file holds the current run: it was saved to or loaded from. Null in a new
## run, when the file in the active slot may still belong to an older one.
var run_save_slot: SaveGameFile
## Visited-room changes and the campfire of the latest rest; see RoomStateRegistry.
var room_states: RoomStateRegistry = RoomStateRegistry.new()
## Trigger of the current room Foxy walked in through; empty after a respawn, a load or a
## new game. A fall into the void puts her back at this door.
var arrival_trigger_id: StringName = &""
## Rooms the current room's exits lead to, read after each arrival so walking through an exit
## does not wait on the disk. Other code loads scenes in the background only through it.
var scene_loader: BackgroundSceneLoader
var _transition_pending: bool = false
var _difficulty_id: StringName = DifficultyCatalog.DEFAULT_ID
## Validated save payload consumed by the next scene transition (Continue).
var _pending_load: Dictionary = {}
## Campfire the next transition places Foxy at after a death (empty path: first one).
var _pending_respawn_point: Variant = null
var _transition_overlay: CanvasLayer
var _fade_rect: ColorRect
var _loading_screen: VoyageLoadingScreen
var _render: ARRIVAL_RENDER


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SHADER_CACHE_SEED.write_missing()
	_transition_overlay = TRANSITION_OVERLAY.instantiate() as CanvasLayer
	add_child(_transition_overlay)
	story_quests = (load(STORY_QUEST_TRACKER_PATH) as GDScript).new() as Node
	story_quests.name = "StoryQuests"
	add_child(story_quests)
	quest_board.availability = func(quest: BoardQuest) -> bool: return quest.is_available(self)
	_fade_rect = _transition_overlay.get_node("Fade") as ColorRect
	_loading_screen = _transition_overlay.get_node("LoadingScreen") as VoyageLoadingScreen
	_render = ARRIVAL_RENDER.new(get_tree(), _loading_screen)
	death_recovery = DEATH_RECOVERY.new()
	death_recovery.name = "DeathGoldRecovery"
	add_child(death_recovery)
	death_recovery.setup(self)
	pico_coral_encounter = (load(PICO_CORAL_ENCOUNTER_PATH) as PackedScene).instantiate()
	add_child(pico_coral_encounter)
	pico_misty_encounter = (load(PICO_MISTY_ENCOUNTER_PATH) as PackedScene).instantiate()
	add_child(pico_misty_encounter)
	unsaved_progress = UNSAVED_PROGRESS.new()
	unsaved_progress.name = "UnsavedProgress"
	add_child(unsaved_progress)
	scene_loader = BACKGROUND_SCENE_LOADER.new()
	scene_loader.name = "BackgroundSceneLoader"
	add_child(scene_loader)


func register_player(active_player: Player) -> void:
	if not is_instance_valid(active_player) or player == active_player:
		return
	if is_instance_valid(player) and is_instance_valid(player.inventory_ui):
		player.inventory_ui.close_inventory(true)
	if is_instance_valid(inventory):
		inventory.item_picked_up.disconnect(quest_board.record_pickup)
	player = active_player
	inventory = player.get_node_or_null("Inventory") as Inventory
	if inventory != null:
		inventory.item_picked_up.connect(quest_board.record_pickup)
	# Foxy is instanced in each room scene, so its owner is the room the player is in.
	if is_instance_valid(player.owner):
		map_progress.enter_room(player.owner.scene_file_path)
	if are_charms_debug_granted() and is_instance_valid(player.charm_socket_manager):
		player.charm_socket_manager.debug_set_all_charms(true)
	CroakUpgrades.apply(player, self)
	player_changed.emit(player)


func set_debug_all_charms_granted(granted: bool) -> void:
	if not OS.is_debug_build():
		return
	debug_all_charms_granted = granted


## Every Charm came from the debug button, so owning one is not a story event. Always false in
## release builds.
func are_charms_debug_granted() -> bool:
	return OS.is_debug_build() and debug_all_charms_granted


func unregister_player(departing_player: Player) -> void:
	# Player cũ rời scene không được xóa tham chiếu đến Player mới
	if player != departing_player:
		return
	exit_inventory()
	if is_instance_valid(inventory):
		inventory.item_picked_up.disconnect(quest_board.record_pickup)
	player = null
	inventory = null
	player_changed.emit(null)


func enter_inventory() -> bool:
	if _transition_pending or state != State.PLAYING or get_tree().paused:
		return false
	if is_instance_valid(player):
		player.clear_gameplay_input()
	state = State.INVENTORY
	get_tree().paused = true
	state_changed.emit(state)
	return true


func exit_inventory() -> void:
	if state != State.INVENTORY:
		return
	state = State.PLAYING
	get_tree().paused = false
	state_changed.emit(state)


## The pause menu owns the tree pause the same way the inventory does.
func enter_pause_menu() -> bool:
	return _enter_menu_state(State.PAUSE_MENU)


func exit_pause_menu() -> void:
	_exit_menu_state(State.PAUSE_MENU)


func enter_world_map() -> bool:
	if is_instance_valid(player) and not player.is_action_allowed(&"world_map"):
		return false
	return _enter_menu_state(State.WORLD_MAP)


func exit_world_map() -> void:
	_exit_menu_state(State.WORLD_MAP)


## A campfire rest menu owns the pause like the other full-screen menus.
func enter_rest_menu() -> bool:
	return _enter_menu_state(State.REST_MENU)


func exit_rest_menu() -> void:
	_exit_menu_state(State.REST_MENU)


func enter_facility_menu() -> bool:
	return _enter_menu_state(State.FACILITY_MENU)


func exit_facility_menu() -> void:
	_exit_menu_state(State.FACILITY_MENU)


## Makes another slot the one this run saves to and loads from.
func select_save_slot(index: int) -> bool:
	if _transition_pending or index < 0 or index >= save_slots.size():
		return false
	save_slot = save_slots[index]
	return true


## Replaces the slot list, e.g. with slots in a test directory.
func use_save_slots(slots: Array[SaveGameFile], active_index: int = 0) -> void:
	save_slots = slots
	save_slot = slots[active_index]


## Writes the active slot from a campfire. Only a campfire whose room has `safe_room` enabled may
## save, and only for the Player standing in that room. The previous save is kept on error.
func save_game(rest_point: CampfireRestPoint) -> Error:
	if _transition_pending:
		return ERR_BUSY
	if not is_instance_valid(rest_point) or not rest_point.is_inside_tree():
		return ERR_INVALID_PARAMETER
	if not rest_point.is_save_allowed():
		return ERR_UNAUTHORIZED
	var room := rest_point.get_room()
	if not is_instance_valid(player) or player.dead or not room.is_ancestor_of(player):
		return ERR_UNAVAILABLE
	if room.scene_file_path.is_empty():
		return ERR_UNCONFIGURED
	# The save holds the quests as they stand now, not as of the last periodic check.
	story_quests.refresh()
	var location := rest_point.get_location()
	var payload := GameSaveSnapshot.capture(
		player, location, self, _get_merchant_progress(), _get_note_progress()
	)
	var problem := GameSaveSnapshot.validate(payload)
	if not problem.is_empty():
		push_warning("GameManager: refusing to write an invalid save: %s" % problem)
		return ERR_INVALID_DATA
	var error := save_slot.write(payload)
	if error == OK:
		run_save_slot = save_slot
		unsaved_progress.mark_saved(payload)
	return error


## Writes already-earned story flags and the explored map into this run's save, so they survive
## quitting before the next rest. Gold, items and the respawn point stay as the last rest left them.
func keep_flags_in_save(flags: Array[StringName]) -> void:
	if run_save_slot != save_slot:
		return
	var earned: Array[String] = []
	for flag: StringName in flags:
		if has_story_flag(flag):
			earned.append(String(flag))
	var error: Error = save_slot.add_progress(earned, map_progress.get_visited_rooms())
	if error != OK:
		push_warning("GameManager: could not keep %s in the save: %s" % [earned, error])


## The exit reminder compares the same data a campfire writes, without changing the save.
func capture_progress_for_exit() -> Dictionary:
	if not is_instance_valid(player):
		return {}
	story_quests.refresh()
	return GameSaveSnapshot.capture(
		player, {}, self, _get_merchant_progress(), _get_note_progress()
	)


## Starts the transition to the saved campfire. Returns OK when it was accepted; the result
## of the load itself arrives through `saved_game_loaded`. A `source` other than the active slot
## is only read; the run starts from it and rests save into the active slot.
func load_saved_game(source: SaveGameFile = save_slot) -> Error:
	if _transition_pending:
		return ERR_BUSY
	var saved := source.read()
	if saved.error != OK:
		return saved.error
	var scene_path := GameSaveSnapshot.get_scene_path(saved.payload)
	if not ResourceLoader.exists(scene_path, "PackedScene"):
		return ERR_FILE_NOT_FOUND
	_pending_load = saved.payload
	if not change_scene(scene_path):
		_pending_load = {}
		return ERR_CANT_OPEN
	return OK


## New Game never inherits the last run: session state and the merchant/note stores reset.
## The active slot's file is kept until the player saves into it.
func start_new_game(
	scene_path: String, difficulty: StringName = DifficultyCatalog.DEFAULT_ID
) -> bool:
	if (
		_transition_pending
		or not DifficultyCatalog.is_valid(difficulty)
		or not ResourceLoader.exists(scene_path, "PackedScene")
	):
		return false
	reset_session()
	_difficulty_id = difficulty
	_get_merchant_progress().reset_progress()
	_get_note_progress().reset_progress()
	# The outgoing Player may still exist, but none of its progress belongs to the new run.
	_request_scene_transition(scene_path, false, &"", false)
	return true


func has_story_flag(flag: StringName) -> bool:
	return story_flags.get(flag, false)


func get_difficulty_id() -> StringName:
	return _difficulty_id


func get_difficulty_profile() -> DifficultyProfile:
	return DifficultyCatalog.get_profile(_difficulty_id)


func set_story_flag(flag: StringName) -> void:
	if not flag.is_empty() and not has_story_flag(flag):
		story_flags[flag] = true
		story_flag_set.emit(flag)


func has_stone_table_key(key_id: StringName) -> bool:
	var flag: StringName = STONE_TABLE_FLAGS.get(key_id, &"")
	return not flag.is_empty() and has_story_flag(flag)


## This records a key already placed on the table, independent of the inventory item.
func set_stone_table_key(key_id: StringName, placed: bool) -> bool:
	var flag: StringName = STONE_TABLE_FLAGS.get(key_id, &"")
	if flag.is_empty():
		push_error("GameManager: unknown stone table key '%s'" % key_id)
		return false
	if has_story_flag(flag) == placed:
		return true
	if placed:
		set_story_flag(flag)
	else:
		story_flags.erase(flag)
	stone_table_key_changed.emit(key_id, placed)
	return true


## Full-screen menus pause the tree only when nothing else owns it.
func _enter_menu_state(menu_state: State) -> bool:
	if _transition_pending or state != State.PLAYING or get_tree().paused:
		return false
	if is_instance_valid(player):
		player.clear_gameplay_input()
	state = menu_state
	get_tree().paused = true
	state_changed.emit(state)
	return true


func _exit_menu_state(menu_state: State) -> void:
	if state != menu_state:
		return
	if is_instance_valid(player):
		player.clear_gameplay_input()
	state = State.PLAYING
	get_tree().paused = false
	state_changed.emit(state)


## Leaves the current run for the main menu; returns whether the transition was accepted.
func return_to_main_menu() -> bool:
	return change_scene(main_menu_scene)


## Forgets the in-memory run (wallet, explored rooms, room changes, latest rest, story
## flags, boss encounters, debug grants). Saved files are untouched.
func reset_session() -> void:
	unsaved_progress.reset()
	run_save_slot = null
	_difficulty_id = DifficultyCatalog.DEFAULT_ID
	death_recovery.reset()
	gold_wallet = GoldWallet.new()
	quest_board.restore(QuestBoardProgress.UNREPAIRED)
	map_progress = MapProgress.new()
	last_world_map_biome_id = &""
	room_states = RoomStateRegistry.new()
	story_flags.clear()
	if story_quests != null:
		story_quests.reset()
	boss_encounters.clear()
	rematch_encounter_id = &""
	debug_all_charms_granted = false


## Death works like resting: the rooms start a new cycle and Foxy comes back beside the
## campfire of the latest rest (the first campfire before any rest) with full HP and SP,
## keeping all progress. Returns whether the transition was accepted.
func respawn_at_last_rest() -> bool:
	if _transition_pending:
		return false
	var location := room_states.rest_location
	var scene_path := String(location.get("scene", ""))
	var rest_point := NodePath(String(location.get("rest_point", "")))
	if not ResourceLoader.exists(scene_path, "PackedScene"):
		scene_path = fallback_rest_scene
		rest_point = NodePath()
	if not ResourceLoader.exists(scene_path, "PackedScene"):
		push_error("GameManager: không có scene lửa trại để hồi sinh.")
		return false
	room_states.begin_new_cycle(location)
	_pending_respawn_point = rest_point
	_request_scene_transition(scene_path, true)
	return true


## Returns whether the request was accepted; completion is signalled after fade-in.
func change_scene(scene_path: String, destination_trigger_id: StringName = &"") -> bool:
	if _transition_pending or not ResourceLoader.exists(scene_path, "PackedScene"):
		return false
	if is_room_travel_held():
		room_travel_held.emit()
		return false
	_request_scene_transition(scene_path, false, destination_trigger_id)
	return true


## Reloads the arena for a rematch and places Foxy at `trigger_id`. A lost rematch brings her
## back to `rest_location`. Returns whether the transition was accepted.
func begin_boss_rematch(
	encounter_id: StringName, scene_path: String, trigger_id: StringName, rest_location: Dictionary
) -> bool:
	if not change_scene(scene_path, trigger_id):
		return false
	# The transition is deferred, so both are in place before the arena is built.
	rematch_encounter_id = encounter_id
	room_states.rest_location = rest_location.duplicate()
	return true


## True once, for the arena that was asked to fight again.
func take_boss_rematch(encounter_id: StringName) -> bool:
	if encounter_id.is_empty() or rematch_encounter_id != encounter_id:
		return false
	rematch_encounter_id = &""
	return true


## The facility menu owns the pause until the waystone takes over. Invalid destinations
## re-open that same menu after the cover lifts, with the current Player still in place.
func travel_by_waystone(scene_path: String, destination_trigger_id: StringName) -> bool:
	var current := get_tree().current_scene as BaseRoom
	if (
		_transition_pending
		or state != State.FACILITY_MENU
		or not is_instance_valid(player)
		or player.dead
		or current == null
		or not current.safe_room
		or current.scene_file_path == scene_path
		or destination_trigger_id.is_empty()
		or not ResourceLoader.exists(scene_path, "PackedScene")
	):
		return false
	if is_room_travel_held():
		room_travel_held.emit()
		return false
	_request_scene_transition(scene_path, false, destination_trigger_id, true, true)
	return true


func is_room_travel_held() -> bool:
	return get_tree().get_first_node_in_group(ROOM_TRAVEL_HOLD_GROUP) != null


func release_room_travel_hold(owner: Node) -> void:
	if not owner.is_in_group(ROOM_TRAVEL_HOLD_GROUP):
		return
	owner.remove_from_group(ROOM_TRAVEL_HOLD_GROUP)
	if not is_room_travel_held():
		room_travel_released.emit()


## `respawn` restores progress but starts the new Player at full health and stamina.
func _request_scene_transition(
	scene_path: String,
	respawn: bool,
	destination_trigger_id: StringName = &"",
	carry_player_progress: bool = true,
	waystone: bool = false
) -> void:
	_transition_pending = true
	# Leave the current physics/animation callback before pausing or freeing its scene.
	_transition_scene.call_deferred(
		scene_path, respawn, destination_trigger_id, carry_player_progress, waystone
	)


func _transition_scene(
	scene_path: String,
	respawn: bool,
	destination_trigger_id: StringName,
	carry_player_progress: bool,
	waystone: bool
) -> void:
	var load_payload := _pending_load
	_pending_load = {}
	var respawn_point: Variant = _pending_respawn_point
	_pending_respawn_point = null
	if is_instance_valid(player) and is_instance_valid(player.inventory_ui):
		player.inventory_ui.close_inventory(true)
	exit_inventory()
	if is_instance_valid(player):
		player.clear_gameplay_input()
	var was_paused := get_tree().paused
	# A failed transition returns to whatever owned the pause (e.g. the pause menu).
	var previous_state := state
	state = State.TRANSITION
	get_tree().paused = true
	get_node("/root/HitstopController").cancel()
	get_node("/root/ScreenShakeController").cancel()
	_transition_overlay.show()
	state_changed.emit(state)
	var started_msec := Time.get_ticks_msec()
	# A neighbour preloaded after the last arrival is ready at once. Otherwise read the
	# destination in parallel with fade-out, without blocking a frame.
	var destination: PackedScene = scene_loader.get_loaded(scene_path)
	var current_scene := get_tree().current_scene
	var previous_difficulty := _difficulty_id
	var rollback: RefCounted
	var current_path := current_scene.scene_file_path if current_scene != null else ""
	var show_loading := (
		not waystone
		and (
			respawn
			or not load_payload.is_empty()
			or not is_instance_valid(player)
			or _get_area_id(current_path) != _get_area_id(scene_path)
		)
	)
	_loading_screen.begin(scene_path, show_loading)
	if destination != null:
		_loading_screen.report_resources(1.0)
	# A neighbour load of this room already running is finished here; the rest of the queue is
	# dropped, and any other running load ends before this room starts: loads must not overlap.
	scene_loader.cancel_queued()
	var needs_request := destination == null and not scene_loader.take_running(scene_path)
	var load_error := OK
	var requested := false
	if needs_request and BackgroundSceneLoader.can_load_in_background():
		scene_loader.load_shared_first()
		if not scene_loader.is_running():
			load_error = BackgroundSceneLoader.request(scene_path)
			requested = true
	if waystone:
		await _play_waystone_departure()
	else:
		get_node("/root/AudioManager").play_ui(TRANSITION_DEPART, TRANSITION_DEPART_VOLUME_DB)
		await _fade_to(1.0, fade_out_seconds)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	# Nobody sees the room under the cover, so its frames go to loading the next one.
	get_viewport().disable_3d = true
	scene_loader.hold_files([scene_path, current_path])
	if needs_request and not requested:
		await _wait_for_background_load(started_msec)
		# Without threads the request stalls the game until everything is read, so the files are
		# read before it, a few in each covered frame.
		if not BackgroundSceneLoader.can_load_in_background():
			await scene_loader.read_in_steps(
				scene_path, func(ratio: float) -> void: _show_load_progress(ratio, started_msec)
			)
		load_error = BackgroundSceneLoader.request(scene_path)
	var player_state: RefCounted
	# New Game and Continue replace progress; ordinary travel and respawn carry it over.
	if carry_player_progress and is_instance_valid(player) and load_payload.is_empty():
		player_state = PLAYER_SCENE_STATE.new()
		player_state.capture(player)
	var error: Error = load_error
	if error == OK and destination == null:
		var last_progress := -1.0
		var progress_moved_msec := Time.get_ticks_msec()
		while (
			ResourceLoader.load_threaded_get_status(scene_path)
			== ResourceLoader.THREAD_LOAD_IN_PROGRESS
		):
			var progress: Array = []
			ResourceLoader.load_threaded_get_status(scene_path, progress)
			if not progress.is_empty() and float(progress[0]) > last_progress:
				last_progress = float(progress[0])
				progress_moved_msec = Time.get_ticks_msec()
			_show_load_progress(last_progress, started_msec)
			if Time.get_ticks_msec() - progress_moved_msec >= int(load_stall_seconds * 1000.0):
				# Records what a tester's log needs to locate a stuck loader thread.
				push_warning(
					(
						"GameManager: tải nền '%s' đứng yên ở %.0f%% sau %d ms, tải nốt."
						% [scene_path, last_progress * 100.0, Time.get_ticks_msec() - started_msec]
					)
				)
				break
			await get_tree().process_frame
		var status := ResourceLoader.load_threaded_get_status(scene_path)
		# Blocks until a stalled load completes; the main thread helps the worker pool finish it.
		if (
			status == ResourceLoader.THREAD_LOAD_LOADED
			or status == ResourceLoader.THREAD_LOAD_IN_PROGRESS
		):
			destination = ResourceLoader.load_threaded_get(scene_path) as PackedScene
		if destination == null:
			error = ERR_CANT_OPEN
	if error == OK and waystone:
		if not EXIT_CATALOG.has_waystone_arrival(destination, destination_trigger_id):
			error = ERR_INVALID_DATA
	if error == OK:
		_render.start_rush()
		_loading_screen.report_resources(1.0)
		_loading_screen.prepare_arrival()
		await _update_chart()
		if not load_payload.is_empty():
			error = _prepare_saved_world(destination, load_payload)
			if error == OK:
				rollback = SESSION_ROLLBACK.new(self)
				GameSaveSnapshot.restore_world(
					load_payload, self, _get_merchant_progress(), _get_note_progress()
				)
				_difficulty_id = StringName(load_payload.difficulty)
		if error == OK:
			# Creating the nodes and entering the tree each get their own frame.
			var room := destination.instantiate()
			await get_tree().process_frame
			error = get_tree().change_scene_to_node(room)
			if error != OK:
				room.free()
	if error == OK:
		# SceneTree signals after the new scene has entered the tree and run _ready().
		await get_tree().scene_changed
		var sweep := ROOM_RENDER_SWEEP.new(get_tree().current_scene, _render)
		if not load_payload.is_empty():
			error = _arrive_at_saved_rest_point(load_payload)
			if error == OK:
				last_world_map_biome_id = &""
		elif player_state != null and is_instance_valid(player):
			player_state.restore(player, not respawn)
		if respawn_point != null:
			_place_player_at_rest_point(_find_rest_point(get_tree().current_scene, respawn_point))
		arrival_trigger_id = destination_trigger_id
		if not destination_trigger_id.is_empty():
			_place_player_at_trigger(destination_trigger_id)
		# _ready/process_frame do not mean rendering has finished. Keep the first
		# draw and its resource/pipeline setup behind black, including deferred UI.
		_settle_arrival_camera()
		await sweep.reveal(player.camera if is_instance_valid(player) else null)
		await _prepare_play(scene_path, started_msec, sweep)
		_loading_screen.prepare_render()
		await _update_chart()
	_render.end_rush()
	if error != OK and get_tree().current_scene == current_scene and rollback != null:
		rollback.restore(self)
		_difficulty_id = previous_difficulty
	await _loading_screen.finish(error == OK)
	var show_waystone_arrival := waystone and error == OK and is_instance_valid(player)
	if show_waystone_arrival:
		await _play_waystone_arrival()
	# Walking and loading resume before their fade-in. A waystone lands before handing
	# control back so a held key cannot walk Foxy out of the sigil in the middle of it.
	if is_instance_valid(player):
		player.clear_gameplay_input()
	state = previous_state if error != OK else State.PLAYING
	get_tree().paused = was_paused if error != OK else false
	state_changed.emit(state)
	# The first active physics/animation tick can also upload new visual resources.
	# Finish that tick behind black instead of letting it stall the visible fade.
	if not show_waystone_arrival:
		await _render.settle()
		if error == OK:
			if respawn:
				player_respawned.emit()
			get_node("/root/AudioManager").play_ui(TRANSITION_ARRIVE, TRANSITION_ARRIVE_VOLUME_DB)
		await _fade_to(0.0, fade_in_seconds)
	_transition_overlay.hide()
	_fade_rect.color = Color(0, 0, 0, 0)
	_loading_screen.end()
	_transition_pending = false
	if error == OK:
		_get_merchant_progress().note_area_entered(_get_area_id(scene_path))
	scene_transition_finished.emit()
	if error == OK and not respawn and load_payload.is_empty():
		room_travel_finished.emit(current_path)
	if not load_payload.is_empty():
		if error == OK:
			# A ready-made save starts a run in a slot that has no file yet.
			run_save_slot = save_slot if save_slot.exists() else null
			unsaved_progress.mark_loaded(int(load_payload.saved_at_unix))
		# A rejected save is an expected outcome reported to the menu, not an engine fault.
		if error != OK:
			push_warning("GameManager: không thể tải save: %s" % error_string(error))
		saved_game_loaded.emit(error)
	elif error != OK:
		rematch_encounter_id = &""
		if waystone:
			push_warning(
				(
					"GameManager: lỗi waystone '%s' trong '%s': %s"
					% [destination_trigger_id, scene_path, error_string(error)]
				)
			)
		else:
			push_error("GameManager: chuyển scene thất bại: %s" % error_string(error))


func _play_waystone_departure() -> void:
	var fx := WAYSTONE_FX.instantiate() as WaystoneTravelFx
	get_tree().current_scene.add_child(fx)
	get_node("/root/AudioManager").play_ui(WAYSTONE_DEPART, TRANSITION_DEPART_VOLUME_DB)
	await fx.charge(player).finished
	_fade_rect.color = Color(WAYSTONE_FADE, 0.0)
	await _fade_to(1.0, WaystoneTravelFx.COVER_SECONDS)
	fx.release()


func _play_waystone_arrival() -> void:
	var fx := WAYSTONE_FX.instantiate() as WaystoneTravelFx
	get_tree().current_scene.add_child(fx)
	fx.prepare_arrival(player)
	await _render.present(CHART_UPDATE_FRAMES)
	get_node("/root/AudioManager").play_ui(WAYSTONE_ARRIVE, TRANSITION_ARRIVE_VOLUME_DB)
	var landing := fx.land(player)
	await _fade_to(0.0, WaystoneTravelFx.REVEAL_SECONDS)
	if landing.is_running():
		await landing.finished
	fx.release()


## Runs behind the black fade, before the saved room replaces the current scene. The saved
## campfire and a Player must exist, otherwise the current scene is kept untouched.
func _prepare_saved_world(destination: PackedScene, payload: Dictionary) -> Error:
	if destination == null:
		return ERR_CANT_OPEN
	return EXIT_CATALOG.validate_save_arrival(
		destination, GameSaveSnapshot.get_rest_point_path(payload)
	)


func _arrive_at_saved_rest_point(payload: Dictionary) -> Error:
	var scene := get_tree().current_scene
	var rest_point := (
		scene.get_node_or_null(GameSaveSnapshot.get_rest_point_path(payload)) as CampfireRestPoint
	)
	if rest_point == null or not is_instance_valid(player) or not scene.is_ancestor_of(player):
		return ERR_DOES_NOT_EXIST
	GameSaveSnapshot.restore_player(payload, player)
	_place_player_at_rest_point(rest_point)
	return OK


## An empty path or a campfire that no longer exists falls back to the room's first one.
func _find_rest_point(scene: Node, path: NodePath) -> CampfireRestPoint:
	if not path.is_empty():
		var found := scene.get_node_or_null(path) as CampfireRestPoint
		if found != null:
			return found
	for node: Node in scene.find_children("*", "", true, false):
		if node is CampfireRestPoint:
			return node as CampfireRestPoint
	return null


func _place_player_at_rest_point(rest_point: CampfireRestPoint) -> void:
	if rest_point == null or not is_instance_valid(player):
		push_warning("GameManager: không tìm thấy lửa trại để đặt Player.")
		return
	player.global_position = rest_point.get_spawn_position()
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()


## The biome folder of a room scene (`res://world/biomes/<area>/...`); empty for other scenes.
func _get_area_id(scene_path: String) -> StringName:
	if not scene_path.begins_with(BIOMES_ROOT):
		return &""
	return StringName(scene_path.trim_prefix(BIOMES_ROOT).get_slice("/", 0))


func _get_merchant_progress() -> SilasProgressStore:
	return get_node("/root/SilasProgress") as SilasProgressStore


func _get_note_progress() -> Node:
	return get_node("/root/NoteProgress")


## Reads scenes in the background before they are needed, such as while the main menu is open.
## The next arrival keeps only its own neighbours, so these are released after it.
func preload_scenes(paths: Array[String]) -> void:
	scene_loader.keep_only(paths)
	scene_loader.enqueue(paths)


## Queues the scenes this room's exits lead to and forgets the rest. A scene without exits, such as
## the main menu, may have asked for scenes of its own.
## Skipped without threads: the loads would freeze the room Foxy has just entered.
func _preload_neighbors() -> void:
	if not BackgroundSceneLoader.can_load_in_background():
		return
	var scene := get_tree().current_scene
	var wanted: Array[String] = []
	for path: String in _get_neighbor_paths(scene):
		if path.is_empty() or wanted.has(path) or path == scene.scene_file_path:
			continue
		if ResourceLoader.exists(path, "PackedScene"):
			wanted.append(path)
	if wanted.is_empty():
		return
	scene_loader.keep_only(wanted)
	scene_loader.enqueue(wanted)


## Waits, behind the covered screen, for another scene's background load to end. A slow load is
## waited out; only one whose progress stops for `load_stall_seconds` is left running.
func _wait_for_background_load(started_msec: int) -> void:
	var last_progress := -1.0
	var last_path := ""
	var progress_moved_msec := Time.get_ticks_msec()
	while scene_loader.is_running():
		var progress := scene_loader.get_running_progress()
		# The queue moving on to its next load counts as progress, though it starts again at 0.
		if progress > last_progress or scene_loader.get_running_path() != last_path:
			last_path = scene_loader.get_running_path()
			last_progress = progress
			progress_moved_msec = Time.get_ticks_msec()
		if Time.get_ticks_msec() - started_msec >= int(chart_delay_seconds * 1000.0):
			_loading_screen.reveal()
		if Time.get_ticks_msec() - progress_moved_msec >= int(load_stall_seconds * 1000.0):
			push_warning(
				"GameManager: tải nền trước đó đứng yên ở %.0f%%." % (last_progress * 100.0)
			)
			return
		await get_tree().process_frame


## A short wait inside one area stays a plain fade; a long one needs the chart.
func _show_load_progress(ratio: float, started_msec: int) -> void:
	_loading_screen.report_resources(ratio)
	if Time.get_ticks_msec() - started_msec >= int(chart_delay_seconds * 1000.0):
		_loading_screen.reveal()


## Reads and draws, while the screen is covered, what would otherwise be read or drawn for the
## first time in play: the effects that can show in the room and the rooms next to it. The chart
## comes up if this takes longer than `chart_delay_seconds`.
func _prepare_play(scene_path: String, started_msec: int, sweep: ROOM_RENDER_SWEEP) -> void:
	var room := get_tree().current_scene
	var warmup: GDScript
	var effects: Array = []
	if scene_path.begins_with(BIOMES_ROOT) and is_instance_valid(player):
		warmup = load(EFFECT_WARMUP_PATH) as GDScript
		effects = warmup.find_pending(scene_path, room)
	# Preparing effects reads scenes on this thread, which must not meet a background load.
	var preload_started_msec := Time.get_ticks_msec()
	scene_loader.is_covered = true
	if effects.is_empty():
		_preload_neighbors()
	var chart_msec := started_msec + int(chart_delay_seconds * 1000.0)
	var had_pending_shaders := ARRIVAL_RENDER.get_pending_shader_count() > 0
	if not effects.is_empty():
		await warmup.prepare(room, effects, player, _render, chart_msec)
		preload_started_msec = Time.get_ticks_msec()
		_preload_neighbors()
	await _render.wait_for_shaders(chart_msec)
	if had_pending_shaders and is_instance_valid(player):
		await sweep.draw_again(player.camera)
	var preload_seconds := (Time.get_ticks_msec() - preload_started_msec) / 1000.0
	await scene_loader.wait_for_textures(neighbor_cover_seconds - preload_seconds)
	scene_loader.is_covered = false


## Shows the progress made so far before the main thread works for longer.
func _update_chart() -> void:
	if _loading_screen.visible:
		await _render.present(CHART_UPDATE_FRAMES)


## A room lists every exit it was built with, so one that is locked or sealed on arrival is
## already loaded when it opens. Other triggers count only while enabled.
func _get_neighbor_paths(scene: Node) -> Array[String]:
	var paths: Array[String] = []
	if scene == null:
		return paths
	if scene.has_method(&"get_exit_destinations"):
		paths.append_array(scene.get_exit_destinations())
	for node: Node in get_tree().get_nodes_in_group("scene_change_triggers"):
		var trigger := node as SceneChangeTrigger
		if trigger != null and trigger.enabled and scene.is_ancestor_of(trigger):
			paths.append(trigger.destination_scene)
	return paths


func _place_player_at_trigger(trigger_id: StringName) -> void:
	var destination: SceneChangeTrigger = null
	var scene := get_tree().current_scene
	for node: Node in get_tree().get_nodes_in_group("scene_change_triggers"):
		var trigger := node as SceneChangeTrigger
		if trigger == null or (trigger != scene and not scene.is_ancestor_of(trigger)):
			continue
		if trigger.trigger_id != trigger_id:
			continue
		if destination != null:
			push_warning("GameManager: trùng trigger ID '%s' trong scene đích." % trigger_id)
			return
		destination = trigger
	if destination == null:
		push_warning("GameManager: không tìm thấy trigger ID '%s' trong scene đích." % trigger_id)
		return
	if not is_instance_valid(player):
		push_warning("GameManager: scene đích chưa đăng ký Player để đặt tại trigger.")
		return
	player.global_position = destination.get_exit_position()
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()


func _settle_arrival_camera() -> void:
	if not is_instance_valid(player) or not is_instance_valid(player.camera):
		return
	var follow_camera := player.camera as BoundedFollowCamera3D
	if follow_camera != null:
		follow_camera.snap_to_follow()
	else:
		player.camera.reset_physics_interpolation()


func _fade_to(alpha: float, duration: float) -> void:
	var tween := create_tween().set_parallel()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_ignore_time_scale(true)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_fade_rect, "color:a", alpha, duration)
	tween.tween_property(_loading_screen, "modulate:a", alpha, duration)
	await tween.finished
