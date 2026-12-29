class_name HarpoonThrust
extends WeaponAttack
## One strike of the harpoon chain, matching Foxy's clip: a thrust along a lane, a sweep from the
## near side to the far side, or a leap that ends in a slam. The streaks belong to the clip
## (`harpoon_clips.gd`); the hit areas here follow them. Each enemy is hit once per strike, and
## solid scenery blocks damage.

const SPRITE_FEEDBACK: Script = preload("res://gameplay/weapons/dagger_sprite_feedback.gd")
const IMPACT_VFX: Script = preload("res://gameplay/weapons/dagger_impact_vfx.gd")
const SWING_SOUND: AudioStream = preload("res://assets/audio/combat/harpoon_thrust.wav")
const HIT_SOUND: AudioStream = preload("res://assets/audio/combat/harpoon_contact.wav")
const THRUST_VOLUME_DB := -10.0
const THRUST_IMPACT_VOLUME_DB := -7.0
## The red edge of the clip's white streaks.
const IMPACT_COLOR := Color(0.9, 0.2, 0.2)
const MAX_STACKED_PIERCES := 3
const LUNGE_SHAKE_SECONDS := 0.09
const SHOCKWAVE_SECONDS := 0.24
const SHOCKWAVE_STRENGTH := 0.012
const SHOCKWAVE_RADIUS_PIXELS := 160.0
const SHOCKWAVE_CHROMA := 0.6
## The sweep is sampled this often, so a slow frame cannot skip a target.
const SWEEP_SAMPLE_DEGREES := 8.0
const SLAM_VOLUME_DB := -6.0
const RING_POINTS := 16
const CHEST_HEIGHT_METERS := 0.5
## Where the drawn spear ends when no weapon art is available, as a share of the range.
const SPEAR_LENGTH_SHARE := 0.8
## The spearhead starts this far along the line from Foxy's chest to the tip.
const SPEARHEAD_FROM := 0.75
## Breakable objects a sight ray may pass before it is simply treated as blocked.
const MAX_SCENERY_PER_RAY := 8

@export var hitbox: HitBox
@export_range(0.1, 2.0, 0.01) var thrust_width: float = 0.42
@export_range(0.1, 3.0, 0.1) var thrust_height: float = 1.3
@export_range(0.05, 2.0, 0.05, "suffix:m") var sweep_width: float = 0.5

@export_group("Hit Feedback")
@export_range(0.0, 0.12, 0.005, "suffix:s") var thrust_hitstop_seconds: float = 0.035
@export_range(0.0, 8.0, 0.1) var thrust_shake_pixels: float = 6.0
@export_range(0.0, 0.3, 0.01, "suffix:s") var hit_shake_seconds: float = 0.16
@export_range(0.0, 0.12, 0.005, "suffix:s") var thrust_target_hold_seconds: float = 0.07
@export_range(0.0, 0.4, 0.01, "suffix:m") var recoil_meters: float = 0.16
## Extra shake for every further enemy pierced by the same thrust.
@export_range(0.0, 1.0, 0.05) var pierce_shake_step: float = 0.25
## Shake of a critical or killing thrust, as a multiple of the normal hit shake.
@export_range(1.0, 3.0, 0.05) var punch_shake_multiplier: float = 1.5
@export_range(0.0, 8.0, 0.1) var lunge_shake_pixels: float = 2.5

@export_group("Finisher")
## The last strike of the combo lands this far ahead, as a share of the weapon's range: the centre
## of the ring in Foxy's clip.
@export_range(0.1, 1.0, 0.01) var slam_range_share: float = 0.48
## Half the ring's size across and into the screen, as shares of the range. The clip draws it flat.
@export var slam_size_shares := Vector2(0.476, 0.307)
@export_range(0.0, 20.0, 0.5) var slam_landing_shake_pixels: float = 7.0
@export_range(1.0, 4.0, 0.1) var finisher_target_hold_multiplier: float = 2.0
@export_range(0.5, 1.5, 0.01) var finisher_swing_pitch: float = 0.8

var _elapsed: float = 0.0
var _impact_played: bool = false
var _pierced: int = 0
var _waved: bool = false
var _finisher: bool = false
var _swing_start_degrees: float = 0.0
var _swing_end_degrees: float = 0.0


## The first WORLD hit on the ray that is a real wall or floor. Breakable scenery (rocks, trees,
## the training dummy) and gimmicks block walking on the same layer, but they are something to
## hit, never cover: without this their own body would shield them from the Harpoon.
static func solid_hit(
	space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, excluded: Array[RID] = []
) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, CombatLayers.WORLD)
	query.exclude = excluded
	var hit := {}
	for attempt in MAX_SCENERY_PER_RAY:
		hit = space.intersect_ray(query)
		if hit.is_empty() or not is_scenery(hit.collider as Node):
			return hit
		query.exclude = query.exclude + [hit.rid]
	return hit


## Whether `node` is, or belongs to, something that is hit rather than hidden behind.
static func is_scenery(node: Node) -> bool:
	while node != null:
		if node is DestructibleProp:
			return true
		if node.is_in_group(GimmickHurtBox.GROUP):
			var hurt_box := GimmickHurtBox.of(node)
			return hurt_box == null or not hurt_box.stops_shots
		node = node.get_parent()
	return false


func validate() -> bool:
	return is_instance_valid(hitbox)


func _ready() -> void:
	hitbox.damage_prepared.connect(_on_damage_prepared)
	hitbox.damage_applied.connect(_on_damage_applied)


func begin_windup() -> void:
	if context == null or not is_instance_valid(context.actor):
		return
	_sync_transform()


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
	hitbox.rotation = Vector3.ZERO
	hitbox.scale = Vector3.ONE * context.hitbox_multiplier
	if _is_slam():
		_begin_slam()
	elif _is_sweep():
		_begin_sweep()
	else:
		_begin_thrust()
	hitbox.begin_attack_with_context(
		context.create_damage_context(), HitBox.RehitPolicy.ONCE_PER_ATTACK
	)
	get_node("/root/AudioManager").play_sfx(SWING_SOUND, THRUST_VOLUME_DB, _swing_pitch())
	_sample(0.0, 0.0)


func tick_active(delta: float) -> void:
	if not active:
		return
	var before := clampf(_elapsed / context.active_seconds, 0.0, 1.0)
	_elapsed += maxf(0.0, delta)
	var progress := clampf(_elapsed / context.active_seconds, 0.0, 1.0)
	_sync_transform()
	_sample(before, progress)


func _is_slam() -> bool:
	return context.combo_step != null and context.combo_step.ground_slam


func _is_sweep() -> bool:
	var step := context.combo_step
	return step != null and not step.straight_thrust and not step.ground_slam


func _begin_thrust() -> void:
	var reach := context.range_units
	if context.combo_step != null:
		reach *= context.combo_step.reach_multiplier
		_play_lunge()
	_set_lane(thrust_width, reach, 0.12)


func _begin_sweep() -> void:
	var step := context.combo_step
	var reach := context.range_units * step.reach_multiplier
	# The clip swings from the bottom of the screen to the top, whichever way Foxy faces.
	var camera := get_viewport().get_camera_3d()
	var right := camera.global_basis.x if is_instance_valid(camera) else Vector3.RIGHT
	var side := -1.0 if context.direction.dot(right) < 0.0 else 1.0
	_swing_start_degrees = step.swing_start_degrees * side
	_swing_end_degrees = step.swing_end_degrees * side
	_set_lane(sweep_width, reach, 0.0)
	_play_lunge()


func _begin_slam() -> void:
	var distance := context.range_units * slam_range_share
	_place_shape(_create_ring_shape(slam_size_shares * context.range_units), distance)
	get_node("/root/ScreenShakeController").request(
		slam_landing_shake_pixels, hit_shake_seconds, Vector3.DOWN
	)
	get_node("/root/AudioManager").play_sfx_3d(
		HIT_SOUND,
		hitbox.to_global(Vector3.FORWARD * distance),
		SLAM_VOLUME_DB,
		finisher_swing_pitch
	)


## An upright disc as wide as the drawn ring, which faces the camera whichever way Foxy aims.
func _create_ring_shape(half_size: Vector2) -> ConvexPolygonShape3D:
	var camera := get_viewport().get_camera_3d()
	var right := camera.global_basis.x if is_instance_valid(camera) else Vector3.RIGHT
	var away := Vector3.UP.cross(right)
	var to_local_axes := global_basis.inverse()
	var points := PackedVector3Array()
	for index in RING_POINTS:
		var around := Vector2.from_angle(TAU * index / RING_POINTS) * half_size
		var edge := to_local_axes * (right * around.x + away * around.y)
		points.append(edge + Vector3.UP * thrust_height * 0.5)
		points.append(edge + Vector3.DOWN * thrust_height * 0.5)
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	return shape


func _set_lane(width: float, reach: float, gap: float) -> void:
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, thrust_height, reach)
	_place_shape(shape, reach * 0.5 + gap)


func _place_shape(shape: Shape3D, distance: float) -> void:
	var collider := hitbox.get_node("CollisionShape3D") as CollisionShape3D
	collider.shape = shape
	collider.position = Vector3(0.0, thrust_height * 0.5, -distance)


## Checks the strike between two moments of its active time.
func _sample(before: float, after: float) -> void:
	if not _is_sweep():
		hitbox.sample_shape()
		return
	var arc := absf(_swing_end_degrees - _swing_start_degrees) * (after - before)
	var samples := maxi(1, ceili(arc / SWEEP_SAMPLE_DEGREES))
	for index in samples:
		var share := lerpf(before, after, float(index + 1) / samples)
		var degrees := lerpf(_swing_start_degrees, _swing_end_degrees, share)
		hitbox.rotation.y = -deg_to_rad(degrees)
		hitbox.sample_shape()
		if not active:
			return


func deactivate() -> void:
	super.deactivate()
	if is_instance_valid(hitbox):
		hitbox.end_attack()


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
	var at := _get_blade_contact(target)
	if enemy != null and is_instance_valid(enemy.visual):
		_recoil(enemy.visual.get_art_node(), power)
		_pierced += 1
	var punched := killed or (damage.is_critical and enemy != null)
	# A slam strikes everyone at once from one point; more sparks there would only glare.
	if not _is_slam() or not _impact_played:
		_spawn_thrust_impact(at, _finisher or punched, killed, power)
	_play_contact(target, at, power, punched)


## Hitstop, shake, wave and sound of one landed hit. Each pierced enemy shakes harder.
func _play_contact(target: Node, at: Vector3, power: float, punched: bool) -> void:
	var hitstop := get_node("/root/HitstopController")
	var shake := get_node("/root/ScreenShakeController")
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
			HIT_SOUND, at, THRUST_IMPACT_VOLUME_DB, randf_range(0.97, 1.05)
		)


## The point on the drawn spearhead nearest to the target, so sparks fly off the blade.
func _get_blade_contact(target: Node) -> Vector3:
	var chest := global_position + Vector3.UP * CHEST_HEIGHT_METERS
	var reach := context.range_units * SPEAR_LENGTH_SHARE
	var tip := get_held_weapon_tip(chest + context.direction * reach)
	if not target is Node3D:
		return tip
	var neck := chest.lerp(tip, SPEARHEAD_FROM)
	return Geometry3D.get_closest_point_to_segment(
		(target as Node3D).global_position + Vector3.UP * CHEST_HEIGHT_METERS, neck, tip
	)


func _spawn_thrust_impact(at: Vector3, heavy: bool, killed: bool, power: float) -> void:
	var impact: Node3D = IMPACT_VFX.new()
	impact.setup(
		at, context.direction, IMPACT_COLOR, heavy, killed, power, context.actor.global_position.y
	)
	get_parent().add_child(impact)


func _recoil(art: Node3D, power: float) -> void:
	if not is_instance_valid(art):
		return
	var distance := recoil_meters * power
	var hold := thrust_target_hold_seconds * power
	_sprite_feedback(art).kick(context.direction, distance, true, power, hold)


func _sprite_feedback(art: Node3D) -> Node:
	var feedback := art.get_node_or_null("DaggerFeedback")
	if feedback == null:
		feedback = SPRITE_FEEDBACK.new()
		feedback.name = "DaggerFeedback"
		art.add_child(feedback)
	return feedback


## The camera snaps forward with the strike; the clip moves Foxy's body.
func _play_lunge() -> void:
	get_node("/root/ScreenShakeController").request(
		lunge_shake_pixels, LUNGE_SHAKE_SECONDS, context.direction
	)


func _exit_tree() -> void:
	if is_instance_valid(hitbox):
		hitbox.end_attack()
