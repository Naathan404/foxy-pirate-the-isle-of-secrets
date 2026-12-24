class_name StarLanternChart
extends Node3D
## The small twin of the Homeward Star at the landing, with a chart of the swamp carved on its
## stone. The first time Foxy walks past, the camera shows it, she copies the chart and the
## hunt begins. Afterwards it only mirrors the big star: every shard set there glows here too.

const TEXT := preload("res://ui/localization/game_text.gd")
const CUTSCENE_STAGE := preload("res://world/biomes/coral_valley/boss_arena/boss_cutscene_stage.gd")
const TIMELINE := "res://dialog/world/star_lantern/star_chart.dtl"
const PAN_SECONDS := 0.9
const RELEASE_SECONDS := 0.7
const FOV_SCALE := 0.78
## Where the shot centres, from the lantern (0) to Foxy (1).
const FOXY_BIAS := 0.4
## Free control after arriving, so Foxy is seen in the room before the scene takes her.
const SETTLE_SECONDS := 0.6

@export var view: StarLanternView
@export var interaction: NpcInteractionArea
## Foxy inside it starts the first reading.
@export var notice_area: Area3D

var _stage: CUTSCENE_STAGE
var _reading := false
var _settled_seconds := 0.0

@onready var _session: Node = get_node("/root/GameManager")


func _ready() -> void:
	view.show_set_points(_session)
	var read := _is_read()
	interaction.set_interaction_enabled(not _session.has_story_flag(MistyStar.LIT_FLAG))
	interaction.set_prompt_text(TEXT.text("MISTY_STAR_READ"))
	interaction.interaction_requested.connect(_read)
	_stage = CUTSCENE_STAGE.new()
	add_child(_stage)
	set_physics_process(not read)


func _physics_process(delta: float) -> void:
	if _is_read():
		set_physics_process(false)
		return
	var player := _session.player as Player
	if _reading or not _can_take_over(player):
		_settled_seconds = 0.0
		return
	_settled_seconds += delta
	if _settled_seconds >= SETTLE_SECONDS:
		_read(player)


func _is_read() -> bool:
	return _session.has_story_flag(MistyStar.CHART_FLAG) or _session.has_story_flag(MistyStar.LIT_FLAG)


func _can_take_over(player: Player) -> bool:
	if not is_instance_valid(player) or not notice_area.overlaps_body(player):
		return false
	if player.dead or player.is_gameplay_input_blocked() or not player.is_on_floor():
		return false
	if get_tree().paused or _session.state != _session.State.PLAYING:
		return false
	var dialogic := get_node_or_null("/root/Dialogic")
	return dialogic == null or dialogic.get("current_timeline") == null


func _read(player: Player) -> void:
	if _reading:
		return
	_reading = true
	interaction.set_interaction_enabled(false)
	_stage.begin(player)
	var shot := global_position.lerp(player.global_position, FOXY_BIAS)
	shot.y = player.global_position.y
	_stage.frame_camera(shot, FOV_SCALE, PAN_SECONDS)
	await get_tree().create_timer(PAN_SECONDS, false).timeout
	if _stage.play_dialogue(TIMELINE):
		await _stage.dialogue_finished
	_stage.finish(RELEASE_SECONDS)
	_session.set_story_flag(MistyStar.CHART_FLAG)
	_session.story_quests.refresh()
	interaction.set_interaction_enabled(true)
	_reading = false
