extends Node
## Optional story conversations. Empty line lists keep unfinished scenes dormant.

const PICO_PATH := "res://gameplay/npcs/pico/pico.tscn"
const UI_PATH := "res://gameplay/npcs/pico/pico_tutorial_ui.gd"
const CORAL_MAP := "res://world/biomes/coral_valley/map/"
const GATE_ROOM := CORAL_MAP + "room_05.tscn"
const TORTUGA_ROOM := CORAL_MAP + "room_33.tscn"
const BOSS_ROOM := CORAL_MAP + "room_08.tscn"
const HUB_ROOM := "res://world/biomes/hub/map/castaway_cove.tscn"
const GATE_SEEN := &"coral_valley_pearl_gate_seen"
const GATE_OPEN := &"coral_valley_pearl_gate_open"
const TORTUGA_MET := &"tortuga_cell_met"
const TORTUGA_THANKED := &"tortuga_thanked"
const BOSS_ID := &"captain_blubberbeard"
const TIDE_KEY := &"key_tide"
const TORTUGA_EXIT_HEARD := &"pico_p08b_heard"
const GATE_HEARD := &"pico_p09_heard"
const BOSS_EXIT_HEARD := &"pico_p10_heard"
## Pico's greetings after Foxy picks up one of these Charms from a chest or a boss. Each plays once,
## and Foxy stays in the room until it is over.
const CHARM_HEARD_FLAGS := [
	&"pico_charm_abyssal_heard",
	&"pico_charm_arrow_heard",
	&"pico_charm_kraken_heard",
]
const APPROACH_OFFSET := Vector3(-5.0, 3.0, -4.0)
const PERCH_OFFSET := Vector3(1.8, 0.0, -1.2)
const FOLLOW_OFFSET := Vector3(1.8, 1.8, -1.2)
const DEPARTURE_OFFSET := Vector3(6.0, 6.0, -6.0)
const FLIGHT_SECONDS := 1.0

@export var allow_movement: bool = true
@export var keep_room_during_p09: bool = true
@export var keep_room_during_p10: bool = true
## Where Pico hovers beside Foxy during the Silas meeting (P05a), so she does not cover Silas.
@export var p05a_follow_offset: Vector3 = Vector3(-1.8, 1.8, 1.2)
@export_group("Dialogue Keys")
@export var p05a_silas_meeting: PackedStringArray
@export var p05b_silas_trade: PackedStringArray
@export var p06_campfire: PackedStringArray
@export var p08a_tortuga_meeting: PackedStringArray
@export var p08b_tortuga_thanks: PackedStringArray
@export var p09_gate_opened: PackedStringArray
@export var p10_boss_exit: PackedStringArray
@export var p10b_hub_return: PackedStringArray
@export var charm_abyssal_whirlpool: PackedStringArray
@export var charm_arrow_rain: PackedStringArray
@export var charm_kraken_march: PackedStringArray

var _session: Node
var _pending: Array[Dictionary] = []
var _active: Node3D
var _locked_player: Player


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_session = get_parent()
	_session.story_flag_set.connect(_on_story_flag_set)
	_session.scene_transition_finished.connect(_on_arrival)
	_session.room_travel_finished.connect(_on_room_travel_finished)
	_connect_charm_signal.call_deferred()
	set_physics_process(false)


func _physics_process(_delta: float) -> void:
	if is_instance_valid(_active) or _session.state != _session.State.PLAYING:
		return
	var room := get_tree().current_scene
	var player := _session.player as Player
	if room == null or not is_instance_valid(player) or player.dead:
		return
	if player.is_gameplay_input_blocked() or not player.is_on_floor():
		return
	var dialogic := get_node_or_null("/root/Dialogic")
	if dialogic != null and dialogic.get("current_timeline") != null:
		return
	while not _pending.is_empty():
		var cue: Dictionary = _pending.pop_front()
		if cue.room == room and not _session.has_story_flag(cue.flag):
			_play(room, player, cue.flag, cue.lines, cue.travel_hold, cue.after_dialogue)
			break
		_discard_hold(cue.travel_hold)
	set_physics_process(not _pending.is_empty())


func queue_silas_meeting(open_shop: Callable) -> bool:
	return _queue(get_tree().current_scene, &"pico_p05a_heard", p05a_silas_meeting, open_shop)


func queue_silas_trade() -> void:
	_queue(get_tree().current_scene, &"pico_p05b_heard", p05b_silas_trade)


func _on_arrival() -> void:
	_connect_charm_signal()
	for cue: Dictionary in _pending:
		_discard_hold(cue.travel_hold)
	_pending.clear()
	set_physics_process(false)
	var room := get_tree().current_scene
	if room != null and room.scene_file_path == HUB_ROOM:
		var encounter: Dictionary = _session.boss_encounters.get(BOSS_ID, {})
		if encounter.get("defeated", false):
			_queue(room, &"pico_p10b_heard", p10b_hub_return)
	if room == null or room.scene_file_path != GATE_ROOM or p06_campfire.is_empty():
		return
	for point in room.find_children("*", "CampfireRestPoint", true, false):
		var campfire := point as CampfireRestPoint
		if not campfire.rested.is_connected(_on_campfire_rested):
			campfire.rested.connect(_on_campfire_rested)


func _on_room_travel_finished(source: String) -> void:
	var room := get_tree().current_scene
	if room == null:
		return
	if source == BOSS_ROOM:
		var encounter: Dictionary = _session.boss_encounters.get(BOSS_ID, {})
		if encounter.get("defeated", false):
			_queue(room, BOSS_EXIT_HEARD, p10_boss_exit)


func _on_story_flag_set(flag: StringName) -> void:
	var room := get_tree().current_scene
	if room == null:
		return
	if flag == GATE_OPEN and room.scene_file_path == GATE_ROOM:
		_queue(room, GATE_HEARD, p09_gate_opened)
	elif room.scene_file_path == TORTUGA_ROOM:
		match flag:
			TORTUGA_MET:
				_queue(room, &"pico_p08a_heard", p08a_tortuga_meeting)
			TORTUGA_THANKED:
				_queue(room, TORTUGA_EXIT_HEARD, p08b_tortuga_thanks)


func _on_campfire_rested(_player: Player) -> void:
	if _session.has_story_flag(GATE_SEEN) and not _session.has_story_flag(GATE_OPEN):
		_queue(get_tree().current_scene, &"pico_p06_heard", p06_campfire)


func _connect_charm_signal() -> void:
	var player := _session.player as Player
	if player == null or player.charm_registry == null:
		return
	if not player.charm_registry.charm_owned.is_connected(_on_charm_owned):
		player.charm_registry.charm_owned.connect(_on_charm_owned)


func _on_charm_owned(charm_id: StringName) -> void:
	var room := get_tree().current_scene
	match charm_id:
		&"abyssal_whirlpool":
			_queue(room, &"pico_charm_abyssal_heard", charm_abyssal_whirlpool)
		&"arrow_rain":
			_queue(room, &"pico_charm_arrow_heard", charm_arrow_rain)
		&"kraken_march":
			_queue(room, &"pico_charm_kraken_heard", charm_kraken_march)


func _queue(
	room: Node, flag: StringName, lines: PackedStringArray, after_dialogue: Callable = Callable()
) -> bool:
	if room == null or lines.is_empty() or _session.has_story_flag(flag):
		return false
	for cue: Dictionary in _pending:
		if cue.flag == flag:
			return false
	var travel_hold: Node
	if CHARM_HEARD_FLAGS.has(flag) or (flag == GATE_HEARD and keep_room_during_p09) or (
		flag == BOSS_EXIT_HEARD and keep_room_during_p10
	):
		travel_hold = Node.new()
		room.add_child(travel_hold)
		travel_hold.add_to_group(_session.ROOM_TRAVEL_HOLD_GROUP)
	_pending.append({
		"room": room,
		"flag": flag,
		"lines": lines,
		"travel_hold": travel_hold,
		"after_dialogue": after_dialogue,
	})
	set_physics_process(true)
	return true


func _play(
	room: Node,
	player: Player,
	flag: StringName,
	lines: PackedStringArray,
	travel_hold: Node,
	after_dialogue: Callable
) -> void:
	var pico := (load(PICO_PATH) as PackedScene).instantiate() as Node3D
	var ui := (load(UI_PATH) as GDScript).new() as CanvasLayer
	if not allow_movement:
		_locked_player = player
		player.hold_for_dialogue()
		player.blocked = true
	_active = Node3D.new()
	room.add_child(_active)
	_active.tree_exiting.connect(_release_player, CONNECT_ONE_SHOT)
	if is_instance_valid(travel_hold):
		travel_hold.reparent(_active)
	pico.start_airborne = true
	_active.add_child(pico)
	pico.global_position = player.global_position + APPROACH_OFFSET
	if allow_movement:
		pico.follow_in_flight(
			player, p05a_follow_offset if flag == &"pico_p05a_heard" else FOLLOW_OFFSET
		)
	else:
		pico.fly_to(player.global_position + PERCH_OFFSET, FLIGHT_SECONDS)
	ui.starts_with_closed_eyes = false
	_active.add_child(ui)
	_session.room_travel_held.connect(
		ui.set_objective.bind("", "PICO_CORAL_FINISH_BEFORE_EXIT"), CONNECT_ONE_SHOT
	)
	ui.speech_changed.connect(pico.set_speaking)
	ui.dialogue_finished.connect(
		_on_dialogue_finished.bind(flag, pico, travel_hold, after_dialogue), CONNECT_ONE_SHOT
	)
	ui.say(_resolve_lines(flag, lines), false, allow_movement)


func _resolve_lines(flag: StringName, lines: PackedStringArray) -> PackedStringArray:
	var resolved := lines.duplicate()
	if flag == BOSS_EXIT_HEARD:
		var inventory := _session.inventory as Inventory
		var has_key := inventory != null and inventory.has_item(TIDE_KEY)
		if not has_key and not _session.has_stone_table_key(TIDE_KEY):
			_replace_line(resolved, "FOXY_CORAL_P10_002", "FOXY_CORAL_P10_KEY_UNCLAIMED")
			_replace_line(resolved, "FOXY_CORAL_P10_018", "FOXY_CORAL_P10_RETURN_FOR_KEY")
	return resolved


func _replace_line(lines: PackedStringArray, original: String, replacement: String) -> void:
	var index := lines.find(original)
	if index >= 0:
		lines[index] = replacement


func _on_dialogue_finished(
	flag: StringName, pico: Node3D, travel_hold: Node, after_dialogue: Callable
) -> void:
	_session.set_story_flag(flag)
	_release_player()
	var scene := _active
	if is_instance_valid(travel_hold):
		_session.release_room_travel_hold(travel_hold)
	pico.landed.connect(scene.queue_free, CONNECT_ONE_SHOT)
	pico.fly_to(pico.global_position + DEPARTURE_OFFSET, FLIGHT_SECONDS)
	if after_dialogue.is_valid():
		after_dialogue.call_deferred()


func _release_player() -> void:
	if is_instance_valid(_locked_player):
		_locked_player.clear_gameplay_input()
		_locked_player.blocked = false
	_locked_player = null


func _discard_hold(hold: Variant) -> void:
	if is_instance_valid(hold):
		hold.remove_from_group(_session.ROOM_TRAVEL_HOLD_GROUP)
		hold.queue_free()
