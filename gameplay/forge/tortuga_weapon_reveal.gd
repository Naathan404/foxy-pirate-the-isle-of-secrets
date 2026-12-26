extends Control
## Shows off a weapon fresh from the anvil: it slams down white-hot, cools into its own colours
## over a bed of coal light, is named, and on a press flies back to the counter. The first press
## skips ahead, the next one leaves. It runs while the game is paused and takes all input meanwhile.

## Nothing behind the weapon can be seen until `uncovering`, so it need not be drawn.
signal covered
signal uncovering
## The weapon is back on the counter.
signal finished

enum Phase { CLOSED, SHOWING, WAITING, LEAVING }

const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")
const TEXT := preload("res://ui/localization/game_text.gd")
const SLAM_SOUND := preload("res://assets/audio/ui/forge_craft.wav")
const NAME_SOUND := preload("res://assets/audio/ui/charm_reveal.wav")
const SLAM_VOLUME_DB := -8.0
const NAME_VOLUME_DB := -12.0
const HEAT_PARAM := "shader_parameter/heat"
const HINT_KEY := "FORGE_REVEAL_CONTINUE"
const DIM_COLOR := Color(0.03, 0.02, 0.03)
const DIM_SECONDS := 0.16
## Too faint to notice, yet above the alpha below which the renderer skips an item.
const WARM_UP_ALPHA := 0.012
const WARM_UP_FRAMES := 2
const SLAM_FROM_SCALE := 2.6
const SLAM_SECONDS := 0.24
const FLASH_ALPHA := 0.45
const FLASH_SECONDS := 0.4
const SHAKE_PIXELS := 11.0
const SHAKE_SECONDS := 0.32
const COOL_DELAY_SECONDS := 0.18
const COOL_SECONDS := 0.85
const NAME_DELAY_SECONDS := 0.65
const HINT_DELAY_SECONDS := 0.45
## A press left over from starting the craft must not skip the weapon's entrance.
const SKIP_GUARD_SECONDS := 0.45
const FADE_SECONDS := 0.18
const LEAVE_SECONDS := 0.36
const FLOAT_PIXELS := 6.0
const FLOAT_PERIOD_SECONDS := 2.6
## The coal light flares as the weapon lands, then dies down with the metal to a slow breath.
const GLOW_REST := 0.5
const GLOW_BREATH := 0.12
const GLOW_FLARE_SCALE := 1.25
const RING_COLOR := Color(1.0, 0.78, 0.42, 0.9)
const RING_MAX_PIXELS := 520.0
const RING_SECONDS := 0.55
const RING_WIDTH_PIXELS := 14.0
const RING_POINTS := 64

var _phase := Phase.CLOSED
var _home: Control
var _clock_seconds := 0.0
var _dim := 0.0
var _glow := 0.0
## 0 while the weapon is still hot, 1 once it hangs in place.
var _settle := 0.0
var _ring := 1.0
var _shake := 0.0
var _tween: Tween
var _flash_tween: Tween

@onready var _stage: Control = %Stage
@onready var _icon: TextureRect = %Icon
@onready var _glow_art: TextureRect = %Glow
@onready var _cinders: CPUParticles2D = %Cinders
@onready var _embers: CPUParticles2D = %Embers
@onready var _title: Control = %Title
@onready var _names: Control = %Names
@onready var _weapon_name: Label = %WeaponName
@onready var _weapon_class: Label = %WeaponClass
@onready var _hint: Label = %Hint
@onready var _flash: ColorRect = %Flash
@onready var _audio := get_node("/root/AudioManager")


func _ready() -> void:
	close()


## `home` is the control the weapon flies back to at the end.
func play(weapon: WeaponData, home: Control) -> void:
	close()
	_home = home
	_phase = Phase.SHOWING
	_set_weapon(weapon)
	_hint.text = TOUCH_UI.key(HINT_KEY)
	_icon.pivot_offset = _icon.size * 0.5
	_icon.scale = Vector2.ONE * SLAM_FROM_SCALE
	_icon.modulate.a = 0.0
	show()
	set_process(true)
	_tween = _make_tween()
	_tween.set_parallel()
	_tween.tween_property(self, "_dim", 1.0, DIM_SECONDS)
	_tween.tween_callback(covered.emit).set_delay(DIM_SECONDS)
	_tween.tween_property(_icon, "modulate:a", 1.0, SLAM_SECONDS * 0.5)
	var slam := _tween.tween_property(_icon, "scale", Vector2.ONE, SLAM_SECONDS)
	slam.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.chain().tween_callback(_on_slammed)
	_tween.chain().tween_property(self, "_ring", 1.0, RING_SECONDS).from(0.0).set_ease(
		Tween.EASE_OUT
	)
	_tween.tween_property(self, "_glow", GLOW_REST, COOL_SECONDS).from(1.0)
	_tween.tween_property(self, "_settle", 1.0, COOL_SECONDS)
	_tween.tween_property(_icon.material, HEAT_PARAM, 0.0, COOL_SECONDS).set_delay(
		COOL_DELAY_SECONDS
	)
	_tween.tween_callback(_show_names).set_delay(NAME_DELAY_SECONDS)
	_tween.chain().tween_interval(HINT_DELAY_SECONDS)
	_tween.chain().tween_callback(_wait_for_press)


## Draws every part once while the smith is still at work, so shaders and lettering are ready and
## the weapon lands without a hitch.
func warm_up(weapon: WeaponData) -> void:
	close()
	_set_weapon(weapon)
	for label: Control in [_title, _names, _hint]:
		label.show()
	_glow_art.modulate.a = 1.0
	_embers.emitting = true
	_cinders.emitting = true
	_flash.modulate.a = 1.0
	modulate.a = WARM_UP_ALPHA
	show()
	for frame in WARM_UP_FRAMES:
		await RenderingServer.frame_post_draw
	# The panel may have been closed, or the weapon finished, in the meantime.
	if _phase == Phase.CLOSED and visible:
		close()


## Drops everything at once, without reporting `finished`.
func close() -> void:
	_phase = Phase.CLOSED
	for tween: Tween in [_tween, _flash_tween]:
		if tween != null and tween.is_valid():
			tween.kill()
	modulate.a = 1.0
	_clock_seconds = 0.0
	_dim = 0.0
	_glow = 0.0
	_settle = 0.0
	_glow_art.modulate.a = 0.0
	_glow_art.pivot_offset = _glow_art.size * 0.5
	_cinders.emitting = false
	_ring = 1.0
	_shake = 0.0
	_stage.position = Vector2.ZERO
	_icon.position = (_stage.size - _icon.size) * Vector2(0.5, 0.0) + Vector2(0.0, _icon_top())
	_icon.scale = Vector2.ONE
	_icon.material.set(HEAT_PARAM, 1.0)
	_embers.emitting = false
	_flash.modulate.a = 0.0
	for label: Control in [_title, _names, _hint]:
		label.hide()
		label.modulate.a = 1.0
	hide()
	set_process(false)


func _input(event: InputEvent) -> void:
	if _phase == Phase.CLOSED:
		return
	var is_press := event is InputEventKey or event is InputEventJoypadButton
	var click := event as InputEventMouseButton
	if click != null:
		is_press = click.button_index == MOUSE_BUTTON_LEFT
	elif TOUCH_UI.is_tap(event):
		is_press = true
	if not is_press:
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo():
		return
	if _phase == Phase.WAITING:
		_leave()
	elif _phase == Phase.SHOWING and _clock_seconds >= SKIP_GUARD_SECONDS:
		_skip_to_end()


func _process(delta: float) -> void:
	_clock_seconds += delta
	_shake = move_toward(_shake, 0.0, delta / SHAKE_SECONDS)
	_stage.position = (
		Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * SHAKE_PIXELS * _shake
	)
	if _phase != Phase.LEAVING:
		var sway := sin(_clock_seconds * TAU / FLOAT_PERIOD_SECONDS)
		_icon.position.y = _icon_top() + sway * FLOAT_PIXELS * _settle
		_glow_art.position = _icon.position + (_icon.size - _glow_art.size) * 0.5
	var breath := sin(_clock_seconds * TAU / FLOAT_PERIOD_SECONDS) * GLOW_BREATH * _settle
	_glow_art.modulate.a = _glow * (1.0 + breath)
	_glow_art.scale = Vector2.ONE * lerpf(GLOW_FLARE_SCALE, 1.0, _settle)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(DIM_COLOR, _dim))
	var centre := _stage.position + _icon.position + _icon.size * 0.5
	if _ring > 0.0 and _ring < 1.0:
		var fade := 1.0 - _ring
		draw_arc(
			centre,
			RING_MAX_PIXELS * _ring,
			0.0,
			TAU,
			RING_POINTS,
			Color(RING_COLOR, RING_COLOR.a * fade),
			maxf(1.0, RING_WIDTH_PIXELS * fade),
			true
		)


func _set_weapon(weapon: WeaponData) -> void:
	_icon.texture = weapon.icon
	_weapon_name.text = TEXT.text(weapon.display_name)
	_weapon_class.text = TEXT.text(
		"WEAPON_CATEGORY_%s" % WeaponData.WeaponCategory.keys()[weapon.category]
	)


func _icon_top() -> float:
	return _stage.size.y * 0.42 - _icon.size.y * 0.5


func _on_slammed() -> void:
	_audio.play_ui(SLAM_SOUND, SLAM_VOLUME_DB)
	_shake = 1.0
	_embers.position = _icon.position + _icon.size * 0.5
	_embers.restart()
	_cinders.position = _embers.position
	_cinders.modulate.a = 1.0
	_cinders.emitting = true
	_flash.modulate.a = FLASH_ALPHA
	_flash_tween = _make_tween()
	_flash_tween.tween_property(_flash, "modulate:a", 0.0, FLASH_SECONDS)
	InventoryMenuFx.burst(_icon)


func _show_names() -> void:
	_audio.play_ui(NAME_SOUND, NAME_VOLUME_DB)
	for label: Control in [_title, _names]:
		label.show()
		InventoryMenuFx.pop(label)


func _skip_to_end() -> void:
	_tween.kill()
	covered.emit()
	_dim = 1.0
	_glow = GLOW_REST
	_settle = 1.0
	_ring = 1.0
	_icon.scale = Vector2.ONE
	_icon.modulate.a = 1.0
	_icon.material.set(HEAT_PARAM, 0.0)
	if not _names.visible:
		_show_names()
	_wait_for_press()


func _wait_for_press() -> void:
	_phase = Phase.WAITING
	_hint.show()
	InventoryMenuFx.pop(_hint)


func _leave() -> void:
	_phase = Phase.LEAVING
	uncovering.emit()
	_embers.emitting = false
	_cinders.emitting = false
	_tween = _make_tween()
	_tween.set_parallel()
	for label: Control in [_title, _names, _hint]:
		_tween.tween_property(label, "modulate:a", 0.0, FADE_SECONDS)
	_tween.tween_property(self, "_dim", 0.0, LEAVE_SECONDS)
	_tween.tween_property(self, "_glow", 0.0, FADE_SECONDS)
	_tween.tween_property(_cinders, "modulate:a", 0.0, FADE_SECONDS)
	if is_instance_valid(_home):
		var target := _home.get_global_rect()
		var centre := _icon.get_global_rect().get_center()
		var flight := _tween.tween_property(
			_icon,
			"global_position",
			_icon.global_position + target.get_center() - centre,
			LEAVE_SECONDS
		)
		flight.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		var shrink := _tween.tween_property(_icon, "scale", target.size / _icon.size, LEAVE_SECONDS)
		shrink.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.chain().tween_callback(_finish)


func _finish() -> void:
	close()
	finished.emit()


## Tweens keep running while the tree is paused and ignore hit-stop time scale.
func _make_tween() -> Tween:
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_ignore_time_scale(true)
	return tween
