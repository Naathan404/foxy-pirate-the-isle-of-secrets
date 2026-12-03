class_name DizzyWaveOverlay
extends Node
## Single screen-space optical astigmatism & vertigo wave overlay for all poison/spore sources.

const WAVE_SHADER: Shader = preload("res://gameplay/player/effects/dizzy_swirl_overlay.gdshader")
const DEFAULT_WAVE_COLOR := Color(0.68, 0.24, 0.96, 1.0)
const DEFAULT_GLOW_COLOR := Color(0.95, 0.58, 1.0, 1.0)
const OVERLAY_LAYER := 0
const FADE_IN_SECONDS := 0.16
const FADE_OUT_SECONDS := 0.55
const PULSE_SECONDS := 0.48
const PULSE_RATIO := 0.84

var intensity := 0.0:
	set(value):
		intensity = clampf(value, 0.0, 1.0)
		if _material != null:
			_material.set_shader_parameter("intensity", intensity)

var _overlay: ColorRect
var _material: ShaderMaterial
var _tween: Tween
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	_random.randomize()
	var layer := CanvasLayer.new()
	layer.layer = OVERLAY_LAYER
	add_child(layer)

	_overlay = ColorRect.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_material = ShaderMaterial.new()
	_material.shader = WAVE_SHADER
	_overlay.material = _material
	layer.add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.hide()


func _exit_tree() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()


## Plays the smooth astigmatic wave distortion across the screen for the poison duration.
func trigger(
	duration_seconds: float,
	peak_intensity: float = 0.82,
	wave_color: Color = DEFAULT_WAVE_COLOR,
	glow_color: Color = DEFAULT_GLOW_COLOR,
) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var clamped_peak := clampf(peak_intensity, 0.05, 1.0)
	_material.set_shader_parameter("wave_color", wave_color)
	_material.set_shader_parameter("glow_color", glow_color)
	_material.set_shader_parameter("phase_seed", _random.randf_range(0.0, TAU))
	var viewport := get_viewport()
	if viewport != null:
		var view_size := viewport.get_visible_rect().size
		_material.set_shader_parameter("screen_aspect", view_size.x / maxf(view_size.y, 1.0))

	_overlay.show()
	var total := maxf(duration_seconds, 0.4)
	var fade_in := minf(FADE_IN_SECONDS, total * 0.25)
	var fade_out := minf(FADE_OUT_SECONDS, total * 0.45)
	var hold := maxf(0.0, total - fade_in - fade_out)

	_tween = create_tween().set_ignore_time_scale(true)
	(
		_tween
		. tween_property(self, "intensity", clamped_peak, fade_in)
		. set_trans(Tween.TRANS_SINE)
		. set_ease(Tween.EASE_OUT)
	)
	if hold > PULSE_SECONDS:
		var pulse_steps := maxi(1, floori(hold / PULSE_SECONDS))
		var slice := hold / float(pulse_steps)
		for step_i in range(pulse_steps):
			var target := clamped_peak * PULSE_RATIO if step_i % 2 == 0 else clamped_peak
			(
				_tween
				. tween_property(self, "intensity", target, slice)
				. set_trans(Tween.TRANS_SINE)
				. set_ease(Tween.EASE_IN_OUT)
			)
	elif hold > 0.0:
		_tween.tween_interval(hold)
	_tween.tween_property(self, "intensity", 0.0, fade_out).set_trans(Tween.TRANS_SINE).set_ease(
		Tween.EASE_IN_OUT
	)
	_tween.tween_callback(_clear)


## Legacy splash entry point mapped to the same optical wave effect.
func splash(
	_fatal: bool,
	tint_color: Color,
	spread_time: float,
	hold_time: float,
	fade_time: float,
	strength: float,
) -> void:
	var glow := tint_color.lerp(Color(1.0, 0.96, 0.72, 1.0), 0.45)
	trigger(spread_time + hold_time + fade_time, strength, tint_color, glow)


## Immediately clears any active dizzy overlay (e.g. on player death).
func clear() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_clear()


func is_active(min_intensity: float = 0.02) -> bool:
	return is_instance_valid(_overlay) and _overlay.visible and intensity > min_intensity


func _clear() -> void:
	if is_instance_valid(_overlay):
		_overlay.hide()
	intensity = 0.0
