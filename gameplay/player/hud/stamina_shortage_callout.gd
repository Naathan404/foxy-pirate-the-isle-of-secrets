class_name StaminaShortageCallout
extends Control
## A short call-out over Foxy when a press is refused for lack of stamina, so the player does
## not have to look away at the gauge. Placed and animated like the full-Chaos call-out.

const TEXT := preload("res://ui/localization/game_text.gd")
const UI_FONTS := preload("res://ui/shared/ui_fonts.gd")
const TEXT_KEY := "STAMINA_SHORTAGE"
const TEXT_COLOR := Color(0.62, 0.96, 1.0)
const OUTLINE_COLOR := Color(0.02, 0.16, 0.24)
const FONT_SIZE := 34
const OUTLINE_SIZE := 10
const SIZE_PIXELS := Vector2(560.0, 48.0)
## World height above Foxy's origin that the call-out is placed from.
const FOXY_CENTRE_METERS := 0.6
const LIFT_PIXELS := 100.0
const RISE_PIXELS := 20.0
const SHOW_SECONDS := 0.9
## Presses closer together than this keep the words up without popping again.
const REPOP_SECONDS := 0.4
const SHAKE_PIXELS := 7.0

var _player: Player
var _label: Label
var _age := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = Label.new()
	_label.size = SIZE_PIXELS
	_label.pivot_offset = SIZE_PIXELS * 0.5
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", FONT_SIZE)
	_label.add_theme_color_override("font_color", TEXT_COLOR)
	_label.add_theme_color_override("font_outline_color", OUTLINE_COLOR)
	_label.add_theme_constant_override("outline_size", OUTLINE_SIZE)
	add_child(_label)
	_hide()


func bind_components(stamina: StaminaComponent, player: Player) -> void:
	_player = player
	if is_instance_valid(stamina):
		stamina.shortage.connect(show_shortage)


func show_shortage() -> void:
	if _label.visible and _age < REPOP_SECONDS:
		return
	_age = 0.0
	_label.text = TEXT.text(TEXT_KEY)
	_label.add_theme_font_override("font", UI_FONTS.callout_font())
	set_process(true)
	_place()


func _process(delta: float) -> void:
	_age += delta
	if _age >= SHOW_SECONDS:
		_hide()
		return
	_place()


func _place() -> void:
	var camera: Camera3D = null
	if is_instance_valid(_player) and _player.is_inside_tree() and not _player.dead:
		camera = _player.get_viewport().get_camera_3d()
	var point := Vector3.ZERO
	if camera != null:
		point = _player.global_position + Vector3.UP * FOXY_CENTRE_METERS
	if camera == null or camera.is_position_behind(point):
		_hide()
		return
	var age := _age / SHOW_SECONDS
	var shake := sin(age * 45.0) * SHAKE_PIXELS * maxf(0.0, 1.0 - age * 3.0)
	_label.show()
	_label.scale = Vector2.ONE * (1.0 + 0.35 * exp(-age * 18.0))
	_label.position = (
		camera.unproject_position(point)
		- SIZE_PIXELS * 0.5
		+ Vector2(shake, -LIFT_PIXELS - RISE_PIXELS * age)
	)
	_label.modulate.a = 1.0 - smoothstep(0.7, 1.0, age)


func _hide() -> void:
	_label.hide()
	set_process(false)
