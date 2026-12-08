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
const CAPTAIN_ID := &"captain_blubberbeard"
const CAPTAIN_TALK_FLAG := &"tortuga_heard_captain_fall"
## Said once, on the first visit after Captain Blubberbeard has fallen.
const CAPTAIN_FALLEN_TIMELINE := "res://dialog/npcs/master_tortuga/captain_fallen.dtl"
## Later visits take turns between the shop greeting and these.
const SMALL_TALK_TIMELINES: Array[String] = [
	"res://dialog/npcs/master_tortuga/greeting_flaw.dtl",
	"res://dialog/npcs/master_tortuga/greeting_legend.dtl",
	"res://dialog/npcs/master_tortuga/greeting_sleep.dtl",
]

@export var data: NpcData
@export_file("*.dtl") var farewell_timeline: String
## The prison forge instance: forging the first weapon there recruits him; the hub instance
## waits for that.
@export var first_meeting: bool = false
@export var requires_recruitment: bool = false
## Optional. He cannot be spoken to until this story flag is set (see `allow_service`).
@export var serves_after_flag: StringName = &""

var _active_interactor: Player
var _just_forged_first := false
var _telling_captain := false
var _visits := 0
var _is_farewell_dialogue := false
var _presentation := Presentation.FORGING
var _exiting_tree := false

@onready var spine_visual: TortugaSpineVisual = $Visual
@onready var forge_panel: TortugaPanel = $TortugaPanel


func _ready() -> void:
	var recruited := GameManager.has_story_flag(RECRUITED_FLAG)
	if (requires_recruitment and not recruited) or (first_meeting and recruited):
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
		CAPTAIN_FALLEN_TIMELINE,
	]
	paths.append_array(SMALL_TALK_TIMELINES)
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
	if _telling_captain:
		_telling_captain = false
		GameManager.set_story_flag(CAPTAIN_TALK_FLAG)
	_active_interactor = interactor
	interaction_area.set_interaction_enabled(false)
	_open_panel.call_deferred(interactor)


func _greeting_timeline() -> String:
	if _owes_first_forge():
		return FIRST_MEETING_TIMELINE
	if requires_recruitment and not GameManager.has_story_flag(HUB_MET_FLAG):
		return HUB_WELCOME_TIMELINE
	_telling_captain = _owes_captain_talk()
	if _telling_captain:
		return CAPTAIN_FALLEN_TIMELINE
	var pool: Array[String] = [data.dialogue_timeline]
	pool.append_array(SMALL_TALK_TIMELINES)
	_visits += 1
	return pool[(_visits - 1) % pool.size()]


func _owes_captain_talk() -> bool:
	if GameManager.has_story_flag(CAPTAIN_TALK_FLAG):
		return false
	return bool(GameManager.boss_encounters.get(CAPTAIN_ID, {}).get("defeated", false))


func _owes_first_forge() -> bool:
	return first_meeting and not GameManager.has_story_flag(FIRST_FORGE_FLAG)


func _on_weapon_crafted(_weapon_id: StringName) -> void:
	if not _owes_first_forge():
		return
	_just_forged_first = true
	GameManager.set_story_flag(FIRST_FORGE_FLAG)
	# He stays for this visit; the prison forge is empty on the next room load.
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
	var farewell := FIRST_FORGE_FAREWELL if _just_forged_first else farewell_timeline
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
