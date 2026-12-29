class_name StarLantern
extends ExitSeal
## The Homeward Star at the gate of the old town. Mist seals the exit until all
## missing shards are back in the lantern. Like the Tide Pearls they can be won in any order, even
## before Foxy has seen the star, and go in together once she has them all; the star then lights
## and burns the mist away for good. The chart carved on its stone shows where they are:
## reading it, on Foxy's first visit, opens the hunt.

const TEXT := preload("res://ui/localization/game_text.gd")
const CUTSCENE_STAGE := preload("res://world/biomes/coral_valley/boss_arena/boss_cutscene_stage.gd")
const BLOCKED_TIMELINE := "res://dialog/world/star_lantern/star_mist.dtl"
const CHART_TIMELINE := "res://dialog/world/star_lantern/star_chart.dtl"
const MISSING_TIMELINE := "res://dialog/world/star_lantern/star_missing.dtl"
const LIT_TIMELINE := "res://dialog/world/star_lantern/star_lit.dtl"
## The first look at the mist plays once per run.
const MIST_SEEN_FLAG := &"misty_star_mist_seen"
## Foxy stands free this long beside the star or the mist before a scene takes her.
const SETTLE_SECONDS := 0.4
const UI_SOUNDS := preload("res://ui/shared/ui_sounds.gd")
const SOUND_VOLUME_DB := -8.0
const PAN_SECONDS := 0.8
const RELEASE_SECONDS := 0.75
const MIST_FOV_SCALE := 0.9
const STAR_FOV_SCALE := 0.82
## Where the shot of the lantern centres, from Foxy (0) to the star (1).
const STAR_LEAN := 0.6
const SHARD_FLIGHT_SECONDS := 0.5
const SHARD_ARC_METERS := 1.6
const SHARD_PAUSE_SECONDS := 0.45
const LIT_HOLD_SECONDS := 0.9
const BEAM_FLIGHT_SECONDS := 0.7
const BEAM_STREAM_SECONDS := 2.2
const CLEAR_SECONDS := 3.0
const HAND_HEIGHT_METERS := 1.1
const MIST_AIM_HEIGHT_METERS := 1.0
const LIT_SHAKE_PIXELS := 5.0
const LIT_SHAKE_SECONDS := 0.5

@export var shard_item: BaseItem
@export var interaction: NpcInteractionArea
@export var view: StarLanternView
## The mist across the road and the wall that stops Foxy at its edge.
@export var mist: MistBank
@export var wall: CollisionShape3D
## Foxy inside it sees the mist up close.
@export var mist_approach: Area3D
## Foxy inside it notices the star and reads its chart.
@export var notice_area: Area3D

var _busy := false
var _stage: CUTSCENE_STAGE
var _settled_seconds := 0.0

@onready var _session: Node = get_node("/root/GameManager")


func _ready() -> void:
	set_physics_process(false)
	if not is_open() and _session.map_progress.has_visited(room.get_exit_destination(exit)):
		# A run from before the lantern existed has already been past this point.
		_session.set_story_flag(open_flag)
	if _is_whole():
		# The game closed while the star was lighting: never leave the road shut for good.
		_session.set_story_flag(open_flag)
	super()
	view.show_set_points(_session)
	if is_open():
		_clear_road()
		interaction.set_interaction_enabled(false)
		return
	mist.build(0.0, hash(String(name)))
	_stage = CUTSCENE_STAGE.new()
	add_child(_stage)
	interaction.body_entered.connect(_on_lantern_reached)
	interaction.interaction_requested.connect(_on_interaction_requested)
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	var is_star_new: bool = not _session.has_story_flag(MistyStar.CHART_FLAG)
	var is_mist_new: bool = not _session.has_story_flag(MIST_SEEN_FLAG)
	if is_open() or not (is_star_new or is_mist_new):
		set_physics_process(false)
		return
	var player := _session.player as Player
	var is_free := not _busy and _can_stage(player)
	var at_star := is_free and is_star_new and notice_area.overlaps_body(player)
	var at_mist := is_free and is_mist_new and mist_approach.overlaps_body(player)
	if not at_star and not at_mist:
		_settled_seconds = 0.0
		return
	_settled_seconds += delta
	if _settled_seconds < SETTLE_SECONDS:
		return
	_settled_seconds = 0.0
	if at_star:
		_read_chart(player)
	else:
		_face_mist(player)


func _on_lantern_reached(body: Node3D) -> void:
	if body is Player:
		_refresh_prompt()


func _refresh_prompt() -> void:
	if MistyStar.has_all(_session):
		interaction.set_prompt_text(TEXT.text("MISTY_STAR_SET"))
		return
	var found := MistyStar.count_found(_session)
	interaction.set_prompt_text(
		TEXT.text("MISTY_STAR_PROGRESS") % [found, MistyStar.FOUND_FLAGS.size()]
	)


func _on_interaction_requested(player: Player) -> void:
	if _busy or is_open():
		return
	if not _session.has_story_flag(MistyStar.CHART_FLAG):
		_read_chart(player)
		return
	if not MistyStar.has_all(_session):
		_look_again(player)
		return
	_set_shards(player, MistyStar.carried(_session))


func _set_shards(player: Player, shards: Array[int]) -> void:
	_busy = true
	interaction.set_interaction_enabled(false)
	_stage.begin(player)
	_frame_star(player)
	# Recorded before the animation, so leaving halfway loses nothing.
	var inventory := player.get_node("Inventory") as Inventory
	inventory.remove_item(StringName(shard_item.item_id), shards.size())
	for shard in shards:
		_session.set_story_flag(MistyStar.SET_FLAGS[shard])
	await _wait(PAN_SECONDS)
	for shard in shards:
		var hand := player.global_position + Vector3.UP * HAND_HEIGHT_METERS
		GimmickSignal.send(
			self,
			hand,
			view.get_star_position(),
			MistyStar.COLORS[shard],
			SHARD_FLIGHT_SECONDS,
			0.0,
			SHARD_ARC_METERS
		)
		await _wait(SHARD_FLIGHT_SECONDS)
		view.pop_point(shard)
		_play(UI_SOUNDS.CHARM_REVEAL)
		await _wait(SHARD_PAUSE_SECONDS)
	await _light_star(player)
	_stage.finish(RELEASE_SECONDS)
	_busy = false


func _is_whole() -> bool:
	var is_in_place := func(flag: StringName) -> bool: return _session.has_story_flag(flag)
	return MistyStar.SET_FLAGS.all(is_in_place)


func _light_star(player: Player) -> void:
	view.flare()
	_play(UI_SOUNDS.CHARM_AWAKEN)
	get_node("/root/ScreenShakeController").request(LIT_SHAKE_PIXELS, LIT_SHAKE_SECONDS)
	await _wait(LIT_HOLD_SECONDS)
	_stage.frame_camera(
		player.global_position.lerp(mist.global_position, STAR_LEAN), MIST_FOV_SCALE, PAN_SECONDS
	)
	GimmickSignal.send(
		self,
		view.get_star_position(),
		mist.global_position + Vector3.UP * MIST_AIM_HEIGHT_METERS,
		MistyStar.COLORS[MistyStar.Shard.FIELDS],
		BEAM_FLIGHT_SECONDS,
		BEAM_STREAM_SECONDS
	)
	await _wait(BEAM_FLIGHT_SECONDS)
	await mist.clear_over(CLEAR_SECONDS).finished
	open()
	_clear_road()
	if _stage.play_dialogue(LIT_TIMELINE):
		await _stage.dialogue_finished


func _face_mist(player: Player) -> void:
	_session.set_story_flag(MIST_SEEN_FLAG)
	await _show_star(player, BLOCKED_TIMELINE)


func _read_chart(player: Player) -> void:
	interaction.set_interaction_enabled(false)
	await _show_star(player, CHART_TIMELINE)
	_session.set_story_flag(MistyStar.CHART_FLAG)
	_session.story_quests.refresh()
	interaction.set_interaction_enabled(true)
	_refresh_prompt()


## Foxy reminds herself what is missing and who may know.
func _look_again(player: Player) -> void:
	interaction.set_interaction_enabled(false)
	await _show_star(player, MISSING_TIMELINE)
	interaction.set_interaction_enabled(true)
	_refresh_prompt()


func _show_star(player: Player, timeline: String) -> void:
	_busy = true
	_stage.begin(player)
	_frame_star(player)
	await _wait(PAN_SECONDS)
	if _stage.play_dialogue(timeline):
		await _stage.dialogue_finished
	_stage.finish(RELEASE_SECONDS)
	_busy = false


func _can_stage(player: Player) -> bool:
	if not is_instance_valid(player) or player.dead or not player.is_on_floor():
		return false
	if player.is_gameplay_input_blocked() or get_tree().paused:
		return false
	if _session.state != _session.State.PLAYING:
		return false
	var dialogic := get_node_or_null("/root/Dialogic")
	return dialogic == null or dialogic.get("current_timeline") == null


func _frame_star(player: Player) -> void:
	var shot := player.global_position.lerp(global_position, STAR_LEAN)
	_stage.frame_camera(shot, STAR_FOV_SCALE, PAN_SECONDS)


func _clear_road() -> void:
	mist.hide()
	wall.set_deferred("disabled", true)
	mist_approach.set_deferred("monitoring", false)
	notice_area.set_deferred("monitoring", false)


func _play(sound: AudioStream) -> void:
	get_node("/root/AudioManager").play_ui(sound, SOUND_VOLUME_DB)


func _wait(seconds: float) -> Signal:
	return get_tree().create_timer(seconds, false).timeout
