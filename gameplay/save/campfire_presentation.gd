extends Node3D
## A quiet ember bed blooms during rest, then slowly settles back to coals.

const EMBER_IDLE_RATIO := 0.06
const SMOKE_IDLE_RATIO := 0.15
const SMOKE_BURNING_RATIO := 0.8
const FLAME_VISIBILITY_THRESHOLD := 0.005
const FLICKER_PRIMARY_SPEED := 4.7
const FLICKER_SECONDARY_SPEED := 7.3
const FLICKER_PRIMARY_STRENGTH := 0.08
const FLICKER_SECONDARY_STRENGTH := 0.04
const CRACKLE_NEAR_METERS := 3.0
const CRACKLE_FAR_METERS := 12.0
const EMBER_CRACKLE_GAIN := 0.24
const FLAME_CRACKLE_GAIN := 0.72

@export var rest_point: CampfireRestPoint
@export_range(0.1, 2.0, 0.05, "suffix:s") var ignition_seconds := 0.65
@export_range(1.0, 20.0, 0.5, "suffix:s") var burn_seconds := 7.0
@export_range(0.5, 8.0, 0.1, "suffix:s") var settle_seconds := 3.0
@export var ember_light_energy := 0.12
@export var flame_light_energy := 2.6

var _intensity := 0.0
var _burn_remaining := 0.0
var _elapsed := 0.0
var _ignition: Tween

@onready var _flame: MeshInstance3D = $Flame
@onready var _warmth: MeshInstance3D = $Warmth
@onready var _light: OmniLight3D = $Light
@onready var _embers: GPUParticles3D = $Embers
@onready var _smoke: GPUParticles3D = $Smoke
@onready var _crackle: AudioStreamPlayer3D = $Crackle
@onready var _kindling: AudioStreamPlayer3D = $Kindling
@onready var _game := get_node("/root/GameManager")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_flame.material_override = _flame.material_override.duplicate()
	_warmth.material_override = _warmth.material_override.duplicate()
	rest_point.rest_started.connect(_on_rest_started)
	visibility_changed.connect(_update_crackle)


func _process(delta: float) -> void:
	_elapsed += delta
	if _burn_remaining > 0.0:
		_burn_remaining = maxf(0.0, _burn_remaining - delta)
	elif _ignition == null or not _ignition.is_running():
		_intensity = move_toward(_intensity, 0.0, delta / settle_seconds)
	(_flame.material_override as ShaderMaterial).set_shader_parameter("intensity", _intensity)
	(_warmth.material_override as ShaderMaterial).set_shader_parameter("intensity", _intensity)
	var flicker := (
		1.0
		+ sin(_elapsed * FLICKER_PRIMARY_SPEED) * FLICKER_PRIMARY_STRENGTH
		+ sin(_elapsed * FLICKER_SECONDARY_SPEED) * FLICKER_SECONDARY_STRENGTH
	)
	_light.light_energy = lerpf(ember_light_energy, flame_light_energy, _intensity) * flicker
	_embers.amount_ratio = lerpf(EMBER_IDLE_RATIO, 1.0, _intensity)
	_smoke.amount_ratio = lerpf(SMOKE_IDLE_RATIO, SMOKE_BURNING_RATIO, _intensity)
	_flame.visible = _intensity > FLAME_VISIBILITY_THRESHOLD
	_update_crackle()


func _on_rest_started(_player: Player) -> void:
	if is_visible_in_tree():
		_kindling.play()
	if _ignition != null and _ignition.is_valid():
		_ignition.kill()
	_burn_remaining = burn_seconds
	_ignition = create_tween().set_ignore_time_scale(true)
	_ignition.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_ignition.tween_property(self, "_intensity", 1.0, ignition_seconds)


func _update_crackle() -> void:
	var player: Player = _game.player
	if not is_visible_in_tree() or not is_instance_valid(player):
		_crackle.stop()
		_kindling.stop()
		return
	var distance := global_position.distance_to(player.global_position)
	var proximity := 1.0 - smoothstep(CRACKLE_NEAR_METERS, CRACKLE_FAR_METERS, distance)
	if is_zero_approx(proximity):
		if _crackle.playing:
			_crackle.stop()
		return
	_crackle.volume_linear = proximity * lerpf(EMBER_CRACKLE_GAIN, FLAME_CRACKLE_GAIN, _intensity)
	if not _crackle.playing:
		_crackle.play()
