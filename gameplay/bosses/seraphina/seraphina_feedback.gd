extends RefCounted
## Audio, screen flash, shake, and burst cues for Seraphina's attacks and Mist Curse.

const MIST := preload("res://gameplay/bosses/seraphina/seraphina_mist_vfx.gd")

const SFX_ANCHOR_DROP := preload("res://assets/audio/boss/anchor_drop.wav")
const SFX_DIVE := preload("res://assets/audio/boss/dive.wav")
const SFX_GROWL := preload("res://assets/audio/boss/growl.wav")
const SFX_SPINES := preload("res://assets/audio/boss/spines.wav")
const SFX_STAGGER := preload("res://assets/audio/boss/stagger.wav")
const SFX_TARGET_LOCK := preload("res://assets/audio/boss/target_lock.wav")
const SFX_WHIRL := preload("res://assets/audio/boss/whirl.wav")
const SFX_CRAB_SLAM := preload("res://assets/audio/enemies/crab_slam.wav")
const SFX_STORM_ARC := preload("res://assets/audio/enemies/storm_arc.wav")
const SFX_VENOM_ATTACK := preload("res://assets/audio/enemies/venom_attack.wav")
const SFX_VENOM_POOL := preload("res://assets/audio/enemies/venom_pool.wav")
const SFX_VINE_CUE := preload("res://assets/audio/enemies/vine_cue.wav")
const SFX_VINE_DEATH := preload("res://assets/audio/enemies/vine_death.wav")
const SFX_VINE_SPIT := preload("res://assets/audio/enemies/vine_spit.wav")

const FLASH_LAYER_NAME := "SeraphinaScreenFlash"
const FLASH_RECT_NAME := "FlashRect"
const FLASH_CANVAS_LAYER := 40

const COLOR_MIST_EMERALD := Color(0.24, 0.94, 0.56, 0.85)
const COLOR_GUARD_STEEL := Color(0.72, 0.96, 0.88, 0.9)
const WHIP_HITSTOP_SECONDS := 0.10
const CLEAR_WAVE_SECONDS := 0.45
const COLOR_WHIP_HIT := Color(1.0, 0.86, 0.36, 0.95)
const COLOR_GAZE_CRIMSON := Color(1.0, 0.24, 0.32, 0.85)


static func play_phase_shift(context: Node, phase_index: int) -> void:
	if not is_instance_valid(context):
		return
	var origin := _node_origin(context)
	if phase_index == 1:
		play_sfx(context, SFX_GROWL, origin, 2.0, 0.95)
		screen_flash(context, Color(0.18, 0.86, 0.48), 0.32, 0.55)
		screen_shake(context, 9.0, 0.32)
		_clear_wave(context, origin, 9.5)
	elif phase_index >= 2:
		play_sfx(context, SFX_GROWL, origin, 3.0, 0.78)
		play_sfx(context, SFX_STORM_ARC, origin, 0.0, 0.92)
		screen_flash(context, Color(0.86, 0.16, 0.14), 0.44, 0.72)
		screen_shake(context, 13.0, 0.42)
		_clear_wave(context, origin, 11.0)


static func play_slam(context: Node, at: Vector3, heavy: bool = false) -> void:
	play_sfx(context, SFX_CRAB_SLAM, at, 1.5 if heavy else 0.0, 0.84 if heavy else 0.96)
	if heavy:
		play_sfx(context, SFX_ANCHOR_DROP, at, -1.0, 0.92)
		screen_shake(context, 14.0, 0.30, Vector3.DOWN)
	else:
		screen_shake(context, 10.0, 0.24, Vector3.DOWN)


static func play_defeat(context: Node, at: Vector3) -> void:
	play_sfx(context, SFX_GROWL, at, 2.0, 0.62)
	play_sfx(context, SFX_STAGGER, at, 0.0, 0.8)
	screen_shake(context, 10.0, 0.30)


static func play_defeat_thud(context: Node, at: Vector3) -> void:
	play_sfx(context, SFX_CRAB_SLAM, at, -5.0, 0.7)
	screen_shake(context, 4.0, 0.18, Vector3.DOWN)


static func play_defeat_crumble(context: Node, at: Vector3) -> void:
	play_sfx(context, SFX_VINE_DEATH, at, -2.0, 0.7)


static func play_whip(context: Node, at: Vector3, swing: Vector3) -> void:
	play_sfx(context, SFX_WHIRL, at, 0.5, 1.18)
	play_sfx(context, SFX_SPINES, at, -2.5, 1.1)
	play_sfx(context, SFX_CRAB_SLAM, at, -2.0, 1.3)
	play_sfx(context, SFX_STORM_ARC, at, -4.0, 1.5)
	screen_shake(context, 13.0, 0.24, swing)


static func play_whip_hit(context: Node, at: Vector3, swing: Vector3) -> void:
	play_sfx(context, SFX_CRAB_SLAM, at, 2.0, 1.05)
	screen_shake(context, 18.0, 0.30, swing)
	MIST.spark_burst(context.get_parent(), at + Vector3.UP * 0.7, COLOR_WHIP_HIT, 26, 0.5, 8.0, swing)
	var hitstop := context.get_node_or_null("/root/HitstopController")
	if hitstop != null:
		hitstop.call("request", WHIP_HITSTOP_SECONDS)


static func play_lunge(context: Node, at: Vector3) -> void:
	play_sfx(context, SFX_DIVE, at, 1.0, 1.24)
	screen_shake(context, 3.5, 0.14)


static func play_spit(context: Node, bridge: SeraphinaVisualBridge) -> Vector3:
	var origin := bridge.begin_spit_recoil()
	play_sfx(context, SFX_VENOM_ATTACK, origin, -0.5, randf_range(0.94, 1.06))
	return origin


static func play_leap(context: Node, at: Vector3, is_landing: bool) -> void:
	if is_landing:
		play_sfx(context, SFX_ANCHOR_DROP, at, 1.0, 0.9)
		play_sfx(context, SFX_CRAB_SLAM, at, 0.0, 0.88)
		screen_shake(context, 14.0, 0.30, Vector3.DOWN)
	else:
		play_sfx(context, SFX_DIVE, at, -1.0, 0.88)
		screen_shake(context, 12.0, 0.28, Vector3.UP)


static func play_mist_dive(context: Node, at: Vector3) -> void:
	play_sfx(context, SFX_DIVE, at, 0.5, 0.72)
	play_sfx(context, SFX_VENOM_POOL, at, -1.5, 0.85)
	MIST.spark_burst(context.get_parent(), at, COLOR_MIST_EMERALD, 14, 1.2, 3.2)


static func play_mist_lock(context: Node, at: Vector3) -> void:
	play_sfx(context, SFX_TARGET_LOCK, at, -1.0, 1.08)


static func play_mist_erupt(context: Node, at: Vector3, phase_index: int) -> void:
	var color := MIST.poison_color(phase_index)
	play_sfx(context, SFX_CRAB_SLAM, at, 1.5, 0.78)
	play_sfx(context, SFX_VENOM_ATTACK, at, 0.0, 0.86)
	screen_shake(context, 12.0, 0.28, Vector3.UP)
	screen_flash(context, color, 0.22, 0.28)
	MIST.spark_burst(context.get_parent(), at, color, 18, 1.1, 4.8)


static func play_coil_wind(context: Node, at: Vector3) -> void:
	play_sfx(context, SFX_WHIRL, at, 1.0, 0.84)
	play_sfx(context, SFX_GROWL, at, -2.5, 1.05)


static func play_coil_stomp(context: Node, at: Vector3) -> void:
	play_sfx(context, SFX_CRAB_SLAM, at, 1.5, 0.80)
	play_sfx(context, SFX_ANCHOR_DROP, at, -1.0, 1.0)
	screen_shake(context, 13.0, 0.26, Vector3.DOWN)


static func play_guard_deflect(context: Node, at: Vector3) -> void:
	play_sfx(context, SFX_SPINES, at, 0.5, 1.32)
	MIST.spark_burst(context.get_parent(), at + Vector3.UP * 0.9, COLOR_GUARD_STEEL, 10, 0.55, 3.4)


static func play_vine_summon(context: Node, at: Vector3) -> void:
	play_sfx(context, SFX_VINE_CUE, at, 0.5, 0.92)
	screen_shake(context, 5.0, 0.18, Vector3.UP)
	MIST.spark_burst(context.get_parent(), at, MIST.POISON_COLOR, 12, 0.8, 3.0)


static func play_vine_cue(context: Node, at: Vector3) -> void:
	play_sfx(context, SFX_VINE_CUE, at, -3.0, 1.12)


static func play_vine_spit(context: Node, at: Vector3) -> void:
	play_sfx(context, SFX_VINE_SPIT, at, -1.5, randf_range(0.92, 1.08))


static func play_vine_death(context: Node, at: Vector3) -> void:
	play_sfx(context, SFX_VINE_DEATH, at, 0.0, randf_range(0.94, 1.08))
	MIST.spark_burst(context.get_parent(), at + Vector3.UP * 0.6, MIST.POISON_COLOR, 14, 0.65, 3.6)


static func play_sac_burst(context: Node, at: Vector3, ripe: bool) -> void:
	play_sfx(context, SFX_VENOM_POOL, at, 1.5 if ripe else -2.0, 1.12)
	if ripe:
		play_sfx(context, SFX_CRAB_SLAM, at, -2.0, 1.22)
		screen_shake(context, 6.0, 0.18, Vector3.UP)


static func play_gaze(context: Node, at: Vector3) -> void:
	play_sfx(context, SFX_TARGET_LOCK, at, 1.0, 0.82)
	play_sfx(context, SFX_STORM_ARC, at, -2.0, 1.25)
	screen_flash(context, COLOR_GAZE_CRIMSON, 0.24, 0.30)
	screen_shake(context, 5.5, 0.20)


static func play_stagger(context: Node, at: Vector3) -> void:
	play_sfx(context, SFX_STAGGER, at, 1.5, 0.95)
	screen_shake(context, 8.0, 0.28)


static func play_body_hit(context: Node, at: Vector3, constricting: bool) -> void:
	var pitch := randf_range(1.18, 1.38) if constricting else randf_range(0.96, 1.12)
	play_sfx(context, SFX_SPINES, at, 0.5 if constricting else -1.5, pitch)
	if constricting:
		play_sfx(context, SFX_CRAB_SLAM, at, -4.5, randf_range(1.25, 1.42))
		screen_shake(context, 3.2, 0.12)
	MIST.spark_burst(
		context.get_parent(),
		at + Vector3.UP * 0.45,
		Color(1.0, 0.78, 0.30, 0.9) if constricting else COLOR_GUARD_STEEL,
		10 if constricting else 6,
		0.5,
		3.6,
	)


static func play_constrict_start(context: Node, at: Vector3) -> void:
	play_sfx(context, SFX_GROWL, at, 1.5, 0.90)
	play_sfx(context, SFX_WHIRL, at, 0.5, 1.05)
	screen_shake(context, 5.5, 0.22)


static func play_constrict_release(context: Node, at: Vector3, forced_early: bool) -> void:
	play_sfx(context, SFX_DIVE, at, 0.0, 0.85 if forced_early else 1.02)
	if forced_early:
		play_sfx(context, SFX_GROWL, at, -1.0, 1.18)
		screen_shake(context, 4.0, 0.16)


static func _clear_wave(context: Node, at: Vector3, radius: float) -> void:
	var parent := context.get_parent()
	if not is_instance_valid(parent) or parent.is_queued_for_deletion():
		return
	var wave := SeraphinaShockwave.new()
	wave.setup(context, at, 0.5, radius, CLEAR_WAVE_SECONDS, 0.0)
	parent.add_child(wave)


static func play_sfx(
	context: Node,
	stream: AudioStream,
	at: Vector3,
	volume_db: float = 0.0,
	pitch: float = 1.0,
) -> void:
	if stream == null or not is_instance_valid(context):
		return
	var audio := context.get_node_or_null("/root/AudioManager")
	if audio != null and audio.has_method("play_sfx_3d"):
		audio.call("play_sfx_3d", stream, at, volume_db, pitch)


static func screen_shake(
	context: Node, pixels: float, duration: float, direction: Vector3 = Vector3.ZERO
) -> void:
	if not is_instance_valid(context):
		return
	var shaker := context.get_node_or_null("/root/ScreenShakeController")
	if shaker != null and shaker.has_method("request"):
		shaker.call("request", pixels, duration, direction)


static func screen_flash(context: Node, color: Color, opacity: float, duration: float) -> void:
	if DisplayServer.get_name() == "headless" or not is_instance_valid(context):
		return
	var host := context.get_tree().current_scene if context.is_inside_tree() else null
	if host == null:
		return
	var layer := host.get_node_or_null(FLASH_LAYER_NAME) as CanvasLayer
	var rect: ColorRect
	if layer == null:
		layer = CanvasLayer.new()
		layer.name = FLASH_LAYER_NAME
		layer.layer = FLASH_CANVAS_LAYER
		rect = ColorRect.new()
		rect.name = FLASH_RECT_NAME
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(rect)
		host.add_child(layer)
	else:
		rect = layer.get_node_or_null(FLASH_RECT_NAME) as ColorRect
	if rect == null:
		return
	rect.color = Color(color.r, color.g, color.b, clampf(opacity, 0.0, 0.85))
	var tween := rect.create_tween()
	tween.tween_property(rect, "color:a", 0.0, maxf(0.12, duration))


static func _node_origin(context: Node) -> Vector3:
	return (context as Node3D).global_position if context is Node3D else Vector3.ZERO
