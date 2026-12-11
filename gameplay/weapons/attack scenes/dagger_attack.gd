class_name DaggerAttack
extends WeaponAttack

const SPRITE_FEEDBACK: Script = preload("res://gameplay/weapons/dagger_sprite_feedback.gd")
const IMPACT_VFX: Script = preload("res://gameplay/weapons/dagger_impact_vfx.gd")
const SWING_SOUND := preload("res://assets/audio/combat/dagger_slash.wav")
const FINISHER_SWING_SOUND := preload("res://assets/audio/combat/dagger_finisher_slash.wav")
const HIT_SOUND := preload("res://assets/audio/combat/dagger_contact.wav")
const FINISHER_HIT_SOUND := preload("res://assets/audio/combat/dagger_finisher_hit.wav")
const SWING_VOLUME_DB := -11.0
const FINISHER_SWING_VOLUME_DB := -8.0
const HIT_VOLUME_DB := -7.0
const FINISHER_HIT_VOLUME_DB := -4.0

const SHOCKWAVE_DURATION := 0.3
const SHOCKWAVE_STRENGTH := 0.018
const SHOCKWAVE_COLOR := Color("f8e7bd")
const SHOCKWAVE_RADIUS_PIXELS := 230.0
const SHOCKWAVE_CHROMA := 0.7
const KILL_SHOCKWAVE_STRENGTH := 0.011
const KILL_SHOCKWAVE_RADIUS_PIXELS := 150.0
## A killing cut holds and shakes harder than the swing's own values.
const KILL_HITSTOP_BONUS_SECONDS := 0.03
const FINISHER_ACTOR_HOLD_SECONDS := 0.045
const KILL_SHAKE_MULTIPLIER := 1.35
const RECOIL_METERS := 0.13
const HEAVY_RECOIL_METERS := 0.3
const CONTACT_INSET_METERS := 0.25
const MAX_CONTACT_HEIGHT_METERS := 1.6
const MAX_IMPACTS_PER_SWING := 8
const PITCH_VARIATION := 0.05
const KILL_ACCENT_VOLUME_DB := -8.0

@export var hitbox: HitBox
@export var forward_offset: float = 0.8
@export_range(1.0, 2.0, 0.05) var destructible_shake_multiplier: float = 1.15

@export_group("Combo Hitbox")
@export_range(0.05, 3.0, 0.01) var swing_width: float = 0.42
@export_range(0.05, 3.0, 0.01) var thrust_width: float = 0.62
@export_range(0.05, 4.0, 0.01) var hitbox_height: float = 1.4
@export_range(0.0, 3.0, 0.01) var hitbox_center_height: float = 0.7
@export_range(0.1, 2.0, 0.01) var thrust_length_ratio: float = 0.75

var _elapsed: float = 0.0
var _vfx: MeleeSlashVFX
var _impact_played: bool = false
var _kill_played: bool = false
var _impact_count: int = 0


# validate trước khi node vào scenetree
func validate() -> bool:
	return is_instance_valid(hitbox)


func _ready() -> void:
	if not hitbox.damage_prepared.is_connected(_on_damage_prepared):
		hitbox.damage_prepared.connect(_on_damage_prepared)
	if not hitbox.damage_applied.is_connected(_on_damage_applied):
		hitbox.damage_applied.connect(_on_damage_applied)


func activate() -> void:
	if context == null or not is_instance_valid(hitbox) or not is_instance_valid(context.actor):
		return

	super.activate()
	global_position = context.actor.global_position

	# forward là trục -Z
	look_at(global_position + context.direction, Vector3.UP)

	hitbox.position.z = -forward_offset
	hitbox.scale = Vector3.ONE * context.hitbox_multiplier
	_elapsed = 0.0
	_impact_played = false
	_kill_played = false
	_impact_count = 0
	if context.combo_step != null:
		_configure_swing()

	hitbox.begin_attack_with_context(context.create_damage_context())
	if context.combo_step != null:
		var step := context.combo_step
		get_node("/root/AudioManager").play_sfx(
			FINISHER_SWING_SOUND if step.heavy_impact else SWING_SOUND,
			FINISHER_SWING_VOLUME_DB if step.heavy_impact else SWING_VOLUME_DB,
			step.audio_pitch
		)
		_sample_swing(0.0)


func tick_active(delta: float) -> void:
	if context != null and is_instance_valid(context.actor):
		global_position = context.actor.global_position
		if context.combo_step != null and active:
			var previous := _elapsed / context.active_seconds
			_elapsed = minf(_elapsed + delta, context.active_seconds)
			var progress := _elapsed / context.active_seconds
			# Subsample the swept angle, including the final active frame.
			var samples := 1
			if context.combo_step.straight_thrust:
				var thrust_distance := (
					context.range_units * context.combo_step.reach_multiplier
					* 0.5 * (progress - previous)
				)
				samples = maxi(1, ceili(thrust_distance / 0.1))
			else:
				var degrees := (
					absf(context.combo_step.swing_end_degrees - context.combo_step.swing_start_degrees)
					* (progress - previous)
				)
				samples = maxi(1, ceili(degrees / 8.0))
			for index in samples:
				_sample_swing(lerpf(previous, progress, float(index + 1) / samples))
				if not active:
					break
			if is_instance_valid(_vfx):
				_vfx.global_transform = global_transform
				_vfx.set_progress(progress)


func deactivate() -> void:
	super.deactivate()
	if is_instance_valid(hitbox):
		hitbox.end_attack()
	if is_instance_valid(_vfx):
		_vfx.finish()


func _configure_swing() -> void:
	var reach := context.range_units * context.combo_step.reach_multiplier
	var collider := hitbox.get_node("CollisionShape3D") as CollisionShape3D
	var shape := BoxShape3D.new()
	var length_ratio := thrust_length_ratio if context.combo_step.straight_thrust else 1.0
	shape.size = Vector3(
		thrust_width if context.combo_step.straight_thrust else swing_width,
		hitbox_height,
		reach * length_ratio
	)
	collider.shape = shape
	collider.position = Vector3(0.0, hitbox_center_height, -reach * length_ratio * 0.5)
	hitbox.position = Vector3.ZERO
	_vfx = MeleeSlashVFX.new()
	get_parent().add_child(_vfx)
	_vfx.global_transform = global_transform
	_vfx.setup(context.combo_step, reach * context.hitbox_multiplier, false)


func _sample_swing(progress: float) -> void:
	if context.combo_step.straight_thrust:
		var reach := context.range_units * context.combo_step.reach_multiplier
		hitbox.rotation.y = 0.0
		hitbox.position.z = -reach * 0.5 * progress
		hitbox.sample_shape()
		return
	hitbox.rotation.y = -deg_to_rad(
		lerpf(
			context.combo_step.swing_start_degrees, context.combo_step.swing_end_degrees, progress
		)
	)
	hitbox.sample_shape()


func _on_damage_prepared(damage: DamageContext, target: Node) -> void:
	if context != null:
		context.damage_prepared.emit(damage, target)


func _on_damage_applied(damage: DamageContext, target: Node, applied_hp: float) -> void:
	if context != null:
		context.damage_applied.emit(damage, target, applied_hp)
	if context == null or context.combo_step == null or applied_hp <= 0:
		return
	var step := context.combo_step
	var heavy := step.heavy_impact
	var impact_scale := damage.get_impact_scale()
	var at := global_position + context.direction + Vector3.UP
	var enemy := target as EnemyBase
	var killed := enemy != null and enemy.dead
	var first_kill := killed and not _kill_played
	_kill_played = _kill_played or killed
	var hold := step.hitstop_seconds * impact_scale
	if killed:
		hold += KILL_HITSTOP_BONUS_SECONDS
	if enemy != null and is_instance_valid(enemy.visual):
		# On the side of the body facing the blade.
		at = enemy.visual.get_center_position() - context.direction * CONTACT_INSET_METERS
		# Tall enemies are still cut at blade height.
		at.y = minf(at.y, context.actor.global_position.y + MAX_CONTACT_HEIGHT_METERS)
		_recoil(enemy.visual.get_art_node(), heavy, impact_scale, hold)
	_spawn_impact(at, heavy, killed, impact_scale)

	_hold_hit(target, heavy, hold)
	if heavy and enemy != null:
		enemy.shove_from_last_hit()
	if not _impact_played or first_kill:
		var shake := step.shake_pixels * impact_scale
		if target is DestructibleProp:
			shake *= destructible_shake_multiplier
		if first_kill:
			shake *= KILL_SHAKE_MULTIPLIER
		get_node("/root/ScreenShakeController").request(shake, step.shake_seconds, context.direction)
		_request_shockwave(at, heavy, first_kill, impact_scale)
	if first_kill and not heavy:
		get_node("/root/AudioManager").play_sfx_3d(
			FINISHER_HIT_SOUND, at, KILL_ACCENT_VOLUME_DB, step.audio_pitch
		)
	if _impact_played:
		return
	_impact_played = true
	if not target is DestructibleProp or target.is_in_group(&"training_dummy"):
		var impact_volume := FINISHER_HIT_VOLUME_DB if heavy else HIT_VOLUME_DB
		get_node("/root/AudioManager").play_sfx_3d(
			FINISHER_HIT_SOUND if heavy else HIT_SOUND,
			at,
			impact_volume + linear_to_db(impact_scale),
			step.audio_pitch * randf_range(1.0 - PITCH_VARIATION, 1.0 + PITCH_VARIATION)
		)


## Quick cuts freeze only the target, so the combo keeps flowing; the finisher also catches
## Foxy for a few frames.
func _hold_hit(target: Node, heavy: bool, target_seconds: float) -> void:
	var hitstop := get_node("/root/HitstopController")
	hitstop.request_local(null, target as Node3D, target_seconds)
	if heavy and not _impact_played:
		var scale_for_target: float = hitstop.get_target_scale(target)
		hitstop.request_local(context.actor, null, FINISHER_ACTOR_HOLD_SECONDS * scale_for_target)


func _recoil(art: Node3D, heavy: bool, impact_scale: float, hold_seconds: float) -> void:
	if not is_instance_valid(art):
		return
	var feedback := art.get_node_or_null("DaggerFeedback")
	if feedback == null:
		feedback = SPRITE_FEEDBACK.new()
		feedback.name = "DaggerFeedback"
		art.add_child(feedback)
	var distance := (HEAVY_RECOIL_METERS if heavy else RECOIL_METERS) * impact_scale
	feedback.kick(context.direction, distance, true, impact_scale, hold_seconds)


func _spawn_impact(at: Vector3, heavy: bool, killed: bool, impact_scale: float) -> void:
	if _impact_count >= MAX_IMPACTS_PER_SWING:
		return
	_impact_count += 1
	var impact: Node3D = IMPACT_VFX.new()
	impact.setup(
		at,
		context.direction,
		context.combo_step.slash_color,
		heavy,
		killed,
		impact_scale,
		context.actor.global_position.y
	)
	get_parent().add_child(impact)


func _request_shockwave(at: Vector3, heavy: bool, killed: bool, impact_scale: float) -> void:
	if not heavy and not killed:
		return
	get_node("/root/ShockwaveController").request_world(
		at,
		SHOCKWAVE_DURATION,
		(SHOCKWAVE_STRENGTH if heavy else KILL_SHOCKWAVE_STRENGTH) * impact_scale,
		SHOCKWAVE_COLOR,
		SHOCKWAVE_RADIUS_PIXELS if heavy else KILL_SHOCKWAVE_RADIUS_PIXELS,
		SHOCKWAVE_CHROMA
	)
