class_name SwampFloraPlant
extends DestructibleProp
## Base interactive swamp flora triggered immediately on hit without inventory hoarding.

signal activated(trigger_player: Player)
signal respawned

const BURST_LIFETIME_SECONDS: float = 0.72
const BURST_SPREAD_DEGREES: float = 105.0
const DESTROY_COLLAPSE_SECONDS: float = 0.22
const DESTROY_PEAK_HOLD_SECONDS: float = 0.06
const DESTROY_POP_SCALE: float = 1.24
const DORMANT_SCALE_FACTOR: float = 0.28
const DORMANT_TINT: Color = Color(0.58, 0.62, 0.58, 0.55)
const HIT_SWAY_BOOST_MULTIPLIER: float = 2.1
const HIT_SWAY_RECOVER_SECONDS: float = 0.34
const IDLE_SWAY_AMPLITUDE_METERS: float = 0.024
const IDLE_SWAY_SPEED_HZ: float = 0.55
const PARTIAL_HIT_SPARK_COUNT: int = 8
const REBLOOM_DURATION_SECONDS: float = 0.35
const TOUCH_HEIGHT_TOLERANCE_METERS: float = 1.6

@export_group("Swamp Flora")
## Number of melee hits required to fell and trigger this swamp plant.
@export_range(1, 10, 1) var hits_required: int = 3
## Seconds before regrowing after activation (0 or less breaks once without regrowing).
@export_range(0.0, 120.0, 0.5, "suffix:s") var respawn_seconds: float = 18.0
## Optional direct player reference; auto-detects striker, GameManager, or group "player".
@export var player: Player
## Optional step-proximity trigger radius in meters (0 requires striking the plant).
@export_range(0.0, 4.0, 0.1, "suffix:m") var touch_trigger_radius_meters: float = 0.0
@export var burst_particle_color: Color = Color(0.7, 0.98, 0.9, 0.95)
@export_range(4, 48, 1) var burst_particle_count: int = 18

var _dormant: bool = false
var _respawn_remaining: float = 0.0
var _elapsed_seconds: float = 0.0
var _visual_base_position: Vector3 = Vector3.ZERO
var _sway_jolt_tween: Tween
var _collapse_tween: Tween

## Ring and card for new players; the ring also shows the hits given and the regrowth.
@onready var _cue := get_node_or_null("Cue") as GimmickCue


func _ready() -> void:
	add_to_group(GimmickHurtBox.GROUP)
	max_hp = float(maxi(hits_required, 1))
	super._ready()
	if is_instance_valid(visual_root):
		_visual_base_position = visual_root.position
	_set_idle_fx_active(true)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var step := maxf(delta, 0.0)
	if _dormant:
		_respawn_remaining = maxf(0.0, _respawn_remaining - step)
		if _cue != null:
			_cue.recover(1.0 - _respawn_remaining / respawn_seconds)
		if _respawn_remaining <= 0.0:
			_regrow()
		return
	if _destroyed:
		return
	_elapsed_seconds += step
	_update_idle_motion(step)
	if touch_trigger_radius_meters > 0.0:
		_check_touch_trigger()


func is_dormant() -> bool:
	return _dormant


func get_respawn_remaining() -> float:
	return _respawn_remaining


## Immediately triggers the plant's direct effect on `target_player` (used by touch triggers/tests).
func trigger_on_player(target_player: Player, damage: DamageContext = null) -> bool:
	if _dormant or _destroyed or not is_instance_valid(target_player) or target_player.dead:
		return false
	_destroyed = true
	_health.set_current_hp(0.0)
	_hurtbox.enabled = false
	_hurtbox.set_deferred("monitorable", false)
	_set_movement_collision_disabled(true)
	_spawn_smoke(destroy_smoke_amount)
	_spawn_fragments()
	_spawn_burst_particles()
	_play_hit_feedback()
	_trigger_flora_effect(target_player, damage)
	destroyed.emit()
	_finish_destroy()
	return true


func receive_damage(damage: DamageContext) -> float:
	if _dormant or _destroyed or damage == null or damage.source_team != CombatTeams.PLAYER:
		return 0.0
	# Normalize valid strikes to 1 hit so all weapons fell flora in `hits_required` hits.
	var hit_damage := DamageContext.new()
	hit_damage.source = damage.source
	hit_damage.target = damage.target
	hit_damage.source_team = damage.source_team
	hit_damage.direction = damage.direction
	hit_damage.tag = damage.tag
	hit_damage.amount_hp = 1.0
	hit_damage.base_amount_hp = 1.0
	var applied := super.receive_damage(hit_damage)
	if applied > 0.0 and not _destroyed and not _dormant:
		_play_partial_hit_sway(damage)
		if _cue != null:
			_cue.dial(1.0 - _health.get_current_hp() / _health.get_max_hp())
	return applied


func _on_broken(damage: DamageContext) -> void:
	_spawn_burst_particles()
	var target_player := _resolve_trigger_player(damage)
	if is_instance_valid(target_player) and not target_player.dead:
		_trigger_flora_effect(target_player, damage)


func _finish_destroy() -> void:
	if respawn_seconds <= 0.0:
		super._finish_destroy()
		return
	_enter_dormant()


func _apply_flora_effect(_target_player: Player, _damage: DamageContext) -> void:
	pass


func _set_idle_fx_active(_active: bool) -> void:
	pass


func _trigger_flora_effect(target_player: Player, damage: DamageContext) -> void:
	_apply_flora_effect(target_player, damage)
	if _cue != null:
		_cue.finish()
		_cue.count_use()
	activated.emit(target_player)


func _check_touch_trigger() -> void:
	var candidate := _resolve_trigger_player(null)
	if not is_instance_valid(candidate) or candidate.dead:
		return
	var offset := candidate.global_position - global_position
	if absf(offset.y) > TOUCH_HEIGHT_TOLERANCE_METERS:
		return
	if Vector2(offset.x, offset.z).length() <= touch_trigger_radius_meters:
		trigger_on_player(candidate)


func _update_idle_motion(_delta: float) -> void:
	if not is_instance_valid(visual_root):
		return
	if _wind_material != null:
		# Root stays grounded; wind shader handles horizontal foliage sway without vertical bobbing.
		visual_root.position = _visual_base_position
		return
	var sway_x := sin(_elapsed_seconds * IDLE_SWAY_SPEED_HZ * TAU) * IDLE_SWAY_AMPLITUDE_METERS
	visual_root.position = _visual_base_position + Vector3(sway_x, 0.0, 0.0)


func _play_partial_hit_sway(damage: DamageContext) -> void:
	_spawn_burst_particles(PARTIAL_HIT_SPARK_COUNT)
	if _sway_jolt_tween != null and _sway_jolt_tween.is_valid():
		_sway_jolt_tween.kill()
	var push_x := 0.055
	if damage != null and damage.direction.x < 0.0:
		push_x = -0.055
	if _wind_material != null:
		_wind_material.set_shader_parameter(
			"wind_amplitude", wind_amplitude * HIT_SWAY_BOOST_MULTIPLIER
		)
	_sway_jolt_tween = create_tween()
	if is_instance_valid(visual_root):
		visual_root.position.x = _visual_base_position.x + push_x
		(
			_sway_jolt_tween
			. tween_property(
				visual_root,
				"position:x",
				_visual_base_position.x - push_x * 0.45,
				HIT_SWAY_RECOVER_SECONDS * 0.45,
			)
			. set_trans(Tween.TRANS_SINE)
			. set_ease(Tween.EASE_OUT)
		)
		(
			_sway_jolt_tween
			. tween_property(
				visual_root, "position:x", _visual_base_position.x, HIT_SWAY_RECOVER_SECONDS * 0.55
			)
			. set_trans(Tween.TRANS_QUAD)
			. set_ease(Tween.EASE_OUT)
		)
	if _wind_material != null:
		(
			_sway_jolt_tween
			. parallel()
			. tween_property(
				_wind_material,
				"shader_parameter/wind_amplitude",
				wind_amplitude,
				HIT_SWAY_RECOVER_SECONDS,
			)
			. set_ease(Tween.EASE_OUT)
		)


func _enter_dormant() -> void:
	_dormant = true
	_respawn_remaining = respawn_seconds
	_set_idle_fx_active(false)
	if _sway_jolt_tween != null and _sway_jolt_tween.is_valid():
		_sway_jolt_tween.kill()
	if _collapse_tween != null and _collapse_tween.is_valid():
		_collapse_tween.kill()
	if _hit_tween != null and _hit_tween.is_valid():
		_hit_tween.kill()
	if not is_instance_valid(visual_root):
		return
	visual_root.position = _visual_base_position
	visual_root.scale = _visual_scale * DESTROY_POP_SCALE
	_collapse_tween = create_tween()
	_collapse_tween.tween_interval(DESTROY_PEAK_HOLD_SECONDS)
	(
		_collapse_tween
		. tween_property(
			visual_root, "scale", _visual_scale * DORMANT_SCALE_FACTOR, DESTROY_COLLAPSE_SECONDS
		)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_IN)
	)
	var sprite := visual_root as Sprite3D
	if sprite != null:
		_collapse_tween.parallel().tween_property(
			sprite, "modulate", DORMANT_TINT, DESTROY_COLLAPSE_SECONDS
		)
	_collapse_tween.tween_callback(_finalize_dormant_fx)


func _finalize_dormant_fx() -> void:
	if _wind_material != null:
		_wind_material.set_shader_parameter("wind_amplitude", wind_amplitude)
		_wind_material.set_shader_parameter("flash_strength", 0.0)
	_restore_flash_overlay()


func _regrow() -> void:
	_dormant = false
	_destroyed = false
	_respawn_remaining = 0.0
	if _collapse_tween != null and _collapse_tween.is_valid():
		_collapse_tween.kill()
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	if _wind_material != null:
		_wind_material.set_shader_parameter("wind_amplitude", wind_amplitude)
		_wind_material.set_shader_parameter("flash_strength", 0.0)
	_restore_flash_overlay()
	_health.set_current_hp(_health.get_max_hp())
	_hurtbox.enabled = true
	_hurtbox.set_deferred("monitorable", true)
	_set_movement_collision_disabled(false)
	if is_instance_valid(visual_root):
		visual_root.position = _visual_base_position
		var sprite := visual_root as Sprite3D
		if sprite != null:
			sprite.modulate = Color.WHITE
		visual_root.scale = _visual_scale * DORMANT_SCALE_FACTOR
		var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(visual_root, "scale", _visual_scale, REBLOOM_DURATION_SECONDS)
	_set_idle_fx_active(true)
	if _cue != null:
		_cue.reset()
	respawned.emit()


func _resolve_trigger_player(damage: DamageContext) -> Player:
	if damage != null and is_instance_valid(damage.source):
		var direct := damage.source as Player
		if is_instance_valid(direct):
			return direct
	if is_instance_valid(player):
		return player
	if is_inside_tree():
		var manager := get_node_or_null("/root/GameManager")
		if manager != null:
			var managed := manager.get("player") as Player
			if is_instance_valid(managed):
				return managed
		return get_tree().get_first_node_in_group("player") as Player
	return null


func _resolve_away_direction(target_player: Player, damage: DamageContext) -> Vector3:
	if is_instance_valid(target_player):
		var diff := target_player.global_position - global_position
		diff.y = 0.0
		if not diff.is_zero_approx():
			return diff.normalized()
	if damage != null:
		var strike := Vector3(damage.direction.x, 0.0, damage.direction.z)
		if not strike.is_zero_approx():
			return strike.normalized()
	if is_instance_valid(target_player):
		var back := Vector3(
			-target_player.last_facing_direction.x, 0.0, -target_player.last_facing_direction.z
		)
		if not back.is_zero_approx():
			return back.normalized()
	return Vector3.BACK


func _spawn_burst_particles(particle_count: int = -1) -> void:
	var count := burst_particle_count if particle_count < 0 else particle_count
	if not is_inside_tree() or get_parent() == null or count <= 0:
		return
	var particles := GPUParticles3D.new()
	particles.amount = count
	particles.lifetime = BURST_LIFETIME_SECONDS
	particles.one_shot = true
	particles.explosiveness = 0.92
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.35
	process.direction = Vector3(0.0, 0.85, 0.0)
	process.spread = BURST_SPREAD_DEGREES
	process.initial_velocity_min = 2.8
	process.initial_velocity_max = 5.8
	process.gravity = Vector3(0.0, -4.2, 0.0)
	process.scale_min = 0.7
	process.scale_max = 1.35

	var ramp_grad := Gradient.new()
	ramp_grad.offsets = PackedFloat32Array([0.0, 0.18, 0.72, 1.0])
	ramp_grad.colors = PackedColorArray(
		[
			Color(1.0, 1.0, 1.0, 0.98),
			Color(burst_particle_color.r, burst_particle_color.g, burst_particle_color.b, 0.96),
			Color(burst_particle_color.r, burst_particle_color.g, burst_particle_color.b, 0.72),
			Color(burst_particle_color.r, burst_particle_color.g, burst_particle_color.b, 0.0),
		]
	)
	var ramp := GradientTexture1D.new()
	ramp.gradient = ramp_grad
	process.color_ramp = ramp
	particles.process_material = process

	var quad := QuadMesh.new()
	quad.size = Vector2(0.28, 0.28)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.no_depth_test = true
	mat.render_priority = 8
	mat.albedo_texture = SwampFloraFeedback.get_soft_orb_texture()
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	quad.material = mat
	particles.draw_pass_1 = quad

	get_parent().add_child(particles)
	particles.global_position = to_global(smoke_offset)
	particles.finished.connect(particles.queue_free, CONNECT_ONE_SHOT)
	particles.emitting = true
