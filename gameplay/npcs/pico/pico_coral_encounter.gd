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
const PILLAR_TALK_HEARD := TidePearlGate.PICO_TALK_FLAG
const PILLAR_REST_HEARD := TidePearlGate.REST_DONE_FLAG
const PEARL_ITEM := &"tide_pearl"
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
const BUSY_POLL_SECONDS := 0.2
const SILAS_MEETING_FLAG := &"pico_p05a_heard"
## Foxy stays in the room from the first meeting with Silas until Pico's trade comment is over.
const SILAS_HOLD_FLAGS := [&"pico_p05a_heard", &"pico_p05b_heard"]
const FLIGHT_SECONDS := 2.0
## Where Pico stands by the Tide Pillar before and between his talks, from the pillar in metres.
const PILLAR_PERCH_OFFSET := Vector3(2.2, 0.0, 3.4)
## Where Pico sits by the campfire for the talk after the rest, instead of beside Foxy.
const CAMPFIRE_SEAT_OFFSET := Vector3(3.0, 0.0, 1.6)
const PILLAR_PERCH_CLEARANCE_METERS := 1.5
## The screen goes dark and comes back between Pico's story and the pearl guide, like a rest.
const BLACKOUT_FADE_SECONDS := 0.6
const BLACKOUT_HOLD_SECONDS := 0.4
const REST_TITLE := "PICO_CORAL_REST_TITLE"
const REST_INSTRUCTION := "PICO_CORAL_REST_INSTRUCTION"

@export var allow_movement: bool = true
@export var keep_room_during_p09: bool = true
@export var keep_room_during_p10: bool = true
@export_group("Dialogue Keys")
@export var p05a_silas_meeting: PackedStringArray
@export var p05b_silas_trade: PackedStringArray
## Beside the Tide Pillar, right after Foxy reads the carving; sends her to the campfire.
@export var p06a_pillar_talk: PackedStringArray
## After that rest: Pico's story, then the branch for the pearls Foxy carries, then the guide.
@export var p06b_campfire_story: PackedStringArray
@export var p06c_with_pearls: PackedStringArray
@export var p06d_without_pearls: PackedStringArray
@export var p06e_pearl_guide: PackedStringArray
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
## Pico stays beside Foxy after greeting her at Silas's, until the trade comment (P05b) is due.
var _waiting_scene: Node3D
var _waiting_pico: Node3D
var _waiting_ui: CanvasLayer
var _waiting_hold: Node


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
	_grant_diary_after_gate_opened()
	if room == null or room.scene_file_path != GATE_ROOM or p06b_campfire_story.is_empty():
		return
	for point in room.find_children("*", "CampfireRestPoint", true, false):
		var campfire := point as CampfireRestPoint
		if not campfire.rested.is_connected(_on_campfire_rested):
			campfire.rested.connect(_on_campfire_rested)
	_set_up_pillar_room(room)


## Pico's diary comes with the talk at the campfire. A gate that opened without it (an older
## save) still hands the diary over, so nobody loses it.
func _grant_diary_after_gate_opened() -> void:
	if _session.has_story_flag(GATE_OPEN) and not _session.has_story_flag(PILLAR_REST_HEARD):
		_session.set_story_flag(PILLAR_REST_HEARD)


## Until the rest talk is done and the gate is open, Pico stands by the pillar. The story state
## comes only from flags, so it is rebuilt after a death, a load or a trip to another room.
func _set_up_pillar_room(room: Node) -> void:
	if _session.has_story_flag(GATE_OPEN) or _session.has_story_flag(PILLAR_REST_HEARD):
		return
	var gate := _find_gate(room)
	if gate == null:
		return
	# The ground below Pico is only solid for ray casts after a physics frame.
	await get_tree().physics_frame
	if get_tree().current_scene != room:
		return
	# A second arrival in the same room must not add another Pico.
	if is_instance_valid(_waiting_scene) and _waiting_scene.get_parent() == room:
		return
	_spawn_resident_pico(room, gate)
	if _session.has_story_flag(PILLAR_TALK_HEARD):
		_hold_for_rest(_add_resting_ui(), _add_travel_hold(room))
	elif _session.has_story_flag(GATE_SEEN):
		_queue(room, PILLAR_TALK_HEARD, p06a_pillar_talk)


func _find_gate(room: Node) -> Node3D:
	var gates := room.find_children("*", "TidePearlGate", true, false)
	return gates[0] as Node3D if not gates.is_empty() else null


func _spawn_resident_pico(room: Node, gate: Node3D) -> void:
	var scene := Node3D.new()
	room.add_child(scene)
	scene.tree_exiting.connect(_release_player, CONNECT_ONE_SHOT)
	var pico := (load(PICO_PATH) as PackedScene).instantiate() as Node3D
	scene.add_child(pico)
	pico.global_position = pico.find_clear_ground(
		gate.global_position + PILLAR_PERCH_OFFSET,
		0.0,
		PILLAR_PERCH_CLEARANCE_METERS,
		_keep_clear_points(room)
	)
	_waiting_scene = scene
	_waiting_pico = pico


## Spots Pico must not land on: a campfire has no collision of its own to stop him.
func _keep_clear_points(room: Node) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for point in room.find_children("*", "CampfireRestPoint", true, false):
		points.append((point as Node3D).global_position)
	return points


func _add_travel_hold(room: Node) -> Node:
	var hold := Node.new()
	hold.add_to_group(_session.ROOM_TRAVEL_HOLD_GROUP)
	# A cue can be queued while the room is still building its children, which rejects add_child.
	if room.is_node_ready():
		room.add_child(hold)
	else:
		room.add_child.call_deferred(hold)
	return hold


func _add_resting_ui() -> CanvasLayer:
	var ui := (load(UI_PATH) as GDScript).new() as CanvasLayer
	ui.starts_with_closed_eyes = false
	_waiting_scene.add_child(ui)
	return ui


## Foxy cannot leave the room until she has rested at the campfire.
func _hold_for_rest(ui: CanvasLayer, hold: Node) -> void:
	_waiting_ui = ui
	_waiting_hold = hold
	ui.set_objective(REST_TITLE, REST_INSTRUCTION)
	# Replaces the "finish the conversation" hint the talk connected for the same signal.
	var on_exit_attempt: Callable = ui.set_objective.bind(REST_TITLE, REST_INSTRUCTION)
	if _session.room_travel_held.is_connected(on_exit_attempt):
		_session.room_travel_held.disconnect(on_exit_attempt)
	_session.room_travel_held.connect(on_exit_attempt)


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
	if flag == GATE_SEEN and room.scene_file_path == GATE_ROOM:
		_queue(room, PILLAR_TALK_HEARD, p06a_pillar_talk)
	elif flag == GATE_OPEN and room.scene_file_path == GATE_ROOM:
		_end_pillar_story()
		_queue(room, GATE_HEARD, p09_gate_opened)
	elif room.scene_file_path == TORTUGA_ROOM:
		match flag:
			TORTUGA_MET:
				_queue(room, &"pico_p08a_heard", p08a_tortuga_meeting)
			TORTUGA_THANKED:
				_queue(room, TORTUGA_EXIT_HEARD, p08b_tortuga_thanks)


func _on_campfire_rested(_player: Player) -> void:
	if (
		_session.has_story_flag(PILLAR_TALK_HEARD)
		and not _session.has_story_flag(PILLAR_REST_HEARD)
		and not _session.has_story_flag(GATE_OPEN)
	):
		_queue(get_tree().current_scene, PILLAR_REST_HEARD, p06b_campfire_story)


## The gate opened: the pillar talks are no longer due and the room lock they set is lifted.
func _end_pillar_story() -> void:
	_grant_diary_after_gate_opened()
	for index in range(_pending.size() - 1, -1, -1):
		var cue: Dictionary = _pending[index]
		if cue.flag == PILLAR_TALK_HEARD or cue.flag == PILLAR_REST_HEARD:
			_discard_hold(cue.travel_hold)
			_pending.remove_at(index)
	_release_rest_wait()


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
	if (
		CHARM_HEARD_FLAGS.has(flag)
		or SILAS_HOLD_FLAGS.has(flag)
		or (flag == PILLAR_TALK_HEARD or flag == PILLAR_REST_HEARD)
		or (flag == GATE_HEARD and keep_room_during_p09)
		or (flag == BOSS_EXIT_HEARD and keep_room_during_p10)
	):
		travel_hold = _add_travel_hold(room)
	(
		_pending
		. append(
			{
				"room": room,
				"flag": flag,
				"lines": lines,
				"travel_hold": travel_hold,
				"after_dialogue": after_dialogue,
			}
		)
	)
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
	var pico: Node3D
	var was_waiting := false
	if is_instance_valid(_waiting_scene) and _waiting_scene.get_parent() == room:
		# Pico has been waiting beside Foxy since the greeting; she only flies back in to talk.
		_active = _waiting_scene
		was_waiting = true
		pico = _waiting_pico
		if is_instance_valid(_waiting_ui):
			_waiting_ui.queue_free()
	else:
		pico = (load(PICO_PATH) as PackedScene).instantiate() as Node3D
		pico.set("start_airborne", true)
		_active = Node3D.new()
		room.add_child(_active)
		_active.tree_exiting.connect(_release_player, CONNECT_ONE_SHOT)
		_active.add_child(pico)
	_waiting_scene = null
	_waiting_pico = null
	_waiting_ui = null
	if is_instance_valid(travel_hold):
		travel_hold.reparent(_active)
	else:
		# Every Pico talk keeps the room closed while it lasts, so Foxy cannot walk off the path.
		travel_hold = Node.new()
		_active.add_child(travel_hold)
		travel_hold.add_to_group(_session.ROOM_TRAVEL_HOLD_GROUP)
	if flag == PILLAR_REST_HEARD:
		# The talk's own hold keeps the room closed from here on.
		_release_rest_wait()
	var ui := (load(UI_PATH) as GDScript).new() as CanvasLayer
	ui.starts_with_closed_eyes = false
	_active.add_child(ui)
	_session.room_travel_held.connect(
		ui.set_objective.bind("", "PICO_CORAL_FINISH_BEFORE_EXIT"), CONNECT_ONE_SHOT
	)
	ui.speech_changed.connect(pico.set_speaking)
	var on_finished := _on_dialogue_finished.bind(flag, pico, ui, travel_hold, after_dialogue)
	if flag == PILLAR_REST_HEARD:
		on_finished = _on_rest_story_told.bind(pico, ui, travel_hold, after_dialogue)
	ui.dialogue_finished.connect(on_finished, CONNECT_ONE_SHOT)
	# Like the opening: Pico lands beside Foxy first, then speaks.
	var fire_points := _keep_clear_points(room)
	if flag == PILLAR_REST_HEARD and not fire_points.is_empty():
		var seat: Vector3 = pico.find_clear_ground(
			fire_points[0] + CAMPFIRE_SEAT_OFFSET, 0.0, 1.0, fire_points
		)
		pico.fly_to(seat, FLIGHT_SECONDS)
	elif was_waiting:
		pico.fly_beside(player.global_position, FLIGHT_SECONDS, fire_points)
	else:
		pico.arrive_beside(player.global_position, FLIGHT_SECONDS, fire_points)
	await pico.landed
	if not is_instance_valid(ui):
		return
	# Foxy may have started talking to someone or opened a menu while Pico flew in: wait for her.
	await _wait_until_player_free(player)
	if not is_instance_valid(ui):
		return
	pico.face_toward(player.global_position)
	var can_walk := allow_movement and not _freezes_player(flag)
	if not can_walk:
		_locked_player = player
		player.hold_for_dialogue()
		player.blocked = true
	ui.say(_resolve_lines(flag, lines), false, can_walk)


## The talks at the Tide Pillar hold Foxy in place, whatever `allow_movement` says.
func _freezes_player(flag: StringName) -> bool:
	return flag == PILLAR_TALK_HEARD or flag == PILLAR_REST_HEARD


func _resolve_lines(flag: StringName, lines: PackedStringArray) -> PackedStringArray:
	var resolved := lines.duplicate()
	if flag == BOSS_EXIT_HEARD:
		var inventory := _session.inventory as Inventory
		var has_key := inventory != null and inventory.has_item(TIDE_KEY)
		if not has_key and not _session.has_stone_table_key(TIDE_KEY):
			_replace_line(resolved, "FOXY_CORAL_P10_002", "FOXY_CORAL_P10_KEY_UNCLAIMED")
			_replace_line(resolved, "FOXY_CORAL_P10_018", "FOXY_CORAL_P10_RETURN_FOR_KEY")
	return resolved


## Second half of the talk after the rest: one branch for the pearls Foxy carries, then the guide.
func _pillar_guide_lines() -> PackedStringArray:
	var inventory := _session.inventory as Inventory
	var carries_pearls := inventory != null and inventory.count_item(PEARL_ITEM) > 0
	var branch := p06c_with_pearls if carries_pearls else p06d_without_pearls
	return branch + p06e_pearl_guide


## Pico's story is told: the screen goes black without a word, and the guide starts only once it
## is bright again. Foxy stays held in place throughout.
func _on_rest_story_told(
	pico: Node3D, ui: CanvasLayer, travel_hold: Node, after_dialogue: Callable
) -> void:
	ui.dialogue_finished.connect(
		_on_dialogue_finished.bind(PILLAR_REST_HEARD, pico, ui, travel_hold, after_dialogue),
		CONNECT_ONE_SHOT
	)
	await ui.darken_screen(BLACKOUT_FADE_SECONDS)
	await get_tree().create_timer(BLACKOUT_HOLD_SECONDS).timeout
	if not is_instance_valid(ui):
		return
	await ui.reveal_screen(BLACKOUT_FADE_SECONDS)
	if not is_instance_valid(ui):
		return
	ui.say(_pillar_guide_lines(), false, false)


func _replace_line(lines: PackedStringArray, original: String, replacement: String) -> void:
	var index := lines.find(original)
	if index >= 0:
		lines[index] = replacement


func _on_dialogue_finished(
	flag: StringName, pico: Node3D, ui: CanvasLayer, travel_hold: Node, after_dialogue: Callable
) -> void:
	_session.set_story_flag(flag)
	_release_player()
	var scene := _active
	if flag == SILAS_MEETING_FLAG:
		# Pico stays put while Foxy shops, gets the gift and equips it; P05b calls her back.
		# The room stays locked the whole time, so the hold carries over to P05b.
		ui.hide()
		_waiting_scene = scene
		_waiting_pico = pico
		_waiting_ui = ui
		_waiting_hold = travel_hold
		_active = null
	elif flag == PILLAR_TALK_HEARD:
		# Pico stays by Foxy until she has rested; the talk's room lock carries over to that wait.
		_waiting_scene = scene
		_waiting_pico = pico
		_hold_for_rest(ui, travel_hold)
		_active = null
	else:
		if is_instance_valid(travel_hold):
			_session.release_room_travel_hold(travel_hold)
		if flag == &"pico_p05b_heard":
			release_silas_hold(false)
		_send_off(pico, scene)
	if after_dialogue.is_valid():
		after_dialogue.call_deferred()


## Frees the room lock Silas's first visit set. With `send_pico_off`, Pico leaves too when no
## trade comment is coming, instead of waiting for it.
func release_silas_hold(send_pico_off := true) -> void:
	if is_instance_valid(_waiting_hold):
		_session.release_room_travel_hold(_waiting_hold)
	_waiting_hold = null
	if not send_pico_off or not is_instance_valid(_waiting_scene):
		return
	var pico := _waiting_pico
	var scene := _waiting_scene
	_waiting_scene = null
	_waiting_pico = null
	_waiting_ui = null
	_send_off(pico, scene)


## Lifts the room lock and the rest objective once the talk after the rest begins or is no
## longer due. Pico stays, since the next talk uses him.
func _release_rest_wait() -> void:
	if is_instance_valid(_waiting_hold):
		_session.release_room_travel_hold(_waiting_hold)
	_waiting_hold = null
	if is_instance_valid(_waiting_ui):
		_waiting_ui.queue_free()
	_waiting_ui = null


## Pico leaves the opposite way she came in, off screen, then fades out.
func _send_off(pico: Node3D, scene: Node) -> void:
	var player := _session.player as Player
	var origin := pico.global_position
	if is_instance_valid(player):
		origin = player.global_position
	await pico.depart_from(origin, FLIGHT_SECONDS)
	if is_instance_valid(scene):
		scene.queue_free()


func _release_player() -> void:
	if is_instance_valid(_locked_player):
		_locked_player.clear_gameplay_input()
		_locked_player.blocked = false
	_locked_player = null


func _discard_hold(hold: Variant) -> void:
	if is_instance_valid(hold):
		hold.remove_from_group(_session.ROOM_TRAVEL_HOLD_GROUP)
		hold.queue_free()


## Pico talks only once nobody else holds Foxy: another dialogue, a shop or any other menu.
func _wait_until_player_free(player: Player) -> void:
	while _player_busy(player):
		await get_tree().create_timer(BUSY_POLL_SECONDS, true).timeout


func _player_busy(player: Player) -> bool:
	if not is_instance_valid(player) or player.dead:
		return false
	var dialogic := get_node_or_null("/root/Dialogic")
	return (
		player.is_gameplay_input_blocked()
		or _session.state != _session.State.PLAYING
		or get_tree().paused
		or JournalUnlockToast.is_showing(get_tree())
		or (dialogic != null and dialogic.get("current_timeline") != null)
	)
