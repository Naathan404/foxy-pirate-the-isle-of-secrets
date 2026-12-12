class_name ShotgunBroadside
extends WeaponAttack
## Shotgun skill: both barrels packed with powder. During windup sparks are drawn into the
## muzzle over a pulsing cone telegraph; on release one cone blast hits every enemy in range
## once, with heavy damage, stagger and knockback that fall off with distance. The kick
## shoves Foxy backwards. Walls block the blast; it never hits through them.

const FX_SHADER: Shader = preload("res://gameplay/weapons/shotgun_fx.gdshader")
const SPRITE_FEEDBACK: Script = preload("res://gameplay/weapons/dagger_sprite_feedback.gd")
const MAX_TARGETS := 48
const TARGET_HEIGHT_UNITS := 0.9
## Longest the charge's own particle burst is kept alive.
const CHARGE_FX_SECONDS := 2.0
const CHARGE_DIM_FADE_SECONDS := 0.9
## The charge glow is drawn this much nearer the camera, clear of the barrel and the ground.
const CHARGE_LIFT_UNITS := 0.8
## The screen ripple starts this far past the barrel, so it does not bend Foxy or the gun.
const RIPPLE_FORWARD_UNITS := 2.0

@export var hitbox: HitBox

@export_group("Blast")
## Full horizontal width of the blast cone.
@export_range(10.0, 160.0, 1.0, "suffix:°") var cone_degrees: float = 70.0
## Targets whose hurtbox edge reaches into the cone are still caught.
@export_range(0.0, 2.0, 0.05, "suffix:u") var target_radius_allowance: float = 0.45
@export_range(0.0, 1.0, 0.01) var full_damage_fraction: float = 0.35
@export_range(0.05, 1.0, 0.01) var far_damage_multiplier: float = 0.6
## Knockback on top of the forge multiplier; normal enemy hits use 1.
@export_range(0.0, 10.0, 0.1) var knockback: float = 3.4
@export_range(0.0, 3.0, 0.05, "suffix:u") var release_height: float = 0.85
@export_range(0.0, 2.0, 0.05, "suffix:u") var muzzle_forward: float = 0.8

@export_group("Recoil")
@export_range(0.0, 30.0, 0.5, "suffix:u/s") var recoil_speed: float = 22.0
@export_range(0.0, 1.0, 0.01, "suffix:s") var recoil_seconds: float = 0.34

@export_group("Shot Visuals")
## Small balls fanned across the whole cone.
@export_range(0, 48, 1) var visual_pellet_count: int = 7
## Cannon-sized balls leading the volley; each ends in a full explosion.
@export_range(0, 8, 1) var heavy_ball_count: int = 3
@export_range(1.0, 120.0, 1.0, "suffix:u/s") var visual_pellet_speed: float = 17.0
@export_range(0.05, 2.0, 0.01, "suffix:u") var pellet_size: float = 0.88
@export_range(0.05, 2.0, 0.01, "suffix:u") var heavy_ball_size: float = 1.8
@export_range(0.0, 2.0, 0.01) var pellet_trail_width: float = 0.75
@export_range(0.0, 2.0, 0.01) var heavy_trail_width: float = 1.35
@export_range(0.02, 1.0, 0.01) var trail_time_scale: float = 0.24

@export_group("Charge")
## Flames that spiral into the muzzle during windup.
@export_range(0, 12, 1) var charge_trail_count: int = 3
@export_range(0.2, 5.0, 0.1, "suffix:u") var charge_orbit_radius: float = 2.1
@export_range(0.0, 1.0, 0.01) var charge_dim_strength: float = 0.66
@export_range(0.05, 1.0, 0.01, "suffix:s") var charge_ring_interval_seconds: float = 0.18

@export_group("Windup")
@export var telegraph_color: Color = Color(1.0, 0.42, 0.16, 0.9)
## 1 draws the telegraph as pure light; lower values also tint the ground beneath it.
@export_range(0.0, 1.0, 0.01) var telegraph_glow: float = 0.45
@export_range(0.0, 1.0, 0.01, "suffix:s") var spark_interval_seconds: float = 0.07
@export_range(0.0, 8.0, 0.1) var windup_shake_pixels: float = 1.4

@export_group("Feel")
@export_range(0.0, 20.0, 0.5) var fire_shake_pixels: float = 14.0
@export_range(0.0, 1.0, 0.01, "suffix:s") var fire_shake_seconds: float = 0.42
@export_range(0.0, 0.2, 0.005, "suffix:s") var hit_hitstop_seconds: float = 0.13
@export_range(0.0, 1.0, 0.01) var flash_opacity: float = 0.42
@export var flash_color: Color = Color(1.0, 0.58, 0.2)
@export_range(0.0, 0.05, 0.001) var shockwave_strength: float = 0.03
## Seconds hurt enemies keep burning as they are thrown back.
@export_range(0.0, 3.0, 0.05, "suffix:s") var burn_seconds: float = 0.65
## Slow-motion camera preset of CombatMomentController played on release; empty disables it.
@export var combat_moment: StringName = &"broadside"
@export var blast_text: String = "KA-BOOM!"
@export var boom_sound: AudioStream = preload("res://assets/audio/combat/shotgun_fire.wav")
@export var fire_sound: AudioStream = preload("res://assets/audio/combat/shotgun_broadside.wav")
@export_range(-40.0, 6.0, 0.5, "suffix:dB") var fire_volume_db: float = -7.0
@export var charge_sound: AudioStream = preload("res://assets/audio/combat/shotgun_fuse.wav")
@export_range(-40.0, 6.0, 0.5, "suffix:dB") var charge_volume_db: float = -6.0

var _telegraph: MeshInstance3D
var _muzzle_glow: MeshInstance3D
var _windup_elapsed := 0.0
var _spark_timer := 0.0
var _gathering: Array[Dictionary] = []
var _balls: Array[Dictionary] = []
var _charge_trails: Array[ProjectileFireTrail] = []
var _dim: ShotgunScreenDim
var _charge_ball: ShotgunPelletVisual
var _charge_fx: ShotgunFx
var _ring_timer := 0.0
var _floor_y := 0.0
var _hit_any := false


func _ready() -> void:
	set_process(false)
	if is_instance_valid(hitbox):
		hitbox.damage_prepared.connect(_on_damage_prepared)
		hitbox.damage_applied.connect(_on_damage_applied)


func validate() -> bool:
	return is_instance_valid(hitbox) and cone_degrees > 0.0


func begin_windup() -> void:
	if context == null or not is_instance_valid(context.actor):
		return
	_floor_y = context.actor.global_position.y
	_telegraph = _make_quad(ShotgunFx.Shape.TELEGRAPH, ShotgunFx.Orient.FLAT, telegraph_color)
	var material := _telegraph.material_override as ShaderMaterial
	material.set_shader_parameter("cone_half_angle", deg_to_rad(cone_degrees) * 0.5)
	# Partly opaque so the warning still reads on bright sand.
	material.set_shader_parameter("additive", telegraph_glow)
	_muzzle_glow = _make_quad(ShotgunFx.Shape.GLOW, ShotgunFx.Orient.BILLBOARD, ShotgunFx.FIRE)
	_windup_elapsed = 0.0
	_spark_timer = 0.0
	_begin_charge_effects()
	_play_sound(charge_sound, context.actor.global_position, charge_volume_db, 1.0)
	_update_windup_visuals(0.0)
	set_process(true)


func tick_windup(delta: float) -> void:
	if context == null or not is_instance_valid(context.actor):
		return
	_windup_elapsed += delta
	_spark_timer -= delta
	if _spark_timer <= 0.0:
		_spark_timer = spark_interval_seconds
		_spawn_gathering_spark()
		_spawn_rising_ember()
	_ring_timer -= delta
	if _ring_timer <= 0.0:
		_ring_timer = charge_ring_interval_seconds
		_spawn_gathering_ring()
	var shake := get_node_or_null("/root/ScreenShakeController")
	if shake != null and windup_shake_pixels > 0.0:
		shake.request(windup_shake_pixels * _windup_progress(), 0.06)


func activate() -> void:
	if context == null or not is_instance_valid(context.actor):
		return
	super.activate()
	_clear_windup_visuals()
	var actor := context.actor
	var forward := _forward()
	_floor_y = actor.global_position.y
	var muzzle := _muzzle()
	global_position = muzzle
	var half_angle := deg_to_rad(cone_degrees) * 0.5
	var fx := ShotgunFx.broadside_blast(
		get_parent(),
		get_held_weapon_tip(muzzle),
		forward,
		_floor_y,
		context.range_units,
		half_angle
	)
	_spawn_volley(muzzle, forward, half_angle)
	_play_aftershocks(fx, muzzle, forward)
	_blast_targets(muzzle, forward, half_angle)
	_recoil(actor, forward)
	CharmFeel.shake(self, fire_shake_pixels, fire_shake_seconds)
	CharmFeel.flash(self, flash_color, flash_opacity, 0.22, 2)
	var ripple := muzzle + forward * RIPPLE_FORWARD_UNITS
	CharmFeel.shockwave(self, ripple, flash_color, 380.0, shockwave_strength, 0.6)
	ShotgunFx.shout(get_parent(), muzzle + Vector3.UP * 2.2 + forward * 1.5, blast_text)
	ShotgunFx.trail_behind(get_parent(), actor, recoil_seconds + 0.12, true)
	_play_moment()
	_play_sound(fire_sound, muzzle, fire_volume_db, randf_range(0.95, 1.03))
	set_process(true)


func cancel() -> void:
	_clear_windup_visuals()
	super.cancel()


## Nothing of the charge or the volley may outlive the attack if it is torn down early.
func _exit_tree() -> void:
	_clear_windup_visuals()
	for ball: Dictionary in _balls:
		var visual := ball[&"visual"] as ShotgunPelletVisual
		if is_instance_valid(visual) and visual.is_inside_tree():
			visual.retire()
	_balls.clear()


func _process(delta: float) -> void:
	if not launched:
		_update_windup_visuals(delta)
		return
	for index in range(_balls.size() - 1, -1, -1):
		if not _advance_ball(_balls[index], delta):
			_balls.remove_at(index)
	if _balls.is_empty() and not is_instance_valid(_dim):
		set_process(false)
		queue_free()


func _forward() -> Vector3:
	var forward := Vector3(context.direction.x, 0.0, context.direction.z)
	return forward.normalized() if not forward.is_zero_approx() else Vector3.BACK


func _muzzle() -> Vector3:
	var actor := context.actor
	return actor.global_position + Vector3.UP * release_height + _forward() * muzzle_forward


func _windup_progress() -> float:
	var windup := 0.0
	var controller := context.actor.get("weapon_controller") as WeaponController
	if is_instance_valid(controller):
		windup = controller.get_attack_windup_duration()
	return clampf(_windup_elapsed / windup, 0.0, 1.0) if windup > 0.0 else 1.0


func _update_windup_visuals(delta: float) -> void:
	if context == null or not is_instance_valid(context.actor):
		return
	var progress := _windup_progress()
	var forward := _forward()
	var muzzle := get_held_weapon_tip(_muzzle(), CHARGE_LIFT_UNITS)
	if is_instance_valid(_telegraph):
		var radius := context.range_units
		var ground := Vector3(muzzle.x, _floor_y + 0.03, muzzle.z)
		var basis := Basis(forward, Vector3.UP.cross(forward).normalized(), Vector3.UP)
		_telegraph.global_transform = Transform3D(
			basis * Basis.from_scale(Vector3(radius * 2.0, radius * 2.0, 1.0)), ground
		)
		var material := _telegraph.material_override as ShaderMaterial
		material.set_shader_parameter("progress", progress)
		material.set_shader_parameter("opacity", smoothstep(0.0, 0.25, progress))
	if is_instance_valid(_muzzle_glow):
		var pulse := 1.0 + sin(_windup_elapsed * 40.0) * 0.12
		var size := lerpf(0.2, 1.1, progress * progress) * pulse
		_muzzle_glow.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * size), muzzle)
		var material := _muzzle_glow.material_override as ShaderMaterial
		material.set_shader_parameter("opacity", 0.4 + progress * 0.6)
		material.set_shader_parameter("brightness", 1.0 + progress * 1.5)
	_update_charge_effects(progress, muzzle, forward)
	for index in range(_gathering.size() - 1, -1, -1):
		var spark := _gathering[index]
		spark[&"age"] = float(spark[&"age"]) + delta
		var t := clampf(float(spark[&"age"]) / float(spark[&"life"]), 0.0, 1.0)
		var node := spark[&"node"] as MeshInstance3D
		if t >= 1.0 or not is_instance_valid(node):
			if is_instance_valid(node):
				node.queue_free()
			_gathering.remove_at(index)
			continue
		# Sparks spiral in towards the muzzle along an ease-in curve.
		var offset: Vector3 = spark[&"offset"]
		var eased := t * t
		var swirl := offset.rotated(Vector3.UP, eased * 2.4) * (1.0 - eased)
		var at := muzzle + swirl
		var travel := (muzzle - at).normalized() if not swirl.is_zero_approx() else forward
		node.global_transform = Transform3D(
			Basis(travel * 0.35, Vector3.UP * 0.05, travel.cross(Vector3.UP)), at
		)
		var material := node.material_override as ShaderMaterial
		material.set_shader_parameter("opacity", sin(t * PI))


func _spawn_gathering_spark() -> void:
	var node := _make_quad(ShotgunFx.Shape.STREAK, ShotgunFx.Orient.AXIS, ShotgunFx.FIRE)
	(node.material_override as ShaderMaterial).set_shader_parameter("additive", telegraph_glow)
	var direction := Vector3(randf_range(-1.0, 1.0), randf_range(0.1, 1.0), randf_range(-1.0, 1.0))
	(
		_gathering
		. append(
			{
				&"node": node,
				&"offset": direction.normalized() * randf_range(0.9, 1.6),
				&"age": 0.0,
				&"life": randf_range(0.18, 0.3),
			}
		)
	)


func _clear_windup_visuals() -> void:
	for node: Node in [_telegraph, _muzzle_glow]:
		if is_instance_valid(node):
			node.queue_free()
	_telegraph = null
	_muzzle_glow = null
	_end_charge_effects()
	for spark: Dictionary in _gathering:
		if is_instance_valid(spark[&"node"]):
			(spark[&"node"] as Node).queue_free()
	_gathering.clear()


## One hit per enemy inside the cone and within range, unless a wall stands in the way.
func _blast_targets(muzzle: Vector3, forward: Vector3, half_angle: float) -> void:
	var space := get_world_3d().direct_space_state
	var sphere := SphereShape3D.new()
	sphere.radius = context.range_units + target_radius_allowance
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY, muzzle)
	query.collision_mask = CombatLayers.ENEMY_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var origin := Vector3(muzzle.x, 0.0, muzzle.z) - forward * muzzle_forward
	var hit_actors: Dictionary[int, bool] = {}
	for result in space.intersect_shape(query, MAX_TARGETS):
		var hurtbox := result.collider as HurtBox
		if hurtbox == null or not _is_valid_target(hurtbox):
			continue
		var actor_id := hurtbox.actor.get_instance_id()
		if hit_actors.has(actor_id):
			continue
		var offset := Vector3(hurtbox.global_position.x, 0.0, hurtbox.global_position.z) - origin
		var distance := offset.length()
		if distance > context.range_units + target_radius_allowance:
			continue
		if distance > 0.05:
			var allowance := atan2(target_radius_allowance, distance)
			if absf(forward.signed_angle_to(offset, Vector3.UP)) > half_angle + allowance:
				continue
		var target_point := hurtbox.global_position
		target_point.y = _floor_y + TARGET_HEIGHT_UNITS
		if not HarpoonThrust.solid_hit(space, muzzle - forward * 0.3, target_point).is_empty():
			continue
		hit_actors[actor_id] = true
		_hit(hurtbox, distance, offset)


func _is_valid_target(hurtbox: HurtBox) -> bool:
	return (
		hurtbox.enabled
		and is_instance_valid(hurtbox.actor)
		and hurtbox.actor != context.actor
		and hurtbox.team != context.team
	)


func _hit(hurtbox: HurtBox, distance: float, offset: Vector3) -> void:
	var full := context.range_units * full_damage_fraction
	var t := clampf((distance - full) / maxf(0.01, context.range_units - full), 0.0, 1.0)
	var damage := context.create_damage_context()
	damage.base_amount_hp = context.damage_hp * lerpf(1.0, far_damage_multiplier, t)
	damage.amount_hp = damage.base_amount_hp
	damage.knockback_multiplier = context.knockback_multiplier * knockback
	# Push even enemies whose hit state would not move them; direction is away from Foxy.
	damage.charm_push = true
	damage.emphasize_popup = true
	if not offset.is_zero_approx():
		damage.direction = offset.normalized()
	if hitbox.begin_attack_with_context(damage):
		hitbox.try_hit(hurtbox)
	hitbox.end_attack()


func _recoil(actor: Node3D, forward: Vector3) -> void:
	if recoil_speed <= 0.0 or not actor.has_method("apply_environment_push"):
		return
	actor.call("apply_environment_push", -forward, recoil_speed, recoil_seconds)


## The visible volley: heavy balls down the middle, a swarm of small ones across the cone.
func _spawn_volley(muzzle: Vector3, forward: Vector3, half_angle: float) -> void:
	for index in heavy_ball_count:
		var spread := 0.0
		if heavy_ball_count > 1:
			spread = lerpf(-0.55, 0.55, float(index) / float(heavy_ball_count - 1))
		_add_ball(muzzle, forward.rotated(Vector3.UP, spread * half_angle), true)
	for index in visual_pellet_count:
		var lane := (float(index) + randf_range(0.15, 0.85)) / float(visual_pellet_count)
		_add_ball(muzzle, forward.rotated(Vector3.UP, lerpf(-half_angle, half_angle, lane)), false)


func _add_ball(muzzle: Vector3, direction: Vector3, heavy: bool) -> void:
	var limit := context.range_units * (1.0 if heavy else randf_range(0.75, 1.08))
	var wall := HarpoonThrust.solid_hit(
		get_world_3d().direct_space_state, muzzle, muzzle + direction * limit
	)
	if not wall.is_empty():
		limit = muzzle.distance_to(wall.position)
	var visual := ShotgunPelletVisual.create(
		get_parent(),
		muzzle,
		direction,
		heavy_ball_size if heavy else pellet_size * randf_range(0.8, 1.15),
		heavy_trail_width if heavy else pellet_trail_width,
		trail_time_scale,
		get_held_weapon_tip(muzzle) - muzzle
	)
	(
		_balls
		. append(
			{
				&"visual": visual,
				&"origin": muzzle,
				&"direction": direction,
				&"speed": visual_pellet_speed * (0.85 if heavy else randf_range(0.85, 1.25)),
				&"limit": limit,
				&"travelled": 0.0,
				&"heavy": heavy,
			}
		)
	)


## Moves one ball; returns false once it has burst at the end of its flight.
func _advance_ball(ball: Dictionary, delta: float) -> bool:
	var visual := ball[&"visual"] as ShotgunPelletVisual
	if not is_instance_valid(visual):
		return false
	var limit := float(ball[&"limit"])
	var travelled := minf(limit, float(ball[&"travelled"]) + float(ball[&"speed"]) * delta)
	ball[&"travelled"] = travelled
	var direction: Vector3 = ball[&"direction"]
	var at := (ball[&"origin"] as Vector3) + direction * travelled
	visual.place(at, direction)
	if travelled < limit:
		return true
	if bool(ball[&"heavy"]):
		ShotgunFx.explosion(get_parent(), at, _floor_y, 1.35)
	else:
		ShotgunFx.pop(get_parent(), at, 1.15)
	visual.retire()
	return false


func _begin_charge_effects() -> void:
	_ring_timer = 0.0
	_dim = ShotgunScreenDim.create(self)
	var muzzle := get_held_weapon_tip(_muzzle(), CHARGE_LIFT_UNITS)
	_charge_fx = ShotgunFx.create_empty(get_parent(), muzzle, _floor_y, CHARGE_FX_SECONDS)
	_charge_ball = ShotgunPelletVisual.create(get_parent(), muzzle, _forward(), 0.05, 0.0, 0.0)
	for index in charge_trail_count:
		var start := _orbit_point(index, 0.0, muzzle)
		_charge_trails.append(ShotgunPelletVisual.make_trail(get_parent(), start, 0.55, 0.22))


## Flames spiral into the muzzle, the packed shot swells and the world darkens around them.
func _update_charge_effects(progress: float, muzzle: Vector3, forward: Vector3) -> void:
	if is_instance_valid(_dim):
		_dim.set_strength(charge_dim_strength * smoothstep(0.0, 0.7, progress))
	if is_instance_valid(_charge_ball):
		var jitter := Vector3(randf(), randf(), randf()) * 0.05 * progress
		_charge_ball.set_size(lerpf(0.2, 1.15, progress * progress))
		_charge_ball.place(muzzle + jitter, forward)
	for index in _charge_trails.size():
		_charge_trails[index].follow(_orbit_point(index, progress, muzzle))


func _orbit_point(index: int, progress: float, muzzle: Vector3) -> Vector3:
	var phase := TAU * float(index) / float(maxi(1, charge_trail_count))
	var angle := phase + progress * 7.5
	var radius := charge_orbit_radius * (1.0 - progress * progress)
	var height := sin(angle * 1.7 + phase) * radius * 0.35
	return muzzle + Vector3(cos(angle) * radius, height, sin(angle) * radius)


## Releases everything the charge owns; the screen brightens again behind the blast.
func _end_charge_effects() -> void:
	if is_instance_valid(_dim):
		_dim.release(CHARGE_DIM_FADE_SECONDS)
	if is_instance_valid(_charge_ball) and _charge_ball.is_inside_tree():
		_charge_ball.retire()
	_charge_ball = null
	_charge_fx = null
	for trail in _charge_trails:
		trail.abandon()
	_charge_trails.clear()


func _spawn_gathering_ring() -> void:
	if not is_instance_valid(_charge_fx):
		return
	var at := context.actor.global_position + Vector3.UP * ShotgunFx.GROUND_LIFT_UNITS
	var size := charge_orbit_radius * 2.4
	var ring := _charge_fx.add_ground_ring(at, 0.24, size, size, 0.5)
	ring[&"reverse"] = true


func _spawn_rising_ember() -> void:
	if not is_instance_valid(_charge_fx):
		return
	var angle := randf() * TAU
	var at := context.actor.global_position
	at += Vector3(cos(angle), 0.1, sin(angle)) * randf_range(0.4, 1.5)
	_charge_fx.add_ember(at, Vector3.UP * randf_range(2.0, 4.5), randf_range(0.3, 0.6))


## Two heavier jolts and low booms follow the explosion rows down the cone.
func _play_aftershocks(fx: ShotgunFx, muzzle: Vector3, forward: Vector3) -> void:
	if not is_instance_valid(fx):
		return
	for step in 2:
		var at := muzzle + forward * context.range_units * (0.45 + step * 0.4)
		fx.schedule(
			0.09 + step * 0.13,
			func() -> void:
				CharmFeel.shake(fx, fire_shake_pixels * (0.65 - step * 0.2), 0.18)
				CharmFeel.sound(fx, boom_sound, at, fire_volume_db - 4.0, 0.62 + step * 0.1)
		)


func _play_moment() -> void:
	var moments := get_node_or_null("/root/CombatMomentController")
	if moments != null and not combat_moment.is_empty():
		moments.request(combat_moment, get_viewport().get_camera_3d())


func _make_quad(shape: ShotgunFx.Shape, orient: ShotgunFx.Orient, tint: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = ShotgunFx.shared_quad
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = FX_SHADER
	material.set_shader_parameter("shape", shape)
	material.set_shader_parameter("orient", orient)
	material.set_shader_parameter("color", tint)
	material.set_shader_parameter("seed", randf() * 10.0)
	material.set_shader_parameter("brightness", 1.3)
	node.material_override = material
	add_child(node)
	return node


func _on_damage_prepared(damage: DamageContext, target: Node) -> void:
	context.damage_prepared.emit(damage, target)


func _on_damage_applied(damage: DamageContext, target: Node, applied_hp: float) -> void:
	if applied_hp <= 0.0:
		return
	context.damage_applied.emit(damage, target, applied_hp)
	var at := global_position
	if target is Node3D:
		at = (target as Node3D).global_position + Vector3.UP * release_height
	ShotgunFx.impact(get_parent(), at, damage.direction, 2.2)
	if target is Node3D and burn_seconds > 0.0:
		ShotgunFx.trail_behind(get_parent(), target as Node3D, burn_seconds, false)
	if target is EnemyBase and is_instance_valid((target as EnemyBase).visual.sprite):
		var sprite: Sprite3D = (target as EnemyBase).visual.sprite
		var feedback := sprite.get_node_or_null("DaggerFeedback")
		if feedback == null:
			feedback = SPRITE_FEEDBACK.new()
			feedback.name = "DaggerFeedback"
			sprite.add_child(feedback)
		feedback.kick(damage.direction, 0.22, true, damage.get_impact_scale())
	if not _hit_any:
		_hit_any = true
		CharmFeel.hitstop(self, hit_hitstop_seconds, target)


func _play_sound(stream: AudioStream, at: Vector3, volume_db: float, pitch: float) -> void:
	if stream == null:
		return
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play_sfx_3d(stream, at, volume_db, pitch)
