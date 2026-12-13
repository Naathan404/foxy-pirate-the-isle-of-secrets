class_name CombatSpeedLines
extends CanvasLayer
## Manga-style speed lines at the edges of the screen for heavy moments: a
## finisher, an elite going down. Player-owned and driven like
## CombatScreenFlash. Runs in real time, so hitstop and slow motion do not stretch it.

enum Cue { HEAVY_HIT, ELITE_DEFEAT }

const NO_CUE := -1
const STRENGTH_KEY := "strength"
const SECONDS_KEY := "seconds"
const CUE_STYLES := {
	Cue.HEAVY_HIT: {STRENGTH_KEY: 0.55, SECONDS_KEY: 0.18},
	Cue.ELITE_DEFEAT: {STRENGTH_KEY: 1.0, SECONDS_KEY: 0.45},
}

## Set to zero to switch the lines off.
@export_range(0.0, 1.0, 0.05) var intensity_scale: float = 1.0
@export var player: Player
@export var weapons: WeaponController
## Hits wait this long after the last line burst so fast combos do not flicker the screen.
@export_range(0.0, 2.0, 0.05, "suffix:s") var hit_minimum_interval_seconds: float = 0.3

var _last_hit_msec: int = -1000000
var _fade: Tween

@onready var _lines: ColorRect = $Lines
@onready var _material := _lines.material as ShaderMaterial


func _ready() -> void:
	set_process(false)
	_material.set_shader_parameter(&"amount", 0.0)
	_update_aspect()
	get_viewport().size_changed.connect(_update_aspect)
	if not is_instance_valid(player) or not is_instance_valid(weapons):
		push_warning("CombatSpeedLines requires player and weapon controller")
		return
	weapons.damage_dealt.connect(_on_damage_dealt)


func _process(_delta: float) -> void:
	_material.set_shader_parameter(&"phase", Time.get_ticks_msec() / 1000.0)


func _on_damage_dealt(damage: DamageContext, target: Node, applied_hp: float) -> void:
	if (
		player.dead
		or damage == null
		or damage.source != player
		or applied_hp <= 0.0
		or not is_instance_valid(target)
		or not (target is EnemyBase or target is BossBase)
	):
		return
	var cue := _pick_cue(damage, target)
	if cue == NO_CUE:
		return
	var now := Time.get_ticks_msec()
	if cue != Cue.ELITE_DEFEAT and now - _last_hit_msec < hit_minimum_interval_seconds * 1000.0:
		return
	_last_hit_msec = now
	_play(cue)


func _pick_cue(damage: DamageContext, target: Node) -> int:
	if damage.target_defeated and _is_major_enemy(target):
		return Cue.ELITE_DEFEAT
	if damage.emphasize_popup:
		return Cue.HEAVY_HIT
	return NO_CUE


func _is_major_enemy(target: Node) -> bool:
	return target.is_in_group("boss") or target.is_in_group("elite_enemy") or target is EliteBarrel


func _play(cue: Cue) -> void:
	var style: Dictionary = CUE_STYLES[cue]
	var strength := float(style[STRENGTH_KEY]) * intensity_scale
	if strength <= 0.0:
		return
	# A stronger burst may replace a fading one, a weaker one never cuts a stronger one short.
	if _lines.visible and strength < float(_material.get_shader_parameter(&"amount")):
		return
	if _fade != null and _fade.is_valid():
		_fade.kill()
	_material.set_shader_parameter(&"amount", strength)
	_lines.show()
	set_process(true)
	_fade = create_tween().set_ignore_time_scale(true)
	_fade.tween_method(_set_amount, strength, 0.0, float(style[SECONDS_KEY]))
	_fade.tween_callback(_finish)


func _set_amount(value: float) -> void:
	_material.set_shader_parameter(&"amount", value)


func _finish() -> void:
	_lines.hide()
	set_process(false)


func _update_aspect() -> void:
	var screen := get_viewport().get_visible_rect().size
	if screen.y > 0.0:
		_material.set_shader_parameter(&"aspect", screen.x / screen.y)
