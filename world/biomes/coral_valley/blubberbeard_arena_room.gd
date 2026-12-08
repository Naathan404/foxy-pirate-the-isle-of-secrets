class_name BlubberbeardArenaRoom
extends BaseRoom
## Captain Blubberbeard's arena (room_08).
##
## The bridge to the island breaks the moment the fight starts and never comes back: after the
## boss is beaten, Foxy crosses the gap with the Tide Grapple he just won (posts on both sides).
## Losing the fight sends Foxy to his campfire, and the next visit finds the bridge whole again.
##
## Once the boss is beaten the arena becomes a safe room: a campfire flares up at its centre, so
## Foxy can rest, save and change Charms (the Tide Grapple is needed to leave).
##
## The grapple posts stay under water until Foxy has beaten the boss and rested at that fire;
## then they rise and Pico arrives to talk. A game saved after leaving the arena without ever
## resting there still shows them when Foxy comes back from the pier, so the island stays
## reachable.
##
## The sea follows the fight: calm at first, storm grey from phase two, and red while the boss
## winds up or performs one of its signature skills. The final phase turns it into a cursed
## tempest once its cutscene reveals it. `BlubberbeardIntroCutscene` and
## `BlubberbeardStormDirector` stage the cutscenes and weather.

const COLLAPSE_SOUND := preload("res://gameplay/bosses/blubberbeard/boss_explosion.wav")
const STORM_REVEAL_SOUND := preload("res://assets/audio/world/blubberbeard_storm.wav")
const VICTORY_SOUND := preload("res://assets/audio/world/blubberbeard_victory.wav")
const COLLAPSE_SHAKE := 8.5
const COLLAPSE_SHAKE_SECONDS := 0.3
const CAMPFIRE_FLARE_SECONDS := 0.8
const CAMPFIRE_FLARE_SHAKE := 4.0
## Set when Foxy rests at the victory campfire; the save written by that rest includes it.
const VICTORY_REST_FLAG := &"coral_valley_victory_rested"
const POST_RISE_METERS := 2.6
const POST_RISE_SECONDS := 0.9
const FURY_STATES: Array[BlubberbeardBoss.State] = [
	BlubberbeardBoss.State.WINDUP,
	BlubberbeardBoss.State.SKYDIVE_LEAP,
	BlubberbeardBoss.State.WHIRLWIND,
]

@export_group("Fight")
@export var boss: BlubberbeardBoss
@export var encounter: BossEncounter
@export var intro: BlubberbeardIntroCutscene

## Hidden until the boss is beaten; then the arena is a safe room with this campfire.
@export var victory_campfire: Node3D
@export var victory_rest_point: CampfireRestPoint
## Pico's talk after the first rest at the victory campfire.
@export var victory_meeting: PicoStoryMeeting

@export_group("Bridge")
## Each span pivots at its outer end; the inner ends drop into the water.
@export var bridge_spans: Array[Node3D] = []
@export var bridge_floor: CollisionShape3D
@export var bridge_splash: CPUParticles3D
@export_range(0.1, 3.0, 0.05, "suffix:s") var collapse_seconds: float = 0.6
@export var collapse_drop_meters: float = 3.2
@export_range(0.0, 1.5, 0.01, "suffix:rad") var collapse_tilt: float = 0.6
## Tide Grapple anchors across the gap: the island one first, then the pier one.
@export var grapple_posts: Array[Node3D] = []

@export_group("Sea mood")
@export var mood: SeaMood
@export var calm_palette: SeaPalette
@export var phase_two_palette: SeaPalette
@export var fury_palette: SeaPalette
@export var final_phase_palette: SeaPalette
## Skills that turn the sea red while they wind up and play out.
@export var fury_skills: Array[BlubberbeardSkillData.Kind] = [
	BlubberbeardSkillData.Kind.SKY_DIVE,
	BlubberbeardSkillData.Kind.ANCHOR_WHIRLWIND,
]
@export_range(0.05, 3.0, 0.05, "suffix:s") var fury_blend_seconds: float = 0.35
@export_range(0.05, 3.0, 0.05, "suffix:s") var mood_blend_seconds: float = 1.2

var _fight_active := false
var _sealed := false
var _tempest_revealed := false


func _ready() -> void:
	var defeated := not Engine.is_editor_hint() and _is_boss_defeated()
	# Set before the base class grants the safe-room permission of an already won arena.
	if defeated:
		safe_room = true
	super()
	if Engine.is_editor_hint():
		return
	_set_campfire_lit(defeated)
	_set_grapple_posts_shown(_has_rested_after_victory())
	if victory_rest_point != null:
		victory_rest_point.rest_started.connect(_on_victory_rest_started)
		victory_rest_point.rested.connect(_on_victory_rested)
	if defeated:
		_break_bridge(false)
		if not _has_rested_after_victory():
			_show_posts_for_arrival_from_pier.call_deferred()
		elif victory_meeting != null:
			victory_meeting.begin()
		return
	if encounter != null:
		encounter.player_entered.connect(_on_player_entered_arena)
	if intro != null:
		intro.approach_started.connect(_silence_music)
	if is_instance_valid(boss):
		boss.fight_started.connect(_on_fight_started)
		boss.phase_changed.connect(_on_boss_phase_changed)
		boss.fight_finished.connect(_on_fight_finished)
		boss.reward_spawned.connect(_on_boss_reward_spawned)


func _physics_process(delta: float) -> void:
	super(delta)
	if Engine.is_editor_hint() or mood == null:
		return
	var target := _target_palette()
	if target != null and target != mood.get_palette():
		mood.blend_to(target, fury_blend_seconds if target == fury_palette else mood_blend_seconds)


## Called by the final phase cutscene at the moment the sea turns.
func reveal_final_tempest() -> void:
	_tempest_revealed = true
	var audio := get_node("/root/AudioManager")
	audio.play_sfx(STORM_REVEAL_SOUND, -5.0)
	audio.set_boss_music(self, audio.BOSS_MUSIC.PHASE_THREE)


## Breaks the bridge and grounds the grapple: from here there is no way back until the fight ends.
func seal_arena() -> void:
	if _sealed:
		return
	_sealed = true
	_set_grapple_posts_shown(false)
	_break_bridge(true)


func _target_palette() -> SeaPalette:
	if not _fight_active or not is_instance_valid(boss) or boss.dead:
		return calm_palette
	if _tempest_revealed and final_phase_palette != null:
		return final_phase_palette
	if boss.skill != null and fury_skills.has(boss.skill.kind) and FURY_STATES.has(boss.state):
		return fury_palette
	return phase_two_palette if boss.phase_index >= 1 else calm_palette


func _is_boss_defeated() -> bool:
	if encounter == null or encounter.encounter_id.is_empty():
		return false
	var state: Dictionary = get_node("/root/GameManager").boss_encounters.get(
		encounter.encounter_id, {}
	)
	return bool(state.get("defeated", false))


func _on_player_entered_arena(_player: Player) -> void:
	seal_arena()


func _on_fight_started() -> void:
	_fight_active = true
	var audio := get_node("/root/AudioManager")
	audio.set_boss_music(self, audio.BOSS_MUSIC.PHASE_ONE)
	seal_arena()


func _on_boss_phase_changed(index: int) -> void:
	var audio := get_node("/root/AudioManager")
	if index >= BlubberbeardBoss.FINAL_PHASE_INDEX:
		_silence_music()
	else:
		audio.set_boss_music(self, audio.BOSS_MUSIC.PHASE_TWO)


func _silence_music() -> void:
	var audio := get_node("/root/AudioManager")
	audio.set_boss_music(self, audio.BOSS_MUSIC.SILENCE)


func _on_fight_finished() -> void:
	_fight_active = false
	_silence_music()
	if is_instance_valid(boss) and boss.dead:
		_become_safe()


func _on_boss_reward_spawned(_chest: Node3D) -> void:
	var audio := get_node("/root/AudioManager")
	audio.play_sfx(VICTORY_SOUND, -7.0)
	audio.set_boss_music(self, audio.BOSS_MUSIC.EXPLORATION)


func _become_safe() -> void:
	safe_room = true
	_grant_safe_room()
	_set_campfire_lit(true)
	if victory_campfire == null:
		return
	var rest_scale := victory_campfire.scale
	victory_campfire.scale = rest_scale * 0.1
	var flare := create_tween().tween_property(
		victory_campfire, "scale", rest_scale, CAMPFIRE_FLARE_SECONDS
	)
	flare.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	get_node("/root/ScreenShakeController").request(CAMPFIRE_FLARE_SHAKE, CAMPFIRE_FLARE_SECONDS)


func _set_campfire_lit(lit: bool) -> void:
	if victory_campfire == null:
		return
	victory_campfire.visible = lit
	# Disabled nodes leave the physics space, so the hidden fire blocks and offers nothing.
	victory_campfire.process_mode = Node.PROCESS_MODE_INHERIT if lit else Node.PROCESS_MODE_DISABLED


# Disabled nodes leave the physics space, so a hidden post cannot catch the hook.
func _set_grapple_posts_shown(shown: bool) -> void:
	for post: Node3D in grapple_posts:
		if is_instance_valid(post):
			post.visible = shown
			post.process_mode = (Node.PROCESS_MODE_INHERIT if shown else Node.PROCESS_MODE_DISABLED)


func _has_rested_after_victory() -> bool:
	return get_node("/root/GameManager").has_story_flag(VICTORY_REST_FLAG)


# Runs once Foxy has been placed: someone walking in from the pier needs the posts to cross.
func _show_posts_for_arrival_from_pier() -> void:
	var session := get_node("/root/GameManager")
	if session.state == session.State.TRANSITION:
		await session.scene_transition_finished
	var player := session.player as Player
	if not is_instance_valid(player) or grapple_posts.size() < 2:
		return
	var island := grapple_posts[0].global_position
	var pier := grapple_posts[1].global_position
	if player.global_position.distance_to(pier) < player.global_position.distance_to(island):
		_set_grapple_posts_shown(true)


func _on_victory_rest_started(_player: Player) -> void:
	get_node("/root/GameManager").set_story_flag(VICTORY_REST_FLAG)


func _on_victory_rested(_player: Player) -> void:
	_raise_grapple_posts()
	if victory_meeting != null:
		victory_meeting.begin()


func _raise_grapple_posts() -> void:
	if grapple_posts.is_empty() or grapple_posts[0].visible:
		return
	_set_grapple_posts_shown(true)
	for post: Node3D in grapple_posts:
		var rest_height := post.position.y
		post.position.y = rest_height - POST_RISE_METERS
		var rise := post.create_tween().tween_property(
			post, "position:y", rest_height, POST_RISE_SECONDS
		)
		rise.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _break_bridge(animated: bool) -> void:
	if bridge_floor != null:
		# The fight starts inside a physics callback; shapes change after the flush, and the
		# island boundary is rebuilt afterwards so the gap becomes a wall.
		bridge_floor.set_deferred("disabled", true)
		queue_boundary_rebuild()
	if not animated:
		for span: Node3D in bridge_spans:
			span.hide()
		return
	if bridge_splash != null:
		bridge_splash.restart()
		bridge_splash.emitting = true
	get_node("/root/AudioManager").play_sfx_3d(
		COLLAPSE_SOUND, bridge_floor.global_position if bridge_floor else global_position, -6.0
	)
	get_node("/root/ScreenShakeController").request(COLLAPSE_SHAKE, COLLAPSE_SHAKE_SECONDS)
	var tween := create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for index: int in bridge_spans.size():
		var span := bridge_spans[index]
		# Spans fall towards each other: the west one tips clockwise, the east one back.
		var tilt := collapse_tilt * (-1.0 if index == 0 else 1.0)
		tween.tween_property(
			span, "position:y", span.position.y - collapse_drop_meters, collapse_seconds
		)
		tween.tween_property(span, "rotation:z", tilt, collapse_seconds)
	tween.chain().tween_callback(
		func() -> void:
			for span: Node3D in bridge_spans:
				span.hide()
	)
