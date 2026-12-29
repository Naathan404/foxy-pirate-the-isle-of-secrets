class_name MistySunbeam
extends Node3D
## A broad ray of sun through the canopy, falling from beyond the top of the screen. It drifts
## slowly round its start point. A ring marks where it lands: while Foxy stands inside she heals
## `heal_hp` every `heal_seconds`. After `heals_per_rest` heals the light goes out, and it stays
## out until Foxy rests at a campfire. It shows no words: the ring and its dial say it all.

const PULSE_SECONDS := 0.5
const PULSE_SCALE := 1.18
const FADE_SECONDS := 1.2
const SUN_COLOR := Color(1.0, 0.86, 0.45)

@export_range(0.0, 6.0, 0.1, "suffix:m") var drift_meters: float = 1.0
@export_range(5.0, 120.0, 1.0, "suffix:s") var drift_seconds: float = 40.0
@export_range(0.5, 4.0, 0.1, "suffix:m") var heal_radius: float = 3.0
@export_range(0.5, 30.0, 0.5, "suffix:s") var heal_seconds: float = 2.0
@export_range(0.5, 4.0, 0.5) var heal_hp: float = 1.0
@export_range(1, 10) var heals_per_rest: int = 2

var _home := Vector3.ZERO
var _time := 0.0
var _standing := 0.0
var _is_foxy_lit := false
var _heals_left := 0
var _built_cycle := 0

@onready var _cue := $Cue as GimmickCue
@onready var _visual := $Visual as Sprite3D
@onready var _pool := $Pool as Sprite3D
@onready var _states: RoomStateRegistry = get_node("/root/GameManager").room_states


func _ready() -> void:
	_home = position
	_time = randf() * drift_seconds
	_built_cycle = _states.cycle
	_heals_left = heals_per_rest
	while _heals_left > 0 and _states.is_cleared(owner.scene_file_path, _get_heal_key()):
		_heals_left -= 1
	if _heals_left == 0:
		_cue.finish()
		hide()
		set_physics_process(false)


func _physics_process(delta: float) -> void:
	_time += delta
	var angle := TAU * _time / drift_seconds
	position = _home + Vector3(cos(angle), 0.0, sin(angle) * 0.6) * drift_meters
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null or not is_on(player.global_position):
		if _is_foxy_lit:
			_is_foxy_lit = false
			_standing = 0.0
			_cue.reset()
		return
	_is_foxy_lit = true
	var health: Variant = player.get("hp")
	if health == null or not health.call("is_alive"):
		return
	if health.call("get_current_hp") >= health.call("get_max_hp"):
		_standing = 0.0
		_cue.block("")
		return
	_standing += delta
	_cue.dial(_standing / heal_seconds, SUN_COLOR)
	if _standing >= heal_seconds:
		_standing = 0.0
		health.call("heal", heal_hp)
		_use_heal()


func is_on(point: Vector3) -> bool:
	var offset := point - global_position
	return Vector2(offset.x, offset.z).length() <= heal_radius


func _get_heal_key() -> String:
	return "%s#%d" % [owner.get_path_to(self), _heals_left]


func _use_heal() -> void:
	_states.mark_cleared(owner.scene_file_path, _get_heal_key(), _built_cycle)
	_heals_left -= 1
	if _heals_left == 0:
		_go_out()
		return
	var pulse := create_tween()
	pulse.tween_property(_pool, "scale", Vector3.ONE * PULSE_SCALE, PULSE_SECONDS * 0.5)
	pulse.tween_property(_pool, "scale", Vector3.ONE, PULSE_SECONDS * 0.5)


func _go_out() -> void:
	set_physics_process(false)
	_cue.finish()
	var fade := create_tween().set_parallel()
	fade.tween_property(_visual, "modulate:a", 0.0, FADE_SECONDS)
	fade.tween_property(_pool, "modulate:a", 0.0, FADE_SECONDS)
	fade.chain().tween_callback(_visual.hide)
