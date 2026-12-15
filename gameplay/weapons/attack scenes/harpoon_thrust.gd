class_name HarpoonThrust
extends WeaponAttack
## Broad thrust hits every enemy in its lane once; solid scenery still blocks damage.

const SPRITE_FEEDBACK: Script = preload("res://gameplay/weapons/dagger_sprite_feedback.gd")
const IMPACT_VFX: Script = preload("res://gameplay/weapons/dagger_impact_vfx.gd")
const PIERCE_HIT_VFX: PackedScene = preload("res://gameplay/weapons/harpoon_pierce_impact.tscn")
const SWING_SOUND: AudioStream = preload("res://assets/audio/combat/harpoon_thrust.wav")
const HIT_SOUND: AudioStream = preload("res://assets/audio/combat/harpoon_contact.wav")
const DASH_THRUST_SOUND := preload("res://assets/audio/combat/harpoon_skill.wav")
const THRUST_VOLUME_DB := -10.0
const DASH_THRUST_VOLUME_DB := -8.0
const THRUST_IMPACT_VOLUME_DB := -7.0
const DASH_IMPACT_VOLUME_DB := -5.0
const IMPACT_COLOR := Color(1.0, 0.72, 0.18)
const CONTACT_INSET_METERS := 0.25
const MAX_CONTACT_HEIGHT_METERS := 1.6
const MAX_STACKED_PIERCES := 3
const LUNGE_SHAKE_SECONDS := 0.09
const SHOCKWAVE_SECONDS := 0.24
const SHOCKWAVE_STRENGTH := 0.012
const SHOCKWAVE_RADIUS_PIXELS := 160.0
const SHOCKWAVE_CHROMA := 0.6
## Breakable objects a sight ray may pass before it is simply treated as blocked.
const MAX_SCENERY_PER_RAY := 8

@export var hitbox: HitBox
@export var dash_attack: bool = false
@export_range(0.1, 2.0, 0.01) var thrust_width: float = 0.42
@export_range(0.1, 3.0, 0.1) var thrust_height: float = 1.3
@export_range(0.1, 3.0, 0.1) var dash_tip_reach: float = 1.2

@export_group("Hit Feedback")
@export_range(0.0, 0.12, 0.005, "suffix:s") var thrust_hitstop_seconds: float = 0.035
@export_range(0.0, 0.12, 0.005, "suffix:s") var dash_hitstop_seconds: float = 0.1
@export_range(0.0, 8.0, 0.1) var thrust_shake_pixels: float = 6.0
@export_range(0.0, 8.0, 0.1) var dash_shake_pixels: float = 6.0
@export_range(0.0, 0.3, 0.01, "suffix:s") var hit_shake_seconds: float = 0.16
@export_range(0.0, 0.12, 0.005, "suffix:s") var thrust_target_hold_seconds: float = 0.07
@export_range(0.0, 0.4, 0.01, "suffix:m") var recoil_meters: float = 0.16
## Extra shake for every further enemy pierced by the same thrust.
@export_range(0.0, 1.0, 0.05) var pierce_shake_step: float = 0.25
## Shake of a critical or killing thrust, as a multiple of the normal hit shake.
@export_range(1.0, 3.0, 0.05) var punch_shake_multiplier: float = 1.5
@export_range(0.0, 0.4, 0.01, "suffix:m") var lunge_meters: float = 0.18
@export_range(0.0, 8.0, 0.1) var lunge_shake_pixels: float = 2.5

@export_group("Finisher")
## The last thrust of the combo (a heavy combo step) is wider than a normal one.
@export_range(1.0, 3.0, 0.05) var finisher_width_multiplier: float = 1.6
@export_range(1.0, 4.0, 0.1) var finisher_target_hold_multiplier: float = 2.0
@export_range(0.5, 1.5, 0.01) var finisher_swing_pitch: float = 0.8

var _elapsed: float = 0.0
var _impact_played: bool = false
var _pierced: int = 0
var _waved: bool = false
var _finisher: bool = false

@onready var _vfx: Node3D = $ThrustVFX


## The first WORLD hit on the ray that is a real wall or floor. Breakable scenery (rocks, trees,
## the training dummy) blocks walking on the same layer, but it is something to hit, never
## cover: without this its own body would shield it from the Harpoon.
static func solid_hit(
	space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, excluded: Array[RID] = []
) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, CombatLayers.WORLD)
	query.exclude = excluded
	var hit := {}
	for attempt in MAX_SCENERY_PER_RAY:
		hit = space.intersect_ray(query)
		if hit.is_empty() or not _is_scenery(hit.collider as Node):
			return hit
		query.exclude = query.exclude + [hit.rid]
	return hit


static func _is_scenery(node: Node) -> bool:
	while node != null:
		if node is DestructibleProp:
			return true
		node = node.get_parent()
	return false


func validate() -> bool:
	return is_instance_valid(hitbox) and get_node_or_null("ThrustVFX") != null


func _ready() -> void:
	hitbox.damage_prepared.connect(_on_damage_prepared)
	hitbox.damage_applied.connect(_on_damage_applied)


func begin_windup() -> void:
	if context == null or not is_instance_valid(context.actor):
		return
	_sync_transform()
	_vfx.call("prepare", context.range_units, dash_attack)


func tick_windup(_delta: float) -> void:
	_sync_transform()


func activate() -> void:
	if context == null or not is_instance_valid(context.actor):
		return
	super.activate()
	_elapsed = 0.0
	_impact_played = false
	_pierced = 0
	_waved = false
	_finisher = _is_finisher()
	_sync_transform()
	if not dash_attack:
		_play_lunge()
	var reach: float = dash_tip_reach if dash_attack else context.range_units
	var width := thrust_width
	if _finisher:
		reach *= context.combo_step.reach_multiplier
		width *= finisher_width_multiplier
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, thrust_height, reach)
	var collider := hitbox.get_node("CollisionShape3D") as CollisionShape3D
	collider.shape = shape
	collider.position = Vector3(0.0, thrust_height * 0.5, -reach * 0.5 - 0.12)
	hitbox.scale = Vector3.ONE * context.hitbox_multiplier
	hitbox.begin_attack_with_context(
		context.create_damage_context(), HitBox.RehitPolicy.ONCE_PER_ATTACK
	)
	_vfx.call("strike", reach * context.hitbox_multiplier, width * context.hitbox_multiplier)
	get_node("/root/AudioManager").play_sfx(
		DASH_THRUST_SOUND if dash_attack else SWING_SOUND,
		DASH_THRUST_VOLUME_DB if dash_attack else THRUST_VOLUME_DB,
		1.0 if dash_attack else _swing_pitch()
	)
	hitbox.sample_shape()


func tick_active(delta: float) -> void:
	if not active:
		return
	_elapsed += maxf(0.0, delta)
	_sync_transform()
	hitbox.sample_shape()
	_vfx.call("set_progress", clampf(_elapsed / context.active_seconds, 0.0, 1.0))


func deactivate() -> void:
	super.deactivate()
	if is_instance_valid(hitbox):
		hitbox.end_attack()
	if is_instance_valid(_vfx):
		_vfx.call("finish")


func _is_finisher() -> bool:
	return context.combo_step != null and context.combo_step.heavy_impact


func _swing_pitch() -> float:
	return finisher_swing_pitch if _finisher else randf_range(0.97, 1.04)


func _sync_transform() -> void:
	if context != null and is_instance_valid(context.actor):
		global_position = context.actor.global_position
		look_at(global_position + context.direction, Vector3.UP)


func _on_damage_prepared(damage: DamageContext, target: Node) -> void:
	context.damage_prepared.emit(damage, target)
	if not target is Node3D:
		return
	var origin: Vector3 = context.actor.global_position + Vector3.UP * 0.75
	var destination: Vector3 = (target as Node3D).global_position + Vector3.UP * 0.75
	if not solid_hit(get_world_3d().direct_space_state, origin, destination).is_empty():
		damage.amount_hp = 0.0


func _on_damage_applied(damage: DamageContext, target: Node, applied_hp: float) -> void:
	context.damage_applied.emit(damage, target, applied_hp)
	if applied_hp <= 0.0:
		return
	var power: float = damage.get_impact_scale()
	var enemy := target as EnemyBase
	var killed := enemy != null and enemy.dead
	var at: Vector3 = global_position + context.direction + Vector3.UP * 0.8
	if enemy != null and is_instance_valid(enemy.visual):
		at = enemy.visual.get_center_position() - context.direction * CONTACT_INSET_METERS
		at.y = minf(at.y, context.actor.global_position.y + MAX_CONTACT_HEIGHT_METERS)
		_recoil(enemy.visual.get_art_node(), power)
		_pierced += 1
	if dash_attack:
		var pierce_impact := PIERCE_HIT_VFX.instantiate() as Node3D
		get_parent().add_child(pierce_impact)
		var camera := get_viewport().get_camera_3d()
		var view_offset := Vector3.ZERO
		if is_instance_valid(camera):
			view_offset = (camera.global_position - at).normalized() * 0.1
		pierce_impact.global_position = at + view_offset
		pierce_impact.call("burst", context.direction, power)
	else:
		_spawn_thrust_impact(
			at, _finisher or killed or (damage.is_critical and enemy != null), killed, power
		)
	_play_contact(target, at, power, killed or (damage.is_critical and enemy != null))


## Hitstop, shake, wave and sound of one landed hit. Each pierced enemy shakes harder.
func _play_contact(target: Node, at: Vector3, power: float, punched: bool) -> void:
	var hitstop := get_node("/root/HitstopController")
	var shake := get_node("/root/ScreenShakeController")
	if dash_attack:
		if not _impact_played:
			hitstop.request(0.045 * power, target)
		hitstop.request_local(null, target as Node3D, dash_hitstop_seconds * power)
		shake.request(dash_shake_pixels * power, hit_shake_seconds, context.direction)
	else:
		# The target holds longer than Foxy, so thrusting stays fluid.
		var target_hold := thrust_target_hold_seconds
		var actor_base_hold := thrust_hitstop_seconds
		var base_shake := thrust_shake_pixels
		if _finisher:
			target_hold *= finisher_target_hold_multiplier
			actor_base_hold = context.combo_step.hitstop_seconds
			base_shake = context.combo_step.shake_pixels
		hitstop.request_local(null, target as Node3D, target_hold * power)
		if not _impact_played:
			var actor_hold: float = actor_base_hold * hitstop.get_target_scale(target)
			hitstop.request_local(context.actor, null, actor_hold * power)
		var stack := 1.0 + pierce_shake_step * clampi(_pierced - 1, 0, MAX_STACKED_PIERCES)
		var strength := base_shake * power * stack
		if punched:
			strength *= punch_shake_multiplier
		shake.request(strength, hit_shake_seconds, context.direction)
		if (punched or _pierced > 1 or _finisher) and not _waved:
			_waved = true
			get_node("/root/ShockwaveController").request_world(
				at,
				SHOCKWAVE_SECONDS,
				SHOCKWAVE_STRENGTH * power,
				IMPACT_COLOR,
				SHOCKWAVE_RADIUS_PIXELS,
				SHOCKWAVE_CHROMA
			)
	if _impact_played:
		return
	_impact_played = true
	if not target is DestructibleProp or target.is_in_group(&"training_dummy"):
		get_node("/root/AudioManager").play_sfx_3d(
			HIT_SOUND,
			at,
			DASH_IMPACT_VOLUME_DB if dash_attack else THRUST_IMPACT_VOLUME_DB,
			0.91 if dash_attack else randf_range(0.97, 1.05)
		)


func _spawn_thrust_impact(at: Vector3, heavy: bool, killed: bool, power: float) -> void:
	var impact: Node3D = IMPACT_VFX.new()
	impact.setup(
		at,
		context.direction,
		IMPACT_COLOR,
		heavy,
		killed,
		power,
		context.actor.global_position.y
	)
	get_parent().add_child(impact)


func _recoil(art: Node3D, power: float) -> void:
	if not is_instance_valid(art):
		return
	var distance := (0.18 if dash_attack else recoil_meters) * power
	var hold := (dash_hitstop_seconds if dash_attack else thrust_target_hold_seconds) * power
	_sprite_feedback(art).kick(context.direction, distance, true, power, hold)


func _sprite_feedback(art: Node3D) -> Node:
	var feedback := art.get_node_or_null("DaggerFeedback")
	if feedback == null:
		feedback = SPRITE_FEEDBACK.new()
		feedback.name = "DaggerFeedback"
		art.add_child(feedback)
	return feedback


## Foxy's body and the camera snap forward with the thrust.
func _play_lunge() -> void:
	if context.actor is Player:
		var art: Node3D = (context.actor as Player).visual.get_art_node()
		if is_instance_valid(art):
			_sprite_feedback(art).kick(context.direction, lunge_meters)
	get_node("/root/ScreenShakeController").request(
		lunge_shake_pixels, LUNGE_SHAKE_SECONDS, context.direction
	)


func _exit_tree() -> void:
	if is_instance_valid(hitbox):
		hitbox.end_attack()
