class_name CrabEgg
extends Node3D

signal hatched(crab: Crab)

const EGG_VOLUME_DB := -16.0
const LAY := preload("res://assets/audio/enemies/egg_lay.wav")
const CRACK := preload("res://assets/audio/enemies/egg_crack.wav")
const HATCH := preload("res://assets/audio/enemies/egg_hatch.wav")
const LAND := preload("res://assets/audio/world/wood_hit.wav")
const SMOKE_SCENE := preload("res://world/objects/destructible_smoke.tscn")
const TRAIL_COLOR := Color(1.0, 0.43, 0.16, 0.9)
const TRAIL_WIDTH_METERS := 0.18
const LANDING_RADIUS_METERS := 0.95
const FLIGHT_SWAY_METERS := 0.45
const EGG_GROUND_HEIGHT_METERS := 0.5
const LANDING_SQUASH_SECONDS := 0.1
const LANDING_RECOVERY_SECONDS := 0.18

const CRAB_PATH := "res://gameplay/enemies/crab/crab.tscn"

@export_range(0.0, 30.0, 0.1, "suffix:s") var hatch_delay: float = 2.0
@export_range(0.0, 10.0, 0.1, "suffix:s") var warning_duration: float = 0.7
@export_range(0.0, 1.0, 0.01, "suffix:m") var shake_distance: float = 0.08
@export_range(0.0, 50.0, 0.5, "suffix:Hz") var shake_frequency: float = 15.0

@export_range(0.0, 2.0, 0.01, "suffix:s") var launch_delay_seconds: float = 0.0

var source_crab: Crab
var _source_assigned: bool = false
var _marker: MeshInstance3D
var _trail: LootTrail
var _trail_lease: int = 0
var _cracked := false
var _launched: bool = false
var _rest_scale: Vector3
var _landing_tween: Tween
var _spin_side: float = 1.0

var _start: Vector3
var _ground: Vector3
var _duration: float = 0.8
var _arc_height: float = 2.0
var _elapsed: float = 0.0
var _hatched: bool = false
var _landed: bool = false
var _incubation_elapsed: float = 0.0
var _hp: float = 1.0

@onready var shadow: MeshInstance3D = $Shadow
@onready var sprite: Sprite3D = $Sprite3D
@onready var body: StaticBody3D = $Body
@onready var hurtbox: HurtBox = $HurtBox
@onready var _sprite_origin: Vector3 = sprite.position


func setup(start: Vector3, ground: Vector3, duration: float, arc_height: float) -> void:
	_start = start
	_ground = ground
	_duration = maxf(0.1, duration)
	_arc_height = maxf(0.0, arc_height)


func _ready() -> void:
	add_to_group(TimeDilation.GROUP)
	global_position = _start
	hurtbox.actor = self
	hurtbox.team = CombatTeams.ENEMY
	hurtbox.enabled = false
	hurtbox.collision_layer = 0
	shadow.top_level = true
	shadow.global_position = _ground + Vector3.UP * 0.025
	_rest_scale = sprite.scale
	_source_assigned = is_instance_valid(source_crab)
	_spin_side = -1.0 if _ground.x < _start.x else 1.0
	body.collision_layer = 0
	sprite.hide()
	shadow.hide()
	_marker = CrabBroodVfx.create_marker(get_parent(), _ground, LANDING_RADIUS_METERS)


func _exit_tree() -> void:
	_finish_trail()
	if is_instance_valid(_marker):
		_marker.queue_free()


func _launch() -> void:
	if _source_assigned and (not is_instance_valid(source_crab) or source_crab.dead):
		queue_free()
		return
	_launched = true
	_play_egg(LAY)
	sprite.show()
	shadow.show()
	var pool := LootTrailPool.for_scene(self)
	if pool != null:
		_trail = pool.acquire(sprite, TRAIL_COLOR, TRAIL_WIDTH_METERS)
		if _trail != null:
			_trail_lease = _trail.get_lease()
	CrabBroodVfx.burst(get_parent(), _start, 0.6)


func _finish_trail() -> void:
	if is_instance_valid(_trail):
		_trail.finish(_trail_lease)
	_trail = null


func _physics_process(delta: float) -> void:
	if _hatched:
		return
	if not _launched:
		launch_delay_seconds -= maxf(0.0, delta)
		if launch_delay_seconds <= 0.0:
			_launch()
		return
	if _landed:
		_incubation_elapsed += maxf(0.0, delta)
		var delay := maxf(0.0, hatch_delay)
		var warning := clampf(warning_duration, 0.0, delay)
		var progress := clampf(_incubation_elapsed / maxf(0.01, delay), 0.0, 1.0)
		(_marker.material_override as ShaderMaterial).set_shader_parameter("progress", progress)
		if warning > 0.0 and _incubation_elapsed >= delay - warning:
			if not _cracked:
				_cracked = true
				_play_egg(CRACK)
			var warning_progress := clampf(
				(_incubation_elapsed - delay + warning) / warning, 0.0, 1.0
			)
			var pulse := 0.5 + 0.5 * sin(_incubation_elapsed * shake_frequency * TAU)
			sprite.modulate = Color.WHITE.lerp(Color(1.0, 0.5, 0.22), pulse * warning_progress)
			sprite.scale = _rest_scale * (1.0 + 0.14 * pulse * warning_progress)
			sprite.position.x = (
				_sprite_origin.x + sin(_incubation_elapsed * shake_frequency * TAU) * shake_distance
			)
		if _incubation_elapsed >= delay:
			_hatch()
		return
	_elapsed = minf(_duration, _elapsed + maxf(0.0, delta))
	var t := _elapsed / _duration
	var destination := _ground + Vector3.UP * EGG_GROUND_HEIGHT_METERS
	var path := destination - _start
	var sideways := Vector3(path.z, 0.0, -path.x).normalized()
	var arc := sin(PI * t)
	global_position = _start.lerp(destination, t) + Vector3.UP * arc * _arc_height
	global_position += sideways * sin(t * TAU) * arc * FLIGHT_SWAY_METERS
	sprite.rotation.z = sin(t * TAU) * 0.5 * _spin_side
	sprite.scale = _rest_scale * (1.0 + 0.12 * arc)
	(_marker.material_override as ShaderMaterial).set_shader_parameter("progress", t)
	var height := maxf(0.0, global_position.y - _ground.y)
	var shadow_size := clampf(1.0 - height * 0.12, 0.45, 1.0)
	shadow.scale = Vector3(0.8, 0.02, 0.45) * shadow_size
	if t >= 1.0:
		_landed = true
		_play_egg(LAND)
		_finish_trail()
		sprite.rotation.z = 0.0
		CrabBroodVfx.burst(get_parent(), _ground, 0.8)
		_landing_tween = create_tween()
		_landing_tween.tween_property(
			sprite, "scale", _rest_scale * Vector3(1.25, 0.75, 1.0), LANDING_SQUASH_SECONDS
		)
		(
			_landing_tween
			. tween_property(sprite, "scale", _rest_scale, LANDING_RECOVERY_SECONDS)
			. set_trans(Tween.TRANS_BACK)
			. set_ease(Tween.EASE_OUT)
		)
		body.collision_layer = CombatLayers.ENEMY_BODY
		hurtbox.enabled = true
		hurtbox.collision_layer = CombatLayers.ENEMY_HURTBOX
		if hatch_delay <= 0.0:
			_hatch()


func receive_damage(damage: DamageContext) -> float:
	if (
		not _landed
		or _hatched
		or damage == null
		or damage.source_team != CombatTeams.PLAYER
		or damage.amount_hp <= 0.0
	):
		return 0.0
	var applied := minf(_hp, damage.amount_hp)
	_hp -= applied
	if _hp <= 0.0:
		_hatched = true
		hurtbox.enabled = false
		_play_egg(CRACK)
		CrabBroodVfx.burst(get_parent(), _ground, 1.1)
		_spawn_smoke(global_position)
		queue_free()
	return applied


func _hatch() -> void:
	if _hatched:
		return
	_hatched = true
	var parent := get_parent()
	if not is_instance_valid(parent) or parent.is_queued_for_deletion():
		queue_free()
		return
	if _landing_is_clear():
		var crab_scene := load(CRAB_PATH) as PackedScene
		if crab_scene != null:
			var crab := crab_scene.instantiate() as Crab
			crab.position = (parent as Node3D).to_local(_ground) if parent is Node3D else _ground
			parent.add_child(crab)
			crab.global_position = _ground
			if is_instance_valid(source_crab) and source_crab.has_target():
				crab.set_target(source_crab.target)
			crab.home_position = _ground
			_play_egg(HATCH)
			hatched.emit(crab)
		CrabBroodVfx.burst(parent, _ground, 1.4)
		_spawn_smoke(_ground + Vector3.UP * 0.2)
	queue_free()


func _play_egg(stream: AudioStream) -> void:
	get_node("/root/AudioManager").play_sfx_3d(
		stream, global_position, EGG_VOLUME_DB, randf_range(0.9, 1.12)
	)


func _spawn_smoke(position: Vector3) -> void:
	var parent := get_parent()
	if not is_instance_valid(parent) or parent.is_queued_for_deletion():
		return
	var smoke := SMOKE_SCENE.instantiate() as GPUParticles3D
	parent.add_child(smoke)
	smoke.global_position = position
	smoke.restart()
	smoke.emitting = true


func _landing_is_clear() -> bool:
	var space := get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(
		_ground + Vector3.UP * 0.5, _ground - Vector3.UP * 0.5, CombatLayers.WORLD
	)
	if space.intersect_ray(ray).is_empty():
		return false
	var shape := CylinderShape3D.new()
	shape.radius = 0.85
	shape.height = 1.7
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, _ground + Vector3.UP * 0.9)
	query.collision_mask = CombatLayers.WORLD | CombatLayers.ENEMY_BODY | CombatLayers.PLAYER_BODY
	query.exclude = [body.get_rid()]
	return space.intersect_shape(query, 1).is_empty()
