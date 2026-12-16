class_name TideSealReveal
extends Node
## Stages the won arena: once the reward chest has landed, the camera closes on the pillar as it
## rises, then pulls back to show the whole camp. It also plays Foxy's thought once she has
## taken the key. A room revisit shows everything already standing and plays nothing. Before a
## rematch it takes the pillar and the camp away again.

const UI_SOUNDS := preload("res://ui/shared/ui_sounds.gd")
const RISE_SOUND := preload("res://assets/audio/world/tide_seal_rise.wav")
const SINK_SOUND := preload("res://assets/audio/world/tide_seal_sink.wav")
const WAYSTONE_VANISH_SOUND := preload("res://assets/audio/world/camp_waystone_vanish.wav")
const FIRE_OUT_SOUND := preload("res://assets/audio/world/camp_fire_out.wav")
const PILLAR_VOLUME_DB := -4.0
const CAMP_SOUND_VOLUME_DB := -6.0
## Long enough for the chest to finish its own entrance.
const CHEST_SETTLE_SECONDS := 2.4
const PILLAR_FOV_SCALE := 0.75
const WIDE_FOV_SCALE := 1.3
const APPROACH_SECONDS := 1.0
const RISE_SECONDS := 2.4
const PULL_BACK_SECONDS := 1.2
const WIDE_HOLD_SECONDS := 1.4
const RELEASE_SECONDS := 0.8
const CAMP_FLARE_SECONDS := 0.8
const CAMP_FLARE_START_SCALE := 0.1
const KEY_THOUGHT_DELAY_SECONDS := 0.6
const VANISH_FX := preload("res://world/biomes/coral_valley/boss_arena/camp_vanish_fx.tscn")
const VANISH_SOUND_VOLUME_DB := -6.0
const VANISH_APPROACH_SECONDS := 0.6
const VANISH_SECONDS := 1.6
const VANISH_HOLD_SECONDS := 0.5
## A waystone is drawn up into its column of light; a fire only dies down.
const WAYSTONE_VANISH_SCALE := Vector3(0.05, 1.8, 0.05)
const FIRE_VANISH_SCALE := Vector3(0.6, 0.05, 0.6)

@export var stage: BossCutsceneStage
@export var pillar: TideSealPillar
## Camp pieces that flare up as the camera pulls back.
@export var camp: Array[Node3D] = []
## The waystone standing in the camp counts as repaired once the arena is won, so it is never a
## destination while the captain still lives.
@export var waystone: BuildingDefinition
@export_file("*.dtl") var key_timeline: String = "res://dialog/bosses/blubberbeard/key_taken.dtl"
@export var key_thought_flag: StringName = &"blubberbeard_key_thought_seen"

var _rest_scales: Array[Vector3] = []


func _ready() -> void:
	if stage == null or pillar == null:
		push_error("TideSealReveal: assign the cutscene stage and the pillar.")
		return
	for piece: Node3D in camp:
		_rest_scales.append(piece.scale)
	pillar.key_taken.connect(_on_key_taken)


## Everything standing, with no show: used when the arena was already won.
func set_present(present: bool) -> void:
	pillar.set_present(present)
	if present:
		_restore_waystone()
	for piece: Node3D in camp:
		_set_lit(piece, present)


func play(player: Player) -> void:
	await _wait(CHEST_SETTLE_SECONDS)
	# A card or a talk may be holding Foxy; the show waits its turn.
	while is_instance_valid(player) and player.is_gameplay_input_blocked():
		await get_tree().process_frame
	if not is_instance_valid(player) or player.dead:
		set_present(true)
		return
	var audio := get_node("/root/AudioManager")
	stage.begin(player)
	stage.frame_camera(pillar.global_position, PILLAR_FOV_SCALE, APPROACH_SECONDS)
	await _wait(APPROACH_SECONDS)
	audio.play_sfx(RISE_SOUND, PILLAR_VOLUME_DB)
	pillar.rise(RISE_SECONDS)
	await _wait(RISE_SECONDS)
	audio.play_sfx(UI_SOUNDS.BLUEPRINT_REVEAL, CAMP_SOUND_VOLUME_DB)
	stage.frame_camera(_camp_center(), WIDE_FOV_SCALE, PULL_BACK_SECONDS)
	for index in camp.size():
		_flare(camp[index], _rest_scales[index])
	_restore_waystone()
	await _wait(PULL_BACK_SECONDS + WIDE_HOLD_SECONDS)
	stage.finish(RELEASE_SECONDS)


## Plays the pillar and the camp leaving. Foxy stays held until the room changes or
## `restore` is called.
func vanish(player: Player) -> void:
	stage.begin(player)
	stage.frame_camera(_camp_center(), WIDE_FOV_SCALE, VANISH_APPROACH_SECONDS)
	await _wait(VANISH_APPROACH_SECONDS)
	var audio := get_node("/root/AudioManager")
	audio.play_sfx(SINK_SOUND, PILLAR_VOLUME_DB)
	pillar.sink(VANISH_SECONDS)
	for piece: Node3D in camp:
		_snuff(piece)
	await _wait(VANISH_SECONDS + VANISH_HOLD_SECONDS)


## Puts the camp back when the rematch does not start after all.
func restore(player: Player) -> void:
	set_present(true)
	get_node("/root/AudioManager").play_sfx(RISE_SOUND, PILLAR_VOLUME_DB)
	pillar.rise(RISE_SECONDS)
	for index in camp.size():
		_flare(camp[index], _rest_scales[index])
	if is_instance_valid(player):
		stage.finish(RELEASE_SECONDS)


## The campfire of this camp, as GameManager records the latest rest.
func get_rest_location() -> Dictionary:
	for piece: Node3D in camp:
		for node: Node in piece.find_children("*", "CampfireRestPoint", true, false):
			return (node as CampfireRestPoint).get_location()
	return {}


func _snuff(piece: Node3D) -> void:
	var is_waystone := piece is BuildingSite
	var fx := VANISH_FX.instantiate() as Node3D
	add_child(fx)
	fx.global_position = piece.global_position
	(fx.get_node("Beam") as Node3D).visible = is_waystone
	(fx.get_node("Smoke") as CPUParticles3D).emitting = not is_waystone
	get_node("/root/AudioManager").play_sfx(
		WAYSTONE_VANISH_SOUND if is_waystone else FIRE_OUT_SOUND, VANISH_SOUND_VOLUME_DB
	)
	var target := WAYSTONE_VANISH_SCALE if is_waystone else FIRE_VANISH_SCALE
	var fade := create_tween()
	(
		fade
		. tween_property(piece, "scale", piece.scale * target, VANISH_SECONDS)
		. set_ease(Tween.EASE_IN)
		. set_trans(Tween.TRANS_BACK)
	)
	fade.tween_callback(_set_lit.bind(piece, false))


func _restore_waystone() -> void:
	if waystone == null:
		return
	var session := get_node("/root/GameManager")
	if not waystone.is_restored(session):
		session.set_story_flag(waystone.flag)


func _on_key_taken(player: Player) -> void:
	var session := get_node("/root/GameManager")
	if session.has_story_flag(key_thought_flag):
		return
	await _wait(KEY_THOUGHT_DELAY_SECONDS)
	if not is_instance_valid(player) or player.dead or stage.is_active():
		return
	stage.begin(player)
	stage.dialogue_finished.connect(_on_thought_finished, CONNECT_ONE_SHOT)
	if not stage.play_dialogue(key_timeline):
		stage.dialogue_finished.disconnect(_on_thought_finished)
		stage.finish(RELEASE_SECONDS)


func _on_thought_finished() -> void:
	get_node("/root/GameManager").set_story_flag(key_thought_flag)
	stage.finish(RELEASE_SECONDS)


# A tween bound to this node, so leaving the room drops the sequence with it.
func _wait(seconds: float) -> void:
	var tween := create_tween()
	tween.tween_interval(seconds)
	await tween.finished


func _camp_center() -> Vector3:
	var total := pillar.global_position
	for piece: Node3D in camp:
		total += piece.global_position
	return total / float(camp.size() + 1)


func _set_lit(piece: Node3D, lit: bool) -> void:
	piece.visible = lit
	# Disabled nodes leave the physics space, so a hidden fire blocks and offers nothing.
	piece.process_mode = Node.PROCESS_MODE_INHERIT if lit else Node.PROCESS_MODE_DISABLED


func _flare(piece: Node3D, rest_scale: Vector3) -> void:
	_set_lit(piece, true)
	piece.scale = rest_scale * CAMP_FLARE_START_SCALE
	var flare := create_tween().tween_property(piece, "scale", rest_scale, CAMP_FLARE_SECONDS)
	flare.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
