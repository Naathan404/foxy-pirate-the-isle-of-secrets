extends WeaponAttack
## Harpoon skill "Thunder Star": after charging, Foxy flashes along two offset stars ahead of
## them, every slash cutting and pinning what it crosses, then the whole circle bursts for the
## heavy hit and throws everything outward.

const SPRITE_FEEDBACK: Script = preload("res://gameplay/weapons/dagger_sprite_feedback.gd")
const PIERCE_HIT_VFX: PackedScene = preload("res://gameplay/weapons/harpoon_pierce_impact.tscn")
const CHARGE_VFX: PackedScene = preload("res://gameplay/weapons/bow_charge_vfx.tscn")
const DASH_SOUND: AudioStream = preload("res://assets/audio/combat/dash.wav")
const CUT_SOUND: AudioStream = preload("res://assets/audio/combat/cutlass.wav")
const HIT_SOUND: AudioStream = preload("res://assets/audio/combat/harpoon_contact.wav")
const BURST_SOUND: AudioStream = preload("res://assets/audio/combat/harpoon_skill.wav")
const BURST_VOLUME_DB := -3.0
const RISER_SOUND: AudioStream = preload("res://assets/audio/combat/bow_charge_tick.wav")
## Visiting every second corner of a regular polygon draws the star; five corners suit 2.
const CORNER_STRIDE := 2
const HURTBOX_QUERY_BATCH := 32
const QUERY_HEIGHT_METERS := 2.6
const SIGHT_HEIGHT_METERS := 0.75
## Spacing of the ground and wall probes that keep the star on walkable ground.
const PROBE_STEP_METERS := 0.3
const CHARGE_COLOR := Color(1.0, 0.7, 0.08, 0.95)
const CHARGE_CORE_COLOR := Color(1.0, 1.0, 0.72, 1.0)
const GHOST_COLOR := Color(1.0, 0.83, 0.38, 0.5)
const GHOST_FADE_SECONDS := 0.34
## Foxy stands at the centre as the burst goes off; thrown bodies pass through them meanwhile.
const THROW_THROUGH_SECONDS := 0.5
## Pitch added per hit of the running combo, up to the cap.
const COMBO_PITCH_STEP := 0.045
const COMBO_PITCH_MAX := 1.9

@export_group("Shape")
@export_range(5, 9, 2) var corner_count: int = 5
## Stars cut one after another, each turned to fill the gaps of the one before, so the
## slashes weave into a full circle.
@export_range(1, 3) var star_passes: int = 2
## Radius of the damaging circle before the forge's melee hitbox multiplier.
@export_range(1.0, 10.0, 0.1, "suffix:m") var star_radius: float = 5.0
## The circle's centre lies this share of the attack range ahead of Foxy.
@export_range(0.0, 1.0, 0.01) var center_range_share: float = 0.5
## Corners stop this short of a ledge or wall so Foxy's body stays on the ground.
@export_range(0.0, 2.0, 0.05, "suffix:m") var edge_clearance: float = 0.6

@export_group("Timing")
## Share of the active time spent dashing; the burst lands when it ends.
@export_range(0.3, 0.95, 0.01) var burst_at_share: float = 0.74
## The held breath between the last slash and the burst, with the world stopped.
@export_range(0.0, 0.5, 0.01, "suffix:s") var pre_burst_hold_seconds: float = 0.22
## Share of each leg spent moving; Foxy snaps there and hangs on the corner for the rest,
## which is what lets every slash read.
@export_range(0.2, 1.0, 0.01) var snap_share: float = 0.66
## Relative time of the leg into the star and the leg back to its centre.
@export_range(0.1, 4.0, 0.05) var entry_leg_weight: float = 1.2
@export_range(0.1, 4.0, 0.05) var exit_leg_weight: float = 1.35
## Relative time of the first and the last cutting edge; those between blend, so the
## flurry speeds up.
@export_range(0.1, 4.0, 0.05) var first_edge_weight: float = 1.5
@export_range(0.1, 4.0, 0.05) var last_edge_weight: float = 0.85

@export_group("Time Slow")
## Speed of enemies, their shots and hazards at the end of the charge: a mild slow,
## since it protects Foxy's wind-up.
@export_range(0.05, 1.0, 0.01) var charge_world_speed: float = 0.6
## Their speed while Foxy flashes through the stars.
@export_range(0.0, 1.0, 0.01) var dash_world_speed: float = 0.12
## How strongly the world drains of colour by the end of the charge.
@export_range(0.0, 1.0, 0.01) var charge_veil_amount: float = 0.7

@export_group("Damage")
## Each cut deals this share of the burst's damage.
@export_range(0.0, 1.0, 0.001) var cut_damage_share: float = 0.086
@export_range(0, 12, 1) var max_cuts_per_target: int = 5
@export_range(0.2, 4.0, 0.05, "suffix:m") var cut_width: float = 1.35
## Push of the burst, away from the centre, before the forge's knockback multiplier.
@export_range(0.0, 8.0, 0.1) var burst_knockback: float = 2.0

@export_group("Impact")
## A very short freeze of the whole game when an edge connects: weight without slowing
## the flurry. Only the first few edges of a cast use it.
@export_range(0.0, 0.05, 0.001, "suffix:s") var cut_freeze_seconds: float = 0.03
@export_range(0, 12, 1) var max_cut_freezes: int = 6
@export_range(0.0, 0.1, 0.005, "suffix:s") var cut_target_freeze_seconds: float = 0.05
@export_range(0.0, 8.0, 0.1) var cut_shake_pixels: float = 4.5
@export_range(0.3, 4.0, 0.05, "suffix:m") var afterimage_spacing: float = 1.1

@export_group("Ground")
@export_range(0.2, 3.0, 0.1) var maximum_ground_drop: float = 1.4
@export_range(0.05, 0.5, 0.01) var sweep_step: float = 0.2

var _body: CharacterBody3D
var _saved_mask: int = 0
var _owns_mask := false
var _protected := false
var _ended := false
var _elapsed := 0.0
var _windup_elapsed := 0.0
var _windup_duration := 0.5
var _center := Vector3.ZERO
var _radius := 4.0
## Every corner in cutting order, each star closed by returning to its first one. Each
## step between two of them is a cutting edge.
var _path: Array[Vector3] = []
## Foxy's stops in order: start, the whole path, the centre.
var _route: Array[Vector3] = []
var _leg := 0
var _cuts: Dictionary[int, int] = {}
var _cut_this_leg: Dictionary[int, bool] = {}
var _burst_done := false
var _holding := false
var _combo := 0
var _freezes := 0
var _leg_connected := false
var _since_ghost := 0.0
var _vfx: HarpoonStarVfx
var _dilation: TimeDilation
var _veil: HarpoonTimeVeil
var _charge_effect: Node3D


func validate() -> bool:
	return corner_count % CORNER_STRIDE != 0


func begin_windup() -> void:
	_body = context.actor as CharacterBody3D
	if not is_instance_valid(_body):
		return
	_windup_elapsed = 0.0
	var player := _body as Player
	if player != null and is_instance_valid(player.weapon_controller):
		_windup_duration = maxf(0.01, player.weapon_controller.get_attack_windup_duration())
	_plan_star()
	_vfx = HarpoonStarVfx.spawn(get_parent() as Node3D, _center, _radius, _path, corner_count)
	_charge_effect = CHARGE_VFX.instantiate() as Node3D
	_charge_effect.set("effect_color", CHARGE_COLOR)
	_charge_effect.set("core_color", CHARGE_CORE_COLOR)
	_charge_effect.set("light_color", Color(1.0, 0.76, 0.18))
	_charge_effect.set("ring_count", 1)
	_charge_effect.set("spark_count", 18)
	_charge_effect.set("spark_inflow_seconds", 0.42)
	_charge_effect.set("tick_steps", 3)
	_charge_effect.set("tick_volume_db", -20.0)
	_charge_effect.set("focus_forward_offset", 0.0)
	get_parent().add_child(_charge_effect)
	_charge_effect.global_position = _body.global_position + Vector3.UP * 0.82
	# Made before the dash effects, so those draw over the drained world.
	_begin_time_slow()


func tick_windup(delta: float) -> void:
	if not is_instance_valid(_body):
		return
	_windup_elapsed = minf(_windup_duration, _windup_elapsed + maxf(0.0, delta))
	var progress := _windup_elapsed / _windup_duration
	_slow_time(lerpf(1.0, charge_world_speed, progress), charge_veil_amount * progress)
	if is_instance_valid(_vfx):
		_vfx.set_charge(progress)
	if is_instance_valid(_charge_effect):
		_charge_effect.global_position = _body.global_position + Vector3.UP * 0.82
		_charge_effect.call("set_progress", progress)


func activate() -> void:
	_body = context.actor as CharacterBody3D if context != null else null
	if not is_instance_valid(_body):
		return
	super.activate()
	if not is_instance_valid(_vfx):
		_plan_star()
		_vfx = HarpoonStarVfx.spawn(get_parent() as Node3D, _center, _radius, _path, corner_count)
	_vfx.set_charge(1.0)
	_begin_time_slow()
	_slow_time(dash_world_speed, 1.0)
	_saved_mask = _body.collision_mask
	_owns_mask = true
	_body.collision_mask = CombatLayers.WORLD
	_protected = true
	_ended = false
	_burst_done = false
	_holding = false
	_elapsed = 0.0
	_leg = 0
	_cuts.clear()
	_cut_this_leg.clear()
	_combo = 0
	_freezes = 0
	_leg_connected = false
	_since_ghost = 0.0
	_route = [_body.global_position]
	_route.append_array(_path)
	_route.append(_center)
	_vfx.begin_dash(_body as Player, _center)
	if is_instance_valid(_charge_effect):
		_charge_effect.call("burst", 0.9)
		_charge_effect = null
	_play_sound(DASH_SOUND, _body.global_position, -8.0, 1.15)
	get_node("/root/ScreenShakeController").request(3.5, 0.13)


func tick_active(delta: float) -> void:
	if not active or _ended or not is_instance_valid(_body):
		return
	if bool(_body.get("dead")) or bool(_body.call("is_gameplay_input_blocked")):
		_stop()
		return
	_elapsed = minf(context.active_seconds, _elapsed + maxf(0.0, delta))
	if _burst_done:
		return
	var dash_seconds := context.active_seconds * burst_at_share
	var travel := _travel_at(clampf(_elapsed / dash_seconds, 0.0, 1.0))
	var burst_seconds := minf(context.active_seconds, dash_seconds + pre_burst_hold_seconds)
	# A slow frame may cross several corners; every leg still cuts along its whole length.
	while _leg < _route.size() - 2 and travel >= _leg + 1:
		_advance_along_leg(_leg, 1.0)
		_finish_leg(_leg)
		_leg += 1
		if not active:
			return
	_advance_along_leg(_leg, clampf(travel - _leg, 0.0, 1.0))
	if not active or travel < _route.size() - 1:
		return
	if _elapsed < burst_seconds - 0.0001:
		# Everything stops for the last beat while the finished star glows.
		_slow_time(0.0, 1.0)
		if not _holding:
			_holding = true
			_vfx.hold_breath(burst_seconds - _elapsed)
			_play_sound(RISER_SOUND, _center, -4.0, 0.7)
			_play_sound(DASH_SOUND, _center, -9.0, 0.5)
		return
	_burst()


func is_invulnerable() -> bool:
	return active and _protected and not _ended


func has_finished_active() -> bool:
	return _ended


func deactivate() -> void:
	_protected = false
	_end_time_slow()
	if _owns_mask and is_instance_valid(_body):
		_body.collision_mask = _saved_mask
		_body.velocity.x = 0.0
		_body.velocity.z = 0.0
	_owns_mask = false
	if is_instance_valid(_charge_effect):
		_charge_effect.queue_free()
	_charge_effect = null
	if is_instance_valid(_vfx):
		_vfx.dismiss()
	super.deactivate()


func _exit_tree() -> void:
	deactivate()


func _begin_time_slow() -> void:
	if _dilation != null:
		return
	# A child of the attack: however the cast ends, freeing it restores everyone.
	_dilation = TimeDilation.new()
	add_child(_dilation)
	_veil = HarpoonTimeVeil.attach(self, _body)


func _slow_time(world_speed: float, veil_amount: float) -> void:
	if is_instance_valid(_dilation):
		_dilation.speed = world_speed
	if is_instance_valid(_veil):
		_veil.set_amount(veil_amount)


func _end_time_slow() -> void:
	if is_instance_valid(_dilation):
		_dilation.release()
		_dilation.queue_free()
	if is_instance_valid(_veil):
		_veil.release()
	_dilation = null
	_veil = null


func _stop() -> void:
	_ended = true
	deactivate()


## Fixes the circle and the star's corners on walkable ground, in the order they are cut.
func _plan_star() -> void:
	_radius = star_radius * context.hitbox_multiplier
	var origin := _ground_point(_body.global_position)
	var forward := context.direction
	_center = _walk(origin, origin + forward * context.range_units * center_range_share)
	_path.clear()
	for pass_index in star_passes:
		# Turning each star by a share of the corner gap fills the circle evenly.
		var offset := TAU * pass_index / (corner_count * star_passes)
		var first := _path.size()
		for index in corner_count:
			var turn := TAU * (index * CORNER_STRIDE % corner_count) / corner_count + offset
			var wanted := _center + forward.rotated(Vector3.UP, turn) * _radius
			_path.append(_walk(_center, wanted))
		_path.append(_path[first])


## The farthest ground point from `from` toward `to` that Foxy could walk to in a straight
## line, kept `edge_clearance` away from whatever ended the walk.
func _walk(from: Vector3, to: Vector3) -> Vector3:
	var offset := to - from
	offset.y = 0.0
	var length := offset.length()
	if length <= 0.001:
		return from
	var heading := offset / length
	var reached := from
	var walked := 0.0
	var blocked := false
	while walked < length:
		var next := minf(length, walked + PROBE_STEP_METERS)
		var probe := from + heading * next
		var hit := _ground_hit(Vector3(probe.x, reached.y, probe.z))
		if hit.is_empty() or _wall_between(reached, hit.position):
			blocked = true
			break
		reached = hit.position
		walked = next
	if blocked:
		var back := maxf(0.0, walked - edge_clearance)
		var point := from + heading * back
		var hit := _ground_hit(Vector3(point.x, reached.y, point.z))
		return hit.position if not hit.is_empty() else from
	return reached


func _ground_point(at: Vector3) -> Vector3:
	var hit := _ground_hit(at)
	return hit.position if not hit.is_empty() else at


func _ground_hit(at: Vector3) -> Dictionary:
	var excluded: Array[RID] = []
	if is_instance_valid(_body):
		excluded.append(_body.get_rid())
	return HarpoonThrust.solid_hit(
		_body.get_world_3d().direct_space_state,
		at + Vector3.UP * 0.9,
		at + Vector3.DOWN * maximum_ground_drop,
		excluded
	)


func _wall_between(from: Vector3, to: Vector3) -> bool:
	var lift := Vector3.UP * SIGHT_HEIGHT_METERS
	var excluded: Array[RID] = [_body.get_rid()]
	return not (
		HarpoonThrust
		. solid_hit(_body.get_world_3d().direct_space_state, from + lift, to + lift, excluded)
		. is_empty()
	)


## How far along the route Foxy is after `share` of the dash: whole legs, plus the part of
## the current one. Within a leg they ease to the corner early and wait there.
func _travel_at(share: float) -> float:
	var legs := _route.size() - 1
	var total := 0.0
	for leg in legs:
		total += _leg_weight(leg)
	var remaining := share * total
	for leg in legs:
		var weight := _leg_weight(leg)
		if remaining < weight:
			var moving := clampf(remaining / (weight * snap_share), 0.0, 1.0)
			return leg + 1.0 - (1.0 - moving) * (1.0 - moving)
		remaining -= weight
	return legs


func _leg_weight(leg: int) -> float:
	if leg == 0:
		return entry_leg_weight
	if leg == _route.size() - 2:
		return exit_leg_weight
	var last_edge := maxi(1, _route.size() - 4)
	return lerpf(first_edge_weight, last_edge_weight, float(leg - 1) / last_edge)


## Moves Foxy and the blade to `share` of the leg. The first and last legs only travel; the
## legs between path points are the star edges and cut.
func _advance_along_leg(leg: int, share: float) -> void:
	var from := _route[leg]
	var to := _route[leg + 1]
	var before := _body.global_position
	var player := _body as Player
	if player != null and is_instance_valid(player.visual):
		player.visual.turn_attack_to((to - from).slide(Vector3.UP))
	_move_body(from.lerp(to, share))
	_since_ghost += before.distance_to(_body.global_position)
	if _since_ghost >= afterimage_spacing:
		_since_ghost = 0.0
		_spawn_afterimage()
	_vfx.move_blade(from.lerp(to, share))
	var edge := leg - 1
	if edge < 0 or edge >= _path.size() - 1 or share <= 0.0:
		return
	_vfx.cut_edge(edge, share)
	_cut_between(_path[edge], _path[edge].lerp(_path[edge + 1], share))


func _finish_leg(leg: int) -> void:
	_cut_this_leg.clear()
	_leg_connected = false
	if leg >= _route.size() - 2:
		return
	_vfx.corner_impact(leg)
	_play_sound(CUT_SOUND, _route[leg + 1], -7.0, minf(2.0, 0.95 + 0.08 * leg))
	get_node("/root/ScreenShakeController").request(2.4, 0.07)


## Foxy follows the route only while there is ground to stand on and nothing in the way; the
## cut itself always completes along the planned edge.
func _move_body(point: Vector3) -> void:
	var offset := point - _body.global_position
	offset.y = 0.0
	var remaining := offset.length()
	if remaining <= 0.001:
		return
	var heading := offset / remaining
	while remaining > 0.001:
		var step := minf(sweep_step, remaining)
		if _ground_hit(_body.global_position + heading * step).is_empty():
			return
		if _body.move_and_collide(heading * step) != null:
			return
		remaining -= step


func _cut_between(from: Vector3, to: Vector3) -> void:
	if max_cuts_per_target <= 0:
		return
	var segment := to - from
	var length := segment.length()
	if length <= 0.05:
		return
	var shape := BoxShape3D.new()
	shape.size = Vector3(cut_width, QUERY_HEIGHT_METERS, length + cut_width * 0.5)
	var basis := Basis.looking_at(Vector3(segment.x, 0.0, segment.z).normalized())
	var middle := (from + to) * 0.5 + Vector3.UP * QUERY_HEIGHT_METERS * 0.5
	var burst_in := context.active_seconds * burst_at_share - _elapsed
	for hurtbox: HurtBox in _hurtboxes_in(shape, Transform3D(basis, middle)):
		var id := hurtbox.actor.get_instance_id()
		if _cut_this_leg.has(id) or _cuts.get(id, 0) >= max_cuts_per_target:
			continue
		_cut_this_leg[id] = true
		var damage := context.create_damage_context()
		damage.amount_hp *= cut_damage_share
		damage.base_amount_hp = damage.amount_hp
		damage.stagger_damage = 0.0
		damage.knockback_multiplier = 0.0
		damage.grants_chaos = false
		if not _deliver(hurtbox, damage):
			continue
		_cuts[id] = _cuts.get(id, 0) + 1
		var target := hurtbox.actor as Node3D
		_cut_feedback(target, segment.normalized())
		# The pin wears off right before the burst, so its push is free to carry them.
		if target is EnemyBase and burst_in > 0.05:
			(target as EnemyBase).apply_charm_stun((burst_in - 0.03) * dash_world_speed)


## The heavy hit: everything inside the circle, once, thrown away from its centre.
func _burst() -> void:
	_burst_done = true
	# Colour, sound and time all snap back on the same frame as the blast.
	_end_time_slow()
	_move_body(_center)
	_vfx.burst()
	var shape := CylinderShape3D.new()
	shape.radius = _radius
	shape.height = QUERY_HEIGHT_METERS
	var middle := _center + Vector3.UP * QUERY_HEIGHT_METERS * 0.5
	var first: Node3D
	for hurtbox: HurtBox in _hurtboxes_in(shape, Transform3D(Basis.IDENTITY, middle)):
		var target := hurtbox.actor as Node3D
		var outward := target.global_position - _center
		outward.y = 0.0
		outward = context.direction if outward.is_zero_approx() else outward.normalized()
		var damage := context.create_damage_context()
		damage.origin = _center
		damage.direction = outward
		damage.charm_push = true
		damage.knockback_multiplier = burst_knockback * context.knockback_multiplier
		damage.emphasize_popup = true
		_let_fly_past(target)
		if not _deliver(hurtbox, damage):
			continue
		_hit_feedback(target, outward, 1.5)
		if first == null:
			first = target
	get_node("/root/ScreenShakeController").request(12.0, 0.42)
	_play_sound(BURST_SOUND, _center, BURST_VOLUME_DB, 0.88)
	CharmFeel.flash(_body, CHARGE_CORE_COLOR, 0.16, 0.22)
	CharmFeel.shockwave(_body, _center + Vector3.UP * 0.5, CHARGE_COLOR, 380.0, 0.028, 0.6)
	if first != null:
		_vfx.show_combo(_combo, true)
		get_node("/root/HitstopController").request(0.08, first)


## The punch of one slash landing mid-dash: a crossed cut mark, sparks flung along the
## slash, a climbing combo and, once per connecting edge, a tiny freeze and a kick.
func _cut_feedback(target: Node3D, direction: Vector3) -> void:
	if not is_instance_valid(target):
		return
	_combo += 1
	var at := _hit_point(target)
	_vfx.slash_mark(at, direction)
	_vfx.show_combo(_combo, false)
	_kick_sprite(target, direction, 0.55, cut_target_freeze_seconds)
	get_node("/root/HitstopController").request_local(null, target, cut_target_freeze_seconds)
	var pitch := minf(COMBO_PITCH_MAX, 1.0 + COMBO_PITCH_STEP * _combo)
	_play_sound(HIT_SOUND, at, -11.0, pitch)
	if _leg_connected:
		return
	_leg_connected = true
	get_node("/root/ScreenShakeController").request(cut_shake_pixels, 0.08)
	if _freezes < max_cut_freezes:
		_freezes += 1
		get_node("/root/HitstopController").request(cut_freeze_seconds, target)


func _hit_point(target: Node3D) -> Vector3:
	var enemy := target as EnemyBase
	if enemy != null and is_instance_valid(enemy.visual):
		return enemy.visual.get_center_position()
	return target.global_position + Vector3.UP * 0.8


func _kick_sprite(target: Node3D, direction: Vector3, power: float, hold_seconds: float) -> void:
	var enemy := target as EnemyBase
	if enemy == null or not is_instance_valid(enemy.visual):
		return
	var art: Node3D = enemy.visual.get_art_node()
	if not is_instance_valid(art):
		return
	var feedback := art.get_node_or_null("DaggerFeedback")
	if feedback == null:
		feedback = SPRITE_FEEDBACK.new()
		feedback.name = "DaggerFeedback"
		art.add_child(feedback)
	feedback.kick(direction, 0.12 * power, true, power, hold_seconds)


func _hurtboxes_in(shape: Shape3D, at: Transform3D) -> Array[HurtBox]:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = at
	query.collision_mask = CombatLayers.ENEMY_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var found: Array[HurtBox] = []
	var actors: Dictionary[int, bool] = {}
	var sampled: Array[RID] = []
	var space := _body.get_world_3d().direct_space_state
	while true:
		query.exclude = sampled
		var hits := space.intersect_shape(query, HURTBOX_QUERY_BATCH)
		for hit in hits:
			sampled.append(hit.rid)
			var hurtbox := hit.collider as HurtBox
			if (
				hurtbox == null
				or not hurtbox.enabled
				or hurtbox.team == context.team
				or not is_instance_valid(hurtbox.actor)
				or hurtbox.actor == _body
				or actors.has(hurtbox.actor.get_instance_id())
			):
				continue
			var target := hurtbox.actor as Node3D
			# Walls shield: sight runs from the circle's centre, where the burst comes from.
			if target == null or _wall_between(_center, target.global_position):
				continue
			actors[hurtbox.actor.get_instance_id()] = true
			found.append(hurtbox)
		if hits.size() < HURTBOX_QUERY_BATCH:
			break
	return found


## One hit through the shared pipeline: crit and charms first, then rewards on real damage.
func _deliver(hurtbox: HurtBox, template: DamageContext) -> bool:
	var target := hurtbox.actor
	var damage := template.create_hit_copy(target)
	damage.grants_chaos = template.grants_chaos
	damage.emphasize_popup = template.emphasize_popup
	context.damage_prepared.emit(damage, target)
	if not is_instance_valid(target) or not is_instance_valid(hurtbox):
		return false
	var applied := hurtbox.take_damage(damage)
	if applied <= 0.0:
		return false
	context.damage_applied.emit(damage, target, applied)
	return true


## Without this, a target overlapping Foxy is shoved out one side and then blocked by them.
func _let_fly_past(target: Node3D) -> void:
	var flyer := target as PhysicsBody3D
	if flyer == null:
		return
	flyer.add_collision_exception_with(_body)
	var tween := flyer.create_tween()
	tween.tween_interval(THROW_THROUGH_SECONDS)
	tween.tween_callback(flyer.remove_collision_exception_with.bind(_body))


## The burst landing on one target.
func _hit_feedback(target: Node3D, direction: Vector3, power: float) -> void:
	if not is_instance_valid(target):
		return
	_combo += 1
	var at := _hit_point(target)
	_kick_sprite(target, direction, power, 0.09)
	_vfx.slash_mark(at, direction, power)
	var impact := PIERCE_HIT_VFX.instantiate() as Node3D
	get_parent().add_child(impact)
	impact.global_position = at
	impact.call("burst", direction, power)
	get_node("/root/HitstopController").request_local(null, target, 0.09)
	_play_sound(HIT_SOUND, at, -12.0, 0.9)


func _spawn_afterimage() -> void:
	var player := _body as Player
	if player == null or not is_instance_valid(player.visual):
		return
	var source := player.visual.get("_active_sprite") as Sprite3D
	if not is_instance_valid(source) or source.texture == null:
		return
	var ghost := Sprite3D.new()
	ghost.texture = source.texture
	# Without the same cut-out the ghost would show the whole sheet.
	ghost.hframes = source.hframes
	ghost.vframes = source.vframes
	ghost.frame = source.frame
	ghost.region_enabled = source.region_enabled
	ghost.region_rect = source.region_rect
	ghost.pixel_size = source.pixel_size
	ghost.axis = source.axis
	ghost.billboard = source.billboard
	ghost.flip_h = source.flip_h
	ghost.centered = source.centered
	ghost.offset = source.offset
	ghost.modulate = GHOST_COLOR
	ghost.no_depth_test = true
	ghost.top_level = true
	ghost.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	get_parent().add_child(ghost)
	ghost.global_transform = source.global_transform
	_fade_ghost(ghost)
	var lance: Sprite3D = player.visual.create_weapon_ghost(GHOST_COLOR)
	if lance != null:
		get_parent().add_child(lance)
		_fade_ghost(lance)


func _fade_ghost(ghost: Sprite3D) -> void:
	var fade := ghost.create_tween()
	fade.tween_property(ghost, "modulate:a", 0.0, GHOST_FADE_SECONDS)
	fade.tween_callback(ghost.queue_free)


func _play_sound(stream: AudioStream, at: Vector3, volume_db: float, pitch: float) -> void:
	get_node("/root/AudioManager").play_sfx_3d(stream, at, volume_db, pitch)
