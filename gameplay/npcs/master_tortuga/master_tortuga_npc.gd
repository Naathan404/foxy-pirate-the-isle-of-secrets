class_name MasterTortugaNpc
extends BaseNpc
## Greets immediately while putting down tools, and resumes work after the shop farewell.

enum Presentation { FORGING, OPENING, TALKING, CLOSING }

const RECRUITED_FLAG := &"master_tortuga_recruited"
const FIRST_FORGE_FLAG := &"tortuga_first_forge"
## Greeting at the prison forge, once Foxy has freed him and before he moves to the hub.
const FIRST_MEETING_TIMELINE := "res://dialog/npcs/master_tortuga/first_meeting.dtl"
const FIRST_FORGE_FAREWELL := "res://dialog/npcs/master_tortuga/forge_farewell.dtl"
## The first talk at the hub, after he has moved there.
const HUB_MET_FLAG := &"tortuga_met_at_hub"
const HUB_WELCOME_TIMELINE := "res://dialog/npcs/master_tortuga/hub_welcome.dtl"
const FORGE_DIALOGUE_DIR := "res://dialog/npcs/master_tortuga/"
const RETURNING_GREETINGS: Array[String] = [
	FORGE_DIALOGUE_DIR + "greeting_blade.dtl",
	FORGE_DIALOGUE_DIR + "greeting_perfection.dtl",
	FORGE_DIALOGUE_DIR + "greeting_past.dtl",
	FORGE_DIALOGUE_DIR + "greeting_mist.dtl",
	FORGE_DIALOGUE_DIR + "greeting_wish.dtl",
	FORGE_DIALOGUE_DIR + "greeting_prison.dtl",
	FORGE_DIALOGUE_DIR + "greeting_monsters.dtl",
	FORGE_DIALOGUE_DIR + "greeting_memory.dtl",
	FORGE_DIALOGUE_DIR + "greeting_rest.dtl",
	FORGE_DIALOGUE_DIR + "greeting_work.dtl",
]
const BOSS_ID := &"captain_blubberbeard"
const AFTER_BOSS_FLAG := &"tortuga_after_boss_heard"
const AFTER_BOSS_TIMELINE := FORGE_DIALOGUE_DIR + "tortuga_after_boss.dtl"
## Story greetings told first, in this order, by the flag that marks each as heard. Only then
## do his greetings come at random.
const FIRST_GREETINGS: Dictionary[StringName, String] = {
	&"tortuga_greeting_mist_heard": FORGE_DIALOGUE_DIR + "greeting_mist.dtl",
	&"tortuga_greeting_past_heard": FORGE_DIALOGUE_DIR + "greeting_past.dtl",
	&"tortuga_greeting_memory_heard": FORGE_DIALOGUE_DIR + "greeting_memory.dtl",
}
const FAREWELL_REST := FORGE_DIALOGUE_DIR + "farewell_rest.dtl"
const AFTER_WORK_FAREWELLS: Array[String] = [
	FORGE_DIALOGUE_DIR + "farewell_quality.dtl",
	FORGE_DIALOGUE_DIR + "farewell_unfinished.dtl",
]

@export var data: NpcData
@export_file("*.dtl") var farewell_timeline: String
## The prison forge instance: forging the first weapon there recruits him, which brings out the
## hub instance. He keeps serving at the prison forge as well.
@export var first_meeting: bool = false
@export var requires_recruitment: bool = false
## Optional. He cannot be spoken to until this story flag is set (see `allow_service`).
@export var serves_after_flag: StringName = &""

var _active_interactor: Player
var _just_forged_first := false
var _is_farewell_dialogue := false
var _presentation := Presentation.FORGING
var _exiting_tree := false
var _last_greeting := ""
## The story flag of a greeting said only once, set when it has been heard; empty for others.
var _pending_once_flag: StringName = &""
var _last_farewell := ""

@onready var spine_visual: TortugaSpineVisual = $Visual
@onready var forge_panel: TortugaPanel = $TortugaPanel


func _ready() -> void:
	if requires_recruitment and not GameManager.has_story_flag(RECRUITED_FLAG):
		hide()
		process_mode = Node.PROCESS_MODE_DISABLED
		queue_free()
		return
	if data == null or forge_panel == null:
		push_error("MasterTortugaNpc: NPC data and forge panel are required")
		set_physics_process(false)
		return
	super()
	spine_visual.clip_finished.connect(_on_clip_finished)
	dialogue_started.connect(_on_dialogue_started)
	dialogue_finished.connect(_on_dialogue_finished)
	forge_panel.panel_closed.connect(_on_panel_closed)
	forge_panel.weapon_crafted.connect(_on_weapon_crafted)
	if not serves_after_flag.is_empty() and not GameManager.has_story_flag(serves_after_flag):
		interaction_area.set_interaction_enabled(false)


## Opens the service once the story that held him back is over.
func allow_service() -> void:
	if _presentation == Presentation.FORGING and not is_talking:
		interaction_area.set_interaction_enabled(true)


func get_npc_data() -> NpcData:
	return data


func _get_dialogue_preload_paths() -> Array[String]:
	var paths: Array[String] = [
		data.dialogue_timeline,
		farewell_timeline,
		FIRST_MEETING_TIMELINE,
		FIRST_FORGE_FAREWELL,
		HUB_WELCOME_TIMELINE,
		FAREWELL_REST,
		AFTER_BOSS_TIMELINE,
	]
	paths.append_array(RETURNING_GREETINGS)
	paths.append_array(AFTER_WORK_FAREWELLS)
	return paths


func _focus_dialogue_camera(interactor: Player) -> void:
	# The greeting already focused the camera; keep its original restore target.
	if _is_farewell_dialogue:
		return
	super(interactor)


func play_directional_animation(action: StringName, _restart: bool = false) -> bool:
	# The stationary presentation owns its clips, independently of Idle/Talk FSM updates.
	return action == &"idle" or action == &"walk"


func _on_interaction_requested(interactor: Player) -> void:
	if _presentation != Presentation.FORGING or is_talking or forge_panel.visible:
		return
	if not is_instance_valid(interactor) or interactor.dead:
		return
	var dialogic := _get_dialogic()
	if dialogic == null or dialogic.get("current_timeline") != null:
		return
	interaction_requested.emit(interactor)
	_active_interactor = interactor
	interaction_area.set_interaction_enabled(false)
	_presentation = Presentation.OPENING
	spine_visual.play_clip(TortugaSpineVisual.OPEN_CLIP)
	# The visual transition runs alongside the greeting, never in front of it.
	var timeline := _greeting_timeline()
	if not _start_dialogue(interactor, timeline):
		_begin_return_to_forge()


func _on_clip_finished(clip: StringName) -> void:
	if _exiting_tree:
		return
	if clip == TortugaSpineVisual.OPEN_CLIP and _presentation == Presentation.OPENING:
		_presentation = Presentation.TALKING
		spine_visual.play_clip(TortugaSpineVisual.TALK_CLIP, true)
	elif clip == TortugaSpineVisual.CLOSE_CLIP and _presentation == Presentation.CLOSING:
		_presentation = Presentation.FORGING
		spine_visual.play_clip(TortugaSpineVisual.FORGE_CLIP, true)
		interaction_area.set_interaction_enabled(true)


func _on_dialogue_started(_interactor: Player) -> void:
	if _presentation not in [Presentation.OPENING, Presentation.TALKING]:
		_presentation = Presentation.TALKING
		spine_visual.play_clip(TortugaSpineVisual.TALK_CLIP, true)


func _on_dialogue_finished(interactor: Player) -> void:
	if _presentation == Presentation.OPENING:
		_presentation = Presentation.TALKING
		spine_visual.play_clip(TortugaSpineVisual.TALK_CLIP, true)
	if _is_farewell_dialogue:
		_begin_return_to_forge()
		return
	if requires_recruitment:
		GameManager.set_story_flag(HUB_MET_FLAG)
	if not _pending_once_flag.is_empty():
		GameManager.set_story_flag(_pending_once_flag)
		_pending_once_flag = &""
	_active_interactor = interactor
	interaction_area.set_interaction_enabled(false)
	_open_panel.call_deferred(interactor)


func _greeting_timeline() -> String:
	_pending_once_flag = &""
	if _owes_first_forge():
		return FIRST_MEETING_TIMELINE
	if requires_recruitment and not GameManager.has_story_flag(HUB_MET_FLAG):
		return HUB_WELCOME_TIMELINE
	var encounter: Dictionary = GameManager.boss_encounters.get(BOSS_ID, {})
	if encounter.get("defeated", false) and not GameManager.has_story_flag(AFTER_BOSS_FLAG):
		_pending_once_flag = AFTER_BOSS_FLAG
		return AFTER_BOSS_TIMELINE
	for flag: StringName in FIRST_GREETINGS:
		if not GameManager.has_story_flag(flag):
			_pending_once_flag = flag
			_last_greeting = FIRST_GREETINGS[flag]
			return _last_greeting
	var choices := RETURNING_GREETINGS.duplicate()
	if not data.dialogue_timeline.is_empty():
		choices.append(data.dialogue_timeline)
	_last_greeting = _pick_dialogue(choices, _last_greeting)
	return _last_greeting


func _farewell_timeline() -> String:
	if _just_forged_first:
		return FIRST_FORGE_FAREWELL
	var choices: Array[String] = [FAREWELL_REST]
	if not farewell_timeline.is_empty():
		choices.append(farewell_timeline)
	if forge_panel.completed_work_this_visit:
		choices.append_array(AFTER_WORK_FAREWELLS)
	_last_farewell = _pick_dialogue(choices, _last_farewell)
	return _last_farewell


func _pick_dialogue(choices: Array[String], previous: String) -> String:
	if choices.size() > 1:
		choices.erase(previous)
	return choices.pick_random()


func _owes_first_forge() -> bool:
	return first_meeting and not GameManager.has_story_flag(FIRST_FORGE_FLAG)


func _on_weapon_crafted(_weapon_id: StringName) -> void:
	if not _owes_first_forge():
		return
	_just_forged_first = true
	GameManager.set_story_flag(FIRST_FORGE_FLAG)
	GameManager.set_story_flag(RECRUITED_FLAG)


func _open_panel(interactor: Player) -> void:
	forge_panel.waive_craft_fee = _owes_first_forge()
	if not is_instance_valid(interactor) or interactor.dead or not forge_panel.open_for(interactor):
		_begin_return_to_forge()


func _on_panel_closed() -> void:
	if _exiting_tree:
		return
	if not is_instance_valid(_active_interactor) or _active_interactor.dead:
		_begin_return_to_forge()
		return
	interaction_area.set_interaction_enabled(false)
	_is_farewell_dialogue = true
	var farewell := _farewell_timeline()
	_just_forged_first = false
	if not _start_dialogue(_active_interactor, farewell):
		_begin_return_to_forge()


func _begin_return_to_forge() -> void:
	_is_farewell_dialogue = false
	_active_interactor = null
	_presentation = Presentation.CLOSING
	interaction_area.set_interaction_enabled(false)
	if not spine_visual.play_clip(TortugaSpineVisual.CLOSE_CLIP):
		_presentation = Presentation.FORGING
		interaction_area.set_interaction_enabled(true)


func _exit_tree() -> void:
	_exiting_tree = true
	if is_instance_valid(_conversation_player):
		_conversation_player.blocked = _conversation_player_was_blocked
	if is_instance_valid(forge_panel) and forge_panel.visible:
		forge_panel.close_panel(true)
	super()
