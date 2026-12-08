class_name ChaosReadyAura
extends Control
## Full-Chaos feedback that can be noticed without looking at the gauge: a one-shot burst, chime
## and call-out over Foxy when the bar fills, then a heartbeat glow in the screen corner and a
## flaming halo for as long as the skill stays ready. ChaosReadyPrompt decides what "ready" means.

const TEXT := preload("res://ui/localization/game_text.gd")
const UI_FONTS := preload("res://ui/shared/ui_fonts.gd")
const CORNER_SHADER := preload("res://gameplay/player/hud/chaos_corner_glow.gdshader")
const HALO_SHADER := preload("res://gameplay/player/hud/chaos_halo.gdshader")
const READY_SOUND: AudioStream = preload("res://assets/audio/ui/chaos_ready.wav")
const CALLOUT_TEXT := "CHAOS READY!"
const CALLOUT_COLOR := Color(1.0, 0.84, 1.0)
const CALLOUT_OUTLINE := Color(0.22, 0.03, 0.34)
const CORNER_SIZE_PIXELS := Vector2(760.0, 560.0)
const HALO_SIZE_PIXELS := 380.0
const CALLOUT_FONT_SIZE := 46
const CALLOUT_OUTLINE_SIZE := 12
const CALLOUT_SIZE_PIXELS := Vector2(420.0, 62.0)
## World height above Foxy's origin that the call-out is placed from.
const FOXY_CENTRE_METERS := 0.6
const CALLOUT_LIFT_PIXELS := 112.0
const CALLOUT_RISE_PIXELS := 26.0
## Second thump of the heartbeat, as a share of the cycle after the first.
const SECOND_BEAT_AT := 0.24
const BEAT_SHARPNESS := 90.0
const SECOND_BEAT_STRENGTH := 0.7

@export_group("Ready Rhythm")
@export_range(0.6, 3.0, 0.05, "suffix:s") var heartbeat_seconds: float = 1.15
@export_range(0.05, 1.0, 0.05, "suffix:s") var fade_seconds: float = 0.3
@export_range(0.0, 1.0, 0.05) var corner_strength: float = 1.0
@export_group("Fill Moment")
@export_range(0.2, 2.0, 0.05, "suffix:s") var burst_seconds: float = 0.75
@export_range(0.4, 3.0, 0.05, "suffix:s") var callout_seconds: float = 1.35
@export var show_callout_on_foxy: bool = true
@export_range(-30.0, 6.0, 0.5, "suffix:dB") var sound_volume_db: float = -5.0
@export_group("Gauge Glow")
@export var fill_beat_tint: Color = Color(1.75, 1.7, 1.55)
@export var frame_beat_tint: Color = Color(1.35, 1.22, 1.05)
@export_range(1.0, 1.2, 0.01) var icon_beat_scale: float = 1.08

@export_group("Gauge Nodes")
@export var gauge_fill: Control
@export var gauge_frame: Control
@export var gauge_icon: Control

var _chaos: ChaosComponent
var _player: Player
var _ready_state := false
var _burst_pending := false
var _was_full := false
var _strength := 0.0
var _clock := 0.0
var _since_burst := INF
var _corner_material: ShaderMaterial
var _halo_material: ShaderMaterial
var _corner: ColorRect
var _halo: ColorRect
var _callout: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_corner_material = _make_material(CORNER_SHADER)
	_corner_material.set_shader_parameter("rect_pixels", CORNER_SIZE_PIXELS)
	_corner = _make_rect("CornerGlow", _corner_material)
	_halo_material = _make_material(HALO_SHADER)
	_halo_material.set_shader_parameter("size_pixels", HALO_SIZE_PIXELS)
	_halo = _make_rect("Halo", _halo_material)
	_callout = _make_callout()
	_rest()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_callout.text = tr(CALLOUT_TEXT)
		_callout.add_theme_font_override("font", UI_FONTS.callout_font())


func _process(delta: float) -> void:
	var target := 1.0 if _ready_state else 0.0
	_strength = move_toward(_strength, target, delta / fade_seconds)
	_since_burst += delta
	if _ready_state:
		_clock += delta
	if _strength <= 0.0 and _since_burst >= callout_seconds:
		_rest()
		return
	var phase := fposmod(_clock / heartbeat_seconds, 1.0)
	var beat := _heartbeat(phase)
	_layout()
	var burst := clampf(_since_burst / burst_seconds, 0.0, 1.0)
	_corner_material.set_shader_parameter("strength", _strength * corner_strength)
	_corner_material.set_shader_parameter("beat", beat)
	_corner_material.set_shader_parameter("burst", burst)
	_halo_material.set_shader_parameter("strength", _strength)
	_halo_material.set_shader_parameter("beat", maxf(beat, 1.0 - burst))
	_halo_material.set_shader_parameter("wave", phase)
	_light_gauge(beat * _strength)
	_update_callout()


## Connect before the prompt is bound so an already-full bar is picked up.
func bind_components(chaos: ChaosComponent, prompt: ChaosReadyPrompt, player: Player) -> void:
	_chaos = chaos
	_player = player
	if is_instance_valid(_chaos):
		_was_full = _chaos.is_full()
		_chaos.chaos_changed.connect(_on_chaos_changed)
	prompt.readiness_changed.connect(set_ready)


func set_ready(is_ready: bool) -> void:
	if is_ready == _ready_state:
		return
	_ready_state = is_ready
	if is_ready:
		_clock = 0.0
		if _burst_pending:
			_burst_pending = false
			_play_burst()
	set_process(true)


## Only a bar that has just filled bursts; reappearing after a hidden HUD stays quiet.
func _on_chaos_changed(current: float, maximum: float) -> void:
	var full := maximum > 0.0 and current >= maximum
	if full and not _was_full:
		if _ready_state:
			_play_burst()
		else:
			_burst_pending = true
	elif not full:
		_burst_pending = false
	_was_full = full


func _play_burst() -> void:
	_since_burst = 0.0
	_clock = 0.0
	var audio := get_node_or_null(^"/root/AudioManager")
	if audio != null:
		audio.play_sfx(READY_SOUND, sound_volume_db)


func _rest() -> void:
	set_process(false)
	_corner.hide()
	_halo.hide()
	_callout.hide()
	_light_gauge(0.0)


func _layout() -> void:
	var gauge := _gauge_centre()
	var corner_at := size - CORNER_SIZE_PIXELS
	_corner.position = corner_at
	_corner.size = CORNER_SIZE_PIXELS
	_corner.show()
	_corner_material.set_shader_parameter("gauge_pixels", gauge - corner_at)
	_halo.size = Vector2.ONE * HALO_SIZE_PIXELS
	_halo.position = gauge - _halo.size * 0.5
	_halo.visible = _strength > 0.0


func _gauge_centre() -> Vector2:
	if not is_instance_valid(gauge_fill):
		return size
	return gauge_fill.get_global_transform_with_canvas() * (gauge_fill.size * 0.5)


## Two quick thumps, then a rest.
func _heartbeat(phase: float) -> float:
	var first := exp(-pow(phase - 0.08, 2.0) * BEAT_SHARPNESS * 2.0)
	var second := exp(-pow(phase - 0.08 - SECOND_BEAT_AT, 2.0) * BEAT_SHARPNESS * 2.0)
	return clampf(first + second * SECOND_BEAT_STRENGTH, 0.0, 1.0)


func _light_gauge(amount: float) -> void:
	if is_instance_valid(gauge_fill):
		gauge_fill.self_modulate = Color.WHITE.lerp(fill_beat_tint, amount)
	if is_instance_valid(gauge_frame):
		gauge_frame.self_modulate = Color.WHITE.lerp(frame_beat_tint, amount)
	if is_instance_valid(gauge_icon):
		gauge_icon.pivot_offset = gauge_icon.size * 0.5
		gauge_icon.scale = Vector2.ONE * lerpf(1.0, icon_beat_scale, amount)


func _update_callout() -> void:
	var centre: Variant = _foxy_screen_position()
	if centre == null or not show_callout_on_foxy or _since_burst >= callout_seconds:
		_callout.hide()
		return
	var age := _since_burst / callout_seconds
	var pop := 1.0 + 0.45 * exp(-age * 18.0)
	_callout.show()
	_callout.scale = Vector2.ONE * pop
	_callout.position = (
		centre - _callout.size * 0.5 - Vector2(0.0, CALLOUT_LIFT_PIXELS + CALLOUT_RISE_PIXELS * age)
	)
	_callout.modulate.a = 1.0 - smoothstep(0.7, 1.0, age)


## Null when there is no living Foxy in front of the camera.
func _foxy_screen_position() -> Variant:
	if not is_instance_valid(_player) or not _player.is_inside_tree() or _player.dead:
		return null
	var camera := _player.get_viewport().get_camera_3d()
	if camera == null:
		return null
	var point := _player.global_position + Vector3.UP * FOXY_CENTRE_METERS
	if camera.is_position_behind(point):
		return null
	return camera.unproject_position(point)


func _make_material(shader: Shader) -> ShaderMaterial:
	var material_for_shader := ShaderMaterial.new()
	material_for_shader.shader = shader
	return material_for_shader


func _make_rect(node_name: String, rect_material: ShaderMaterial) -> ColorRect:
	var rect := ColorRect.new()
	rect.name = node_name
	rect.material = rect_material
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	return rect


func _make_callout() -> Label:
	var label := Label.new()
	label.name = "Callout"
	label.text = TEXT.text(CALLOUT_TEXT)
	label.size = CALLOUT_SIZE_PIXELS
	label.pivot_offset = CALLOUT_SIZE_PIXELS * 0.5
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", UI_FONTS.callout_font())
	label.add_theme_font_size_override("font_size", CALLOUT_FONT_SIZE)
	label.add_theme_color_override("font_color", CALLOUT_COLOR)
	label.add_theme_color_override("font_outline_color", CALLOUT_OUTLINE)
	label.add_theme_constant_override("outline_size", CALLOUT_OUTLINE_SIZE)
	add_child(label)
	return label
