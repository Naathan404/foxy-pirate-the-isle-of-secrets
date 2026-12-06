class_name SilasMarketIntro
extends Node
## Silas's black market room, where Foxy meets him for the first time. Arriving plays a
## cutscene: Foxy walks up to the stall and Silas explains his trade. After it Foxy is free,
## and has to press interact beside Silas to open the shop and hear how it works. Until that
## first visit every exit stays shut, and the moment Foxy steps off the island onto a pier
## (a guard zone) Silas calls her back in a short cutscene. She then has to walk back and
## talk to him herself; nothing opens the shop for her. The intro is remembered by a story flag
## and the first visit by Silas's own progress, so a death or a loaded game resumes in place.

enum Scene { NONE, INTRO, CALL_BACK, STEP_BACK }

const INTRO_FLAG := &"silas_black_market_intro_seen"
const DIALOGUE_DIR := "res://dialog/npcs/silas/timelines/"
const INTRO_TIMELINE := DIALOGUE_DIR + "black_market_intro.dtl"
const CALL_BACK_TIMELINE := DIALOGUE_DIR + "black_market_leaving.dtl"
const EXIT_TRIGGER_GROUP := &"scene_change_triggers"
const WALK_TIMEOUT_SECONDS := 8.0
const FRAME_SECONDS := 1.0
const FRAME_FOV_SCALE := 0.86
## Where the intro shot centres, from Foxy (0) to Silas (1).
const FRAME_BIAS := 0.55
const RELEASE_CAMERA_SECONDS := 0.7
## Foxy always arrives on the west pier, so a zone she spawns inside stays quiet until she
## has stepped out of it once; otherwise walking in from `room_02` would call her straight back.
const ARRIVAL_GRACE_MSEC := 1500
## After the call-back Foxy turns round and walks this far towards Silas, clear of the pier.
const STEP_BACK_METERS := 5.0
const STEP_BACK_TIMEOUT_SECONDS := 4.0

@export var silas: SilasNpc
@export var stage: BossCutsceneStage
## Where Foxy stands to talk to Silas.
@export var talk_mark: Marker3D
## Areas at the start of each pier, just past the island's edge.
@export var guard_zones: Array[Area3D] = []

var _scene := Scene.NONE
var _guarded_exits: Array[SceneChangeTrigger] = []
var _quiet_zones: Array[Area3D] = []
var _ready_msec := 0

@onready var _session: Node = get_node("/root/GameManager")


func _ready() -> void:
	if silas == null or stage == null or talk_mark == null or guard_zones.is_empty():
		push_error("SilasMarketIntro: assign Silas, the cutscene stage, the mark and guard zones.")
		set_physics_process(false)
		return
	_ready_msec = Time.get_ticks_msec()
	stage.walk_finished.connect(_on_walk_finished)
	stage.dialogue_finished.connect(_on_dialogue_finished)
	if _has_met_silas():
		_disable_zones()
	else:
		for zone in guard_zones:
			zone.body_entered.connect(_on_guard_zone_entered.bind(zone))
			zone.body_exited.connect(_on_guard_zone_exited.bind(zone))
		silas.dialogue_finished.connect(_on_silas_dialogue_finished)
		# The room opens its own exits in its _ready, so close them once that is done.
		_guard_exits.call_deferred()
	if _session.has_story_flag(INTRO_FLAG):
		set_physics_process(false)


func _physics_process(_delta: float) -> void:
	var player := _session.player as Player
	if (
		_session.state != _session.State.PLAYING
		or not is_instance_valid(player)
		or player.dead
		or player.is_gameplay_input_blocked()
	):
		return
	set_physics_process(false)
	_begin_intro(player)


func _has_met_silas() -> bool:
	var progress := get_node_or_null("/root/SilasProgress") as SilasProgressStore
	return progress != null and progress.has_met_silas()


func _guard_exits() -> void:
	var room := BaseRoom.find_room(self)
	for node in get_tree().get_nodes_in_group(EXIT_TRIGGER_GROUP):
		var trigger := node as SceneChangeTrigger
		# Closed exits stay closed: only the doors Foxy can walk through are guarded.
		if (
			trigger == null
			or room == null
			or not room.is_ancestor_of(trigger)
			or not trigger.enabled
		):
			continue
		trigger.enabled = false
		_guarded_exits.append(trigger)


func _release_exits() -> void:
	for trigger in _guarded_exits:
		trigger.enabled = true
	_guarded_exits.clear()
	_disable_zones()


func _disable_zones() -> void:
	for zone in guard_zones:
		zone.set_deferred("monitoring", false)


func _begin_intro(player: Player) -> void:
	_scene = Scene.INTRO
	stage.begin(player)
	var mark := talk_mark.global_position
	mark.y = player.global_position.y
	var shot := mark.lerp(silas.global_position, FRAME_BIAS)
	shot.y = mark.y
	stage.frame_camera(shot, FRAME_FOV_SCALE, FRAME_SECONDS)
	silas.wake_for_cutscene()
	stage.walk_player_to(mark, WALK_TIMEOUT_SECONDS)


func _on_walk_finished() -> void:
	match _scene:
		Scene.INTRO:
			_say(INTRO_TIMELINE)
		Scene.STEP_BACK:
			_scene = Scene.NONE
			_end_cutscene()


func _begin_call_back(player: Player) -> void:
	_scene = Scene.CALL_BACK
	stage.begin(player)
	var shot := silas.global_position
	shot.y = player.global_position.y
	stage.frame_camera(shot, FRAME_FOV_SCALE, FRAME_SECONDS)
	silas.wake_for_cutscene()
	_say(CALL_BACK_TIMELINE)


## Without a dialogue (missing file, another one running) the story still moves on.
func _say(timeline: String) -> void:
	if not stage.play_dialogue(timeline):
		_on_dialogue_finished()


func _on_dialogue_finished() -> void:
	var finished := _scene
	_scene = Scene.NONE
	if finished == Scene.INTRO:
		_session.set_story_flag(INTRO_FLAG)
	if finished == Scene.CALL_BACK and _step_back():
		return
	_end_cutscene()


func _end_cutscene() -> void:
	silas.sleep_after_cutscene()
	stage.finish(RELEASE_CAMERA_SECONDS)


## Foxy turns round and walks a little way back onto the island instead of standing on the pier.
func _step_back() -> bool:
	var player := _session.player as Player
	if not is_instance_valid(player) or player.dead:
		return false
	var towards := talk_mark.global_position - player.global_position
	towards.y = 0.0
	if towards.is_zero_approx():
		return false
	_scene = Scene.STEP_BACK
	var target := player.global_position + towards.normalized() * STEP_BACK_METERS
	stage.walk_player_to(target, STEP_BACK_TIMEOUT_SECONDS)
	return true


func _on_guard_zone_exited(body: Node3D, zone: Area3D) -> void:
	if body is Player:
		_quiet_zones.erase(zone)


func _on_guard_zone_entered(body: Node3D, zone: Area3D) -> void:
	var player := body as Player
	if player != null and Time.get_ticks_msec() - _ready_msec < ARRIVAL_GRACE_MSEC:
		_quiet_zones.append(zone)
	if (
		player == null
		or zone in _quiet_zones
		or player.dead
		or _scene != Scene.NONE
		or not _session.has_story_flag(INTRO_FLAG)
	):
		return
	_begin_call_back(player)


func _on_silas_dialogue_finished(_interactor: Player) -> void:
	if _has_met_silas():
		_release_exits()
		silas.dialogue_finished.disconnect(_on_silas_dialogue_finished)
