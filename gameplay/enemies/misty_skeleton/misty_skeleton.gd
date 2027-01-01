# gdlint: disable=max-public-methods
class_name MistySkeleton
extends EnemyBase
## Lantern bearer of Misty Swamp. It guards no post and hides in the mist as a soul flame that
## nothing can touch. It takes shape only to attack from afar, each time from another side.

## BONE_WALL comes down across the way of its target, BONE_RING breaks out around itself.
enum Attack { GRASP, BONE_WALL, BONE_RING }

const EXPOSED_SOUND := preload("res://assets/audio/enemies/bone_rattle.wav")
const EXPOSED_VOLUME_DB := -6.0
const EXPOSED_HIT_SHAKE := Vector2(5.0, 0.12)
const REPEAT_CHANCE := 0.25
## A run shorter than this teaches nothing about how its target dodges.
const MIN_LESSON_METERS := 1.5
const MIN_LEAD_SHARE := 0.15
## It comes out of the mist beside where its target will be this much later.
const FLANK_LEAD_SECONDS := 0.8
const TARGET_VELOCITY_RESPONSE := 7.0
## The marks across the way bend back around the target by this much per step to the side.
const WALL_BEND_METERS := 0.35
## Nearer marks than this, in radii, would only cover each other.
const RETREAT_MIN_RADII := 2.2
const CHEST_HEIGHT_METERS := 1.1
## What it can slip away into.
const FLIGHT_STATES: Array[StringName] = [&"drift", &"mirage"]
## Above the stagger of the same cut.
const SLIP_PRIORITY := 61
## States that may keep it hidden in the mist; any other one brings the body back.
const MIST_STATES: Array[StringName] = [&"Stalk", &"Drift", &"Attack", &"Mirage"]

## Physics frame from which the next Misty Skeleton may attack, shared by all of them.
static var _next_group_attack_frame := 0

@export_group("Detection")
@export_range(0.1, 50.0, 0.1, "suffix:m") var detection_radius := 11.0
## Once it has noticed its target it only loses it beyond this distance.
@export_range(0.1, 60.0, 0.1, "suffix:m") var pursuit_radius := 18.0
## It stands and looks at a target it has just noticed for this long before it hunts it.
@export_range(0.0, 5.0, 0.05, "suffix:s") var notice_duration := 0.4

@export_group("Movement")
## It attacks from as far as this, as the strikes come out of the ground at its target.
@export_range(1.0, 30.0, 0.1, "suffix:m") var attack_range := 11.0
@export_range(0.2, 5.0, 0.1, "suffix:s") var wander_walk_seconds := 1.8
@export_range(0.0, 5.0, 0.1, "suffix:s") var wander_pause_seconds := 1.6
## Without a target it drifts to a new spot this often, each time from where it is now.
@export_range(1.0, 30.0, 0.5, "suffix:s") var wander_drift_interval := 3.5

@export_group("Mist Drift")
@export_range(1.0, 30.0, 0.1, "suffix:m/s") var drift_speed := 8.0
@export_range(0.05, 2.0, 0.05, "suffix:s") var dissolve_duration := 0.95
@export_range(0.05, 2.0, 0.05, "suffix:s") var reform_duration := 0.6
## How far it swings out to the sides on its way, as a share of the distance.
@export_range(0.0, 1.0, 0.05) var drift_swing := 0.45
## How often it flies on to yet another side although it could attack.
@export_range(0.0, 1.0, 0.05) var feint_chance := 0.2
## How far from the target it takes shape.
@export_range(1.5, 15.0, 0.1, "suffix:m") var flank_distance := 8.0
## With more cooldown left than this, it flies to yet another side before it attacks.
@export_range(0.1, 5.0, 0.1, "suffix:s") var haunt_seconds := 0.9

## Near a target it does not stay a flame for longer than about this, so that it can be fought.
@export_range(0.5, 10.0, 0.1, "suffix:s") var mist_limit := 2.4

@export_group("Slip Away")
## Cut this often since it took shape, it melts away instead of standing there. A strike that is
## already marked comes down all the same.
@export_range(1, 20, 1) var slip_hits := 1
## The same while it is dazed.
@export_range(1, 20, 1) var exposed_slip_hits := 2
@export_range(0.05, 2.0, 0.01, "suffix:s") var slip_dissolve_duration := 0.5

@export_group("Bone Grasp")
@export_range(0.1, 5.0, 0.05, "suffix:s") var grasp_wind_up := 1.1
@export_range(0.5, 4.0, 0.05, "suffix:m") var grasp_radius := 1.6
@export_range(0.1, 5.0, 0.05, "suffix:s") var grasp_repeat_wind_up := 0.95
@export_range(0.1, 3.0, 0.05, "suffix:s") var snare_duration := 0.9
## Share of the walking speed a caught target keeps.
@export_range(0.05, 1.0, 0.05) var snare_speed_multiplier := 0.1

@export_group("Bone Wall")
## Left to the elite, so that meeting it brings something new.
@export var calls_bone_wall := false
@export_range(0.1, 5.0, 0.05, "suffix:s") var wall_wind_up := 1.3
@export_range(0.1, 5.0, 0.05, "suffix:s") var wall_repeat_wind_up := 1.15
## Marks side by side across the way the target is running.
@export_range(1, 7, 1) var wall_count := 5
@export_range(0.5, 3.0, 0.05, "suffix:m") var bone_radius := 1.25
@export_range(1.0, 6.0, 0.05, "suffix:m") var wall_spacing := 2.1
## One more mark where the target stands now, in case it stops or turns back.
@export var wall_cuts_retreat := true

@export_group("Bone Ring")
@export_range(0.1, 5.0, 0.05, "suffix:s") var ring_wind_up := 1.15
@export_range(0.1, 5.0, 0.05, "suffix:s") var ring_repeat_wind_up := 1.0
## Ribs break out everywhere this close to the skeleton, which uses it on a target inside.
@export_range(1.0, 6.0, 0.05, "suffix:m") var ring_radius := 3.0
## How often it comes out of the mist right beside its target to use the ring.
@export_range(0.0, 1.0, 0.05) var ambush_chance := 0.5
@export_range(1.0, 6.0, 0.05, "suffix:m") var ambush_distance := 1.9

@export_group("Attack Rhythm")
## It strikes at most this far ahead of a running target.
@export_range(0.0, 10.0, 0.1, "suffix:m") var max_lead_distance := 5.0
@export_range(0.0, 20.0, 0.1, "suffix:s") var attack_cooldown := 0.3
## Strikes in a row, never the same twice running. It stops early once one catches the target.
@export_range(1, 6, 1) var combo_length := 2
## How often it flies to another side between two strikes of a row. It always does when cut enough.
@export_range(0.0, 1.0, 0.05) var combo_flight_chance := 0.0
## It waits this long after another Misty Skeleton attacked, so a group does not strike at once.
@export_range(0.0, 3.0, 0.05, "suffix:s") var group_spacing := 0.45
## How quickly it learns where its target really goes when a strike is coming. 0 never learns.
@export_range(0.0, 1.0, 0.05) var learning_rate := 0.5
## Cut before it is dazed, it slips back into the mist and strikes again after this time.
@export_range(0.1, 5.0, 0.1, "suffix:s") var slip_cooldown := 0.3
## Time after the strike before it knows whether it caught anybody.
@export_range(0.05, 2.0, 0.05, "suffix:s") var follow_through := 0.65

@export_group("Exposed")
## It struck nothing: how long it stands helpless with its lantern out.
@export_range(0.1, 6.0, 0.1, "suffix:s") var exposed_duration := 1.0
## Every hit it takes meanwhile is multiplied by this.
@export_range(1.0, 5.0, 0.05) var exposed_damage_multiplier := 1.25

## Shared name with Venom Vine: water ripples and the elite aura stop while this is on.
var is_burrowed := false
var cooldown_remaining := 0.0
var drift_destination := Vector3.ZERO
## Set when the target gets away; the next drift goes to where it was last seen.
var has_trail := false
var last_seen_position := Vector3.ZERO
## Whether the current attack hurt its target.
var has_caught := false
## Strikes that are left of a row it interrupted to fly to another side.
var combo_left := 0
## Set while it cannot slip away, as it is calling a strike or sees what became of it.
var is_rooted := false
## Its next flight starts in a hurry, out of reach from the first moment.
var is_slipping := false
## Cuts it took since it took shape or was dazed.
var _hits_taken := 0
## How long it has been a flame near its target.
var _mist_seconds := 0.0
var _exposed_remaining := 0.0
var _last_attack: Attack = Attack.BONE_WALL
## Smoothed, so that one dash or a short stop does not throw the aim off.
var _target_velocity := Vector3.ZERO
## Share of a predicted run that the target really covers: 1 runs on, 0 always stops or turns.
var _lead_share := 1.0
## Its next flight ends right beside the target.
var _ambushes := false
var _feinted := false
var _aimed_from := Vector3.ZERO
var _aimed_run := Vector3.ZERO
var _mist: MistyMist
var _last_strike: MistyStrike


func _ready() -> void:
	var collision := $TargetDetector/CollisionShape3D as CollisionShape3D
	collision.shape = collision.shape.duplicate()
	_apply_detection_radius()
	_mist = MistyMist.new()
	add_child(_mist)
	super()
	target_changed.connect(_on_misty_target_changed)
	died.connect(_on_misty_died)
	fsm.state_changed.connect(_on_misty_state_changed)


func _physics_process(delta: float) -> void:
	cooldown_remaining = maxf(0.0, cooldown_remaining - maxf(0.0, delta))
	_exposed_remaining = maxf(0.0, _exposed_remaining - maxf(0.0, delta))
	if has_target():
		last_seen_position = target.global_position
		_track_target_velocity(delta)
	else:
		_target_velocity = Vector3.ZERO
	_mist_seconds = _mist_seconds + delta if is_burrowed and has_target() else 0.0
	if _can_slip():
		_slip_away()
	super(delta)
	if is_burrowed:
		# A flame floats: gravity must not build up, or it would count as falling over open water.
		velocity = Vector3.ZERO


## Whether it has been cut as often as it puts up with.
func has_had_enough() -> bool:
	return _hits_taken >= (exposed_slip_hits if is_exposed() else slip_hits)


func _can_slip() -> bool:
	if dead or is_burrowed or is_rooted or not has_had_enough() or not has_target():
		return false
	return not is_grapple_pulled() and _charm_stun_remaining <= 0.0


func _slip_away() -> void:
	# One try per cut: without room for a flight it has to take what comes.
	_hits_taken = 0
	_exposed_remaining = 0.0
	finish_attack()
	var next := pick_next_state()
	if not next in FLIGHT_STATES:
		return
	cooldown_remaining = slip_cooldown
	if _telegraph != null:
		# Not before the strike it leaves behind has landed.
		cooldown_remaining = maxf(slip_cooldown, _telegraph.get_remaining_seconds())
		_telegraph.release_body()
	is_slipping = request_state(next, SLIP_PRIORITY)


## Whether it may stay a flame for another `seconds`.
func has_mist_time(seconds: float = 0.0) -> bool:
	return _mist_seconds + seconds < mist_limit


func _track_target_velocity(delta: float) -> void:
	var body := target as CharacterBody3D
	var velocity_now := body.velocity if body != null else Vector3.ZERO
	velocity_now.y = 0.0
	_target_velocity = _target_velocity.lerp(
		velocity_now, 1.0 - exp(-TARGET_VELOCITY_RESPONSE * delta)
	)


func can_show_health_bar() -> bool:
	return super() and not is_burrowed


func can_leave_water_steps() -> bool:
	return super() and not is_burrowed


func receive_damage(damage: DamageContext) -> float:
	if is_burrowed:
		return 0.0
	if not is_exposed():
		return _count_cut(damage, super(damage))
	var usual_multiplier := damage_taken_multiplier
	damage_taken_multiplier *= exposed_damage_multiplier
	var applied := super(damage)
	damage_taken_multiplier = usual_multiplier
	if applied > 0.0:
		var chest := global_position + Vector3.UP * CHEST_HEIGHT_METERS * visual.scale.y
		MistyImpact.burst(get_effect_parent(), chest, &"spark", visual.scale.x)
		MistyImpact.shake(self, EXPOSED_HIT_SHAKE.x, EXPOSED_HIT_SHAKE.y)
	return _count_cut(damage, applied)


## Only the weapon drives it off, not poison or a charm that ticks.
func _count_cut(damage: DamageContext, applied: float) -> float:
	if applied > 0.0 and damage.is_normal_attack():
		_hits_taken += 1
	return applied


## Nothing can take hold of a flame, least of all in the middle of a flight over water.
func apply_charm_stun(seconds: float) -> void:
	if not is_burrowed:
		super(seconds)


func is_exposed() -> bool:
	return _exposed_remaining > 0.0


## The reward for a dodge: the lantern goes out and the skeleton is open for a while. A stagger
## meanwhile does not shorten it.
func expose(seconds: float = exposed_duration) -> void:
	_exposed_remaining = seconds
	_hits_taken = 0
	combo_left = 0
	get_node("/root/AudioManager").play_sfx_3d(
		EXPOSED_SOUND, global_position, EXPOSED_VOLUME_DB, randf_range(1.1, 1.2)
	)
	puff_mist()
	request_state(&"exposed", 60)


func get_art() -> MistySkeletonVisual:
	return visual as MistySkeletonVisual


func _apply_detection_radius() -> void:
	var shape := ($TargetDetector/CollisionShape3D as CollisionShape3D).shape as CylinderShape3D
	shape.radius = pursuit_radius if has_target() else detection_radius


## What it does when an attack, a drift or a stagger is over.
func get_behavior_state() -> StringName:
	if is_exposed():
		return &"exposed"
	return &"stalk" if has_target() else &"roam"


## Where it goes once an attack and its result are over.
func pick_next_state() -> StringName:
	return &"drift" if plan_flank_drift() else get_behavior_state()


func stand(action: StringName = &"idle") -> void:
	_set_horizontal_velocity(Vector3.ZERO)
	play_directional_animation(action)


func safe_direction(direction: Vector3) -> bool:
	if direction.is_zero_approx():
		return false
	face_direction(direction)
	_refresh_direction_checks()
	return not is_front_blocked() and is_ground_ahead()


## Walks that way, around an obstacle if it must. False when no way is open.
func walk_towards(direction: Vector3, delta: float) -> bool:
	for angle: float in [0.0, 0.65, -0.65, 1.25, -1.25]:
		var candidate := direction.rotated(Vector3.UP, angle).normalized()
		if safe_direction(candidate):
			move_in_direction(candidate, delta)
			play_directional_animation(&"walk")
			return true
	stand()
	return false


## Picks a spot on another side of the target. False when the ground around it has no room.
func plan_flank_drift() -> bool:
	if not has_target():
		return false
	# Around where the target is heading, so running away does not leave it behind.
	var center := predict_target_spot(FLANK_LEAD_SECONDS)
	var distance := ambush_distance if _ambushes else flank_distance
	var spot: Variant = MistyDriftPath.find_flank(self, center, distance)
	return _accept_drift(spot)


func plan_trail_drift() -> bool:
	return _accept_drift(MistyDriftPath.find_near(self, last_seen_position))


func plan_wander_drift() -> bool:
	return _accept_drift(MistyDriftPath.find_wander(self))


func _accept_drift(spot: Variant) -> bool:
	if not spot is Vector3:
		return false
	drift_destination = spot
	return true


## Turns the body into mist and back: nothing can touch it or be blocked by it meanwhile.
func set_burrowed(value: bool) -> void:
	is_burrowed = value
	# It flies over water and gaps and only ever takes shape on solid ground.
	dies_falling_over_void = not value
	velocity.y = 0.0
	hurtbox.enabled = not value
	hurtbox.set_deferred("monitorable", not value)
	if not dead:
		collision_layer = 0 if value else CombatLayers.ENEMY_BODY
		collision_mask = 0 if value else CombatLayers.ENEMY_BODY_MASK


func set_mist_trail(active: bool) -> void:
	_mist.set_trail(active)


## Hides in the mist: only the soul flame is left.
func enter_mist() -> void:
	set_burrowed(true)
	set_mist_trail(true)
	get_art().set_mist(1.0)


## Steps out of the mist; the caller fades the body in with `set_mist`.
func leave_mist() -> void:
	set_burrowed(false)
	set_mist_trail(false)
	puff_mist()
	_hits_taken = 0


func gather_mist() -> void:
	MistyMist.gather(get_effect_parent(), global_position, visual.scale.x)


func puff_mist() -> void:
	MistyMist.burst(get_effect_parent(), global_position, visual.scale.x)


func get_effect_parent() -> Node:
	var scene := get_tree().current_scene
	return scene if is_instance_valid(scene) else get_tree().root


## A target inside the ring is driven out of it, but never twice in a row; any other one is grasped.
## With `calls_bone_wall` the grasp takes turns with cutting off its way, now and then repeating one
## so that it cannot be counted on. `repeats` allows the same strike again now and then, and
## `from` is where the figure that strikes stands.
func choose_attack(repeats: bool = true, from: Vector3 = global_position) -> Attack:
	var offset := target.global_position - from if has_target() else Vector3.INF
	offset.y = 0.0
	if _last_attack != Attack.BONE_RING and offset.length() <= ring_radius:
		_last_attack = Attack.BONE_RING
	elif not calls_bone_wall:
		_last_attack = Attack.GRASP
	elif not repeats or _last_attack == Attack.BONE_RING or randf() > REPEAT_CHANCE:
		_last_attack = Attack.BONE_WALL if _last_attack == Attack.GRASP else Attack.GRASP
	return _last_attack


## Now and then it does not attack yet but flies on first, never twice in a row.
func takes_feint() -> bool:
	_feinted = not _feinted and randf() < feint_chance
	return _feinted


## Whether no other Misty Skeleton has just started to attack.
func is_group_ready() -> bool:
	return Engine.get_physics_frames() >= _next_group_attack_frame


func claim_group_attack() -> void:
	_next_group_attack_frame = (
		Engine.get_physics_frames() + roundi(group_spacing * Engine.physics_ticks_per_second)
	)


func get_wind_up_seconds(attack: Attack, repeated: bool = false) -> float:
	match attack:
		Attack.GRASP:
			return grasp_repeat_wind_up if repeated else grasp_wind_up
		Attack.BONE_RING:
			return ring_repeat_wind_up if repeated else ring_wind_up
	return wall_repeat_wind_up if repeated else wall_wind_up


## Where the target will be `seconds` from now if it keeps running as it does. A strike is aimed
## once: after that its mark never moves, so changing course is always a way out.
func predict_target_spot(seconds: float) -> Vector3:
	var lead := (_target_velocity * seconds).limit_length(max_lead_distance)
	return MistyDriftPath.predict(self, target.global_position, lead * _lead_share)


## Aims a strike that lands `seconds` from now and remembers the run it expected.
func aim_strike(seconds: float) -> Vector3:
	_aimed_from = target.global_position
	_aimed_run = (_target_velocity * seconds).limit_length(max_lead_distance)
	return predict_target_spot(seconds)


## Compares where the target went with the run it expected, and aims the next strike by that.
func learn_dodge() -> void:
	if not has_target() or _aimed_run.length() < MIN_LESSON_METERS:
		return
	var moved := target.global_position - _aimed_from
	moved.y = 0.0
	var covered := clampf(moved.dot(_aimed_run) / _aimed_run.length_squared(), MIN_LEAD_SHARE, 1.0)
	_lead_share = lerpf(_lead_share, covered, learning_rate)


## The ground for a wall of bones: side by side through `center`, across the way of the target.
func plan_bone_wall(center: Vector3, from: Vector3 = global_position) -> Array[Vector3]:
	var heading := _aimed_run
	if heading.length() < MIN_LESSON_METERS:
		heading = center - from
	heading.y = 0.0
	heading = heading.normalized() if not heading.is_zero_approx() else last_facing_direction
	var side := heading.cross(Vector3.UP)
	var spots: Array[Vector3] = [center]
	for index in range(1, wall_count):
		# 1, -1, 2, -2 and so on: from the middle outwards.
		var step := ceilf(index * 0.5) * (1.0 if index % 2 == 1 else -1.0)
		_add_spot(
			spots,
			center + side * step * wall_spacing - heading * step * step * WALL_BEND_METERS,
			center.y
		)
	if wall_cuts_retreat and has_target():
		var behind := target.global_position
		behind.y = center.y
		if behind.distance_to(center) >= bone_radius * RETREAT_MIN_RADII:
			_add_spot(spots, behind, center.y)
	return spots


## Marks the ground for a strike that lands in `delay` seconds and sends it on its way. Decided
## once: the marks stay where they are and the strike comes even when the target is out of sight
## by then. `art` is the figure that strikes.
func mark_strike(
	attack: Attack, telegraph: EnemyTelegraph, delay: float, art: MistySkeletonVisual = get_art()
) -> MistyStrike:
	if attack == Attack.BONE_RING:
		# Aimed at nobody, so there is nothing to learn from it.
		aim_strike(0.0)
		var around := MistyDriftPath.ground_under(self, art.global_position)
		telegraph.add_circle(around, ring_radius, false)
		_last_strike = send_bone_ring(around, delay)
		return _last_strike
	var center := aim_strike(delay)
	if attack == Attack.GRASP:
		telegraph.add_circle(center, grasp_radius, false)
		_last_strike = send_grasp(center, delay)
		return _last_strike
	var spots := plan_bone_wall(center, art.global_position)
	for spot: Vector3 in spots:
		telegraph.add_circle(spot, bone_radius, false)
	_last_strike = send_bone_rain(spots, delay, art)
	return _last_strike


func send_bone_rain(
	spots: Array[Vector3], delay: float, from: MistySkeletonVisual = get_art()
) -> MistyBoneSpikes:
	var bones := MistyBoneSpikes.new()
	var chest := from.global_position + Vector3.UP * CHEST_HEIGHT_METERS * from.scale.y
	bones.setup(self, spots, bone_radius, delay, chest)
	get_effect_parent().add_child(bones)
	return bones


func send_bone_ring(center: Vector3, delay: float) -> MistyBoneSpikes:
	var bones := MistyBoneSpikes.new()
	bones.setup_ring(self, center, ring_radius, delay)
	get_effect_parent().add_child(bones)
	return bones


func send_grasp(spot: Vector3, delay: float) -> MistyGrasp:
	var grasp := MistyGrasp.new()
	grasp.setup(self, grasp_radius, delay)
	grasp.snare_seconds = snare_duration
	grasp.snare_speed_multiplier = snare_speed_multiplier
	get_effect_parent().add_child(grasp)
	grasp.global_position = spot
	return grasp


## A strike hurt `victim`: their soul feeds the lantern.
func note_caught(victim: Node3D) -> void:
	if not has_caught and is_instance_valid(victim):
		MistyFlame.draw_souls(
			get_effect_parent(),
			victim.global_position + Vector3.UP * CHEST_HEIGHT_METERS,
			get_art()
		)
	has_caught = true


func finish_attack() -> void:
	cooldown_remaining = attack_cooldown
	combo_left = 0
	_ambushes = _last_attack != Attack.BONE_RING and randf() < ambush_chance


func _on_misty_target_changed(next_target: Node3D) -> void:
	if dead:
		return
	has_trail = not is_instance_valid(next_target)
	# Deferred: this may run while the detector reports an overlap.
	_apply_detection_radius.call_deferred()


func _on_misty_state_changed(_from: EnemyState, to: EnemyState) -> void:
	if is_burrowed and not to.name in MIST_STATES:
		leave_mist()
		get_art().set_mist(0.0)
	if to.name == &"Hit" and not is_exposed():
		cooldown_remaining = maxf(cooldown_remaining, slip_cooldown)


func _on_misty_died() -> void:
	# Its marks are gone, so nothing may come down on them.
	if is_instance_valid(_last_strike):
		_last_strike.cancel()
	# The ghost is gone and what is left are bones: no mist, they just drop.
	var away := Vector3.ZERO
	if is_instance_valid(target):
		away = global_position - target.global_position
		away.y = 0.0
	get_art().fall_apart(away)
	MistyImpact.burst(get_effect_parent(), global_position, &"chip", visual.scale.x)


## Adds `spot` at the height of the ground there, unless there is none.
func _add_spot(spots: Array[Vector3], spot: Vector3, height: float) -> void:
	var ground: Variant = MistyDriftPath.ground_height(self, spot, height)
	if ground is float:
		spots.append(Vector3(spot.x, ground, spot.z))
