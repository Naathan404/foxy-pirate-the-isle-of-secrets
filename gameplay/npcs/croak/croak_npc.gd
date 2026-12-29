class_name CroakNpc
extends BaseNpc
## Madame Croak talks, opens her cauldron, then says goodbye. On the first meeting she asks
## for the ingredients of an unfinished brew (CroakOrder) and serves only once she has them.
## After that first visit to the cauldron she asks for a mist lotus instead of saying goodbye.
## She works in Misty Swamp until Seraphina is beaten, then beside her hut at Castaway Cove.

const MET_FLAG := &"madame_croak_met"
const HUB_MET_FLAG := &"croak_met_at_hub"
const SERAPHINA_ID := &"seraphina"
const DIALOGUE_DIR := "res://dialog/npcs/madame_croak/"
const FIRST_MEETING_TIMELINE := DIALOGUE_DIR + "first_meeting.dtl"
const HUB_WELCOME_TIMELINE := DIALOGUE_DIR + "hub_welcome.dtl"
const RETURNING_GREETINGS: Array[String] = [
	DIALOGUE_DIR + "greeting_sniff.dtl",
	DIALOGUE_DIR + "greeting_notes.dtl",
	DIALOGUE_DIR + "greeting_bubble.dtl",
]
const FAREWELL_TIMELINE := DIALOGUE_DIR + "farewell.dtl"
const ORDER_DONE_TIMELINE := DIALOGUE_DIR + "order_done.dtl"
const LOTUS_TIMELINE := DIALOGUE_DIR + "lotus_ask.dtl"
## What she says while Foxy is short of an ingredient, by item id.
const WAITING_TIMELINES: Dictionary[String, String] = {
	"mushroom_cap": DIALOGUE_DIR + "waiting_mushroom.dtl",
	"fireflies_tail": DIALOGUE_DIR + "waiting_firefly.dtl",
	"misty_swamp_weed": DIALOGUE_DIR + "waiting_weed.dtl",
}

@export var data: NpcData
## The Hub instance: she only stands there after she has moved in.
@export var lives_at_cove: bool = false
## Foxy stepping in here before they have met is called over, so nobody walks past her.
@export var greeting_area: Area3D

var _active_interactor: Player
var _is_farewell := false
var _is_asking_for_lotus := false
var _last_greeting := ""
## Foxy carries the whole order, so this talk ends with handing it over.
var _is_delivering := false
var _exiting_tree := false
## Foxy has arrived in this room without having met her yet.
var _expects_newcomer := false
var _has_seen_newcomer := false

@onready var croak_visual: CroakVisual = $Visual
@onready var shop_panel: CroakPanel = $CroakPanel


## She moves to Castaway Cove once Foxy has done her errand and beaten Seraphina, in either
## order, and leaves her swamp tent behind. Her hut does not need to be repaired first.
static func has_moved_to_cove(session: Node) -> bool:
	if not is_serving(session):
		return false
	# She used to move before the fight: runs that already found her there keep her.
	if session.has_story_flag(HUB_MET_FLAG):
		return true
	var encounter: Dictionary = session.boss_encounters.get(SERAPHINA_ID, {})
	return encounter.get("defeated", false)


## Her cauldron is hot and the shop open.
static func is_serving(session: Node) -> bool:
	return session.has_story_flag(MET_FLAG) and not CroakOrder.is_open(session)


func _ready() -> void:
	if lives_at_cove != has_moved_to_cove(GameManager):
		hide()
		process_mode = Node.PROCESS_MODE_DISABLED
		queue_free()
		return
	if data == null or shop_panel == null:
		push_error("CroakNpc: NPC data and shop panel are required")
		set_physics_process(false)
		return
	super()
	dialogue_finished.connect(_on_dialogue_finished)
	shop_panel.panel_closed.connect(_on_panel_closed)
	if greeting_area != null and not GameManager.has_story_flag(MET_FLAG):
		if GameManager.state == GameManager.State.TRANSITION:
			# Until then Foxy may still stand where the scene file puts her, not at her door.
			GameManager.scene_transition_finished.connect(_expect_newcomer, CONNECT_ONE_SHOT)
		else:
			_expect_newcomer()


func _physics_process(delta: float) -> void:
	super(delta)
	if _expects_newcomer:
		_watch_for_newcomer(GameManager.player as Player)


func _exit_tree() -> void:
	_exiting_tree = true
	if is_instance_valid(_conversation_player):
		_conversation_player.blocked = _conversation_player_was_blocked
	if is_instance_valid(shop_panel) and shop_panel.visible:
		shop_panel.close_panel(true)
	super()


func get_npc_data() -> NpcData:
	return data


func _get_dialogue_preload_paths() -> Array[String]:
	var paths: Array[String] = [FIRST_MEETING_TIMELINE, HUB_WELCOME_TIMELINE, FAREWELL_TIMELINE]
	paths.append_array(RETURNING_GREETINGS)
	if not is_serving(GameManager):
		paths.append(ORDER_DONE_TIMELINE)
		paths.append_array(WAITING_TIMELINES.values())
	if not GameManager.has_story_flag(CroakOrder.LOTUS_ASKED_FLAG):
		paths.append(LOTUS_TIMELINE)
	return paths


func _focus_dialogue_camera(interactor: Player) -> void:
	# The greeting already focused the camera; keep its original restore target.
	if not _is_farewell:
		super(interactor)


func _on_interaction_requested(interactor: Player) -> void:
	if is_talking or shop_panel.visible:
		return
	if not is_instance_valid(interactor) or interactor.dead:
		return
	interaction_requested.emit(interactor)
	_start_visit(interactor)


func _start_visit(interactor: Player) -> void:
	_active_interactor = interactor
	_is_farewell = false
	_is_delivering = false
	if not _start_dialogue(interactor, _greeting_timeline(interactor)):
		return
	croak_visual.set_talking(true)
	_expects_newcomer = false
	if _has_seen_newcomer:
		_has_seen_newcomer = false
		(owner as BaseRoom).set_exits_locked(false)


func _expect_newcomer() -> void:
	_expects_newcomer = true


## Calls Foxy over once she steps into the greeting area. A journal card or a jump can make
## the call wait, so the exits stay shut from then until she has been called.
func _watch_for_newcomer(foxy: Player) -> void:
	if not is_instance_valid(foxy) or foxy.dead or get_tree().paused:
		return
	if not _has_seen_newcomer:
		if not greeting_area.overlaps_body(foxy):
			return
		_has_seen_newcomer = true
		(owner as BaseRoom).set_exits_locked(true)
	if GameManager.state != GameManager.State.PLAYING or foxy.is_gameplay_input_blocked():
		return
	if foxy.is_on_floor():
		_start_visit(foxy)


func _greeting_timeline(foxy: Player) -> String:
	if not GameManager.has_story_flag(MET_FLAG):
		return FIRST_MEETING_TIMELINE
	if CroakOrder.is_open(GameManager):
		var missing := CroakOrder.first_missing(shop_panel.catalog.first_order, _bag_of(foxy))
		if missing != null:
			return WAITING_TIMELINES[missing.item_id]
		_is_delivering = true
		return ORDER_DONE_TIMELINE
	if lives_at_cove and not GameManager.has_story_flag(HUB_MET_FLAG):
		return HUB_WELCOME_TIMELINE
	var choices := RETURNING_GREETINGS.duplicate()
	choices.erase(_last_greeting)
	_last_greeting = choices.pick_random()
	return _last_greeting


func _on_dialogue_finished(interactor: Player) -> void:
	croak_visual.set_talking(false)
	if _is_farewell:
		if _is_asking_for_lotus:
			GameManager.set_story_flag(CroakOrder.LOTUS_ASKED_FLAG)
		_end_visit()
		return
	if not GameManager.has_story_flag(MET_FLAG):
		# Given before met: whoever reacts to the meeting already finds the cauldron closed.
		GameManager.set_story_flag(CroakOrder.GIVEN_FLAG)
		GameManager.set_story_flag(MET_FLAG)
	if _is_delivering:
		CroakOrder.hand_over(shop_panel.catalog.first_order, _bag_of(interactor), GameManager)
	if CroakOrder.is_open(GameManager):
		_end_visit()
		return
	if not GameManager.has_story_flag(CroakOrder.DONE_FLAG):
		# Met before the errand existed: she goes straight on to asking for the lotus.
		GameManager.set_story_flag(CroakOrder.DONE_FLAG)
	if lives_at_cove:
		GameManager.set_story_flag(HUB_MET_FLAG)
	interaction_area.set_interaction_enabled(false)
	_open_panel.call_deferred(interactor)


func _bag_of(foxy: Player) -> Inventory:
	return foxy.get_node("Inventory") as Inventory


func _open_panel(interactor: Player) -> void:
	if not is_instance_valid(interactor) or interactor.dead or not shop_panel.open_for(interactor):
		_end_visit()


func _on_panel_closed() -> void:
	if _exiting_tree:
		return
	_is_farewell = true
	_is_asking_for_lotus = CroakOrder.wants_lotus(GameManager)
	var timeline := LOTUS_TIMELINE if _is_asking_for_lotus else FAREWELL_TIMELINE
	if (
		not is_instance_valid(_active_interactor)
		or _active_interactor.dead
		or not _start_dialogue(_active_interactor, timeline)
	):
		_end_visit()
		return
	croak_visual.set_talking(true)


func _end_visit() -> void:
	_is_farewell = false
	_is_asking_for_lotus = false
	_is_delivering = false
	_active_interactor = null
	interaction_area.set_interaction_enabled(true)
