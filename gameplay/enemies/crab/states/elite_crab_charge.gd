class_name EliteCrabCharge
extends EnemyState

enum AttackPhase { TELEGRAPH, CHARGE, SLAM }

const WARNING_COLOR := Color(1.0, 0.12, 0.18, 0.95)
const SLAM_WARNING_SHADER: Shader = preload(
	"res://gameplay/enemies/crab/crab_slam_warning.gdshader"
)
const SLAM_RING_EDGE_RATIO := 0.92  # Matches the slam warning shader's fixed outer rim.
const FALLBACK_LANE_WIDTH_METERS := 2.2
## A route is at most one diagonal leg and one more, see `get_crab_route`.
const ROUTE_LEGS := 2
## The strip is narrower than the shell, so a short leg still reads as a path.
const LANE_WIDTH_SHARE := 0.6
## Shorter legs would draw as a blob; the claw circle already tells where the hit lands.
const MIN_LANE_LENGTH_METERS := 1.2

@export_range(0.05, 3.0, 0.01, "suffix:s") var telegraph_duration: float = 0.6
@export_range(0.05, 5.0, 0.01, "suffix:s") var charge_duration: float = 0.75
@export_range(0.1, 10.0, 0.1) var charge_speed_scale: float = 3.2
@export_range(0.1, 3.0, 0.01, "suffix:m") var arrival_distance: float = 0.4

@export_group("Approach")
## Keep following during the first part of the warning, then commit before moving.
@export_range(0.0, 1.0, 0.01, "suffix:s") var direction_lock_seconds: float = 0.25
@export_range(0.1, 2.0, 0.05, "suffix:m") var melee_alignment_tolerance: float = 0.9

@export_group("Combo")
@export_range(0.0, 1.0, 0.05) var combo_health_ratio: float = 0.5
## Only one follow-up, with its own complete attack animation and red warning.
@export_range(0.1, 2.0, 0.05, "suffix:s") var combo_pause_seconds: float = 0.55

@export_group("Slam")
## Time from the start of the slam until the claw meets the ground, as drawn.
@export_range(0.0, 1.0, 0.01, "suffix:s") var slam_impact_delay: float = 0.45
@export_range(0.05, 2.0, 0.01, "suffix:s") var slam_active_duration: float = 0.18
## How long the crab stays down after the hit, so the slam reads and can be punished.
@export_range(0.0, 3.0, 0.01, "suffix:s") var slam_recovery_duration: float = 0.85
@export
var slam_impact_scene: PackedScene = preload("res://gameplay/enemies/crab/crab_slam_impact.tscn")
## Bone of the artwork where the claw meets the ground.
@export var slam_impact_bone: String = "fx_impact"
## Sideways distance to the hit when the artwork has no such bone (sprite sheet).
@export_range(0.0, 6.0, 0.05, "suffix:m") var slam_reach_meters: float = 1.8
@export_range(0.5, 3.0, 0.05) var slam_impact_scale: float = 1.5

@export_group("Impact Feel")
@export_range(0.0, 14.0, 0.5, "suffix:px") var slam_shake_pixels: float = 8.0
@export_range(0.0, 0.3, 0.01, "suffix:s") var slam_shake_seconds: float = 0.3
## A second, weaker jolt that lets the ground keep ringing after the hit.
@export_range(0.0, 14.0, 0.5, "suffix:px") var aftershock_shake_pixels: float = 3.0
@export_range(0.0, 1.0, 0.01, "suffix:s") var aftershock_delay: float = 0.2
@export_range(0.0, 0.08, 0.005, "suffix:s") var slam_hitstop_seconds: float = 0.07
@export_range(0.0, 14.0, 0.5, "suffix:px") var windup_shake_pixels: float = 0.5
## Each heavy step of the charge shakes the screen a little.
@export_range(0.0, 14.0, 0.5, "suffix:px") var charge_step_shake_pixels: float = 1.5
@export_range(0.05, 1.0, 0.01, "suffix:s") var charge_step_interval: float = 0.17
@export_group("")

var _slams_completed: int = 0
var _attack_side: float = 1.0
var _phase: AttackPhase = AttackPhase.TELEGRAPH
var _locked_target_position: Vector3 = Vector3.ZERO
var _waypoints: Array[Vector3] = []
var _charge_direction: Vector3 = Vector3.RIGHT
var _impact_side: float = 1.0
var _step_remaining: float = 0.0
var _slam_elapsed: float = 0.0
var _has_impacted: bool = false
var _has_aftershocked: bool = false
var _slam_hitbox_transform: Transform3D = Transform3D.IDENTITY
var _slam_marker: MeshInstance3D
var _slam_position := Vector3.ZERO
var _telegraph: EnemyTelegraph
var _route_lanes: Array[int] = []
var _claw_zone: int = 0


func _exit_tree() -> void:
	_clear_slam_marker()


func _enter() -> void:
	_slam_hitbox_transform = enemy.active_hitbox.transform
	enemy._stop_contact_damage()
	if not enemy.has_target():
		_return_to_patrol()
		return
	_slams_completed = 0
	_plan_approach()
	if _is_target_in_claw_reach():
		_begin_slam()
		return
	_phase = AttackPhase.TELEGRAPH
	timer = telegraph_duration
	enemy.stop_movement()
	if not enemy.play_directional_animation(&"windup", true):
		enemy.play_directional_animation(&"idle", true)
	_get_feedback().begin_telegraph(WARNING_COLOR)
	_add_route_warning()
	_shake(windup_shake_pixels, telegraph_duration)


func _exit() -> void:
	enemy.end_active_attack()
	enemy.active_hitbox.transform = _slam_hitbox_transform
	_get_feedback().end_telegraph()
	_clear_slam_marker()


func _update(delta: float) -> void:
	match _phase:
		AttackPhase.TELEGRAPH:
			_update_telegraph(delta)
		AttackPhase.CHARGE:
			_update_charge(delta)
		AttackPhase.SLAM:
			_update_slam(delta)


func _update_telegraph(delta: float) -> void:
	enemy.stop_movement(delta)
	if not enemy.has_target():
		_return_to_patrol()
		return
	if not _telegraph.is_aim_locked():
		_plan_approach()
		_show_route_warning()
	if _timer_finished(delta):
		if _is_target_in_claw_reach():
			_begin_slam()
			return
		_phase = AttackPhase.CHARGE
		timer = _get_charge_timeout()
		_step_remaining = 0.0
		if not enemy.play_directional_animation(&"charge_run", true):
			enemy.play_directional_animation(&"run", true)
		_get_feedback().end_telegraph()


## Strips along the planned legs and a circle where the claw will come down.
func _add_route_warning() -> void:
	_telegraph = enemy.telegraph_attack(telegraph_duration)
	_route_lanes.clear()
	var from := enemy.global_position
	for _leg in ROUTE_LEGS:
		_route_lanes.append(_telegraph.add_lane(from, from, 0.1, false, true))
	_claw_zone = _telegraph.add_circle(from, _slam_radius(), false, true)
	_show_route_warning()


func _show_route_warning() -> void:
	if not _telegraph.is_winding_up():
		return
	var width := (
		EnemyTelegraph.get_body_width(enemy.contact_hitbox, FALLBACK_LANE_WIDTH_METERS)
		* LANE_WIDTH_SHARE
	)
	var from := enemy.global_position
	for leg in ROUTE_LEGS:
		var used := false
		if leg < _waypoints.size():
			used = from.distance_to(_waypoints[leg]) >= MIN_LANE_LENGTH_METERS
			if used:
				_telegraph.set_lane(_route_lanes[leg], from, _waypoints[leg], width, false)
			from = _waypoints[leg]
		_telegraph.set_zone_shown(_route_lanes[leg], used)
	var claw := _locked_target_position + Vector3(_attack_side * _claw_reach(), 0.0, 0.0)
	_telegraph.set_circle(_claw_zone, claw, _slam_radius(), false)


func _slam_radius() -> float:
	var shape := enemy.active_hitbox.get_node("CollisionShape3D") as CollisionShape3D
	return (shape.shape as CylinderShape3D).radius * shape.global_basis.get_scale().x


func _update_charge(delta: float) -> void:
	if _waypoints.is_empty() or _has_reached_locked_target() or _timer_finished(delta):
		_begin_slam()
		return
	if _is_leg_finished():
		_waypoints.pop_front()
		if _waypoints.is_empty():
			_begin_slam()
			return
		_turn_charge_corner(_leg_direction())
	if enemy.is_front_blocked() or not enemy.is_ground_ahead():
		_abandon_charge()
		return
	_step_remaining -= maxf(0.0, delta)
	if _step_remaining <= 0.0:
		_step_remaining = charge_step_interval
		_shake(charge_step_shake_pixels, charge_step_interval)
	enemy.move_in_direction(_charge_direction, delta, charge_speed_scale)


func _begin_slam() -> void:
	_clear_slam_marker()
	_phase = AttackPhase.SLAM
	timer = slam_impact_delay + slam_active_duration + slam_recovery_duration
	_slam_elapsed = 0.0
	_has_impacted = false
	_has_aftershocked = false
	enemy.telegraph_attack(slam_impact_delay)
	enemy.stop_movement()
	enemy._set_horizontal_velocity(Vector3.ZERO)
	# Face the planned claw strike, including when the approach was a backward step.
	# The side and warning stay fixed for the entire attack animation.
	_impact_side = _attack_side
	enemy.face_direction(Vector3(_impact_side, 0.0, 0.0))
	if not enemy.play_directional_animation(&"slam", true):
		enemy.play_directional_animation(&"hit", true)


func _update_slam(delta: float) -> void:
	enemy.stop_movement(delta)
	if not _has_impacted and not is_instance_valid(_slam_marker):
		_show_slam_marker()
	_slam_elapsed += maxf(0.0, delta)
	if is_instance_valid(_slam_marker):
		(_slam_marker.material_override as ShaderMaterial).set_shader_parameter(
			"progress", clampf(_slam_elapsed / maxf(0.001, slam_impact_delay), 0.0, 1.0)
		)
	if not _has_impacted and _slam_elapsed >= slam_impact_delay:
		_impact()
	if _slam_elapsed >= slam_impact_delay + slam_active_duration:
		enemy.end_active_attack()
	if not _has_aftershocked and _slam_elapsed >= slam_impact_delay + aftershock_delay:
		_has_aftershocked = true
		_shake(aftershock_shake_pixels, slam_shake_seconds)
	var combo_time := slam_impact_delay + slam_active_duration + combo_pause_seconds
	if _slam_elapsed >= combo_time and _can_follow_up():
		enemy.end_active_attack()
		_slams_completed += 1
		_plan_approach()
		_begin_slam()
		return
	if _timer_finished(delta):
		_return_to_patrol()


func _claw_reach() -> float:
	var fallback := Vector3(slam_reach_meters, 0.0, 0.0)
	return absf(CrabSlamImpact.get_claw_offset(enemy, slam_impact_bone, fallback).x)


## Stand beside the target at the actual artwork's reach, rather than running into it.
func _plan_approach() -> void:
	var target_position := enemy.target.global_position
	_attack_side = -1.0 if target_position.x < enemy.global_position.x else 1.0
	_locked_target_position = target_position - Vector3(_attack_side * _claw_reach(), 0.0, 0.0)
	_locked_target_position.y = enemy.global_position.y
	_waypoints = get_crab_route(
		enemy.global_position, _locked_target_position, arrival_distance, _attack_side
	)
	_charge_direction = _leg_direction()
	if _charge_direction.is_zero_approx():
		_charge_direction = Vector3(_attack_side, 0.0, 0.0)
	enemy.face_direction(_charge_direction)


func _is_target_in_claw_reach() -> bool:
	if not enemy.has_target():
		return false
	var offset := enemy.target.global_position - enemy.global_position
	return (
		absf(absf(offset.x) - _claw_reach()) <= melee_alignment_tolerance
		and absf(offset.z) <= melee_alignment_tolerance
	)


func _can_follow_up() -> bool:
	return (
		_slams_completed == 0
		and enemy.hp.current_hp <= enemy.hp.get_max_hp() * combo_health_ratio
		and _is_target_in_claw_reach()
	)


## The claw meets the ground: damage, shake, a short freeze and the cracked ground together.
func _impact() -> void:
	_has_impacted = true
	if is_instance_valid(_slam_marker):
		_slam_marker.hide()
	# The warned position is authoritative even if the target moves or the art bobs.
	var offset := _slam_position - enemy.global_position
	enemy.active_hitbox.global_position = _slam_position
	enemy.begin_active_attack(1, &"elite_crab_slam")
	# Sample at the impact frame; Area3D overlaps otherwise lag behind the moved hitbox.
	enemy.active_hitbox.sample_shape()
	_shake(slam_shake_pixels, slam_shake_seconds)
	if slam_hitstop_seconds > 0.0:
		enemy.get_node("/root/HitstopController").request(slam_hitstop_seconds)
	var effect := CrabSlamImpact.spawn_at_ground(slam_impact_scene, enemy, offset)
	if effect != null:
		effect.scale = Vector3.ONE * slam_impact_scale


func _return_to_patrol() -> void:
	var patrol := get_node_or_null("../Patrol") as EliteCrabPatrol
	if patrol != null:
		patrol.start_charge_cooldown()
	request_state(&"patrol")


func _abandon_charge() -> void:
	enemy.stop_movement()
	enemy.turn_around()
	var patrol := get_node_or_null("../Patrol") as EliteCrabPatrol
	if patrol != null:
		patrol.start_unreachable_target_cooldown()
	request_state(&"patrol")


## Exact heading of the current leg: sideways or a 45 degree diagonal.
func _leg_direction() -> Vector3:
	if _waypoints.is_empty():
		return Vector3.ZERO
	var offset := _waypoints.front() - enemy.global_position as Vector3
	if absf(offset.z) <= arrival_distance:
		return Vector3(signf(offset.x), 0.0, 0.0)
	var side := signf(offset.x) if absf(offset.x) > 0.01 else 1.0
	return Vector3(side, 0.0, signf(offset.z)).normalized()


func _is_leg_finished() -> bool:
	var remaining := _waypoints.front() - enemy.global_position as Vector3
	remaining.y = 0.0
	return remaining.dot(_charge_direction) <= arrival_distance * 0.5


func _has_reached_locked_target() -> bool:
	var offset := _locked_target_position - enemy.global_position
	return absf(offset.x) <= arrival_distance and absf(offset.z) <= arrival_distance


func _turn_charge_corner(next_direction: Vector3) -> void:
	# Keep the speed but drop the old heading, so a corner never drifts straight up or down.
	var speed := Vector2(enemy.velocity.x, enemy.velocity.z).length()
	enemy._set_horizontal_velocity(next_direction * speed)
	_charge_direction = next_direction
	enemy.face_direction(_charge_direction)
	enemy._refresh_direction_checks()


func _get_charge_timeout() -> float:
	var route_distance := 0.0
	var previous := enemy.global_position
	for waypoint in _waypoints:
		route_distance += Vector2(waypoint.x - previous.x, waypoint.z - previous.z).length()
		previous = waypoint
	var charge_speed := 0.0
	if enemy.data != null:
		charge_speed = enemy.data.move_speed * charge_speed_scale
	# Covers acceleration from rest and the second leg of a bent charge.
	return maxf(charge_duration, route_distance / maxf(0.01, charge_speed) + 0.4)


func _timer_finished(delta: float) -> bool:
	return timer <= 0.0 or update_timer(delta)


func _shake(pixels: float, duration_seconds: float) -> void:
	enemy.get_node("/root/ScreenShakeController").request(pixels, duration_seconds)


## Waypoints of a charge made only of sideways and 45 degree diagonal legs. A target mostly
## to the side takes a diagonal then a sideways leg; one mostly above or below takes two
## opposite diagonals, the first towards `preferred_side` when it is straight ahead.
static func get_crab_route(
	from: Vector3, to: Vector3, arrival_tolerance: float = 0.0, preferred_side: float = 1.0
) -> Array[Vector3]:
	var offset := to - from
	var width := absf(offset.x)
	var depth := absf(offset.z)
	var route: Array[Vector3] = []
	if depth <= arrival_tolerance:
		if width > arrival_tolerance:
			route.append(Vector3(to.x, from.y, from.z))
		return route
	var side := signf(offset.x) if width > 0.01 else signf(preferred_side)
	if width >= depth:
		route.append(Vector3(from.x + side * depth, from.y, to.z))
		if width - depth > arrival_tolerance:
			route.append(Vector3(to.x, from.y, to.z))
		return route
	var first_leg := (depth + width) * 0.5
	var second_leg := (depth - width) * 0.5
	var corner := from + Vector3(side * first_leg, 0.0, signf(offset.z) * first_leg)
	route.append(corner)
	if second_leg > arrival_tolerance:
		route.append(Vector3(to.x, from.y, to.z))
	return route


func _get_feedback() -> EliteFeedback:
	return enemy.get_node_or_null("EliteFeedback") as EliteFeedback


func _show_slam_marker() -> void:
	var fallback := Vector3(_impact_side * slam_reach_meters, 0.0, 0.0)
	_slam_position = (
		enemy.global_position + CrabSlamImpact.get_claw_offset(enemy, slam_impact_bone, fallback)
	)
	_slam_marker = CrabBroodVfx.create_marker(
		enemy.get_parent(), _slam_position, _slam_radius() / SLAM_RING_EDGE_RATIO
	)
	var material := _slam_marker.material_override as ShaderMaterial
	material.shader = SLAM_WARNING_SHADER
	material.set_shader_parameter("tint", WARNING_COLOR)


func _clear_slam_marker() -> void:
	if is_instance_valid(_slam_marker):
		_slam_marker.queue_free()
	_slam_marker = null
