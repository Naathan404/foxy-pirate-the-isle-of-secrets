extends Node
## Pico's story talks in Misty Swamp (M02 to M10, script in docs/lore). Each plays once. Foxy
## stands still from the moment Pico sets off, so he lands where nothing is in the way, and the
## room stays closed until he has finished. From M09 on he waits by the lair for her return.

## A small piece of acting between two lines.
enum Beat { PAUSE, TAKE_WING, DODGE, LOOK_BACK }

const PICO_PATH := "res://gameplay/npcs/pico/pico.tscn"
const UI_PATH := "res://gameplay/npcs/pico/pico_tutorial_ui.gd"
const MAP_DIR := "res://world/biomes/misty_swamp/map/"
const FIRST_CAMP_ROOM := MAP_DIR + "room_01.tscn"
const LAST_CAMP_ROOM := MAP_DIR + "room_02.tscn"
const LAIR_DOOR_ROOM := MAP_DIR + "room_03.tscn"
const BOSS_ROOM := MAP_DIR + "room_05.tscn"
const CROAK_ROOM := MAP_DIR + "room_06.tscn"
const LOTUS_ROOM := MAP_DIR + "room_16.tscn"
const GRAVEYARD_ROOM := MAP_DIR + "room_24.tscn"
const STAR_GATE_ROOM := MAP_DIR + "room_35.tscn"
const FADED_ROOM := MAP_DIR + "room_37.tscn"

const M02_HEARD := &"pico_misty_m02_heard"
const M03_HEARD := &"pico_misty_m03_heard"
const M04_HEARD := &"pico_misty_m04_heard"
const M05_HEARD := &"pico_misty_m05_heard"
const M06_HEARD := &"pico_misty_m06_heard"
const M07_HEARD := &"pico_misty_m07_heard"
const M08_HEARD := &"pico_misty_m08_heard"
const M09_HEARD := &"pico_misty_m09_heard"
const M10_HEARD := &"pico_misty_m10_heard"
## Foxy asked Pico to sail with her. Any other place that asks must check and set it too.
const SAIL_INVITED := &"pico_sail_invited"
## The one line about the key left in the lair is no talk of its own, so it leaves no record.
const NO_RECORD := &""

const BOSS_ID := &"seraphina"
const FLORA_KEY := &"key_flora"
const KEYS_FOR_INVITATION := 2
## Talks held beside the `PicoTalkSpot` of the room.
const AT_SPOT_FLAGS: Array[StringName] = [M04_HEARD, M05_HEARD, M08_HEARD]
## Pico is still busy with what he looks at when Foxy walks up.
const PREOCCUPIED_FLAGS: Array[StringName] = [M05_HEARD, M08_HEARD]
## Acting right before a line, by the line's key.
const BEATS := {
	"FOXY_MISTY_M02_006": Beat.TAKE_WING,
	"PICO_MISTY_M03_005": Beat.DODGE,
	"FOXY_MISTY_M05_002": Beat.PAUSE,
	"FOXY_MISTY_M07_006": Beat.PAUSE,
	"FOXY_MISTY_M10_009": Beat.PAUSE,
	"FOXY_MISTY_M10_010": Beat.LOOK_BACK,
}

const FLIGHT_SECONDS := 2.0
const HOP_SECONDS := 1.1
const DODGE_METERS := 3.2
const FOXY_STEP_METERS := 1.1
const PAUSE_SECONDS := 1.3
const WING_SECONDS := 0.6
const LOOK_BACK_SECONDS := 1.0
const WALK_TIMEOUT_SECONDS := 3.5
const WALK_ARRIVAL_METERS := 0.3
const WALK_SPEED_SCALE := 0.6
## Foxy must be free this long first: other scenes hand her over with short gaps in between.
const SETTLE_SECONDS := 0.4
const TOWARDS_LAIR := Vector3.BACK

@export_group("Dialogue Keys")
@export var m02_star_chart: PackedStringArray
@export var m03_croak_hut: PackedStringArray
## Pico offers to fly the mist lotus back to Madame Croak.
@export var croak_lotus: PackedStringArray
@export var m04_first_marks: PackedStringArray
@export var m05_graveyard: PackedStringArray
@export var m06_star_lit: PackedStringArray
@export var m07_faded_houses: PackedStringArray
@export var m08_marks_again: PackedStringArray
## Instead of `m08_marks_again` when Foxy never heard M04.
@export var m08_marks_new: PackedStringArray
@export var m09_before_lair: PackedStringArray
@export var m10_after_lair: PackedStringArray
## Follows M10 when Flora is the second key.
@export var m10_two_keys: PackedStringArray
@export var m10_key_left: PackedStringArray

var _session: Node
var _pending: Array[Dictionary] = []
## The cue being told, from Pico's flight in to the last line; empty otherwise.
var _playing: Dictionary = {}
## The scene of the talk being played, freed once Pico is out of view.
var _active: Node3D
var _locked_player: Player
## Pico by the lair, between M09 and M10.
var _waiting_scene: Node3D
var _waiting_pico: Node3D
var _free_seconds := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_session = get_parent()
	_session.story_flag_set.connect(_on_story_flag_set)
	_session.scene_transition_finished.connect(_on_arrival)
	_session.room_travel_finished.connect(_on_room_travel_finished)
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	if not _playing.is_empty():
		if not is_instance_valid(_active) or _is_foxy_dead():
			_abandon_talk()
		return
	if _pending.is_empty():
		set_physics_process(false)
		return
	if is_instance_valid(_active):
		return
	if not _is_foxy_free():
		_free_seconds = 0.0
		return
	_free_seconds += delta
	if _free_seconds < SETTLE_SECONDS:
		return
	_free_seconds = 0.0
	var cue: Dictionary = _pending.pop_front()
	if is_instance_valid(cue.room) and cue.room == get_tree().current_scene:
		_play(cue)
	else:
		_release(cue.hold)


## Whether a talk is playing or due, or Pico is already standing in the room.
func is_busy() -> bool:
	return (
		not _pending.is_empty() or is_instance_valid(_active) or is_instance_valid(_waiting_scene)
	)


## A talk decided elsewhere (PicoMistyErrands). Ignored outside Misty Swamp and in the boss room.
func request_talk(room: Node, flag: StringName, lines: PackedStringArray) -> void:
	var path := room.scene_file_path
	if path.begins_with(MAP_DIR) and path != BOSS_ROOM:
		_queue(room, flag, lines)


## The room or Foxy is gone, so the talk is still owed: nothing is recorded.
func _abandon_talk() -> void:
	var hold: Variant = _playing.hold
	_playing = {}
	_release(hold)
	if is_instance_valid(_active):
		_active.queue_free()


## A hold is freed with its room, so loading a save can leave a cue with none.
func _release(hold: Variant) -> void:
	if is_instance_valid(hold):
		_session.release_room_travel_hold(hold)


func _is_foxy_dead() -> bool:
	return not is_instance_valid(_locked_player) or _locked_player.dead


func _is_foxy_free() -> bool:
	var player := _session.player as Player
	if not is_instance_valid(player) or player.dead or not player.is_on_floor():
		return false
	if player.is_gameplay_input_blocked() or player.is_charm_casting():
		return false
	if _session.state != _session.State.PLAYING or _session.death_recovery.lesson_pending:
		return false
	if JournalUnlockToast.is_pending(get_tree()) or _session.pico_coral_encounter.is_busy():
		return false
	var dialogic := get_node_or_null("/root/Dialogic")
	return dialogic == null or dialogic.get("current_timeline") == null


func _on_arrival() -> void:
	_pending.clear()
	var room := get_tree().current_scene
	if room == null or not room.scene_file_path.begins_with(MAP_DIR):
		return
	_watch_campfires(room)
	if room.scene_file_path == LOTUS_ROOM and _session.has_story_flag(CroakOrder.LOTUS_PICKED_FLAG):
		_queue(room, CroakOrder.LOTUS_SENT_FLAG, croak_lotus)
	if room.scene_file_path == LAIR_DOOR_ROOM:
		_arrive_at_lair_door(room)
	elif not _is_boss_defeated():
		_catch_up(room)


## A talk that was due when the game was closed is still owed on the next visit.
func _catch_up(room: Node) -> void:
	match room.scene_file_path:
		CROAK_ROOM:
			var is_home := not CroakNpc.has_moved_to_cove(_session)
			if is_home and _session.has_story_flag(CroakNpc.MET_FLAG):
				_queue(room, M03_HEARD, m03_croak_hut)
		GRAVEYARD_ROOM:
			if _session.has_story_flag(MistyStar.FOUND_FLAGS[MistyStar.Shard.TIDEGRAVE]):
				_queue(room, M05_HEARD, m05_graveyard)
		STAR_GATE_ROOM:
			if _session.has_story_flag(MistyStar.LIT_FLAG):
				_queue(room, M06_HEARD, m06_star_lit)
			elif _session.has_story_flag(MistyStar.CHART_FLAG):
				_queue(room, M02_HEARD, m02_star_chart)


func _on_story_flag_set(flag: StringName) -> void:
	var room := get_tree().current_scene
	if room == null:
		return
	var path := room.scene_file_path
	if flag == MistyStar.CHART_FLAG and path == STAR_GATE_ROOM:
		_queue(room, M02_HEARD, m02_star_chart)
	elif flag == CroakNpc.MET_FLAG and path == CROAK_ROOM:
		_queue(room, M03_HEARD, m03_croak_hut)
	elif flag == CroakOrder.LOTUS_PICKED_FLAG and path == LOTUS_ROOM:
		_queue(room, CroakOrder.LOTUS_SENT_FLAG, croak_lotus)
	elif flag == MistyStar.FOUND_FLAGS[MistyStar.Shard.TIDEGRAVE] and path == GRAVEYARD_ROOM:
		_queue(room, M05_HEARD, m05_graveyard)
	elif flag == MistyStar.LIT_FLAG and path == STAR_GATE_ROOM:
		_queue(room, M06_HEARD, m06_star_lit)


func _watch_campfires(room: Node) -> void:
	if not room.scene_file_path in [FIRST_CAMP_ROOM, FADED_ROOM, LAST_CAMP_ROOM]:
		return
	for point in room.find_children("*", "CampfireRestPoint", true, false):
		var campfire := point as CampfireRestPoint
		if not campfire.rested.is_connected(_on_campfire_rested):
			campfire.rested.connect(_on_campfire_rested)


func _on_campfire_rested(_player: Player) -> void:
	var room := get_tree().current_scene
	match room.scene_file_path:
		FIRST_CAMP_ROOM:
			_queue(room, M04_HEARD, m04_first_marks)
		FADED_ROOM:
			_queue(room, M07_HEARD, m07_faded_houses)
		LAST_CAMP_ROOM:
			var knows_joke: bool = _session.has_story_flag(M04_HEARD)
			_queue(room, M08_HEARD, m08_marks_again if knows_joke else m08_marks_new)


func _arrive_at_lair_door(room: Node) -> void:
	if _session.has_story_flag(M10_HEARD):
		return
	if not _is_boss_defeated():
		_queue(room, M09_HEARD, m09_before_lair)
	elif _has_key(FLORA_KEY):
		_queue(room, M10_HEARD, _m10_lines())
	if _session.has_story_flag(M09_HEARD) and not _session.death_recovery.lesson_pending:
		_spawn_waiting_pico(room)


## Beaten the boss but walked out without the key: Pico hears about it and keeps waiting.
func _on_room_travel_finished(source: String) -> void:
	var room := get_tree().current_scene
	if room == null or source != BOSS_ROOM or room.scene_file_path != LAIR_DOOR_ROOM:
		return
	if _is_boss_defeated() and not _has_key(FLORA_KEY) and not _session.has_story_flag(M10_HEARD):
		_queue(room, NO_RECORD, m10_key_left)


func _is_boss_defeated() -> bool:
	var encounter: Dictionary = _session.boss_encounters.get(BOSS_ID, {})
	return encounter.get("defeated", false)


func _has_key(key: StringName) -> bool:
	var inventory := _session.inventory as Inventory
	return _session.has_stone_table_key(key) or (inventory != null and inventory.has_item(key))


func _m10_lines() -> PackedStringArray:
	return m10_after_lair + m10_two_keys if _is_invitation_due() else m10_after_lair


func _is_invitation_due() -> bool:
	var held: int = _session.STONE_TABLE_FLAGS.keys().filter(_has_key).size()
	return held == KEYS_FOR_INVITATION and not _session.has_story_flag(SAIL_INVITED)


func _queue(room: Node, flag: StringName, lines: PackedStringArray) -> void:
	if lines.is_empty() or _session.has_story_flag(flag):
		return
	if _playing.get("flag") == flag or _pending.any(_is_cue_of.bind(flag)):
		return
	var hold := Node.new()
	hold.add_to_group(_session.ROOM_TRAVEL_HOLD_GROUP)
	# A cue can come while the room is still building its children, which rejects add_child.
	if room.is_node_ready():
		room.add_child(hold)
	else:
		room.add_child.call_deferred(hold)
	_pending.append({"room": room, "flag": flag, "lines": lines, "hold": hold})
	_free_seconds = 0.0
	set_physics_process(true)


func _is_cue_of(cue: Dictionary, flag: StringName) -> bool:
	return cue.flag == flag


func _play(cue: Dictionary) -> void:
	_playing = cue
	var room: Node = cue.room
	var flag: StringName = cue.flag
	var player := _session.player as Player
	_hold_foxy(player)
	var pico := _take_pico(room)
	var scene := _active
	var ui := (load(UI_PATH) as GDScript).new() as CanvasLayer
	ui.starts_with_closed_eyes = false
	scene.add_child(ui)
	ui.speech_changed.connect(pico.set_speaking)
	_connect_guest(room, ui)
	await _bring_together(room, flag, pico, player)
	if not is_instance_valid(ui):
		return
	if not await _speak(cue.lines, ui, pico, player):
		return
	if flag == M10_HEARD and _is_invitation_due():
		_session.set_story_flag(SAIL_INVITED)
	_playing = {}
	_session.set_story_flag(flag)
	ui.queue_free()
	_release_foxy()
	_release(cue.hold)
	if flag == M09_HEARD or flag == NO_RECORD:
		_active = null
		_waiting_scene = scene
		_waiting_pico = pico
		_go_to_wait(room, pico, player)
		return
	await pico.depart_from(player.global_position)
	if is_instance_valid(scene):
		scene.queue_free()


## Pico as he already stands in the room, or a new one still out of view.
func _take_pico(room: Node) -> Node3D:
	if is_instance_valid(_waiting_scene) and is_instance_valid(_waiting_pico):
		var waiting := _waiting_pico
		_active = _waiting_scene
		_waiting_scene = null
		_waiting_pico = null
		return waiting
	_active = Node3D.new()
	room.add_child(_active)
	_active.tree_exiting.connect(_release_foxy, CONNECT_ONE_SHOT)
	var pico := (load(PICO_PATH) as PackedScene).instantiate() as Node3D
	pico.set("start_airborne", true)
	_active.add_child(pico)
	return pico


## Pico comes to Foxy, or both go to the thing the talk is about.
func _bring_together(room: Node, flag: StringName, pico: Node3D, player: Player) -> void:
	if flag == NO_RECORD and not pico.is_airborne():
		pico.face_toward(player.global_position)
		_turn_foxy(player, pico.global_position)
		return
	var fires := _campfire_points(room)
	var spot := PicoTalkSpot.find_in(room) if flag in AT_SPOT_FLAGS else null
	if spot == null:
		if pico.is_airborne():
			pico.arrive_beside(player.global_position, FLIGHT_SECONDS, fires)
		else:
			pico.fly_beside(player.global_position, HOP_SECONDS, fires)
		await pico.landed
	else:
		pico.enter_towards(spot.global_position, player.global_position)
		pico.fly_to(spot.global_position, FLIGHT_SECONDS)
		await pico.landed
		pico.face_toward(spot.subject.global_position)
		if flag == M08_HEARD:
			# The talking nod doubles as pecking at the post.
			pico.set_speaking(true)
		await _walk_foxy(player, spot.get_foxy_point())
		if not is_instance_valid(pico):
			return
		pico.set_speaking(false)
		_turn_foxy(player, spot.subject.global_position)
	if flag not in PREOCCUPIED_FLAGS:
		pico.face_toward(player.global_position)
		if spot == null:
			_turn_foxy(player, pico.global_position)


## Says `lines`, stopping for the acting in `BEATS`. False when the room went away meanwhile.
func _speak(lines: PackedStringArray, ui: CanvasLayer, pico: Node3D, player: Player) -> bool:
	var part := PackedStringArray()
	for index in lines.size():
		part.append(lines[index])
		var next := lines[index + 1] if index + 1 < lines.size() else ""
		if not next.is_empty() and not BEATS.has(next):
			continue
		ui.say(part, false, false)
		await ui.dialogue_finished
		part = PackedStringArray()
		if BEATS.has(next):
			await _act(BEATS[next], pico, player)
			if not is_instance_valid(ui) or not is_instance_valid(player):
				return false
	return true


func _act(beat: Beat, pico: Node3D, player: Player) -> void:
	match beat:
		Beat.PAUSE:
			await _wait(PAUSE_SECONDS)
			if is_instance_valid(pico):
				pico.face_toward(player.global_position)
		Beat.TAKE_WING:
			pico.take_wing()
			await _wait(WING_SECONDS)
		Beat.LOOK_BACK:
			_turn_foxy(player, player.global_position + TOWARDS_LAIR)
			await _wait(LOOK_BACK_SECONDS)
			if is_instance_valid(pico):
				_turn_foxy(player, pico.global_position)
		Beat.DODGE:
			await _dodge(pico, player)


## Foxy steps up to pluck a feather; Pico is off before she gets there.
func _dodge(pico: Node3D, player: Player) -> void:
	var gap := pico.global_position - player.global_position
	gap.y = 0.0
	var away := gap.normalized()
	var refuge: Vector3 = pico.find_perch(
		pico.global_position + away * DODGE_METERS,
		player.global_position,
		_campfire_points(get_tree().current_scene)
	)
	pico.fly_to(refuge, HOP_SECONDS)
	await _walk_foxy(player, player.global_position + away * FOXY_STEP_METERS)
	if is_instance_valid(pico) and pico.is_flying():
		await pico.landed
	if is_instance_valid(pico):
		pico.face_toward(player.global_position)


## Pico settles by the door of the lair and stays there while Foxy is inside.
func _go_to_wait(room: Node, pico: Node3D, player: Player) -> void:
	var spot := PicoTalkSpot.find_in(room)
	if spot == null or pico.global_position.distance_to(spot.global_position) < WALK_ARRIVAL_METERS:
		return
	pico.fly_to(spot.global_position, FLIGHT_SECONDS)
	await pico.landed
	if is_instance_valid(pico) and is_instance_valid(player):
		pico.face_toward(player.global_position)


func _spawn_waiting_pico(room: Node) -> void:
	var spot := PicoTalkSpot.find_in(room)
	if spot == null or is_instance_valid(_waiting_scene):
		return
	_waiting_scene = Node3D.new()
	room.add_child(_waiting_scene)
	_waiting_scene.tree_exiting.connect(_release_foxy, CONNECT_ONE_SHOT)
	_waiting_pico = (load(PICO_PATH) as PackedScene).instantiate() as Node3D
	_waiting_scene.add_child(_waiting_pico)
	_waiting_pico.global_position = spot.global_position


## Madame Croak moves her mouth for her own lines.
func _connect_guest(room: Node, ui: CanvasLayer) -> void:
	for node in room.find_children("*", "CroakNpc", true, false):
		ui.guest_speech_changed.connect((node as CroakNpc).croak_visual.set_talking)


func _campfire_points(room: Node) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for point in room.find_children("*", "CampfireRestPoint", true, false):
		points.append((point as Node3D).global_position)
	return points


func _walk_foxy(player: Player, target: Vector3) -> void:
	var seconds_left := WALK_TIMEOUT_SECONDS
	while seconds_left > 0.0 and is_instance_valid(player) and not player.dead:
		var offset := target - player.global_position
		offset.y = 0.0
		if offset.length() <= WALK_ARRIVAL_METERS:
			break
		player.scripted_move_direction = offset.normalized() * WALK_SPEED_SCALE
		await get_tree().physics_frame
		seconds_left -= get_physics_process_delta_time()
	if is_instance_valid(player):
		player.scripted_move_direction = Vector3.ZERO
		player.hold_for_dialogue()


func _turn_foxy(player: Player, target: Vector3) -> void:
	var direction := target - player.global_position
	direction.y = 0.0
	if direction.is_zero_approx():
		return
	player.last_facing_direction = direction.normalized()
	player.play_directional_animation("idle")


func _hold_foxy(player: Player) -> void:
	_locked_player = player
	player.hold_for_dialogue()
	player.blocked = true


func _release_foxy() -> void:
	if is_instance_valid(_locked_player):
		_locked_player.scripted_move_direction = Vector3.ZERO
		_locked_player.clear_gameplay_input()
		_locked_player.blocked = false
	_locked_player = null


func _wait(seconds: float) -> Signal:
	return get_tree().create_timer(seconds, false).timeout
