extends CanvasLayer

const DEVELOPMENT_TOOLS = preload("res://core/debug/development_tools.gd")
const SERAPHINA_SKILL_TOOLS := "res://tools/debug/seraphina_skill_debug.gd"

const HUD_WIDTH := 720.0
const SCREEN_MARGIN := 24.0
const DAMAGE_DELAY_SECONDS := 0.35
const DAMAGE_DRAIN_SECONDS := 0.65
const APPEAR_SECONDS := 0.45
const APPEAR_DROP_PIXELS := 14.0
const SHAKE_SECONDS := 0.22
const SHAKE_PIXELS := 5.0
const SHAKE_STEPS := 4
const FLASH_DECAY_PER_SECOND := 4.5
const LOW_HP_RATIO := 0.25
const LOW_HP_PULSE_SPEED := 6.0
const LOW_HP_PULSE_STRENGTH := 0.2
const STUN_PULSE_SPEED := 10.0
const STUN_PULSE_STRENGTH := 0.45
const FLASH_PARAM := &"flash"
const WARMUP_KEY := "boss_health_bar"
## Joined only while the bar is on screen, so other top-of-screen HUD can step aside.
const SHOWN_GROUP := &"boss_health_shown"

@export var normal_color := Color("b63141")
@export var final_phase_color := Color("92619f")
@export var stagger_color := Color(0.95, 0.76, 0.18)
@export var stagger_break_color := Color(1.0, 0.94, 0.55)
@export var stagger_immune_color := Color(0.45, 0.50, 0.56)
## Makes boss tools available inside the development Debug Editor (F2).
@export var show_debug_controls := true

var _stagger_fill: StyleBoxTexture
var _fill_tween: Tween
var _damage_tween: Tween
var _shake_tween: Tween
var _appear_tween: Tween
var _root_base := Vector2.ZERO
var _clock_seconds := 0.0
var _hp_flash := 0.0
var _stagger_flash := 0.0

@onready var boss: BossBase = get_parent() as BossBase
@onready var title: Label = $Root/Title
@onready var bar: ProgressBar = $Root/Bar
@onready var stagger_bar: ProgressBar = get_node_or_null("Root/StaggerBar")
@onready var debug_phase2_button: Button = $Debug/Buttons/DebugPhase2Button
@onready var debug_stagger_button: Button = $Debug/Buttons/DebugStaggerButton
@onready var debug_defeat_button: Button = $Debug/Buttons/DebugDefeatButton
@onready var debug_stagger_label: Label = $Debug/DebugStaggerLabel
@onready var _root: Control = $Root
@onready var _damage_bar: ProgressBar = $Root/DamageBar
@onready var _debug: Control = $Debug
@onready var _bar_ink: ShaderMaterial = bar.material as ShaderMaterial
@onready var _stagger_ink: ShaderMaterial = stagger_bar.material as ShaderMaterial


func _ready() -> void:
	visibility_changed.connect(_on_visibility_changed)
	visible = false
	title.text = boss.boss_data.display_name
	(boss.get_node("HealthComponent") as HealthComponent).hp_changed.connect(_update_hp)
	boss.phase_changed.connect(_update_phase)
	boss.stagger_changed.connect(_update_stagger)
	boss.stagger_broken.connect(_on_stagger_broken)
	boss.fight_started.connect(_on_fight_started)
	boss.fight_finished.connect(func(): visible = false)
	_setup_stagger_bar()
	_setup_debug_button()
	_setup_debug_stagger_button()
	_setup_debug_defeat_button()
	_setup_debug_label()
	_setup_seraphina_tail_debug.call_deferred()
	_setup_seraphina_skill_debug.call_deferred()
	_set_color(normal_color)
	# HealthComponent emits the scaled maximum when the parent boss initializes.
	_update_phase(boss.phase_index)
	_debug.hide()
	for control: Control in [
		debug_phase2_button,
		debug_stagger_button,
		debug_defeat_button,
		debug_stagger_label,
	]:
		DEVELOPMENT_TOOLS.mount(self, "Boss", control, func() -> bool: return visible)
	get_viewport().size_changed.connect(_resize_hud)
	_resize_hud()


## Read by the loading screen's effect warmup, which draws the full bar once.
func get_warmup_key() -> String:
	return WARMUP_KEY


func get_warmup_visuals() -> Array[Node]:
	var layer := CanvasLayer.new()
	# No flags: a copy without scripts, signals or groups.
	var copy := _root.duplicate(0)
	for full_bar: ProgressBar in copy.find_children("*", "ProgressBar", true, false):
		full_bar.value = full_bar.max_value
	layer.add_child(copy)
	return [layer]


func _on_visibility_changed() -> void:
	if visible:
		add_to_group(SHOWN_GROUP)
	elif is_in_group(SHOWN_GROUP):
		remove_from_group(SHOWN_GROUP)


func _resize_hud() -> void:
	var width := get_viewport().get_visible_rect().size.x
	var factor := minf(1.0, (width - SCREEN_MARGIN * 2.0) / HUD_WIDTH)
	_root.scale = Vector2.ONE * factor
	_root_base = Vector2((width - HUD_WIDTH * factor) * 0.5, SCREEN_MARGIN * 0.5)
	_root.position = _root_base


func _process(delta: float) -> void:
	_update_effects(delta)
	# Touch dialogue keeps only health and stamina on screen.
	_root.visibility_layer = 0 if get_tree().has_group(&"touch_dialogue_focus") else 1
	if not visible or not is_instance_valid(boss):
		return
	if not DEVELOPMENT_TOOLS.available() or not show_debug_controls:
		return
	var summary := boss.get_debug_combat_summary()
	var threshold := boss.get_stagger_threshold()
	var status_part := "Stagger: %d/%d" % [int(round(boss.stagger_amount)), int(round(threshold))]
	if boss.is_staggered():
		status_part = "STUNNED: %.2fs" % boss.get_stagger_active_remaining()
	elif boss.is_stagger_immune():
		status_part = "Immune: %.2fs" % boss.get_stagger_immunity_remaining()
	elif boss.stagger_amount > 0.0 and boss.get_stagger_decay_delay_remaining() > 0.0:
		status_part += " (Decay %.1fs)" % boss.get_stagger_decay_delay_remaining()
	debug_stagger_label.text = (
		"[DEBUG] %s | %s" % [summary, status_part]
		if not summary.is_empty()
		else "[DEBUG] %s" % status_part
	)


## Shows the bar empty and fills it up to the current HP, as the boss powers up.
func play_fill_intro(seconds: float) -> void:
	_stop_fill()
	_appear()
	bar.max_value = boss.hp.get_max_hp()
	bar.value = 0.0
	_damage_bar.value = 0.0
	if is_instance_valid(stagger_bar):
		stagger_bar.value = 0.0
	_fill_tween = create_tween()
	_fill_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_fill_tween.tween_property(bar, "value", boss.hp.current_hp, seconds)
	_fill_tween.parallel().tween_property(_damage_bar, "value", boss.hp.current_hp, seconds)


func _stop_fill() -> void:
	if _fill_tween != null and _fill_tween.is_valid():
		_fill_tween.kill()
	_fill_tween = null


func _on_fight_started() -> void:
	_stop_fill()
	bar.max_value = boss.hp.get_max_hp()
	bar.value = boss.hp.current_hp
	_damage_bar.max_value = bar.max_value
	_damage_bar.value = bar.value
	_appear()
	if is_instance_valid(boss):
		_update_stagger(
			boss.stagger_amount, boss.get_stagger_threshold(), boss.get_stagger_immunity_remaining()
		)


## Slides the HUD in from above the first time it shows during a fight.
func _appear() -> void:
	if visible:
		return
	visible = true
	if _appear_tween != null and _appear_tween.is_valid():
		_appear_tween.kill()
	_root.modulate.a = 0.0
	_root.position = _root_base - Vector2(0.0, APPEAR_DROP_PIXELS)
	_appear_tween = create_tween().set_parallel()
	_appear_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_appear_tween.tween_property(_root, "modulate:a", 1.0, APPEAR_SECONDS)
	_appear_tween.tween_property(_root, "position", _root_base, APPEAR_SECONDS)


## Hit flash, a soft pulse at low health and a throbbing stagger bar while stunned.
func _update_effects(delta: float) -> void:
	if not visible or not is_instance_valid(boss):
		return
	_clock_seconds += delta
	_hp_flash = maxf(0.0, _hp_flash - delta * FLASH_DECAY_PER_SECOND)
	_stagger_flash = maxf(0.0, _stagger_flash - delta * FLASH_DECAY_PER_SECOND)
	var hp_glow := _hp_flash
	if bar.value > 0.0 and bar.ratio <= LOW_HP_RATIO:
		var beat := 0.5 + 0.5 * sin(_clock_seconds * LOW_HP_PULSE_SPEED)
		hp_glow = maxf(hp_glow, beat * LOW_HP_PULSE_STRENGTH)
	_bar_ink.set_shader_parameter(FLASH_PARAM, hp_glow)
	var stun_glow := _stagger_flash
	if boss.is_staggered():
		var beat := 0.5 + 0.5 * sin(_clock_seconds * STUN_PULSE_SPEED)
		stun_glow = maxf(stun_glow, beat * STUN_PULSE_STRENGTH)
	_stagger_ink.set_shader_parameter(FLASH_PARAM, stun_glow)


func _shake() -> void:
	if _appear_tween != null and _appear_tween.is_running():
		return
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	_root.position = _root_base
	_shake_tween = create_tween()
	var step_seconds := SHAKE_SECONDS / (SHAKE_STEPS + 1)
	for step: int in SHAKE_STEPS:
		var power := SHAKE_PIXELS * (1.0 - float(step) / SHAKE_STEPS)
		var side := 1.0 if step % 2 == 0 else -1.0
		var offset := Vector2(side * power, power * 0.4)
		_shake_tween.tween_property(_root, "position", _root_base + offset, step_seconds)
	_shake_tween.tween_property(_root, "position", _root_base, step_seconds)


func _setup_stagger_bar() -> void:
	if not is_instance_valid(stagger_bar):
		return
	_stagger_fill = stagger_bar.get_theme_stylebox("fill").duplicate() as StyleBoxTexture
	_stagger_fill.modulate_color = stagger_color
	stagger_bar.add_theme_stylebox_override("fill", _stagger_fill)
	stagger_bar.max_value = boss.get_stagger_threshold()
	stagger_bar.value = 0.0


func _setup_debug_button() -> void:
	if not is_instance_valid(debug_phase2_button):
		return
	var can_show := (
		DEVELOPMENT_TOOLS.available()
		and show_debug_controls
		and boss.boss_data != null
		and boss.boss_data.phases.size() > 1
	)
	debug_phase2_button.visible = can_show
	if not can_show:
		return
	_refresh_debug_button()
	if not debug_phase2_button.pressed.is_connected(_on_debug_phase2_pressed):
		debug_phase2_button.pressed.connect(_on_debug_phase2_pressed)


func _on_debug_phase2_pressed() -> void:
	if is_instance_valid(boss):
		boss.debug_trigger_phase(boss.phase_index + 1)
	_refresh_debug_button()


func _setup_debug_stagger_button() -> void:
	if not is_instance_valid(debug_stagger_button):
		return
	debug_stagger_button.visible = DEVELOPMENT_TOOLS.available() and show_debug_controls
	if (
		debug_stagger_button.visible
		and not debug_stagger_button.pressed.is_connected(_on_debug_stagger_pressed)
	):
		debug_stagger_button.pressed.connect(_on_debug_stagger_pressed)


func _on_debug_stagger_pressed() -> void:
	if is_instance_valid(boss):
		boss.debug_trigger_stagger()


func _setup_debug_defeat_button() -> void:
	if not is_instance_valid(debug_defeat_button):
		return
	debug_defeat_button.visible = DEVELOPMENT_TOOLS.available() and show_debug_controls
	if debug_defeat_button.visible:
		debug_defeat_button.pressed.connect(_on_debug_defeat_pressed)


func _on_debug_defeat_pressed() -> void:
	if is_instance_valid(boss):
		boss.debug_defeat()


func _setup_debug_label() -> void:
	if is_instance_valid(debug_stagger_label):
		debug_stagger_label.visible = DEVELOPMENT_TOOLS.available() and show_debug_controls


func _setup_seraphina_tail_debug() -> void:
	if not DEVELOPMENT_TOOLS.available() or not show_debug_controls or not boss is SeraphinaBoss:
		return
	var bridge := (boss as SeraphinaBoss).get_visual_bridge()
	if not is_instance_valid(bridge):
		return
	var tail_debug := bridge.get_tail_debug_view()
	if not is_instance_valid(tail_debug):
		return
	var button := Button.new()
	button.name = "DebugTailBonesButton"
	button.text = "DEBUG_SERAPHINA_BONES"
	button.toggle_mode = true
	button.button_pressed = tail_debug.visible
	button.toggled.connect(func(enabled: bool) -> void: tail_debug.visible = enabled)
	tail_debug.visibility_changed.connect(
		func() -> void: button.set_pressed_no_signal(tail_debug.visible)
	)
	_debug.add_child(button)
	DEVELOPMENT_TOOLS.mount(self, "Boss", button, func() -> bool: return visible)


func _setup_seraphina_skill_debug() -> void:
	if not DEVELOPMENT_TOOLS.available() or not show_debug_controls or not boss is SeraphinaBoss:
		return
	var script := load(SERAPHINA_SKILL_TOOLS) as Script
	if script == null:
		return
	var controls := script.new() as Control
	_debug.add_child(controls)
	controls.call(&"setup", boss)
	DEVELOPMENT_TOOLS.mount(self, "Boss", controls, func() -> bool: return visible)


func _refresh_debug_button() -> void:
	if not is_instance_valid(debug_phase2_button) or not is_instance_valid(boss):
		return
	var is_last := boss.phase_index >= boss.boss_data.phases.size() - 1
	debug_phase2_button.disabled = is_last
	debug_phase2_button.text = (
		"Phase %d Active" % (boss.phase_index + 1)
		if is_last
		else "Debug: Phase %d" % (boss.phase_index + 2)
	)


func _update_hp(current: float, maximum: float) -> void:
	_stop_fill()
	if _damage_tween != null and _damage_tween.is_valid():
		_damage_tween.kill()
	if current < bar.value:
		_hp_flash = 1.0
		_shake()
	bar.max_value = maximum
	bar.value = current
	_damage_bar.max_value = maximum
	if current >= _damage_bar.value:
		_damage_bar.value = current
		return
	_damage_tween = create_tween()
	_damage_tween.tween_interval(DAMAGE_DELAY_SECONDS)
	_damage_tween.tween_property(_damage_bar, "value", current, DAMAGE_DRAIN_SECONDS)


func _update_stagger(current: float, threshold: float, immunity: float) -> void:
	if not is_instance_valid(stagger_bar):
		return
	stagger_bar.max_value = maxf(1.0, threshold)
	if is_instance_valid(boss) and boss.is_staggered():
		var stun_total := maxf(0.1, boss.boss_data.stagger_duration_seconds)
		stagger_bar.value = (
			threshold * clampf(boss.get_stagger_active_remaining() / stun_total, 0.0, 1.0)
		)
		_set_stagger_fill_color(stagger_break_color)
	elif immunity > 0.0 and is_instance_valid(boss) and boss.boss_data != null:
		var imm_total := maxf(0.1, boss.boss_data.stagger_immunity_duration_seconds)
		stagger_bar.value = threshold * clampf(immunity / imm_total, 0.0, 1.0)
		_set_stagger_fill_color(stagger_immune_color)
	else:
		stagger_bar.value = clampf(current, 0.0, threshold)
		_set_stagger_fill_color(stagger_color)


func _on_stagger_broken(_duration_seconds: float) -> void:
	_stagger_flash = 1.0
	_shake()
	if is_instance_valid(boss):
		_update_stagger(
			boss.stagger_amount, boss.get_stagger_threshold(), boss.get_stagger_immunity_remaining()
		)


func _update_phase(index: int) -> void:
	var final := index > 0 and index == boss.boss_data.phases.size() - 1
	_set_color(final_phase_color if final else normal_color)
	_refresh_debug_button()


func _set_color(color: Color) -> void:
	var fill := bar.get_theme_stylebox("fill").duplicate() as StyleBoxTexture
	fill.modulate_color = color
	bar.add_theme_stylebox_override("fill", fill)


func _set_stagger_fill_color(color: Color) -> void:
	if _stagger_fill != null:
		_stagger_fill.modulate_color = color
