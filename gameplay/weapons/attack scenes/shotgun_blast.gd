class_name ShotgunBlast
extends WeaponAttack
## One shotgun shot: a cone of pellets from the muzzle. Each pellet sweeps its own path and
## hits the first enemy or wall it meets, so targets close to the muzzle catch more pellets
## and pellet damage falls off with distance travelled. Pellets outlive the controller's
## recovery; the scene frees itself once every pellet and tracer has finished.

const SPRITE_FEEDBACK: Script = preload("res://gameplay/weapons/dagger_sprite_feedback.gd")
const MAX_SWEEP_CONTACTS := 8
const LOW_TARGET_HEIGHT_UNITS := 0.25

@export var hitbox: HitBox

@export_group("Spread")
## Full horizontal cone the pellets are spread across.
@export_range(1.0, 120.0, 1.0, "suffix:°") var spread_degrees: float = 32.0
## Random wobble of each pellet's lane, as a fraction of the gap between lanes.
@export_range(0.0, 1.0, 0.01) var lane_jitter: float = 0.35
@export_range(1.0, 120.0, 0.5, "suffix:u/s") var pellet_speed: float = 24.0
@export_range(0.0, 0.5, 0.01) var speed_jitter: float = 0.12
## Pellets stop between this fraction of the range and the full range.
@export_range(0.3, 1.0, 0.01) var min_range_fraction: float = 0.82
@export_range(0.0, 3.0, 0.05, "suffix:u") var release_height: float = 0.85
@export_range(0.0, 2.0, 0.05, "suffix:u") var muzzle_forward: float = 0.75

@export_group("Recoil")
## A light kick backwards on every shot; 0 disables it.
@export_range(0.0, 30.0, 0.5, "suffix:u/s") var recoil_speed: float = 5.0
@export_range(0.0, 1.0, 0.01, "suffix:s") var recoil_seconds: float = 0.12

@export_group("Damage Falloff")
## Pellets deal full damage up to this fraction of the range ...
@export_range(0.0, 1.0, 0.01) var full_damage_fraction: float = 0.3
## ... then fall to this multiplier at the end of their flight.
@export_range(0.05, 1.0, 0.01) var far_damage_multiplier: float = 0.4
## Knockback per pellet, on top of the forge's knockback multiplier.
@export_range(0.0, 3.0, 0.05) var pellet_knockback: float = 0.35

@export_group("Shot Visuals")
@export_range(0.05, 1.5, 0.01, "suffix:u") var ball_size: float = 0.82
## Width and lifetime multipliers of each ball's fire trail; 0 width draws no trail.
@export_range(0.0, 2.0, 0.01) var trail_width_scale: float = 0.66
@export_range(0.02, 1.0, 0.01) var trail_time_scale: float = 0.16
## Every n-th ball drags a flame; raise it to save ribbons on weak hardware.
@export_range(1, 8, 1) var trail_every_nth_ball: int = 2
## Size of the little burst where a ball runs out of range; 0 disables it.
@export_range(0.0, 2.0, 0.05) var burnout_scale: float = 0.45

@export_group("Feel")
@export_range(0.1, 3.0, 0.05) var muzzle_scale: float = 1.15
@export_range(0.0, 12.0, 0.1) var fire_shake_pixels: float = 5.0
@export_range(0.0, 0.5, 0.01, "suffix:s") var fire_shake_seconds: float = 0.16
@export_range(0.0, 0.1, 0.001, "suffix:s") var hit_hitstop_seconds: float = 0.055
@export_range(0.0, 8.0, 0.1) var hit_shake_pixels: float = 3.0
@export_range(0.0, 0.3, 0.005, "suffix:u") var hit_kick_distance: float = 0.14
@export var fire_sound: AudioStream = preload("res://assets/audio/combat/shotgun_fire.wav")
@export_range(-40.0, 6.0, 0.5, "suffix:dB") var fire_volume_db: float = -8.0
@export var flash_color: Color = Color(1.0, 0.66, 0.28)
@export_range(0.0, 1.0, 0.01) var flash_opacity: float = 0.09
@export var hit_sound: AudioStream = preload("res://assets/audio/combat/bow_impact.wav")
@export_range(-40.0, 6.0, 0.5, "suffix:dB") var hit_volume_db: float = -9.0

var _pellets: Array[Dictionary] = []
var _kicked_targets: Dictionary[int, bool] = {}
var _sounded_hit := false
var _floor_y := 0.0


func _ready() -> void:
	set_physics_process(false)
	if is_instance_valid(hitbox):
		hitbox.damage_prepared.connect(_on_damage_prepared)
		hitbox.damage_applied.connect(_on_damage_applied)


func validate() -> bool:
	return is_instance_valid(hitbox) and pellet_speed > 0.0 and spread_degrees > 0.0


func activate() -> void:
	if context == null or not is_instance_valid(context.actor) or context.range_units <= 0.0:
		return
	super.activate()
	var actor := context.actor
	var forward := Vector3(context.direction.x, 0.0, context.direction.z).normalized()
	_floor_y = actor.global_position.y
	var muzzle := actor.global_position + Vector3.UP * release_height + forward * muzzle_forward
	global_position = muzzle
	hitbox.actor = actor
	hitbox.team = context.team
	var count := maxi(1, context.projectile_count)
	var spread := deg_to_rad(spread_degrees)
	var lane := spread / maxf(1.0, float(count - 1)) if count > 1 else 0.0
	var speed := pellet_speed * context.projectile_speed_multiplier
	for index in count:
		var angle := 0.0
		if count > 1:
			angle = lerpf(-spread * 0.5, spread * 0.5, float(index) / float(count - 1))
		angle += randf_range(-0.5, 0.5) * lane * lane_jitter
		var direction := forward.rotated(Vector3.UP, angle)
		(
			_pellets
			. append(
				{
					&"position": muzzle,
					&"previous": muzzle,
					&"direction": direction,
					&"speed": speed * (1.0 + randf_range(-speed_jitter, speed_jitter)),
					&"travelled": 0.0,
					&"limit": context.range_units * randf_range(min_range_fraction, 1.0),
					&"alive": true,
					&"visual": _make_ball(muzzle, direction, index % trail_every_nth_ball == 0),
				}
			)
		)
	var barrel := get_held_weapon_tip(muzzle)
	ShotgunFx.muzzle_blast(get_parent(), barrel, forward, _floor_y, muzzle_scale)
	_play_sound(fire_sound, muzzle, fire_volume_db, randf_range(0.94, 1.06))
	_request_shake(fire_shake_pixels, fire_shake_seconds)
	CharmFeel.flash(self, flash_color, flash_opacity, 0.09)
	_recoil(actor, forward)
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if not launched:
		return
	var running := false
	for pellet: Dictionary in _pellets:
		if bool(pellet[&"alive"]):
			_advance_pellet(pellet, delta)
		running = running or bool(pellet[&"alive"])
	if not running:
		set_physics_process(false)
		queue_free()


func _process(_delta: float) -> void:
	if not launched:
		return
	var blend := Engine.get_physics_interpolation_fraction()
	for pellet: Dictionary in _pellets:
		if bool(pellet[&"alive"]):
			_update_visual(pellet, blend)


## Balls still in flight when the shot is torn down must not stay in the room.
func _exit_tree() -> void:
	for pellet: Dictionary in _pellets:
		if bool(pellet[&"alive"]):
			_end_pellet(pellet)


func _advance_pellet(pellet: Dictionary, delta: float) -> void:
	if not is_instance_valid(context.actor):
		_end_pellet(pellet)
		return
	var from: Vector3 = pellet[&"position"]
	var direction: Vector3 = pellet[&"direction"]
	var step := minf(
		float(pellet[&"speed"]) * delta, float(pellet[&"limit"]) - float(pellet[&"travelled"])
	)
	var to := from + direction * step
	pellet[&"previous"] = from
	var contact := _sweep(from, to)
	if not contact.is_empty():
		pellet[&"position"] = contact[&"position"]
		pellet[&"travelled"] = float(pellet[&"travelled"]) + from.distance_to(contact[&"position"])
		var hurtbox := contact[&"collider"] as HurtBox
		if hurtbox != null:
			_hit_target(hurtbox, pellet)
		else:
			ShotgunFx.wall_puff(get_parent(), contact[&"position"], contact[&"normal"])
		_end_pellet(pellet)
		return
	pellet[&"position"] = to
	pellet[&"travelled"] = float(pellet[&"travelled"]) + step
	if float(pellet[&"travelled"]) >= float(pellet[&"limit"]) - 0.0001:
		if burnout_scale > 0.0:
			ShotgunFx.pop(get_parent(), to, burnout_scale * 1.8)
		_end_pellet(pellet)


## Nearest enemy hurtbox or wall along one step, plus low breakables under the pellet.
func _sweep(from: Vector3, to: Vector3) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(
		from, to, CombatLayers.WORLD | CombatLayers.ENEMY_HURTBOX
	)
	query.collide_with_areas = true
	query.hit_from_inside = true
	var excluded: Array[RID] = []
	if context.actor is CollisionObject3D:
		excluded.append((context.actor as CollisionObject3D).get_rid())
	var result := {}
	for _attempt in MAX_SWEEP_CONTACTS:
		query.exclude = excluded
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			break
		var hurtbox := hit.collider as HurtBox
		if hurtbox != null and not _is_valid_target(hurtbox):
			excluded.append(hurtbox.get_rid())
			continue
		result = {&"collider": hit.collider, &"position": hit.position, &"normal": hit.normal}
		break
	var low := _sweep_low_target(from, to)
	if (
		not low.is_empty()
		and (
			result.is_empty()
			or (
				from.distance_squared_to(low[&"position"])
				< from.distance_squared_to(result[&"position"])
			)
		)
	):
		return low
	return result


## Low props, crab eggs and grounded fireflies can sit below the pellet's flight height.
func _sweep_low_target(from: Vector3, to: Vector3) -> Dictionary:
	var low_from := Vector3(from.x, _floor_y + LOW_TARGET_HEIGHT_UNITS, from.z)
	var low_to := Vector3(to.x, _floor_y + LOW_TARGET_HEIGHT_UNITS, to.z)
	var query := PhysicsRayQueryParameters3D.create(low_from, low_to, CombatLayers.ENEMY_HURTBOX)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	query.hit_from_inside = true
	var excluded: Array[RID] = []
	for _attempt in MAX_SWEEP_CONTACTS:
		query.exclude = excluded
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			return {}
		var hurtbox := hit.collider as HurtBox
		if (
			hurtbox != null
			and _is_valid_target(hurtbox)
			and (
				HarpoonThrust.is_scenery(hurtbox.actor)
				or hurtbox.actor is CrabEgg
				or hurtbox.actor is FireflyEnemy
			)
		):
			return {&"collider": hurtbox, &"position": hit.position, &"normal": hit.normal}
		excluded.append(hit.rid)
	return {}


func _is_valid_target(hurtbox: HurtBox) -> bool:
	return (
		hurtbox.enabled
		and is_instance_valid(hurtbox.actor)
		and hurtbox.actor != context.actor
		and hurtbox.team != context.team
	)


func _hit_target(hurtbox: HurtBox, pellet: Dictionary) -> void:
	var damage := context.create_damage_context()
	var multiplier := _falloff(float(pellet[&"travelled"]))
	damage.base_amount_hp = context.damage_hp * multiplier
	damage.amount_hp = damage.base_amount_hp
	damage.knockback_multiplier = context.knockback_multiplier * pellet_knockback
	damage.direction = pellet[&"direction"]
	# Every pellet is its own hit, so re-arm the shared HitBox for each contact.
	if hitbox.begin_attack_with_context(damage):
		hitbox.try_hit(hurtbox)
	hitbox.end_attack()


func _falloff(travelled: float) -> float:
	var full := context.range_units * full_damage_fraction
	if travelled <= full:
		return 1.0
	var t := clampf((travelled - full) / maxf(0.01, context.range_units - full), 0.0, 1.0)
	return lerpf(1.0, far_damage_multiplier, t)


## Replaced by any stronger push that starts afterwards.
func _recoil(actor: Node3D, forward: Vector3) -> void:
	if recoil_speed <= 0.0 or not actor.has_method("apply_environment_push"):
		return
	actor.call("apply_environment_push", -forward, recoil_speed, recoil_seconds)


func _end_pellet(pellet: Dictionary) -> void:
	pellet[&"alive"] = false
	var visual := pellet[&"visual"] as ShotgunPelletVisual
	if is_instance_valid(visual) and visual.is_inside_tree():
		visual.place(pellet[&"position"], pellet[&"direction"])
		visual.retire()


## The ball lives beside the shot so its flame can fade after the shot is freed.
func _make_ball(muzzle: Vector3, direction: Vector3, trailed: bool) -> ShotgunPelletVisual:
	return ShotgunPelletVisual.create(
		get_parent(),
		muzzle,
		direction,
		ball_size * randf_range(0.85, 1.15),
		trail_width_scale if trailed else 0.0,
		trail_time_scale,
		get_held_weapon_tip(muzzle) - muzzle
	)


func _update_visual(pellet: Dictionary, blend: float) -> void:
	var visual := pellet[&"visual"] as ShotgunPelletVisual
	if not is_instance_valid(visual):
		return
	var head: Vector3 = (pellet[&"previous"] as Vector3).lerp(pellet[&"position"], blend)
	visual.place(head, pellet[&"direction"])


func _on_damage_prepared(damage: DamageContext, target: Node) -> void:
	context.damage_prepared.emit(damage, target)


func _on_damage_applied(damage: DamageContext, target: Node, applied_hp: float) -> void:
	if applied_hp <= 0.0:
		return
	context.damage_applied.emit(damage, target, applied_hp)
	var at := global_position
	if target is Node3D:
		at = (target as Node3D).global_position + Vector3.UP * release_height
	var target_id := target.get_instance_id()
	if _kicked_targets.has(target_id):
		return
	# One burst, kick, hitstop and sound per target per shot, however many balls land.
	_kicked_targets[target_id] = true
	ShotgunFx.impact(get_parent(), at, damage.direction, damage.get_impact_scale())
	_kick_sprite(target, damage)
	get_node("/root/HitstopController").request_local(null, target as Node3D, hit_hitstop_seconds)
	_request_shake(hit_shake_pixels, fire_shake_seconds)
	if not _sounded_hit:
		_sounded_hit = true
		_play_sound(hit_sound, at, hit_volume_db, randf_range(0.8, 0.95))


func _kick_sprite(target: Node, damage: DamageContext) -> void:
	if not target is EnemyBase or not is_instance_valid((target as EnemyBase).visual.sprite):
		return
	var sprite: Sprite3D = (target as EnemyBase).visual.sprite
	var feedback := sprite.get_node_or_null("DaggerFeedback")
	if feedback == null:
		feedback = SPRITE_FEEDBACK.new()
		feedback.name = "DaggerFeedback"
		sprite.add_child(feedback)
	feedback.kick(damage.direction, hit_kick_distance, true, damage.get_impact_scale())


func _play_sound(stream: AudioStream, at: Vector3, volume_db: float, pitch: float) -> void:
	if stream == null:
		return
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play_sfx_3d(stream, at, volume_db, pitch)


func _request_shake(pixels: float, seconds: float) -> void:
	var shake := get_node_or_null("/root/ScreenShakeController")
	if shake != null and pixels > 0.0:
		shake.request(pixels, seconds)
