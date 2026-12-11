class_name SilasShopMotion
extends Node
## Open, close and page-turn animation of the Silas panel.

const INK_PROGRESS_PARAM := &"progress"
const INK_HIDDEN := 0.0
const INK_SHOWN := 1.0

@export_range(0.05, 0.6, 0.01, "suffix:s") var open_duration: float = 0.3
@export_range(0.5, 1.0, 0.01) var closed_frame_scale: float = 0.94
@export_range(0.1, 1.5, 0.01, "suffix:s") var ink_open_seconds: float = 0.6
@export_range(0.05, 1.0, 0.01, "suffix:s") var ink_close_seconds: float = 0.3
@export_range(0.0, 0.4, 0.01, "suffix:s") var frame_open_delay: float = 0.12
@export_range(0.0, 120.0, 1.0, "suffix:px") var page_slide_pixels: float = 36.0
@export_range(0.05, 0.6, 0.01, "suffix:s") var page_switch_seconds: float = 0.22

var _transition_tween: Tween
var _page_tween: Tween

@onready var _background: TextureRect = %Background
@onready var _frame: Control = %Frame
@onready var _page: Control = %Page
@onready var _motes: CPUParticles2D = %Motes


func _ready() -> void:
	_frame.resized.connect(_update_frame_pivot)
	_update_frame_pivot()


func _exit_tree() -> void:
	_kill(_transition_tween)
	_kill(_page_tween)


func play_open() -> void:
	_kill(_transition_tween)
	_set_ink_progress(INK_HIDDEN)
	_frame.modulate.a = 0.0
	_frame.scale = Vector2.ONE * closed_frame_scale
	_motes.emitting = true
	_motes.restart()
	_transition_tween = _make_tween()
	_transition_tween.set_parallel()
	var ink := _transition_tween.tween_method(
		_set_ink_progress, INK_HIDDEN, INK_SHOWN, ink_open_seconds
	)
	ink.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var fade := _transition_tween.tween_property(_frame, "modulate:a", 1.0, open_duration)
	fade.set_delay(frame_open_delay)
	var grow := _transition_tween.tween_property(_frame, "scale", Vector2.ONE, open_duration)
	grow.set_delay(frame_open_delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func play_close(duration: float, finished: Callable) -> void:
	_kill(_transition_tween)
	_motes.emitting = false
	_transition_tween = _make_tween()
	_transition_tween.set_parallel()
	_transition_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_transition_tween.tween_property(_frame, "modulate:a", 0.0, duration)
	_transition_tween.tween_property(_frame, "scale", Vector2.ONE * closed_frame_scale, duration)
	var material := _background.material as ShaderMaterial
	var ink := float(material.get_shader_parameter(INK_PROGRESS_PARAM))
	_transition_tween.tween_method(_set_ink_progress, ink, INK_HIDDEN, ink_close_seconds)
	_transition_tween.chain().tween_callback(finished)


func slide_page_in(direction: int) -> void:
	_kill(_page_tween)
	_page.position.x = page_slide_pixels * direction
	_page.modulate.a = 0.0
	_page_tween = _make_tween()
	_page_tween.set_parallel()
	_page_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_page_tween.tween_property(_page, "position:x", 0.0, page_switch_seconds)
	_page_tween.tween_property(_page, "modulate:a", 1.0, page_switch_seconds)


## Puts everything back in its resting state, ready for the next visit.
func reset() -> void:
	_kill(_page_tween)
	_page.position = Vector2.ZERO
	_page.modulate.a = 1.0
	_frame.modulate.a = 1.0
	_frame.scale = Vector2.ONE
	_set_ink_progress(INK_SHOWN)


## Keeps running while the tree is paused and ignores hit-stop time scale.
func _make_tween() -> Tween:
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_ignore_time_scale(true)
	return tween


func _kill(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()


func _update_frame_pivot() -> void:
	_frame.pivot_offset = _frame.size * 0.5


func _set_ink_progress(progress: float) -> void:
	(_background.material as ShaderMaterial).set_shader_parameter(INK_PROGRESS_PARAM, progress)
