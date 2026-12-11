class_name TortugaForgeDeckCard
extends Button
## One face-down card of the Forge spread. The button itself is moved by the popup (deal, leave,
## gather, flip); hover lift, idle float and the picked mark live on its `_visual` child.

const CARD_SIZE := Vector2(180, 276)
const SPARK := preload("res://assets/ui/HUD_Fox/Weapons/Deco_2.png")
const BRASS := Color(0.77, 0.61, 0.53)
const CREAM := Color(0.98, 0.91, 0.82)
const SEAL_COLOR := Color(0.55, 0.11, 0.16)
const GLOW_COLOR := Color(1.0, 0.58, 0.24)
const SEAL_RADIUS := 22.0
const SEAL_CENTER := Vector2(CARD_SIZE.x - 20.0, 18.0)
const SEAL_FONT_SIZE := 26
const GLOW_LAYERS := 4
const GLOW_STEP_PIXELS := 3.0
const GLOW_ALPHA := 0.16
const SELECTED_LIFT_PIXELS := 8.0
const HOVER_LIFT_PIXELS := 5.0
const SELECTED_SCALE := 1.04
const HOVER_SCALE := 1.035
const STATE_SECONDS := 0.18
const HOVER_GLOW := 0.4
const SEAL_POP_FROM_SCALE := 2.0
const FLOAT_PIXELS := 2.5
const FLOAT_HZ := 0.35
const PHASE_STEP_RADIANS := 0.9

var selected := false
var floating := true

var _visual: Control
var _back: TortugaForgeCardBack
var _glow: Control
var _seal: Control
var _number: Label
var _lift := 0.0
var _time := 0.0
var _hovered := false
var _state_tween: Tween


func _init(index: int = 0, emblem: TortugaForgeCardBack.Emblem = 0) -> void:
	size = CARD_SIZE
	pivot_offset = CARD_SIZE * 0.5
	flat = true
	# The glow marks focus; the themed outline would not follow the floating card.
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_time = index * PHASE_STEP_RADIANS / (TAU * FLOAT_HZ)
	_visual = _make_layer(self)
	_glow = _make_layer(_visual)
	_glow.draw.connect(_draw_glow)
	_glow.modulate.a = 0.0
	_back = TortugaForgeCardBack.new()
	_back.size = CARD_SIZE
	_back.emblem = emblem
	_visual.add_child(_back)
	_seal = _make_layer(_visual)
	_seal.pivot_offset = SEAL_CENTER
	_seal.draw.connect(_draw_seal)
	_seal.hide()
	_number = Label.new()
	_number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_number.theme_type_variation = &"CountLabel"
	_number.add_theme_font_size_override("font_size", SEAL_FONT_SIZE)
	_number.position = SEAL_CENTER - Vector2.ONE * SEAL_RADIUS
	_number.size = Vector2.ONE * SEAL_RADIUS * 2.0
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_seal.add_child(_number)


func _ready() -> void:
	mouse_entered.connect(_set_hovered.bind(true))
	mouse_exited.connect(_set_hovered.bind(false))
	focus_entered.connect(_set_hovered.bind(true))
	focus_exited.connect(_set_hovered.bind(false))


func _process(delta: float) -> void:
	_time += delta
	var drift := sin(_time * FLOAT_HZ * TAU) * FLOAT_PIXELS if floating else 0.0
	_visual.position.y = drift - _lift


## `order` is the pick number shown on the seal; 0 clears the mark.
func set_pick(order: int) -> void:
	var was_selected := selected
	selected = order > 0
	_number.text = str(order) if selected else ""
	_seal.visible = selected
	if selected and not was_selected and is_inside_tree():
		_seal.scale = Vector2.ONE * SEAL_POP_FROM_SCALE
		var pop := create_tween().set_ignore_time_scale(true)
		pop.tween_property(_seal, "scale", Vector2.ONE, STATE_SECONDS).set_trans(Tween.TRANS_BACK)
	_apply_state()


## Drops hover, float and the picked mark before the popup flips the card.
func settle(seconds: float) -> void:
	floating = false
	if _state_tween != null:
		_state_tween.kill()
	_state_tween = create_tween().set_parallel().set_ignore_time_scale(true)
	_state_tween.tween_property(self, "_lift", 0.0, seconds)
	_state_tween.tween_property(_visual, "scale", Vector2.ONE, seconds)
	_state_tween.tween_property(_glow, "modulate:a", 0.0, seconds)
	_state_tween.tween_property(_seal, "modulate:a", 0.0, seconds)


func _set_hovered(hovered: bool) -> void:
	_hovered = hovered
	_apply_state()


func _apply_state() -> void:
	if not is_inside_tree() or not floating:
		return
	var hovered := _hovered and not disabled
	var lift := SELECTED_LIFT_PIXELS if selected else (HOVER_LIFT_PIXELS if hovered else 0.0)
	var grow := SELECTED_SCALE if selected else (HOVER_SCALE if hovered else 1.0)
	var glow := 1.0 if selected else (HOVER_GLOW if hovered else 0.0)
	if _state_tween != null:
		_state_tween.kill()
	_visual.pivot_offset = CARD_SIZE * 0.5
	_state_tween = create_tween().set_parallel().set_ignore_time_scale(true)
	_state_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_state_tween.tween_property(self, "_lift", lift, STATE_SECONDS)
	_state_tween.tween_property(_visual, "scale", Vector2.ONE * grow, STATE_SECONDS)
	_state_tween.tween_property(_glow, "modulate:a", glow, STATE_SECONDS)


func _make_layer(parent: Control) -> Control:
	var layer := Control.new()
	layer.size = CARD_SIZE
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(layer)
	return layer


func _draw_glow() -> void:
	var card := Rect2(Vector2.ZERO, CARD_SIZE)
	for layer in range(GLOW_LAYERS, 0, -1):
		_glow.draw_rect(card.grow(layer * GLOW_STEP_PIXELS), Color(GLOW_COLOR, GLOW_ALPHA))
	_glow.draw_rect(card.grow(3.0), CREAM, false, 3.0)


func _draw_seal() -> void:
	_seal.draw_circle(
		SEAL_CENTER + Vector2(2, 3), SEAL_RADIUS, Color(0, 0, 0, 0.4), true, -1.0, true
	)
	_seal.draw_circle(SEAL_CENTER, SEAL_RADIUS, SEAL_COLOR, true, -1.0, true)
	_seal.draw_arc(SEAL_CENTER, SEAL_RADIUS, 0.0, TAU, 32, CREAM, 2.5, true)
	_seal.draw_arc(SEAL_CENTER, SEAL_RADIUS - 5.0, 0.0, TAU, 32, BRASS, 1.0, true)
	var spark := Vector2(18, 17)
	_seal.draw_texture_rect(SPARK, Rect2(SEAL_CENTER + Vector2(10, 10), spark), false, CREAM)
