extends Node
## Optional story conversations. Empty line lists keep unfinished scenes dormant.

const PICO_PATH := "res://gameplay/npcs/pico/pico.tscn"
const UI_PATH := "res://gameplay/npcs/pico/pico_tutorial_ui.gd"
const CORAL_MAP := "res://world/biomes/coral_valley/map/"
const GATE_ROOM := CORAL_MAP + "room_05.tscn"
const TORTUGA_ROOM := CORAL_MAP + "room_33.tscn"
const BOSS_ROOM := CORAL_MAP + "room_08.tscn"
## The last camp on the only way to the boss.
const LAST_CAMP_ROOM := CORAL_MAP + "room_07.tscn"
const HUB_ROOM := "res://world/biomes/hub/map/castaway_cove.tscn"
const GATE_SEEN := &"coral_valley_pearl_gate_seen"
const GATE_OPEN := &"coral_valley_pearl_gate_open"
const PILLAR_TALK_HEARD := TidePearlGate.PICO_TALK_FLAG
const PILLAR_REST_HEARD := TidePearlGate.REST_DONE_FLAG
const PEARL_ITEM := &"tide_pearl"
const TORTUGA_MET := &"tortuga_cell_met"
const TORTUGA_THANKED := &"tortuga_thanked"
const BOSS_ID := &"captain_blubberbeard"
## The captain's chest hands out this journal beside Kraken March; Pico waits for both.
const BOSS_DIARY: MonsterNote = preload("res://data/notes/diary_tide.tres")
const BOSS_CHARM_HEARD := &"pico_charm_kraken_heard"
const TIDE_KEY := &"key_tide"
const TORTUGA_MEETING_HEARD := &"pico_p08a_heard"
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
const SILAS_TRADE_HEARD := &"pico_p05b_heard"
const SILAS_CUSTOMERS_HEARD := &"pico_p05d_heard"
const MIST_HEARD := &"pico_coral_mist_heard"
const DREAM_HEARD := &"pico_coral_dream_heard"
## Foxy stays in the room from the first meeting with Silas until Pico's trade comment is over.
const SILAS_HOLD_FLAGS := [&"pico_p05a_heard", &"pico_p05b_heard"]
const FLIGHT_SECONDS := 2.0
## Where Pico stands by the Tide Pillar before and between his talks, from the pillar in metres.
const PILLAR_PERCH_OFFSET := Vector3(2.2, 0.0, 3.4)
## Where Pico sits by the campfire for the talk after the rest, instead of beside Foxy.
const CAMPFIRE_SEAT_OFFSET := Vector3(3.0, 0.0, 1.6)
## The screen goes dark and comes back between Pico's story and the pearl guide, like a rest.
const BLACKOUT_FADE_SECONDS := 0.6
const BLACKOUT_HOLD_SECONDS := 0.4
const REST_TITLE := "PICO_CORAL_REST_TITLE"
const REST_INSTRUCTION := "PICO_CORAL_REST_INSTRUCTION"
const VOYAGE_TITLE := "PICO_CORAL_VOYAGE_TITLE"
const VOYAGE_INSTRUCTION := "PICO_CORAL_VOYAGE_INSTRUCTION"
const MAP_TITLE := "PICO_CORAL_MAP_TITLE"
const MAP_INSTRUCTION := "PICO_CORAL_MAP_INSTRUCTION"
const VOYAGE_HIGHLIGHT := preload("res://gameplay/npcs/pico/pico_voyage_highlight.gd")
const PILLAR_TITLE := "PICO_CORAL_PILLAR_TITLE"
const PILLAR_INSTRUCTION := "PICO_CORAL_PILLAR_INSTRUCTION"
## Set when Pico sends Foxy to Silas; the quest to ask him reads it.
const ASK_SILAS_FLAG := &"pico_ask_silas_pearls"
## Pico's Voyage Log and map lesson, after Silas has told his first rumor.
const CLUE_TALK_HEARD := &"pico_p05c_heard"
## "%d" is how many pearl places Silas can still tell; at zero this line is left out.
const PEARLS_LEFT_LINE := "PICO_CORAL_P05C_MAP_002"
## Lines of `p06e_ask_silas` that send Foxy to Silas; left out when he has nothing left to tell.
const ASK_SILAS_LINE_MARK := "_P06E_SILAS_"
const RUMOR_TELLER := preload("res://gameplay/quests/story/rumor_teller.gd")
const PEARL_QUEST := &"main_pearls"
## After Pico calls Foxy back from a locked exit she walks this far back towards him.
const STEP_BACK_METERS := 3.0
const STEP_BACK_TIMEOUT_SECONDS := 1.5
const STEP_BACK_ARRIVAL_METERS := 0.35
const STEP_BACK_SPEED_SCALE := 0.6
const SEAL_HEARD := &"pico_seal_heard"
const COVE_GUIDE_DONE := &"pico_cove_completed"
const JOURNAL_HEARD := &"pico_coral_journal_heard"
## Every Coral Valley creature and its elite. Pico remarks on them once all are in the journal.
const CORAL_JOURNAL_NOTES: Array[MonsterNote] = [
	preload("res://data/notes/crab.tres"),
	preload("res://data/notes/elite_crab.tres"),
	preload("res://data/notes/hermit_crab.tres"),
	preload("res://data/notes/elite_hermit_crab.tres"),
	preload("res://data/notes/barrel.tres"),
	preload("res://data/notes/elite_barrel.tres"),
	preload("res://data/notes/coral_skeleton.tres"),
	preload("res://data/notes/elite_coral_skeleton.tres"),
]

@export var keep_room_during_p09: bool = true
@export var keep_room_during_p10: bool = true
@export_group("Dialogue Keys")
@export var p05a_silas_meeting: PackedStringArray
@export var p05b_silas_trade: PackedStringArray
## After a later visit to Silas: why his stall has no customers.
@export var p05d_silas_customers: PackedStringArray
## At the first rest at a Coral Valley campfire: the mist, the curse and the wishes.
@export var mist_campfire: PackedStringArray
## On the way in to the last camp before Blubberbeard: what Foxy and the old crew wished for.
@export var dream_before_boss: PackedStringArray
## Beside the Tide Pillar, right after Foxy reads the carving; sends her to the campfire.
@export var p06a_pillar_talk: PackedStringArray
## After that rest: Pico's story, then a branch for the pearls Foxy carries.
@export var p06b_campfire_story: PackedStringArray
## Some pearls but not all: this branch, then the guide.
@export var p06c_with_pearls: PackedStringArray
## No pearl yet: this branch, then the guide.
@export var p06d_without_pearls: PackedStringArray
## The end of the pillar talk when pearls are missing: use the pillar, then go and ask Silas.
@export var p06e_ask_silas: PackedStringArray
## Every pearl already in the bag: no guide, Pico sends Foxy straight to the pillar.
@export var p06f_all_pearls: PackedStringArray
## Said in turn when Foxy walks into a locked exit while Pico waits for the rest, log or map.
@export var rest_nudges: PackedStringArray
@export var voyage_nudges: PackedStringArray
## After Silas's first rumor: Pico has Foxy track it in the Voyage Log and show it on the map.
@export var p05c_clue_ask: PackedStringArray
## Once she closes that map: next time, open the map straight away.
@export var p05c_after_log: PackedStringArray
## Once she has opened the map with its own key: how many places Silas still knows, goodbye.
@export var p05c_after_map: PackedStringArray
@export var map_nudges: PackedStringArray
## Said in turn when Foxy walks into a locked exit with every pearl but the gate still shut.
@export var pillar_nudges: PackedStringArray
## Said in turn when Foxy walks into a locked exit of Silas's room before equipping his Charm.
@export var charm_equip_nudges: PackedStringArray
@export var p08a_tortuga_meeting: PackedStringArray
@export var p08b_tortuga_thanks: PackedStringArray
@export var p09_gate_opened: PackedStringArray
@export var p10_boss_exit: PackedStringArray
@export var p10b_hub_return: PackedStringArray
@export var charm_abyssal_whirlpool: PackedStringArray
@export var charm_arrow_rain: PackedStringArray
@export var charm_kraken_march: PackedStringArray
## The first time Foxy uses the Stone Table, once the Cove tour is over: the opening, then one
## ending for where the Tide Key is.
@export var seal_opening: PackedStringArray
@export var seal_before_boss: PackedStringArray
## Foxy carries the key; the placement follows the talk.
@export var seal_with_key: PackedStringArray
## Blubberbeard is beaten but the key is still in his lair.
@export var seal_key_left: PackedStringArray
## On the first arrival in a safe room after every Coral Valley creature is in the journal.
@export var coral_journal_complete: PackedStringArray

var _session: Node
var _pending: Array[Dictionary] = []
var _active: Node3D
var _locked_player: Player
## Pico stays beside Foxy after greeting her at Silas's, until the trade comment (P05b) is due.
var _waiting_scene: Node3D
var _waiting_pico: Node3D
var _waiting_ui: CanvasLayer
var _waiting_hold: Node
## What Pico says when Foxy walks into a locked exit during a wait; empty when not waiting.
var _exit_nudge: Callable
var _nudge_index := 0
var _calling_back := false
## Pico stands by the pillar for the open gate himself, so the gate does not call a second Pico.
var _awaiting_gate := false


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
		if _waits_for_boss_rewards(_pending.front()):
			return
		var cue: Dictionary = _pending.pop_front()
		if cue.room == room and not _session.has_story_flag(cue.flag):
			_play(room, player, cue.flag, cue.lines, cue.travel_hold, cue.after_dialogue)
			break
		_discard_hold(cue.travel_hold)
	set_physics_process(not _pending.is_empty())


## Beside the captain's chest, Pico flies in only once Foxy holds the journal too and both
## notices have played out.
func _waits_for_boss_rewards(cue: Dictionary) -> bool:
	var room := get_tree().current_scene
	if cue.flag != BOSS_CHARM_HEARD or cue.room != room or room.scene_file_path != BOSS_ROOM:
		return false
	return (
		not get_node("/root/NoteProgress").is_unlocked(BOSS_DIARY)
		or JournalUnlockToast.is_pending(get_tree())
	)


func queue_silas_meeting(open_shop: Callable) -> bool:
	return _queue(get_tree().current_scene, &"pico_p05a_heard", p05a_silas_meeting, open_shop)


## Whether Pico still has to fly in for the talk that sets `flag`.
func is_talk_queued(flag: StringName) -> bool:
	return _pending.any(func(cue: Dictionary) -> bool: return cue.flag == flag)


## Whether a talk of this encounter is playing, waiting its turn or keeping Pico in the room.
func is_busy() -> bool:
	return (
		not _pending.is_empty() or is_instance_valid(_active) or is_instance_valid(_waiting_scene)
	)


## Follows a later visit to Silas, unless Pico already has something else to say.
func queue_silas_customers() -> void:
	if not _session.has_story_flag(SILAS_TRADE_HEARD) or is_busy():
		return
	if _session.pico_misty_encounter.is_busy():
		return
	_queue(get_tree().current_scene, SILAS_CUSTOMERS_HEARD, p05d_silas_customers)


func queue_silas_trade() -> void:
	_queue(get_tree().current_scene, &"pico_p05b_heard", p05b_silas_trade)


## Whether the Stone Table should hand its first use to Pico. Before the Cove tour ends the
## tour's own Pico is still around.
func wants_seal_talk() -> bool:
	return (
		not _session.has_story_flag(SEAL_HEARD)
		and _session.has_story_flag(COVE_GUIDE_DONE)
		and not seal_opening.is_empty()
	)


## `after_dialogue` runs once the talk is over, such as placing the key Foxy carries.
func queue_seal_talk(after_dialogue: Callable = Callable()) -> bool:
	var ending := seal_before_boss
	var inventory := _session.inventory as Inventory
	var encounter: Dictionary = _session.boss_encounters.get(BOSS_ID, {})
	if inventory != null and inventory.has_item(TIDE_KEY):
		ending = seal_with_key
	elif encounter.get("defeated", false):
		ending = seal_key_left
	return _queue(get_tree().current_scene, SEAL_HEARD, seal_opening + ending, after_dialogue)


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
	# After every other talk of this arrival is queued, including P10 from room travel.
	_queue_journal_talk.call_deferred(room)
	if room == null or not room.scene_file_path.begins_with(CORAL_MAP):
		return
	_connect_campfires(room)
	if room.scene_file_path == LAST_CAMP_ROOM:
		_queue_dream_talk(room)
	if room.scene_file_path == GATE_ROOM and not p06b_campfire_story.is_empty():
		_set_up_pillar_room(room)


func _connect_campfires(room: Node) -> void:
	for point in room.find_children("*", "CampfireRestPoint", true, false):
		var campfire := point as CampfireRestPoint
		if not campfire.rested.is_connected(_on_campfire_rested):
			campfire.rested.connect(_on_campfire_rested)


## Pico asks before the boss fight; Blubberbeard then asks Foxy much the same.
func _queue_dream_talk(room: Node) -> void:
	var encounter: Dictionary = _session.boss_encounters.get(BOSS_ID, {})
	if encounter.get("defeated", false) or _session.death_recovery.lesson_pending:
		return
	_queue(room, DREAM_HEARD, dream_before_boss)


## Pico talks about the creatures once every Coral Valley entry is in the journal, on the first
## arrival in a safe room that has no other Pico scene due. Otherwise it waits for the next one.
func _queue_journal_talk(room: Node) -> void:
	var base_room := room as BaseRoom
	if base_room == null or not base_room.safe_room or get_tree().current_scene != room:
		return
	if _session.has_story_flag(JOURNAL_HEARD) or not _pending.is_empty():
		return
	if is_instance_valid(_active) or is_instance_valid(_waiting_scene):
		return
	if _session.pico_misty_encounter.is_busy():
		return
	if _session.death_recovery.lesson_pending:
		return
	if room.scene_file_path == GATE_ROOM and _pillar_story_due():
		return
	var notes := get_node("/root/NoteProgress")
	for note: MonsterNote in CORAL_JOURNAL_NOTES:
		if not notes.is_unlocked(note):
			return
	_queue(room, JOURNAL_HEARD, coral_journal_complete)


## The pillar talks keep Pico by the Tide Pillar until the gate opens or the rest talk is over.
func _pillar_story_due() -> bool:
	return not (_session.has_story_flag(GATE_OPEN) or _session.has_story_flag(PILLAR_REST_HEARD))


## Pico's diary comes with the talk at the campfire. A gate that opened without it (an older
## save) still hands the diary over, so nobody loses it.
func _grant_diary_after_gate_opened() -> void:
	if _session.has_story_flag(GATE_OPEN) and not _session.has_story_flag(PILLAR_REST_HEARD):
		_session.set_story_flag(PILLAR_REST_HEARD)


## Until the rest talk is done and the gate is open, Pico stands by the pillar. The story state
## comes only from flags, so it is rebuilt after a death, a load or a trip to another room.
func _set_up_pillar_room(room: Node) -> void:
	if not _pillar_story_due():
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
	pico.global_position = pico.find_perch(
		gate.global_position + PILLAR_PERCH_OFFSET, gate.global_position, _keep_clear_points(room)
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
	if not ui.speech_changed.is_connected(_waiting_pico.set_speaking):
		ui.speech_changed.connect(_waiting_pico.set_speaking)
	ui.set_objective(REST_TITLE, REST_INSTRUCTION)
	_set_exit_nudge(_nudge.bind(ui, _waiting_pico, rest_nudges, REST_TITLE, REST_INSTRUCTION))


## Pico calls Foxy back when she walks into the exit the wait keeps locked. `nudge` is empty
## when the wait is over.
func _set_exit_nudge(nudge: Callable) -> void:
	if _exit_nudge.is_valid() and _session.room_travel_held.is_connected(_exit_nudge):
		_session.room_travel_held.disconnect(_exit_nudge)
	_exit_nudge = nudge
	_nudge_index = 0
	if nudge.is_valid():
		_session.room_travel_held.connect(nudge)


## Silas's Charm lesson keeps the room shut; Pico, waiting there since the greeting, calls
## Foxy back from an exit. Without him the lesson's objective simply comes back.
func call_back_for_charm(ui: CanvasLayer, title: String, instruction: String) -> void:
	if not is_instance_valid(_waiting_pico):
		ui.set_objective(title, instruction)
		return
	if not ui.speech_changed.is_connected(_waiting_pico.set_speaking):
		ui.speech_changed.connect(_waiting_pico.set_speaking)
	_nudge(ui, _waiting_pico, charm_equip_nudges, title, instruction)


## Like Silas at his market: Foxy stops, Pico says the next of `lines` in the dialogue box, then
## she walks a few steps back towards him and the objective returns. Lines go round in turn.
func _nudge(
	ui: CanvasLayer, pico: Node3D, lines: PackedStringArray, title: String, instruction: String
) -> void:
	if not is_instance_valid(ui) or not is_instance_valid(pico):
		_set_exit_nudge(Callable())
		return
	var player := _session.player as Player
	if _calling_back or ui.talking or lines.is_empty() or _player_busy(player):
		return
	_calling_back = true
	_locked_player = player
	player.hold_for_dialogue()
	player.blocked = true
	pico.face_toward(player.global_position)
	ui.say(PackedStringArray([lines[_nudge_index % lines.size()]]), false, false)
	_nudge_index += 1
	await ui.dialogue_finished
	if is_instance_valid(player) and not player.dead:
		await _step_back(player, pico.global_position)
	_release_player()
	_calling_back = false
	if is_instance_valid(ui):
		ui.set_objective(title, instruction)


## Foxy turns round and walks a little way back into the room, clear of the exit.
func _step_back(player: Player, towards: Vector3) -> void:
	var direction := towards - player.global_position
	direction.y = 0.0
	if direction.is_zero_approx():
		return
	var target := player.global_position + direction.normalized() * STEP_BACK_METERS
	var seconds_left := STEP_BACK_TIMEOUT_SECONDS
	while seconds_left > 0.0 and is_instance_valid(player) and not player.dead:
		var offset := target - player.global_position
		offset.y = 0.0
		if offset.length() <= STEP_BACK_ARRIVAL_METERS:
			break
		player.scripted_move_direction = offset.normalized() * STEP_BACK_SPEED_SCALE
		await get_tree().physics_frame
		seconds_left -= get_physics_process_delta_time()
	if is_instance_valid(player):
		player.scripted_move_direction = Vector3.ZERO
		player.hold_for_dialogue()


func _on_room_travel_finished(source: String) -> void:
	var room := get_tree().current_scene
	if room == null:
		return
	# A rematch reloads the boss room; only walking out of it counts.
	if source == BOSS_ROOM and room.scene_file_path != BOSS_ROOM:
		var encounter: Dictionary = _session.boss_encounters.get(BOSS_ID, {})
		if encounter.get("defeated", false):
			_queue(room, BOSS_EXIT_HEARD, p10_boss_exit)


func _on_story_flag_set(flag: StringName) -> void:
	var room := get_tree().current_scene
	if room == null:
		return
	if String(flag).begins_with(RUMOR_TELLER.HEARD_PREFIX):
		if _session.has_story_flag(ASK_SILAS_FLAG):
			_queue(room, CLUE_TALK_HEARD, p05c_clue_ask)
	elif flag == GATE_SEEN and room.scene_file_path == GATE_ROOM:
		_queue(room, PILLAR_TALK_HEARD, p06a_pillar_talk)
	elif flag == GATE_OPEN and room.scene_file_path == GATE_ROOM:
		_end_pillar_story()
		if not _awaiting_gate:
			_queue(room, GATE_HEARD, p09_gate_opened)
	elif room.scene_file_path == TORTUGA_ROOM:
		match flag:
			TORTUGA_MET:
				_queue(room, TORTUGA_MEETING_HEARD, p08a_tortuga_meeting)
			TORTUGA_THANKED:
				_queue(room, TORTUGA_EXIT_HEARD, p08b_tortuga_thanks)


func _on_campfire_rested(_player: Player) -> void:
	var room := get_tree().current_scene
	if room.scene_file_path != GATE_ROOM:
		_queue_mist_talk(room)
		return
	if not _pillar_story_due():
		_queue_mist_talk(room)
	elif (
		_session.has_story_flag(PILLAR_TALK_HEARD)
		and not _session.has_story_flag(PILLAR_REST_HEARD)
	):
		_queue(room, PILLAR_REST_HEARD, p06b_campfire_story)


## Waits for the next rest when Pico is already busy or the boss is still in the room.
func _queue_mist_talk(room: Node) -> void:
	if room.scene_file_path == BOSS_ROOM or is_busy() or _session.death_recovery.lesson_pending:
		return
	_queue(room, MIST_HEARD, mist_campfire)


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
	if _session.are_charms_debug_granted():
		return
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
		or flag == CLUE_TALK_HEARD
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
	ui.speech_changed.connect(pico.set_speaking)
	var on_finished := _on_dialogue_finished.bind(flag, pico, ui, travel_hold, after_dialogue)
	if flag == CLUE_TALK_HEARD:
		on_finished = _on_clue_asked.bind(_rumor_told(), pico, ui, travel_hold, after_dialogue)
	elif flag == PILLAR_REST_HEARD:
		on_finished = _on_rest_story_told.bind(pico, ui, travel_hold, after_dialogue)
	ui.dialogue_finished.connect(on_finished, CONNECT_ONE_SHOT)
	# Like the opening: Pico lands beside Foxy first, then speaks.
	var fire_points := _keep_clear_points(room)
	if flag == PILLAR_REST_HEARD and not fire_points.is_empty():
		var seat: Vector3 = pico.find_perch(
			fire_points[0] + CAMPFIRE_SEAT_OFFSET, player.global_position, fire_points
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
	# Foxy stands still for every talk; she walks again once Pico is done.
	_locked_player = player
	player.hold_for_dialogue()
	player.blocked = true
	ui.say(_resolve_lines(flag, lines), false, false)


func _resolve_lines(flag: StringName, lines: PackedStringArray) -> PackedStringArray:
	var resolved := lines.duplicate()
	if flag == BOSS_EXIT_HEARD:
		var inventory := _session.inventory as Inventory
		var has_key := inventory != null and inventory.has_item(TIDE_KEY)
		if not has_key and not _session.has_stone_table_key(TIDE_KEY):
			_replace_line(resolved, "FOXY_CORAL_P10_024", "FOXY_CORAL_P10_RETURN_FOR_KEY")
	return resolved


## Pico's story is told: the screen goes black without a word, and the next part starts only
## once it is bright again. Foxy stays held in place throughout. With every pearl in the bag
## Pico sends her straight to the pillar; otherwise he sends her to the Voyage Log first.
func _on_rest_story_told(
	pico: Node3D, ui: CanvasLayer, travel_hold: Node, after_dialogue: Callable
) -> void:
	var inventory := _session.inventory as Inventory
	var carried := inventory.count_item(PEARL_ITEM) if inventory != null else 0
	var gate := _find_gate(get_tree().current_scene) as TidePearlGate
	var needed := gate.pearls_required if gate != null else 5
	var lines := p06f_all_pearls
	if carried >= needed:
		ui.dialogue_finished.connect(
			_on_all_pearls_told.bind(pico, ui, travel_hold, after_dialogue), CONNECT_ONE_SHOT
		)
	else:
		var silas_knows_more := not RUMOR_TELLER.next_untold(_session, true).is_empty()
		lines = (p06c_with_pearls if carried > 0 else p06d_without_pearls).duplicate()
		for key: String in p06e_ask_silas:
			if silas_knows_more or not key.contains(ASK_SILAS_LINE_MARK):
				lines.append(key)
		ui.dialogue_finished.connect(
			_on_sent_to_silas.bind(silas_knows_more, pico, ui, travel_hold, after_dialogue),
			CONNECT_ONE_SHOT
		)
	await ui.darken_screen(BLACKOUT_FADE_SECONDS)
	await get_tree().create_timer(BLACKOUT_HOLD_SECONDS).timeout
	if not is_instance_valid(ui):
		return
	await ui.reveal_screen(BLACKOUT_FADE_SECONDS)
	if not is_instance_valid(ui):
		return
	ui.say(lines, false, false)


## Every pearl already in the bag: the room stays locked and Pico waits until Foxy has set them
## into the pillar, then cheers the open gate (P09) himself instead of flying off and back.
func _on_all_pearls_told(
	pico: Node3D, ui: CanvasLayer, travel_hold: Node, after_dialogue: Callable
) -> void:
	# The pillar only takes pearls once this talk is over; it also opens Pico's log.
	_session.set_story_flag(PILLAR_REST_HEARD)
	_awaiting_gate = true
	var gate_open := func() -> bool: return _session.has_story_flag(GATE_OPEN)
	var done := await _wait_for_task(
		ui, pico, pillar_nudges, PILLAR_TITLE, PILLAR_INSTRUCTION, gate_open
	)
	_awaiting_gate = false
	if not done:
		return
	ui.dialogue_finished.connect(
		_on_dialogue_finished.bind(GATE_HEARD, pico, ui, travel_hold, after_dialogue),
		CONNECT_ONE_SHOT
	)
	ui.say(p09_gate_opened, false, false)


func _on_sent_to_silas(
	silas_knows_more: bool,
	pico: Node3D,
	ui: CanvasLayer,
	travel_hold: Node,
	after_dialogue: Callable
) -> void:
	if silas_knows_more:
		_session.set_story_flag(ASK_SILAS_FLAG)
	_on_dialogue_finished(PILLAR_REST_HEARD, pico, ui, travel_hold, after_dialogue)


## The rumor Silas has just told. He tells them in list order, so it is the last one heard.
func _rumor_told() -> StoryQuest:
	var quests: Node = _session.story_quests
	var told: StoryQuest = null
	for rumor: String in RUMOR_TELLER.NAMES:
		if RUMOR_TELLER.was_heard(_session, StringName(RUMOR_TELLER.QUEST_PREFIX + rumor)):
			told = quests.CATALOG.find(StringName(RUMOR_TELLER.QUEST_PREFIX + rumor))
	return told if told != null else quests.CATALOG.find(PEARL_QUEST)


## Foxy walks free with the room still locked; a glow leads her through the Voyage Log to track
## the rumor and show it on the map. Once she has closed that map, Pico has her open it herself.
func _on_clue_asked(
	rumor: StoryQuest, pico: Node3D, ui: CanvasLayer, travel_hold: Node, after_dialogue: Callable
) -> void:
	var player := _session.player as Player
	var highlight := VOYAGE_HIGHLIGHT.new()
	ui.add_child(highlight)
	highlight.watch(player.inventory_ui, rumor)
	var shown := [false]
	var log_tab := player.inventory_ui.get_voyage_tab()
	var quests: Node = _session.story_quests
	# Show on map only counts once the rumor is tracked, so both buttons get pressed.
	var mark_shown := func(_room: String) -> void: shown[0] = shown[0] or quests.is_pinned(rumor)
	log_tab.map_requested.connect(mark_shown)
	var done := await _wait_for_task(
		ui, pico, voyage_nudges, VOYAGE_TITLE, VOYAGE_INSTRUCTION, func() -> bool: return shown[0]
	)
	log_tab.map_requested.disconnect(mark_shown)
	if not done:
		return
	highlight.queue_free()
	ui.dialogue_finished.connect(
		_on_map_asked.bind(pico, ui, travel_hold, after_dialogue), CONNECT_ONE_SHOT
	)
	ui.say(p05c_after_log, false, false)


## The room stays locked until Foxy has opened the map with its key and closed it again; then
## Pico says how many places Silas still knows and leaves.
func _on_map_asked(
	pico: Node3D, ui: CanvasLayer, travel_hold: Node, after_dialogue: Callable
) -> void:
	var opened := [false]
	var map_open := func() -> bool:
		opened[0] = opened[0] or _session.state == _session.State.WORLD_MAP
		return opened[0]
	if not await _wait_for_task(ui, pico, map_nudges, MAP_TITLE, MAP_INSTRUCTION, map_open):
		return
	ui.dialogue_finished.connect(
		_on_dialogue_finished.bind(CLUE_TALK_HEARD, pico, ui, travel_hold, after_dialogue),
		CONNECT_ONE_SHOT
	)
	ui.say(_after_map_lines(), false, false)


## The goodbye, with the count of pearl places Silas has not told and Foxy has not come across.
func _after_map_lines() -> PackedStringArray:
	var remaining := RUMOR_TELLER.untold(_session, true).size()
	var lines := PackedStringArray()
	for key: String in p05c_after_map:
		if key != PEARLS_LEFT_LINE:
			lines.append(key)
		elif remaining > 0:
			lines.append(tr(key) % remaining)
	return lines


## Lets Foxy walk with `title` as her objective while the room stays locked (walking into an exit
## gets one of `nudges`), until `done` holds and she is back in play; then holds her still for
## the rest of the talk. False when the scene went away first.
func _wait_for_task(
	ui: CanvasLayer,
	pico: Node3D,
	nudges: PackedStringArray,
	title: String,
	instruction: String,
	done: Callable
) -> bool:
	var player := _session.player as Player
	_release_player()
	ui.set_objective(title, instruction)
	_set_exit_nudge(_nudge.bind(ui, pico, nudges, title, instruction))
	# Menus pause the game, so the check runs on a timer that ignores the pause.
	while not done.call() or _player_busy(player):
		await get_tree().create_timer(BUSY_POLL_SECONDS, true).timeout
		if not is_instance_valid(ui) or not is_instance_valid(player):
			_set_exit_nudge(Callable())
			return false
	_set_exit_nudge(Callable())
	ui.set_objective("", "")
	_locked_player = player
	player.hold_for_dialogue()
	player.blocked = true
	pico.face_toward(player.global_position)
	return true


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
	_set_exit_nudge(Callable())
	if is_instance_valid(_waiting_hold):
		_session.release_room_travel_hold(_waiting_hold)
	_waiting_hold = null
	if is_instance_valid(_waiting_ui):
		_waiting_ui.queue_free()
	_waiting_ui = null


## Pico leaves the opposite way he came in and is freed once he is out of view.
func _send_off(pico: Node3D, scene: Node) -> void:
	var player := _session.player as Player
	var origin := pico.global_position
	if is_instance_valid(player):
		origin = player.global_position
	await pico.depart_from(origin)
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
