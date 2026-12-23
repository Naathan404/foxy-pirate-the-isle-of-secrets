class_name SeraphinaMistDirector
extends Node
## Drives Seraphina's Mist Curse atmosphere and music across phases. It never hurts Foxy: every
## attack comes from a move that Seraphina makes herself.

const FEEDBACK := preload("res://gameplay/bosses/seraphina/seraphina_feedback.gd")

const PHASE_TWO_INDEX := 1
const PHASE_THREE_INDEX := 2
const ENVIRONMENT_TWEEN_SECONDS := 1.4
const RESTORE_TWEEN_SECONDS := 1.8
const BANNER_HOLD_SECONDS := 2.2

const P2_AMBIENT_COLOR := Color(0.32, 0.56, 0.44, 1.0)
const P2_AMBIENT_ENERGY := 0.58
const P2_LIGHT_COLOR := Color(0.68, 0.92, 0.78, 1.0)
const P2_FOG_DENSITY := 0.56
const P2_RIM_FOG_COLOR := Color(0.36, 0.72, 0.50, 1.0)
const P2_RIM_FOG_SHADOW := Color(0.18, 0.42, 0.28, 1.0)

const P3_AMBIENT_COLOR := Color(0.46, 0.24, 0.56, 1.0)
const P3_AMBIENT_ENERGY := 0.48
const P3_LIGHT_COLOR := Color(0.84, 0.56, 0.88, 1.0)
const P3_FOG_DENSITY := 0.78
const P3_RIM_FOG_COLOR := Color(0.56, 0.28, 0.66, 1.0)
const P3_RIM_FOG_SHADOW := Color(0.26, 0.10, 0.34, 1.0)

const BANNER_P2_COLOR := Color(0.26, 0.94, 0.58, 1.0)

@export var boss: SeraphinaBoss
@export var stage: BossCutsceneStage
@export var rim_fog_root: Node3D
@export var swamp_fog: AmbientFogCloud
@export var world_env: WorldEnvironment
@export var sun: DirectionalLight3D

var _current_phase: int = 0
var _fighting: bool = false
var _env_tween: Tween
var _baseline: Dictionary = {}
var _rim_baselines: Array[Dictionary] = []
var _p2_banner_shown: bool = false


func _ready() -> void:
	_resolve_references()
	_capture_baseline()
	if is_instance_valid(boss):
		boss.fight_started.connect(_on_fight_started)
		boss.phase_changed.connect(_on_phase_changed)
		boss.fight_finished.connect(_on_fight_finished)


func apply_phase_for_test(phase_idx: int) -> void:
	_on_phase_changed(phase_idx)


func finish_for_test() -> void:
	_on_fight_finished()


func get_debug_state() -> Dictionary:
	return {
		"phase": _current_phase,
		"fighting": _fighting,
		"swamp_fog_density": swamp_fog.fog_density if is_instance_valid(swamp_fog) else -1.0,
		"banner_p2_shown": _p2_banner_shown,
	}


func _resolve_references() -> void:
	var parent := get_parent()
	if parent == null:
		return
	if boss == null:
		boss = parent.get_node_or_null("Seraphina") as SeraphinaBoss
	if stage == null:
		stage = parent.get_node_or_null("BossCutsceneStage") as BossCutsceneStage
	if rim_fog_root == null:
		rim_fog_root = parent.get_node_or_null("RimFog") as Node3D
	if swamp_fog == null:
		swamp_fog = parent.get_node_or_null("SwampFog") as AmbientFogCloud
	if world_env == null:
		world_env = parent.get_node_or_null("General/WorldEnvironment") as WorldEnvironment
	if sun == null:
		sun = parent.get_node_or_null("General/DirectionalLight3D") as DirectionalLight3D


func _capture_baseline() -> void:
	if is_instance_valid(world_env) and world_env.environment != null:
		var env := world_env.environment
		_baseline["ambient_color"] = env.ambient_light_color
		_baseline["ambient_energy"] = env.ambient_light_energy
	if is_instance_valid(sun):
		_baseline["light_color"] = sun.light_color
		_baseline["light_energy"] = sun.light_energy
	if is_instance_valid(swamp_fog):
		_baseline["fog_density"] = swamp_fog.fog_density
	_rim_baselines.clear()
	for zone: DenseFogZone in _collect_rim_zones():
		_rim_baselines.append({
			"node": zone,
			"fog_color": zone.fog_color,
			"fog_shadow_color": zone.fog_shadow_color,
		})


func _on_fight_started() -> void:
	_fighting = true
	_current_phase = 0
	_p2_banner_shown = false
	var audio := get_node("/root/AudioManager")
	audio.set_boss_music(get_parent(), audio.BOSS_MUSIC.PHASE_ONE)


func _on_phase_changed(index: int) -> void:
	_fighting = true
	_current_phase = index
	var audio := get_node("/root/AudioManager")
	audio.set_boss_music(
		get_parent(),
		(
			audio.BOSS_MUSIC.PHASE_THREE
			if index >= PHASE_THREE_INDEX
			else audio.BOSS_MUSIC.PHASE_TWO
		)
	)
	if index == PHASE_TWO_INDEX:
		if not _p2_banner_shown:
			_p2_banner_shown = true
			_show_phase_two_banner()
		FEEDBACK.play_phase_shift(self, index)
		_tween_environment(
			P2_AMBIENT_COLOR, P2_AMBIENT_ENERGY, P2_LIGHT_COLOR,
			P2_FOG_DENSITY, P2_RIM_FOG_COLOR, P2_RIM_FOG_SHADOW, ENVIRONMENT_TWEEN_SECONDS
		)
	elif index >= PHASE_THREE_INDEX:
		FEEDBACK.play_phase_shift(self, index)
		_tween_environment(
			P3_AMBIENT_COLOR, P3_AMBIENT_ENERGY, P3_LIGHT_COLOR,
			P3_FOG_DENSITY, P3_RIM_FOG_COLOR, P3_RIM_FOG_SHADOW, ENVIRONMENT_TWEEN_SECONDS
		)


func _on_fight_finished() -> void:
	_fighting = false
	_current_phase = 0
	var audio := get_node("/root/AudioManager")
	audio.set_boss_music(get_parent(), audio.BOSS_MUSIC.EXPLORATION)
	_restore_baseline()


func _show_phase_two_banner() -> void:
	if not is_instance_valid(stage) or not stage.has_method("show_banner"):
		return
	var title := TranslationServer.translate(&"SERAPHINA_PHASE2_BANNER_TITLE")
	var sub := TranslationServer.translate(&"SERAPHINA_PHASE2_BANNER_SUBTITLE")
	stage.show_banner(title, sub, BANNER_P2_COLOR, BANNER_HOLD_SECONDS)


func _tween_environment(
	ambient_col: Color,
	ambient_energy: float,
	light_col: Color,
	fog_density: float,
	rim_col: Color,
	rim_shadow: Color,
	duration: float,
) -> void:
	if is_instance_valid(_env_tween):
		_env_tween.kill()
	_env_tween = create_tween().set_parallel(true)
	if is_instance_valid(world_env) and world_env.environment != null:
		var env := world_env.environment
		_env_tween.tween_property(env, "ambient_light_color", ambient_col, duration)
		_env_tween.tween_property(env, "ambient_light_energy", ambient_energy, duration)
	if is_instance_valid(sun):
		_env_tween.tween_property(sun, "light_color", light_col, duration)
	if is_instance_valid(swamp_fog):
		_env_tween.tween_property(swamp_fog, "fog_density", fog_density, duration)
	for zone: DenseFogZone in _collect_rim_zones():
		_env_tween.tween_property(zone, "fog_color", rim_col, duration)
		_env_tween.tween_property(zone, "fog_shadow_color", rim_shadow, duration)


func _restore_baseline() -> void:
	if is_instance_valid(_env_tween):
		_env_tween.kill()
	_env_tween = create_tween().set_parallel(true)
	if is_instance_valid(world_env) and world_env.environment != null:
		var env := world_env.environment
		if _baseline.has("ambient_color"):
			_env_tween.tween_property(
				env, "ambient_light_color", _baseline["ambient_color"], RESTORE_TWEEN_SECONDS
			)
		if _baseline.has("ambient_energy"):
			_env_tween.tween_property(
				env, "ambient_light_energy", _baseline["ambient_energy"], RESTORE_TWEEN_SECONDS
			)
	if is_instance_valid(sun) and _baseline.has("light_color"):
		_env_tween.tween_property(
			sun, "light_color", _baseline["light_color"], RESTORE_TWEEN_SECONDS
		)
	if is_instance_valid(swamp_fog) and _baseline.has("fog_density"):
		_env_tween.tween_property(
			swamp_fog, "fog_density", _baseline["fog_density"], RESTORE_TWEEN_SECONDS
		)
	for entry: Dictionary in _rim_baselines:
		var zone := entry["node"] as DenseFogZone
		if is_instance_valid(zone):
			_env_tween.tween_property(zone, "fog_color", entry["fog_color"], RESTORE_TWEEN_SECONDS)
			_env_tween.tween_property(
				zone, "fog_shadow_color", entry["fog_shadow_color"], RESTORE_TWEEN_SECONDS
			)


func _collect_rim_zones() -> Array[DenseFogZone]:
	var result: Array[DenseFogZone] = []
	if not is_instance_valid(rim_fog_root):
		return result
	for child: Node in rim_fog_root.get_children():
		if child is DenseFogZone:
			result.append(child as DenseFogZone)
	return result
