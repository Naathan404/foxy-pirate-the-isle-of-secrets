extends Node3D
## A quiet ember bed that blazes up as soon as Foxy sits down at it, flares once more when a rest
## is chosen, and slowly settles back to coals after Foxy leaves. One flicker value drives the
## light, flames, halo and ground glow, so the whole camp pulses with the same fire.

const EMBER_IDLE_RATIO := 0.06
const SMOKE_IDLE_RATIO := 0.15
const SMOKE_BURNING_RATIO := 0.8
const FLAME_VISIBILITY_THRESHOLD := 0.005
const WARMUP_KEY := "campfire_blaze"
const INTENSITY_PARAMETER := &"intensity"
const FLICKER_PARAMETER := &"flicker"
const CRACKLE_NEAR_METERS := 3.0
const CRACKLE_FAR_METERS := 12.0
const EMBER_CRACKLE_GAIN := 0.24
const FLAME_CRACKLE_GAIN := 0.72

@export var rest_point: CampfireRestPoint
@export_range(0.1, 2.0, 0.05, "suffix:s") var ignition_seconds := 0.65
## How long the fire keeps burning after Foxy leaves it.
@export_range(0.0, 20.0, 0.5, "suffix:s") var burn_seconds := 5.0
@export_range(0.5, 8.0, 0.1, "suffix:s") var settle_seconds := 3.0
@export_group("Light")
@export var ember_light_energy := 0.12
@export var flame_light_energy := 8.0
@export_range(1.0, 20.0, 0.1, "suffix:m") var ember_light_range_meters := 5.5
@export_range(1.0, 20.0, 0.1, "suffix:m") var flame_light_range_meters := 13.0
@export var dim_light_color := Color(1.0, 0.4, 0.12)
@export var bright_light_color := Color(1.0, 0.6, 0.27)
@export_group("Flicker")
## Uneven swell of the light; 0.4 swings it by up to 40%.
@export_range(0.0, 0.6, 0.01) var flicker_strength := 0.42
## Kept slow enough to read as firelight, never as a strobe.
@export_range(0.1, 6.0, 0.1) var flicker_speed := 2.4
@export_group("Flare")
## Extra brightness at the moment the fire catches or a rest is chosen.
@export_range(0.0, 2.0, 0.05) var flare_strength := 0.7
@export_range(0.1, 3.0, 0.05, "suffix:s") var flare_seconds := 0.9

var _intensity := 0.0
var _burn_remaining := 0.0
var _elapsed := 0.0
var _ignition: Tween
var _is_tended := false
var _flare := 0.0
var _flicker_noise := FastNoiseLite.new()

@onready var _flame: MeshInstance3D = $Flame
@onready var _warmth: MeshInstance3D = $Warmth
@onready var _halo: MeshInstance3D = $Halo
@onready var _light: OmniLight3D = $Light
@onready var _embers: GPUParticles3D = $Embers
@onready var _sparks: GPUParticles3D = $Sparks
@onready var _smoke: GPUParticles3D = $Smoke
@onready var _crackle: AudioStreamPlayer3D = $Crackle
@onready var _kindling: AudioStreamPlayer3D = $Kindling
@onready var _game := get_node("/root/GameManager")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for glow: MeshInstance3D in [_flame, _warmth, _halo]:
		glow.material_override = glow.material_override.duplicate()
	# Neighbouring fires must not pulse in step.
	_flicker_noise.seed = randi()
	_flicker_noise.frequency = 1.0
	rest_point.fire_tended.connect(_on_fire_tended)
	rest_point.fire_left.connect(_on_fire_left)
	rest_point.rest_started.connect(_on_rest_started)
	visibility_changed.connect(_update_crackle)


func _process(delta: float) -> void:
	_elapsed += delta
	_flare = move_toward(_flare, 0.0, delta * flare_strength / flare_seconds)
	if not _is_tended:
		if _burn_remaining > 0.0:
			_burn_remaining = maxf(0.0, _burn_remaining - delta)
		else:
			_intensity = move_toward(_intensity, 0.0, delta / settle_seconds)
	var waver := _flicker_noise.get_noise_1d(_elapsed * flicker_speed)
	var flicker := 1.0 + waver * flicker_strength + _flare
	for glow: MeshInstance3D in [_flame, _warmth, _halo]:
		var glow_material := glow.material_override as ShaderMaterial
		glow_material.set_shader_parameter(INTENSITY_PARAMETER, _intensity)
		glow_material.set_shader_parameter(FLICKER_PARAMETER, flicker)
	_light.light_energy = lerpf(ember_light_energy, flame_light_energy, _intensity) * flicker
	_light.omni_range = lerpf(ember_light_range_meters, flame_light_range_meters, _intensity)
	_light.light_color = dim_light_color.lerp(bright_light_color, inverse_lerp(-1.0, 1.0, waver))
	_embers.amount_ratio = lerpf(EMBER_IDLE_RATIO, 1.0, _intensity)
	_smoke.amount_ratio = lerpf(SMOKE_IDLE_RATIO, SMOKE_BURNING_RATIO, _intensity)
	_flame.visible = _intensity > FLAME_VISIBILITY_THRESHOLD
	_halo.visible = _flame.visible
	_update_crackle()


func get_warmup_key() -> String:
	return WARMUP_KEY


## The blaze first shows in the middle of play, so the loading screen draws it ahead of time.
func get_warmup_visuals() -> Array[Node]:
	var visuals: Array[Node] = []
	for source: Node3D in [_flame, _halo, _sparks]:
		var copy := source.duplicate() as Node3D
		copy.visible = true
		visuals.append(copy)
	var sparks := visuals.back() as GPUParticles3D
	sparks.one_shot = false
	sparks.emitting = true
	return visuals


func _on_fire_tended(_player: Player) -> void:
	_is_tended = true
	_flare_up()
	if _ignition != null and _ignition.is_valid():
		_ignition.kill()
	_ignition = create_tween().set_ignore_time_scale(true)
	_ignition.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_ignition.tween_property(self, "_intensity", 1.0, ignition_seconds)


func _on_fire_left() -> void:
	_is_tended = false
	_burn_remaining = burn_seconds


func _on_rest_started(_player: Player) -> void:
	_flare_up()


func _flare_up() -> void:
	_flare = flare_strength
	if is_visible_in_tree():
		_kindling.play()
		_sparks.restart()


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
