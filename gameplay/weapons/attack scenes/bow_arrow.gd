extends WeaponAttack
## One snapshotted arrow; swept collision prevents tunnelling through thin targets/walls.

const SPRITE_FEEDBACK: Script = preload("res://gameplay/weapons/dagger_sprite_feedback.gd")
const PUNCH_VFX: Script = preload("res://gameplay/weapons/dagger_impact_vfx.gd")
## Burst of a critical or killing arrow, thrown out past the target.
const PUNCH_COLOR := Color(0.45, 0.85, 1.0)
const PUNCH_SHOCKWAVE_SECONDS := 0.24
const PUNCH_SHOCKWAVE_STRENGTH := 0.01
const PUNCH_SHOCKWAVE_RADIUS_PIXELS := 130.0
const PUNCH_SHOCKWAVE_CHROMA := 0.6
const IMPACT_SOUND: AudioStream = preload("res://assets/audio/combat/storm_bow_hit.wav")
## Arrows of one volley landing closer together than this share one hit sound.
const VOLLEY_HIT_SOUND_GAP_MSEC := 60
const CURVE_SAMPLES: int = 32
## The shot is simulated from inside Foxy but drawn from the bow; both paths meet here.
const BOW_LEAD_FADE_METERS := 2.5
## The art's centre starts this far ahead of the bow, so its tail leaves the string.
const BOW_LEAD_FORWARD_METERS := 0.45
const SWEEP_CONTACT_MARGIN: float = 0.002
const MAX_SWEEP_CONTACTS: int = 64
const STORM_BURST: PackedScene = preload("res://gameplay/weapons/stormstring_burst.tscn")
const STORM_PARTICLES: PackedScene = preload(
	"res://gameplay/weapons/stormstring_flight_particles.tscn"
)

@export var hitbox: HitBox
@export_range(1.0, 60.0, 0.1) var speed: float = 26.0
@export_range(0.0, 3.0, 0.05) var release_height: float = 0.9
@export_range(0.1, 10.0, 0.1) var lifetime: float = 4.0

@export_group("Low Destructible Sweep")
## Low props, crab eggs and grounded fireflies are caught from the floor up to the arrow,
## so low targets are not missed solely because of the bow's release height.
@export_range(0.02, 1.0, 0.01, "suffix:m") var low_sweep_width: float = 0.14
## Reaches slightly below the shooter's feet for props sitting on a lower patch of floor.
@export_range(0.0, 1.0, 0.01, "suffix:m") var low_sweep_floor_margin: float = 0.2

@export_group("Stormstring Targeting")
## Full horizontal acquisition cone, centered on the aim direction and opening from the shooter.
@export_range(1.0, 360.0, 1.0) var homing_cone_degrees: float = 160.0
@export_range(0.0, 1.0, 0.01) var homing_acquire_delay: float = 0.12
## Flight left once an arrow locks on, so it never expires just short of its target.
@export_range(1.0, 60.0, 0.5, "suffix:m") var homing_chase_distance: float = 18.0
@export_range(1.0, 60.0, 0.5, "suffix:rad/s") var homing_turn_rate: float = 12.0
## Tightens the turn the longer an arrow chases, so it cannot circle a target forever.
@export_range(0.0, 200.0, 1.0, "suffix:rad/s²") var homing_turn_ramp: float = 60.0

@export_group("Hit Feedback")
@export var impact_scene: PackedScene = preload("res://gameplay/weapons/bow_impact_vfx.tscn")
@export_range(0.0, 0.1, 0.001) var hitstop_seconds: float = 0.045
@export_range(0.0, 8.0, 0.1) var hit_shake_pixels: float = 2.0
@export_range(0.0, 0.2, 0.005) var hit_kick_distance: float = 0.075
@export_range(0.1, 1.0, 0.05) var impact_scale: float = 0.5
@export var impact_charge_scale_bonus: float = 0.5
@export_range(0.0, 1.0, 0.01) var impact_base_strength: float = 0.35
@export_range(0.0, 1.0, 0.01) var impact_charge_strength_bonus: float = 0.4
@export var hit_charge_kick_bonus: float = 0.5
@export var hit_charge_hitstop_bonus: float = 0.5
@export var hit_charge_shake_bonus: float = 1.0
@export_range(0.0, 1.0, 0.01) var hit_shake_seconds: float = 0.12

## Shake of a critical or killing arrow, as a multiple of the normal hit shake.
@export_range(1.0, 3.0, 0.05) var punch_shake_multiplier: float = 1.8
## Share of the target's knockback a Stormstring volley applies, once per target.
@export_range(0.0, 2.0, 0.05) var volley_shove_scale: float = 0.8

@export_group("Release Feedback")
## Single shots only; a volley has its own release effects. Foxy is never frozen.
@export_range(0.0, 0.3, 0.01, "suffix:m") var release_recoil_meters: float = 0.1
@export_range(0.0, 8.0, 0.1) var release_shake_pixels: float = 3.0
@export_range(0.0, 0.5, 0.01, "suffix:s") var release_shake_seconds: float = 0.1

@export_group("Hit Particles")
@export
var hit_particles_scene: PackedScene = preload("res://gameplay/weapons/bow_hit_particles.tscn")
@export_range(1, 64, 1) var hit_particle_count: int = 28
@export_range(0, 32, 1) var hit_charge_particle_bonus: int = 12

@export_group("Shot Audio")
@export var shot_sound: AudioStream = preload("res://assets/audio/combat/storm_bow_release.wav")
@export_range(-80.0, 6.0, 1.0) var shot_volume_db: float = -11.0
@export_range(0.0, 0.3, 0.01) var shot_pitch_variation: float = 0.06

@export_group("Hit Audio")
@export var hit_sound: AudioStream = IMPACT_SOUND
@export_range(-80.0, 6.0, 1.0) var hit_volume_db: float = -12.0
@export var hit_charge_volume_bonus_db: float = 2.0
@export var hit_pitch_base: float = 1.15
@export var hit_charge_pitch_offset: float = -0.1

@export_group("Trail")
@export var trail_scene: PackedScene = preload("res://gameplay/weapons/bow_energy_trail.tscn")
## Blue fire ribbon behind every arrow, charged or not. Empty disables it.
@export
var fire_trail_scene: PackedScene = preload("res://assets/vfx/fire_trails/Blue_Fire_Trail.tscn")
## The fire trail is authored for slow, large effects; these shrink it to arrow size.
@export_range(0.05, 1.0, 0.01) var fire_trail_width_scale: float = 0.5
@export_range(0.05, 1.0, 0.01) var fire_trail_time_scale: float = 0.24
## Where the flame leaves the arrow art, in Arrow.png pixels: the back of the fletching, on the
## shaft line (the art points left).
@export var fire_trail_anchor_pixel: Vector2 = Vector2(1800, 618)

@export_group("Range Expiry")
@export_range(0.05, 0.5, 0.01) var expiry_fade_seconds: float = 0.18
@export_range(0.05, 0.5, 0.01) var expiry_effect_scale: float = 0.18

@export_group("Wall Hit")
@export_range(0.0, 2.0, 0.05) var wall_hold_seconds: float = 0.6
@export_range(0.05, 0.5, 0.01) var wall_fade_seconds: float = 0.22
@export_range(0.0, 2.0, 0.01) var wall_tip_distance: float = 0.55
@export var wall_hit_sound: AudioStream = IMPACT_SOUND
@export_range(-80.0, 6.0, 1.0) var wall_hit_volume_db: float = -23.0
@export var wall_particles_scene: PackedScene = preload(
	"res://gameplay/weapons/bow_wall_hit_particles.tscn"
)

## Storm look (trail, particles, burst, shove) given to an arrow that spends a full set of points.
@export_range(0.0, 1.0, 0.05) var empowered_energy_strength: float = 0.7

var curve_offset: float = 0.0
var curve_height: float = 0.0
var energy_strength: float = 0.0
var converge_on_target: bool = false
var arrival_seconds: float = 0.0
var storm_burst_state: Dictionary = {}
## Set by a volley, which plays one release sound for all of its arrows.
var silent_release: bool = false
var _start: Vector3
var _control: Vector3
var _control_end: Vector3
var _end: Vector3
var _trail: Node3D
var _flight_particles: GPUParticles3D
var _fire_trail: ProjectileFireTrail
var _curve_lengths: PackedFloat32Array = []
var _path_length: float = 0.0
var _floor_height: float = 0.0
var _low_sweep_shape := BoxShape3D.new()

var _travelled: float = 0.0
var _age: float = 0.0
var _finished: bool = false
var _previous_position: Vector3
var _sprite_offset: Vector3
var _bow_lead: Vector3
var _homing_target: Node3D
## Once true the arrow steers along _heading instead of following its release curve.
var _chasing: bool = false
var _heading: Vector3
var _chase_left: float = 0.0
var _chase_seconds: float = 0.0

@onready var _arrow_shape: CollisionShape3D = $HitBox/CollisionShape3D
@onready var _sprite: Sprite3D = $Sprite3D
@onready var _sprite_scale: Vector3 = _sprite.scale


func _ready() -> void:
	# The sprite already interpolates itself between physics steps in _process. The root is
	# included: an interpolated parent would draw the sprite a step behind its set position.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_sprite.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	hide()
	set_physics_process(false)
	hitbox.damage_prepared.connect(_on_damage_prepared)
	hitbox.damage_applied.connect(_on_damage_applied)


func validate() -> bool:
	return (
		is_instance_valid(hitbox)
		and speed > 0.0
		and lifetime > 0.0
		and trail_scene != null
		and impact_scene != null
	)


func activate() -> void:
	if context == null or not is_instance_valid(context.actor) or context.range_units <= 0.0:
		return
	super.activate()
	speed *= context.projectile_speed_multiplier
	if context.storm_empowered:
		energy_strength = maxf(energy_strength, empowered_energy_strength)
	if not silent_release:
		get_node("/root/AudioManager").play_sfx(
			shot_sound,
			shot_volume_db,
			1.0 + randf_range(-shot_pitch_variation, shot_pitch_variation)
		)
		_play_release_kick()
	show()
	global_position = context.actor.global_position + Vector3.UP * release_height
	_floor_height = context.actor.global_position.y - low_sweep_floor_margin
	look_at(global_position + context.direction, Vector3.UP)
	_sprite_offset = _sprite.position
	_update_sprite_angle(context.direction)
	_start = global_position
	_previous_position = global_position
	var bow := get_held_weapon_tip(_start)
	if bow != _start:
		_bow_lead = bow - _start + context.direction * BOW_LEAD_FORWARD_METERS
		_bow_lead -= global_basis * _sprite_offset
	_sprite.global_position = _drawn_position(_start) + global_basis * _sprite_offset
	_spawn_fire_trail()
	_end = _start + context.direction * context.range_units
	if converge_on_target and context.has_target:
		var offset := context.target_position - _start
		offset.y = 0.0
		_end = _start + offset.limit_length(context.range_units)
	_build_flight_path()
	if arrival_seconds > 0.0:
		speed = _path_length / arrival_seconds
	if energy_strength > 0.0:
		_trail = trail_scene.instantiate() as Node3D
		_trail.set("strength", energy_strength)
		get_parent().add_child(_trail)
		_trail.call("push_point", _drawn_position(global_position))
		_flight_particles = STORM_PARTICLES.instantiate() as GPUParticles3D
		get_parent().add_child(_flight_particles)
		_flight_particles.global_position = _drawn_position(global_position)
		_flight_particles.emitting = true
	_travelled = 0.0
	_age = 0.0
	_finished = false
	hitbox.scale = Vector3.ONE * context.hitbox_multiplier
	hitbox.begin_attack_with_context(context.create_damage_context())
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if not launched or _finished:
		return
	if not is_instance_valid(context.actor) or bool(context.actor.get("dead")):
		_finish_projectile()
		return
	_age += maxf(0.0, delta)
	_previous_position = global_position
	if converge_on_target and _age >= homing_acquire_delay:
		_update_homing(delta)
	var remaining := _chase_left if _chasing else _path_length - _travelled
	var distance := minf(speed * maxf(0.0, delta), remaining)
	var progress := 0.0
	var destination := global_position + _heading * distance
	if not _chasing:
		progress = _progress_at_distance(_travelled + distance)
		destination = _start.bezier_interpolate(_control, _control_end, _end, progress)
	if distance > 0.0:
		var collision := _sweep_arrow(destination)
		var low_prop := _sweep_low_target(destination)
		if (
			not low_prop.is_empty()
			and (
				collision.is_empty()
				or (
					global_position.distance_squared_to(low_prop.position)
					< global_position.distance_squared_to(collision.position)
				)
			)
		):
			collision = low_prop
		if not collision.is_empty():
			var impact_direction := (destination - global_position).normalized()
			global_position = collision.position
			if is_instance_valid(_trail):
				_trail.call("push_point", global_position)
			if collision.collider is HurtBox:
				hitbox.try_hit(collision.collider as HurtBox)
				_finish_projectile()
			else:
				_stick_in_wall(collision.normal, impact_direction)
			return
	global_position = destination
	var tangent := _heading
	if not _chasing:
		tangent = _start.bezier_derivative(_control, _control_end, _end, progress)
	if not tangent.is_zero_approx():
		look_at(global_position + tangent, Vector3.UP)
	if is_instance_valid(_trail):
		_trail.call("push_point", _drawn_position(global_position))
	if is_instance_valid(_flight_particles):
		_flight_particles.global_position = _drawn_position(global_position)
	_travelled += distance
	_chase_left -= distance
	var spent := _chase_left <= 0.0001 if _chasing else _travelled >= _path_length - 0.0001
	if spent or _age >= lifetime:
		_expire_projectile()


## Sweep the actual arrow volume, including initial overlaps and the final flight step.
## Area3D overlap signals arrive too late when an arrow expires in the same frame.
func _sweep_arrow(destination: Vector3) -> Dictionary:
	var motion := destination - global_position
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _arrow_shape.shape
	query.transform = _arrow_shape.global_transform
	query.collision_mask = CombatLayers.WORLD | CombatLayers.ENEMY_HURTBOX
	query.collide_with_areas = true
	query.margin = SWEEP_CONTACT_MARGIN
	if context.actor is CollisionObject3D:
		query.exclude = [(context.actor as CollisionObject3D).get_rid()]
	var space := get_world_3d().direct_space_state
	for _contact in range(MAX_SWEEP_CONTACTS):
		query.transform = _arrow_shape.global_transform
		query.motion = Vector3.ZERO
		var fraction := 0.0
		var overlaps := space.intersect_shape(query, MAX_SWEEP_CONTACTS)
		if overlaps.is_empty():
			query.motion = motion
			var fractions := space.cast_motion(query)
			if fractions[0] >= 1.0:
				return {}
			fraction = fractions[1]
			query.transform.origin += motion * fraction
			query.motion = Vector3.ZERO
			overlaps = space.intersect_shape(query, MAX_SWEEP_CONTACTS)
		var excluded := query.exclude.duplicate()
		# A gimmick's body stands inside its hurt box: touching both is a hit, not a wall.
		overlaps.sort_custom(
			func(first: Dictionary, second: Dictionary) -> bool:
				return first.collider is HurtBox and not second.collider is HurtBox
		)
		for overlap in overlaps:
			var hurtbox := overlap.collider as HurtBox
			if (
				hurtbox != null
				and (
					not hurtbox.enabled
					or not is_instance_valid(hurtbox.actor)
					or hurtbox.actor == context.actor
					or hurtbox.team == context.team
				)
			):
				excluded.append(hurtbox.get_rid())
				continue
			var contact := space.get_rest_info(query)
			return {
				"collider": overlap.collider,
				"position": global_position + motion * fraction,
				"normal": contact.get("normal", -motion.normalized()),
			}
		if excluded == query.exclude:
			return {}
		query.exclude = excluded
	return {}


## Returns {collider, position} for the nearest eligible low target below this step.
func _sweep_low_target(destination: Vector3) -> Dictionary:
	var motion := destination - global_position
	var height := global_position.y - _floor_height
	var horizontal := Vector3(motion.x, 0.0, motion.z)
	if height <= 0.0 or horizontal.is_zero_approx():
		return {}
	var width := low_sweep_width * context.hitbox_multiplier
	# One box spanning this frame's step, from the floor up to the arrow.
	_low_sweep_shape.size = Vector3(width, height, horizontal.length() + width)
	var center := global_position + motion * 0.5
	center.y = _floor_height + height * 0.5
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _low_sweep_shape
	query.transform = Transform3D(Basis.looking_at(horizontal, Vector3.UP), center)
	query.collision_mask = CombatLayers.ENEMY_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var heading := horizontal.normalized()
	var nearest := {}
	var nearest_along := INF
	for result in get_world_3d().direct_space_state.intersect_shape(query):
		var hurtbox := result.collider as HurtBox
		if (
			hurtbox == null
			or not hurtbox.enabled
			or not is_instance_valid(hurtbox.actor)
			or hurtbox.team == context.team
			or not (
				HarpoonThrust.is_scenery(hurtbox.actor)
				or hurtbox.actor is CrabEgg
				or hurtbox.actor is FireflyEnemy
			)
		):
			continue
		var along := heading.dot(hurtbox.global_position - global_position)
		if along < nearest_along:
			nearest_along = along
			nearest = {"collider": hurtbox}
	if nearest.is_empty():
		return {}
	var fraction := clampf(nearest_along / horizontal.length(), 0.0, 1.0)
	nearest["position"] = global_position + motion * fraction
	return nearest


func _build_flight_path() -> void:
	var forward := (_end - _start).normalized()
	var span := _start.distance_to(_end)
	var side := forward.cross(Vector3.UP)
	var width := clampf(curve_offset, -span * 0.45, span * 0.45)
	# Separate departure/convergence controls keep each lane on its own side of aim.
	_control = _start.lerp(_end, 0.24) + side * width + Vector3.UP * curve_height
	_control_end = _start.lerp(_end, 0.76) + side * width * 0.3
	_measure_flight_path()


func _measure_flight_path() -> void:
	_curve_lengths.clear()
	_curve_lengths.append(0.0)
	_path_length = 0.0
	var previous := _start
	for index in range(1, CURVE_SAMPLES + 1):
		var point := _start.bezier_interpolate(
			_control, _control_end, _end, float(index) / CURVE_SAMPLES
		)
		_path_length += previous.distance_to(point)
		_curve_lengths.append(_path_length)
		previous = point


func _find_homing_target() -> Node3D:
	var heading := context.direction
	heading.y = 0.0
	if heading.is_zero_approx():
		return null
	heading = heading.normalized()
	var min_dot := cos(deg_to_rad(clampf(homing_cone_degrees, 1.0, 360.0) * 0.5))
	var closest_distance := context.range_units * context.range_units
	var closest: Node3D
	var candidates := get_tree().get_nodes_in_group("enemy")
	candidates.append_array(get_tree().get_nodes_in_group("training_dummy"))
	var space := get_world_3d().direct_space_state
	for node in candidates:
		var target := node as Node3D
		if not _is_homing_target_valid(target):
			continue
		# The cone opens from Foxy, so an arrow that overshoots a close enemy still turns back.
		var from_shooter := target.global_position - _start
		from_shooter.y = 0.0
		var offset := target.global_position - global_position
		offset.y = 0.0
		var distance := offset.length_squared()
		if distance > closest_distance or distance < 0.0001:
			continue
		if heading.dot(from_shooter.normalized()) < min_dot:
			continue
		# Never lock through a wall; the arrow would only stick into it.
		if not HarpoonThrust.solid_hit(space, global_position, _aim_point(target)).is_empty():
			continue
		closest = target
		closest_distance = distance
	return closest


func _is_homing_target_valid(target: Node3D) -> bool:
	if (
		not is_instance_valid(target)
		or target.is_queued_for_deletion()
		or not target.is_inside_tree()
	):
		return false
	if target is EnemyBase:
		var enemy := target as EnemyBase
		return not enemy.dead and is_instance_valid(enemy.hurtbox) and enemy.hurtbox.enabled
	if target is BossBase:
		var boss := target as BossBase
		return not boss.dead and is_instance_valid(boss.hurtbox) and boss.hurtbox.enabled
	return target.is_in_group("training_dummy")


## Centre of the target's hit shape. A HurtBox's own origin sits at the feet, so aiming there
## drives the arrow into the floor short of the target.
func _aim_point(target: Node3D) -> Vector3:
	var hurtbox: HurtBox
	if target is EnemyBase:
		hurtbox = (target as EnemyBase).hurtbox
	elif target is BossBase:
		hurtbox = (target as BossBase).hurtbox
	if hurtbox != null:
		for child in hurtbox.get_children():
			if child is CollisionShape3D:
				return (child as CollisionShape3D).global_position
	return Vector3(target.global_position.x, _start.y, target.global_position.z)


func _update_homing(delta: float) -> void:
	if not is_instance_valid(_homing_target) or not _is_homing_target_valid(_homing_target):
		_homing_target = _find_homing_target()
	# Without a target a chasing arrow keeps its last heading; others keep their curve.
	if not is_instance_valid(_homing_target):
		return
	if not _chasing:
		_chasing = true
		_heading = -global_basis.z.normalized()
		_chase_left = homing_chase_distance
	_chase_seconds += delta
	var offset := _aim_point(_homing_target) - global_position
	if offset.is_zero_approx():
		return
	var desired := offset.normalized()
	# The last step points straight at the target so it cannot be skimmed past.
	if offset.length() <= speed * delta:
		_heading = desired
		return
	var axis := _heading.cross(desired)
	axis = Vector3.UP if axis.is_zero_approx() else axis.normalized()
	var turn := (homing_turn_rate + homing_turn_ramp * _chase_seconds) * delta
	_heading = _heading.rotated(axis, minf(turn, _heading.angle_to(desired)))


## Arc-length lookup avoids slowing at the bend and accelerating out of it.
func _progress_at_distance(distance: float) -> float:
	var low: int = 0
	var high: int = CURVE_SAMPLES
	while high - low > 1:
		var middle: int = floori(float(low + high) / 2.0)
		if _curve_lengths[middle] < distance:
			low = middle
		else:
			high = middle
	var segment: float = _curve_lengths[high] - _curve_lengths[low]
	var fraction := clampf((distance - _curve_lengths[low]) / maxf(segment, 0.0001), 0.0, 1.0)
	return (low + fraction) / CURVE_SAMPLES


## Where the art of a simulated point is drawn: from the bow at first, then on the real path.
func _drawn_position(point: Vector3) -> Vector3:
	var joined := smoothstep(0.0, BOW_LEAD_FADE_METERS, _start.distance_to(point))
	return point + _bow_lead * (1.0 - joined)


func _process(_delta: float) -> void:
	if launched and not _finished:
		_sprite.global_position = (
			_drawn_position(
				_previous_position.lerp(
					global_position, Engine.get_physics_interpolation_fraction()
				)
			)
			+ global_basis * _sprite_offset
		)
		_update_sprite_angle(-global_basis.z)
		if _fire_trail != null:
			_fire_trail.follow(_fire_trail_anchor())


func _on_damage_prepared(damage: DamageContext, target: Node) -> void:
	context.damage_prepared.emit(damage, target)


func _on_damage_applied(damage: DamageContext, target: Node, applied_hp: float) -> void:
	if _finished or applied_hp <= 0.0:
		return
	context.damage_applied.emit(damage, target, applied_hp)
	_play_hit_feedback(target, damage.get_impact_scale(), damage.is_critical)
	_finish_projectile()


func _play_release_kick() -> void:
	var heading := context.direction
	if context.actor is Player:
		var art: Node3D = (context.actor as Player).visual.get_art_node()
		if is_instance_valid(art):
			_sprite_feedback(art).kick(-heading, release_recoil_meters)
	get_node("/root/ScreenShakeController").request(
		release_shake_pixels, release_shake_seconds, -heading
	)


func _play_hit_feedback(target: Node, knockback_scale: float, critical: bool) -> void:
	var strength := clampf(energy_strength, 0.0, 1.0)
	var heading := context.direction
	var enemy := target as EnemyBase
	var hold := hitstop_seconds * (1.0 + strength * hit_charge_hitstop_bonus) * knockback_scale
	var punched := enemy != null and (critical or enemy.dead) and _claim_target(&"punched", enemy)
	if enemy != null and is_instance_valid(enemy.visual):
		var art: Node3D = enemy.visual.get_art_node()
		if is_instance_valid(art):
			_sprite_feedback(art).kick(
				heading,
				hit_kick_distance * (1.0 + strength * hit_charge_kick_bonus) * knockback_scale,
				true,
				knockback_scale,
				hold
			)
		if energy_strength > 0.0 and not enemy.dead and _claim_target(&"shoved", enemy):
			enemy.shove_from_last_hit(volley_shove_scale)
	if punched:
		_spawn_punch(heading, enemy.dead, knockback_scale)

	var impact := impact_scene.instantiate() as Node3D
	get_parent().add_child(impact)
	impact.global_position = global_position
	impact.call("set_aim", context.direction)
	impact.scale = (
		Vector3.ONE * impact_scale * (1.0 + strength * impact_charge_scale_bonus) * knockback_scale
	)
	impact.call("burst", impact_base_strength + strength * impact_charge_strength_bonus)
	_spawn_hit_particles(strength, knockback_scale)
	_spawn_storm_burst()
	if _claim_hit_sound():
		get_node("/root/AudioManager").play_sfx_3d(
			hit_sound,
			global_position,
			hit_volume_db + strength * hit_charge_volume_bonus_db + linear_to_db(knockback_scale),
			hit_pitch_base + strength * hit_charge_pitch_offset
		)
	# Ranged impacts briefly stop the target while the shooter remains responsive.
	get_node("/root/HitstopController").request_local(null, target as Node3D, hold)
	get_node("/root/ScreenShakeController").request(
		(
			hit_shake_pixels
			* (1.0 + strength * hit_charge_shake_bonus)
			* knockback_scale
			* (punch_shake_multiplier if punched else 1.0)
		),
		hit_shake_seconds,
		heading
	)


## The kick and flash live on the struck art, so they survive the arrow and share one overlay
## with melee hits.
func _sprite_feedback(art: Node3D) -> Node:
	var feedback := art.get_node_or_null("DaggerFeedback")
	if feedback == null:
		feedback = SPRITE_FEEDBACK.new()
		feedback.name = "DaggerFeedback"
		art.add_child(feedback)
	return feedback


## True the first time this shot (or its whole volley) claims `effect` on `enemy`.
func _claim_target(effect: StringName, enemy: Node) -> bool:
	var claimed: Dictionary = storm_burst_state.get_or_add(effect, {})
	if claimed.has(enemy.get_instance_id()):
		return false
	claimed[enemy.get_instance_id()] = true
	return true


func _spawn_punch(heading: Vector3, killed: bool, knockback_scale: float) -> void:
	var punch: Node3D = PUNCH_VFX.new()
	punch.setup(
		global_position,
		heading,
		PUNCH_COLOR,
		true,
		killed,
		knockback_scale,
		context.actor.global_position.y
	)
	get_parent().add_child(punch)
	# One wave per volley: a new request would restart the previous one.
	if storm_burst_state.has(&"waved"):
		return
	storm_burst_state[&"waved"] = true
	get_node("/root/ShockwaveController").request_world(
		global_position,
		PUNCH_SHOCKWAVE_SECONDS,
		PUNCH_SHOCKWAVE_STRENGTH * knockback_scale,
		PUNCH_COLOR,
		PUNCH_SHOCKWAVE_RADIUS_PIXELS,
		PUNCH_SHOCKWAVE_CHROMA
	)


func _claim_hit_sound() -> bool:
	if energy_strength <= 0.0:
		return true
	var now := Time.get_ticks_msec()
	var last := int(storm_burst_state.get("sound_msec", -VOLLEY_HIT_SOUND_GAP_MSEC))
	if now - last < VOLLEY_HIT_SOUND_GAP_MSEC:
		return false
	storm_burst_state["sound_msec"] = now
	return true


func _spawn_hit_particles(strength: float, impact_multiplier: float) -> void:
	if hit_particles_scene == null:
		return
	var particles := hit_particles_scene.instantiate() as GPUParticles3D
	particles.amount = hit_particle_count + roundi(strength * hit_charge_particle_bonus)
	var material := particles.process_material as ParticleProcessMaterial
	# Each burst owns its material so simultaneous hits can have different directions.
	material = material.duplicate() as ParticleProcessMaterial
	particles.process_material = material
	material.direction = (context.direction + Vector3.UP * 0.45).normalized()
	var power := (1.0 + strength * 0.4) * clampf(impact_multiplier, 0.75, 1.5)
	material.initial_velocity_min *= power
	material.initial_velocity_max *= power
	material.scale_min *= power
	material.scale_max *= power
	# Parent the emitter beside the projectile so its particles survive arrow cleanup.
	particles.finished.connect(particles.queue_free)
	get_parent().add_child(particles)
	particles.global_transform = Transform3D(Basis.IDENTITY, global_position)
	var camera := get_viewport().get_camera_3d()
	if is_instance_valid(camera):
		particles.global_position += camera.global_basis.z * 0.04
	particles.restart()
	particles.emitting = true


func _update_sprite_angle(direction: Vector3) -> void:
	var camera := get_viewport().get_camera_3d()
	if not is_instance_valid(camera):
		return
	var screen_x := direction.dot(camera.global_basis.x)
	var screen_y := direction.dot(camera.global_basis.y)
	if is_zero_approx(screen_x) and is_zero_approx(screen_y):
		return
	# Arrow.png points left in its source image, so flip its axis by PI.
	var angle := atan2(screen_y, screen_x) + PI
	# Set the world basis explicitly so the parent's heading cannot override the roll.
	_sprite.global_basis = (
		camera.global_basis.orthonormalized()
		* Basis(Vector3.BACK, angle)
		* Basis.from_scale(_sprite_scale)
	)


func _stick_in_wall(normal: Vector3, direction: Vector3) -> void:
	if _finished:
		return
	_finished = true
	_finish_flight_particles()
	hitbox.end_attack()
	set_physics_process(false)
	set_process(false)
	_update_sprite_angle(direction)
	# The source image's tip is left of its center; keep that tip at the contact.
	var tip_direction := -_sprite.global_basis.x.normalized()
	_sprite.global_position = global_position - tip_direction * wall_tip_distance + normal * 0.015
	# After the art is placed, so the flame ends at the stuck arrow's fletching.
	_release_fire_trail()
	if is_instance_valid(_trail):
		_trail.call("finish")
		_trail = null

	_spawn_wall_particles(normal)
	_spawn_storm_burst()
	if wall_hit_sound != null:
		get_node("/root/AudioManager").play_sfx_3d(
			wall_hit_sound, global_position, wall_hit_volume_db, 1.35
		)

	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	var fade := create_tween()
	fade.tween_interval(wall_hold_seconds)
	fade.tween_property(_sprite, "modulate:a", 0.0, wall_fade_seconds)
	fade.tween_callback(queue_free)


func _spawn_wall_particles(normal: Vector3) -> void:
	if wall_particles_scene == null:
		return
	var particles := wall_particles_scene.instantiate() as GPUParticles3D
	particles.emitting = false
	get_parent().add_child(particles)
	particles.global_position = global_position + normal * 0.04
	# Aim the emission cone away from the wall, including horizontal surfaces.
	var up := Vector3.FORWARD if absf(normal.dot(Vector3.UP)) > 0.98 else Vector3.UP
	particles.look_at(particles.global_position + normal, up)
	particles.restart()
	particles.emitting = true


func _expire_projectile() -> void:
	if _finished:
		return
	_finished = true
	_finish_flight_particles()
	hitbox.end_attack()
	set_physics_process(false)
	set_process(false)
	_sprite.global_position = global_position + global_basis * _sprite_offset
	_update_sprite_angle(-global_basis.z)
	_release_fire_trail()
	if converge_on_target:
		_spawn_storm_burst(true)
	if is_instance_valid(_trail):
		_trail.call("finish")
		_trail = null

	# Reuse the impact visuals as a small, quiet puff at the end of the flight.
	var puff := impact_scene.instantiate() as Node3D
	puff.set("ring_count", 0)
	puff.set("spark_count", 6)
	puff.set("burst_duration", expiry_fade_seconds + 0.06)
	puff.set("effect_brightness", 0.8)
	puff.set("light_base_energy", 0.0)
	puff.set("light_charge_energy_bonus", 0.0)
	get_parent().add_child(puff)
	puff.global_position = _sprite.global_position
	puff.scale = Vector3.ONE * expiry_effect_scale
	puff.call("set_aim", -global_basis.z)
	puff.call("burst", 0.05 + clampf(energy_strength, 0.0, 1.0) * 0.15)

	# Alpha scissor would clip the sprite abruptly instead of allowing a soft fade.
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	var fade := create_tween().set_parallel(true)
	fade.tween_property(_sprite, "modulate:a", 0.0, expiry_fade_seconds)
	fade.tween_property(_sprite, "scale", _sprite.scale * 0.65, expiry_fade_seconds)
	fade.chain().tween_callback(queue_free)


func _finish_projectile() -> void:
	if _finished:
		return
	_finished = true
	_finish_flight_particles()
	_release_fire_trail()
	hitbox.end_attack()
	set_physics_process(false)
	queue_free()


func _exit_tree() -> void:
	_finish_flight_particles()
	_release_fire_trail()
	if is_instance_valid(_trail):
		_trail.call("finish")
	if is_instance_valid(hitbox):
		hitbox.end_attack()


func _spawn_storm_burst(terminal_sound: bool = false) -> void:
	if energy_strength <= 0.0:
		return
	var now: int = Time.get_ticks_msec()
	if storm_burst_state.has("position"):
		var previous: Vector3 = storm_burst_state["position"]
		var previous_time: int = storm_burst_state["time"]
		# Six converging arrows share one large flash; individual hit feedback still plays.
		if now - previous_time < 120 and previous.distance_squared_to(global_position) < 0.64:
			return
	storm_burst_state["position"] = global_position
	storm_burst_state["time"] = now
	var burst := STORM_BURST.instantiate() as Node3D
	get_parent().add_child(burst)
	burst.global_position = global_position
	burst.call("burst", energy_strength)
	if terminal_sound:
		get_node("/root/AudioManager").play_sfx_3d(
			hit_sound, global_position, hit_volume_db - 2.0, 0.8
		)


func _spawn_fire_trail() -> void:
	if fire_trail_scene == null:
		return
	_fire_trail = ProjectileFireTrail.new(
		fire_trail_scene,
		get_parent(),
		_fire_trail_anchor(),
		fire_trail_width_scale,
		fire_trail_time_scale
	)


## Leaves the flame's head where the arrow art ended up.
func _release_fire_trail() -> void:
	if _fire_trail == null:
		return
	_fire_trail.release(_fire_trail_anchor())
	_fire_trail = null


## The fletching end of the drawn arrow in world space. The sprite is a camera-facing quad offset
## from this node, so the flame must follow the art rather than the flight point.
func _fire_trail_anchor() -> Vector3:
	var texture_size := _sprite.texture.get_size()
	var local := Vector3(
		(fire_trail_anchor_pixel.x - texture_size.x * 0.5) * _sprite.pixel_size,
		(texture_size.y * 0.5 - fire_trail_anchor_pixel.y) * _sprite.pixel_size,
		0.0
	)
	return _sprite.global_transform * (local + Vector3(_sprite.offset.x, _sprite.offset.y, 0.0))


func _finish_flight_particles() -> void:
	if not is_instance_valid(_flight_particles):
		return
	_flight_particles.emitting = false
	_flight_particles.get_node("HeadGlint").hide()
	var fade := _flight_particles.create_tween()
	fade.tween_interval(_flight_particles.lifetime)
	fade.tween_callback(_flight_particles.queue_free)
	_flight_particles = null
