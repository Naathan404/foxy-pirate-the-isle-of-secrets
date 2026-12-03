class_name VoyageLoadingSea
extends Control
## Menu sea artwork reused quietly behind the voyage chart, driven by real loading time.

const SKY := preload("res://assets/spine/main_menu/sky.png")
const WAVES: Array[Texture2D] = [
	preload("res://assets/spine/main_menu/wave_4_back.png"),
	preload("res://assets/spine/main_menu/wave_2.png"),
	preload("res://assets/spine/main_menu/wave_1.png"),
]
const DESIGN_SIZE := Vector2(2560, 1440)
const WAVE_TOP_PIXELS := 818.0
const OVERSCAN := 1.09
const SKY_TINT := Color(0.63, 0.64, 0.76)
const WAVE_TINT := Color(0.52, 0.44, 0.57, 0.8)
const FLECK_COUNT := 20

var _clock := 0.0
var _pointer := Vector2.ZERO
var _strength := 18.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func animate(clock_seconds: float, pointer: Vector2, strength_pixels: float) -> void:
	_clock = clock_seconds
	_pointer = pointer
	_strength = strength_pixels
	queue_redraw()


func _draw() -> void:
	var fit := maxf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y) * OVERSCAN
	var origin := (size - DESIGN_SIZE * fit) * 0.5
	draw_texture_rect(
		SKY, Rect2(origin - _pointer * _strength * 0.25, DESIGN_SIZE * fit), false, SKY_TINT
	)
	for index in WAVES.size():
		var depth := float(index + 1) / WAVES.size()
		var sway := Vector2(sin(_clock * 0.48 + index) * 16.0, sin(_clock * 0.7 + index) * 9.0)
		var at := origin + (Vector2(0, WAVE_TOP_PIXELS) + sway) * fit
		at -= _pointer * _strength * depth
		draw_texture_rect(WAVES[index], Rect2(at, WAVES[index].get_size() * fit), false, WAVE_TINT)
	for index in FLECK_COUNT:
		var at := Vector2(
			fposmod(index * 197.0 + _clock * 3.0, size.x),
			fposmod(index * 137.0 - _clock * 6.0, size.y)
		)
		var alpha := (0.5 + sin(_clock * 0.65 + index) * 0.5) * 0.16
		draw_circle(at - _pointer * 3.0, 1.1, Color(0.96, 0.8, 0.62, alpha))
