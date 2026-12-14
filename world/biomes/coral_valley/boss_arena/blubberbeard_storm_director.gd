class_name BlubberbeardStormDirector
extends Node
## Weather of the Blubberbeard fight. Phase two rolls a downpour over the island with lightning
## hunting Foxy. The final phase stops the fight for a cutscene in which the captain calls the
## tempest: cursed sea, closing dark, a crown of standing lightning and a heavier storm.

signal final_phase_revealed

const WEATHER_SCENE := preload("res://world/effects/weather/storm_weather.tscn")
const THUNDER_SOUND := preload("res://assets/audio/world/thunder_crack.wav")
const STORM_PHASE_INDEX := 1
const FINAL_PHASE_INDEX := 2
const CUTSCENE_LEAD_SECONDS := 0.7
const CUTSCENE_FRAME_SECONDS := 0.9
const CUTSCENE_FOV_SCALE := 0.9
const POWER_UP_SECONDS := 2.2
## The second phase takes a breath: the camera closes in while the captain transforms.
const SHIFT_FRAME_SECONDS := 0.7
const SHIFT_FOV_SCALE := 0.66
const SHIFT_PLAY_SECONDS := 3.0
const SHIFT_HOLD_SECONDS := 0.6
## Share of the shift clip at which the second form bursts out.
const SHIFT_REVEAL_PROGRESS := 0.32
## Aims behind his feet so the whole body sits in the middle of the frame.
const SHIFT_FRAME_OFFSET := Vector3(0.0, 0.0, -2.4)
const SHIFT_BANNER_COLOR := Color(1.0, 0.45, 0.3)
const SHIFT_FLASH_COLOR := Color(1.0, 0.3, 0.15)
const BANNER_HOLD_SECONDS := 1.8
const RELEASE_CAMERA_SECONDS := 0.8
const WEATHER_FADE_SECONDS := 1.4
const RAIN_CLEAR_SECONDS := 2.5
const REVEAL_SHAKE_PIXELS := 16.0
const REVEAL_SHAKE_SECONDS := 0.6
const REVEAL_FLASH_COLOR := Color(0.75, 0.45, 1.0)
const REVEAL_FLASH_OPACITY := 0.45
const BANNER_COLOR := Color(0.86, 0.62, 1.0)
const FINAL_TIMELINE := "res://dialog/bosses/blubberbeard/phase_three.dtl"

@export var room: BlubberbeardArenaRoom
@export var boss: BlubberbeardBoss
@export var stage: BossCutsceneStage
@export var storm: StormDirector
@export var crown: BlubberbeardStormCrown
@export var sun: DirectionalLight3D
## Sand sprite whose cloud shadows thicken with the storm.
@export var ground: GeometryInstance3D
## Full-screen darkness around the island (arena_darkness shader).
@export var darkness: MeshInstance3D

@export_group("Phase Two Storm")
@export var shift_title := "PHASE II"
@export var shift_subtitle := "The Captain's Wrath"
@export_range(100, 4000, 50) var rain_drops: int = 1500
@export_range(1, 6) var strikes_per_volley: int = 1
@export var strike_interval_seconds := Vector2(3.0, 4.2)
@export_range(0.0, 1.0, 0.01) var cloud_coverage: float = 0.72
@export_range(0.0, 1.0, 0.01) var cloud_shadow_strength: float = 0.52


@export_group("Final Phase Tempest")
@export_file("*.dtl") var final_timeline: String = FINAL_TIMELINE
@export var final_title := "PHASE III"
@export var final_subtitle := "The Mist Curse Unleashed"
@export_range(100, 4000, 50) var final_rain_drops: int = 2400
@export_range(1, 6) var final_strikes_per_volley: int = 3
@export var final_strike_interval_seconds := Vector2(2.8, 3.8)
@export_range(0.0, 1.0, 0.01) var final_cloud_coverage: float = 0.88
@export var final_darkness_color := Color(0.045, 0.0, 0.06)
## How far the dark closes in around the island, as a share of its normal radius.
@export_range(0.6, 1.0, 0.01) var final_darkness_radius_scale: float = 0.9

var weather: RoomWeather
var final_cutscene_running := false

var _darkness_material: ShaderMaterial
var _ground_material: ShaderMaterial
var _final_started := false
var _shift_started := false
var _shift_revealed := false


func _ready() -> void:
	if not is_instance_valid(boss) or boss.is_queued_for_deletion() or storm == null:
		return
	boss.phase_changed.connect(_on_phase_changed)
	boss.fight_finished.connect(_on_fight_finished)
	boss.channel_started.connect(storm.stop)
	boss.channel_ended.connect(_on_channel_ended)
	# Own copies, so the mood of this fight never leaks into the next visit.
	if is_instance_valid(darkness) and darkness.material_override is ShaderMaterial:
		_darkness_material = darkness.material_override.duplicate() as ShaderMaterial
		darkness.material_override = _darkness_material
	if is_instance_valid(ground) and ground.material_override is ShaderMaterial:
		_ground_material = ground.material_override.duplicate() as ShaderMaterial
		ground.material_override = _ground_material
	_prewarm_effects()


## Builds the later phases' effects while the arena is still loading.
func _prewarm_effects() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var prewarm := BlubberbeardEffectPrewarm.new()
	prewarm.setup(boss, WEATHER_SCENE, final_subtitle)
	add_child(prewarm)


func _on_phase_changed(index: int) -> void:
	if index >= FINAL_PHASE_INDEX and stage != null:
		if _final_started:
			return
		_final_started = true
		final_cutscene_running = true
		# Held at once: the blow that opened the phase must not be followed by anything.
		boss.hold_for_cutscene()
		storm.stop()
		_open_final_cutscene.call_deferred()
	elif index >= STORM_PHASE_INDEX:
		if stage != null and not _shift_started:
			_shift_started = true
			# Held at once, and frozen on the first frame of the transformation.
			boss.hold_for_cutscene()
			boss.show_power_up(0.0)
			_open_shift_cutscene.call_deferred()
			return
		_summon_storm()
		storm.start()


func _open_shift_cutscene() -> void:
	if not _can_continue():
		return
	var player := boss.target as Player
	if player != null:
		stage.begin(player)
		boss.face_point(player.global_position)
		var shot := boss.global_position + SHIFT_FRAME_OFFSET
		shot.y = player.global_position.y
		stage.frame_camera(shot, SHIFT_FOV_SCALE, SHIFT_FRAME_SECONDS)
	var tween := create_tween()
	tween.tween_interval(SHIFT_FRAME_SECONDS)
	tween.tween_method(_play_shift, 0.0, 1.0, SHIFT_PLAY_SECONDS)
	tween.tween_interval(SHIFT_HOLD_SECONDS)
	tween.tween_callback(_end_shift_cutscene)


func _play_shift(progress: float) -> void:
	if not _can_continue():
		return
	boss.show_power_up(progress)
	if _shift_revealed or progress < SHIFT_REVEAL_PROGRESS:
		return
	_shift_revealed = true
	_summon_storm()
	CharmFeel.shake(boss, REVEAL_SHAKE_PIXELS, REVEAL_SHAKE_SECONDS)
	CharmFeel.flash(boss, SHIFT_FLASH_COLOR, REVEAL_FLASH_OPACITY, REVEAL_SHAKE_SECONDS)
	boss.feedback.emit_skill_cue(&"power_up", boss.global_position, 1.0)
	stage.show_banner(shift_title, shift_subtitle, SHIFT_BANNER_COLOR, BANNER_HOLD_SECONDS)


func _end_shift_cutscene() -> void:
	if not _can_continue():
		return
	stage.finish(RELEASE_CAMERA_SECONDS)
	boss.restore_fight_camera()
	boss.release_from_cutscene(BlubberbeardSkillData.Kind.POWDER_SHOW)
	# A huge blow could have skipped the reveal's frame; the storm must still arrive.
	_summon_storm()
	storm.start()


func _on_channel_ended() -> void:
	if weather == null or boss.dead or boss.held:
		return
	storm.start()


func _summon_storm() -> void:
	if weather != null:
		return
	storm.strikes_per_volley = strikes_per_volley
	storm.min_interval_seconds = strike_interval_seconds.x
	storm.max_interval_seconds = strike_interval_seconds.y
	weather = WEATHER_SCENE.instantiate() as RoomWeather
	weather.storm = storm
	weather.sun = sun
	add_child(weather)
	_set_rain(rain_drops)
	_fade_in_overlay()
	_thicken_clouds(cloud_coverage, cloud_shadow_strength)
	weather.flash()
	CharmFeel.sound(boss, THUNDER_SOUND, boss.global_position, 0.0, 0.8)


func _open_final_cutscene() -> void:
	if not _can_continue():
		return
	# A single huge blow can skip phase two, so the downpour may not be there yet.
	_summon_storm()
	var tween := create_tween()
	tween.tween_interval(CUTSCENE_LEAD_SECONDS)
	tween.tween_callback(_frame_final_cutscene)


func _frame_final_cutscene() -> void:
	if not _can_continue():
		return
	var player := boss.target as Player
	if player == null:
		_reveal_tempest()
		return
	stage.begin(player)
	boss.face_point(player.global_position)
	var shot := boss.global_position
	shot.y = player.global_position.y
	stage.frame_camera(shot, CUTSCENE_FOV_SCALE, CUTSCENE_FRAME_SECONDS)
	stage.dialogue_finished.connect(_reveal_tempest, CONNECT_ONE_SHOT)
	if not stage.play_dialogue(final_timeline):
		stage.dialogue_finished.disconnect(_reveal_tempest)
		_reveal_tempest()


func _reveal_tempest() -> void:
	if not _can_continue():
		return
	if is_instance_valid(room):
		room.reveal_final_tempest()
	if is_instance_valid(crown):
		crown.erupt(weather)
	_set_rain(final_rain_drops)
	_thicken_clouds(final_cloud_coverage, cloud_shadow_strength)
	_close_darkness()
	weather.flash()
	CharmFeel.shake(boss, REVEAL_SHAKE_PIXELS, REVEAL_SHAKE_SECONDS)
	CharmFeel.flash(boss, REVEAL_FLASH_COLOR, REVEAL_FLASH_OPACITY, REVEAL_SHAKE_SECONDS)
	CharmFeel.sound(boss, THUNDER_SOUND, boss.global_position, 2.0, 0.62)
	stage.show_banner(final_title, final_subtitle, BANNER_COLOR, BANNER_HOLD_SECONDS)
	boss.feedback.emit_skill_cue(&"power_up", boss.global_position, 1.0)
	var tween := create_tween()
	tween.tween_method(boss.show_power_up, 0.0, 1.0, POWER_UP_SECONDS)
	tween.tween_callback(_resume_fight)


func _resume_fight() -> void:
	if not _can_continue():
		return
	final_cutscene_running = false
	stage.finish(RELEASE_CAMERA_SECONDS)
	boss.restore_fight_camera()
	boss.release_from_cutscene(BlubberbeardSkillData.Kind.THUNDER_SPIRAL)
	storm.strikes_per_volley = final_strikes_per_volley
	storm.min_interval_seconds = final_strike_interval_seconds.x
	storm.max_interval_seconds = final_strike_interval_seconds.y
	storm.start()
	final_phase_revealed.emit()


func _can_continue() -> bool:
	if not is_instance_valid(boss) or boss.dead:
		return false
	var player := boss.target as Player
	return player == null or not player.dead


func _on_fight_finished() -> void:
	storm.stop()
	if final_cutscene_running:
		final_cutscene_running = false
		stage.finish(0.0)
	if is_instance_valid(crown):
		crown.calm()
	if weather == null:
		return
	for particles: Node in weather.find_children("*", "GPUParticles3D", true, false):
		(particles as GPUParticles3D).emitting = false
	var tween := create_tween()
	var overlay := _overlay_material()
	if overlay != null:
		tween.tween_method(
			_set_overlay_amount.bind(overlay, _overlay_rest(overlay)), 1.0, 0.0, RAIN_CLEAR_SECONDS
		)
	else:
		tween.tween_interval(RAIN_CLEAR_SECONDS)
	tween.tween_callback(weather.queue_free)


func _set_rain(drops: int) -> void:
	var rain := weather.get_node_or_null("FollowFoxy/Rain") as GPUParticles3D
	if rain != null and rain.amount != drops:
		rain.amount = drops


func _overlay_material() -> ShaderMaterial:
	var screen := weather.get_node_or_null("Overlay/Screen") as ColorRect
	return screen.material as ShaderMaterial if screen != null else null


func _fade_in_overlay() -> void:
	var screen := weather.get_node_or_null("Overlay/Screen") as ColorRect
	if screen == null:
		return
	var overlay := screen.material.duplicate() as ShaderMaterial
	screen.material = overlay
	var rest := _overlay_rest(overlay)
	_set_overlay_amount(0.0, overlay, rest)
	create_tween().tween_method(
		_set_overlay_amount.bind(overlay, rest), 0.0, 1.0, WEATHER_FADE_SECONDS
	)


func _overlay_rest(overlay: ShaderMaterial) -> Vector2:
	return Vector2(
		float(overlay.get_shader_parameter("vignette_strength")),
		float(overlay.get_shader_parameter("overcast_strength"))
	)


func _set_overlay_amount(amount: float, overlay: ShaderMaterial, rest: Vector2) -> void:
	overlay.set_shader_parameter("vignette_strength", rest.x * amount)
	overlay.set_shader_parameter("overcast_strength", rest.y * amount)


func _thicken_clouds(coverage: float, strength: float) -> void:
	if _ground_material == null:
		return
	_tween_parameter(_ground_material, "cloud_coverage", coverage)
	_tween_parameter(_ground_material, "cloud_shadow_strength", strength)


func _close_darkness() -> void:
	if _darkness_material == null:
		return
	_tween_parameter(_darkness_material, "darkness_color", final_darkness_color)
	var radii: Vector2 = _darkness_material.get_shader_parameter("inner_radii")
	_tween_parameter(_darkness_material, "inner_radii", radii * final_darkness_radius_scale)


func _tween_parameter(material: ShaderMaterial, parameter: String, to: Variant) -> void:
	create_tween().tween_property(
		material, "shader_parameter/" + parameter, to, WEATHER_FADE_SECONDS
	)
