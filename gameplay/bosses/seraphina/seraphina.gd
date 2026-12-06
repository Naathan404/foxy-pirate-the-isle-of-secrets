class_name SeraphinaBoss
extends BossBase
## Rooted swamp boss: all targets are fixed during their visible warning.

enum Action { IDLE, TAIL, FANG, VENOM, HUNT, MANTLE, IMPACT, RECOVERY }

const HAZARD := preload("res://gameplay/bosses/seraphina/seraphina_hazard.gd")
const TAIL_RANGE_METERS := 4.8
const FANG_RANGE_METERS := 7.2
const TAIL_RADIUS_METERS := 2.2
const FANG_RADIUS_METERS := 1.25
const VENOM_RADIUS_METERS := 1.05
const HUNT_RADIUS_METERS := 1.25
const HUNT_MIN_DISTANCE_METERS := 5.0
const MAX_ARENA_COORDINATE_METERS := 16.0
const VENOM_POOL_SECONDS := 4.5
const MANTLE_COOLDOWN_SECONDS := 10.0
const MANTLE_HOLD_SECONDS := 1.65
const MANTLE_WINDUP_SECONDS := 0.55
const RANGED_PRESSURE_DISTANCE_METERS := 8.0
const RANGED_HITS_FOR_MANTLE := 3
const CAMERA_MIN_SCALE := 1.12
const CAMERA_MAX_SCALE := 1.4
const CAMERA_SCALE_PER_METER := 0.015
const CAMERA_BLEND_SECONDS := 0.45
const IMPACT_POSE_SECONDS := 0.2

@export_range(0.5, 3.0, 0.05, "suffix:s") var tail_windup_seconds := 0.82
@export_range(0.5, 3.0, 0.05, "suffix:s") var fang_windup_seconds := 0.78
@export_range(0.5, 3.0, 0.05, "suffix:s") var venom_windup_seconds := 0.95
@export_range(0.5, 3.0, 0.05, "suffix:s") var hunt_windup_seconds := 1.0
@export_range(0.3, 2.0, 0.05, "suffix:s") var recovery_seconds := 0.9

var _action: Action = Action.IDLE
var _action_remaining_seconds: float = 1.0
var _windup_duration_seconds: float = 1.0
var _mantle_cooldown_seconds: float = 0.0
var _ranged_hits: int = 0
var _last_attack: Action = Action.IDLE
var _locked_direction: Vector3 = Vector3.BACK
var _shield_direction: Vector3 = Vector3.BACK
var _hazards: Array[SeraphinaHazard] = []
var _fight_camera: BoundedFollowCamera3D

@onready var _visual: SeraphinaVisual = $Visual


func _ready() -> void:
	activation_enabled = false
	super()


func _on_fight_started() -> void:
	_action_remaining_seconds = 0.8
	_fight_camera = get_viewport().get_camera_3d() as BoundedFollowCamera3D
	if is_instance_valid(_fight_camera):
		_fight_camera.begin_area_framing(
			self, _camera_focus(), _camera_distance_scale(), CAMERA_BLEND_SECONDS
		)


func _on_fight_tick(delta: float) -> void:
	super(delta)
	if is_instance_valid(_fight_camera) and is_instance_valid(target):
		_fight_camera.update_area_framing(self, _camera_focus(), _camera_distance_scale())
	_mantle_cooldown_seconds = maxf(0.0, _mantle_cooldown_seconds - delta)
	if is_staggered():
		if _action != Action.IDLE:
			_cancel_action()
		return
	if _action in [Action.TAIL, Action.FANG, Action.VENOM, Action.HUNT]:
		_visual.set_charge(1.0 - _action_remaining_seconds / maxf(_windup_duration_seconds, 0.05))
	_action_remaining_seconds -= delta
	if _action_remaining_seconds > 0.0:
		return
	match _action:
		Action.IDLE:
			_choose_action()
		Action.MANTLE:
			_begin_recovery()
		Action.IMPACT:
			_begin_recovery()
		Action.RECOVERY:
			_action = Action.IDLE
			_action_remaining_seconds = _current_interval()
			_visual.set_pose(&"idle", _locked_direction)
		_:
			_begin_impact()


func _on_can_receive_damage(damage: DamageContext) -> bool:
	if not fighting or not is_instance_valid(target):
		return true
	var incoming := damage.origin - global_position
	incoming.y = 0.0
	var distance := incoming.length()
	if _action == Action.MANTLE and _action_remaining_seconds < MANTLE_HOLD_SECONDS:
		if distance > RANGED_PRESSURE_DISTANCE_METERS:
			return incoming.normalized().dot(_shield_direction) < 0.55
	if distance > RANGED_PRESSURE_DISTANCE_METERS:
		_ranged_hits += 1
	return true


func _on_stagger_broken(_duration_seconds: float) -> void:
	_cancel_action()


func _on_fight_ended() -> void:
	_clear_hazards()
	_visual.set_pose(&"idle", Vector3.BACK)
	if is_instance_valid(_fight_camera):
		_fight_camera.end_area_framing(self, CAMERA_BLEND_SECONDS)


func _on_phase_entered(index: int) -> void:
	# Phase thresholds are live; later steps can add phase-two skills without changing save data.
	_visual.set_phase(index)
	_action_remaining_seconds = minf(_action_remaining_seconds, _current_interval())


func _choose_action() -> void:
	if not is_instance_valid(target):
		_action_remaining_seconds = 0.3
		return
	_locked_direction = target.global_position - global_position
	_locked_direction.y = 0.0
	var distance := _locked_direction.length()
	_locked_direction = _locked_direction.normalized()
	if _locked_direction.is_zero_approx():
		_locked_direction = Vector3.BACK
	if _ranged_hits >= RANGED_HITS_FOR_MANTLE and _mantle_cooldown_seconds <= 0.0:
		_start_mantle()
		return
	var on_flank := absf(_locked_direction.x) > absf(_locked_direction.z)
	var next := Action.HUNT
	if distance <= TAIL_RANGE_METERS:
		next = (
			Action.FANG
			if _last_attack == Action.TAIL or on_flank and _last_attack != Action.FANG
			else Action.TAIL
		)
	elif distance <= FANG_RANGE_METERS:
		next = Action.HUNT if _last_attack == Action.FANG else Action.FANG
	else:
		next = (
			Action.VENOM
			if _last_attack != Action.VENOM and not _is_mud(target.global_position)
			else Action.HUNT
		)
		if next == Action.VENOM and _active_poison_count() >= 3:
			next = Action.HUNT
	if next == Action.HUNT and distance < HUNT_MIN_DISTANCE_METERS:
		next = Action.FANG
	_start_attack(next)


func _start_attack(next: Action) -> void:
	_action = next
	_last_attack = next
	match next:
		Action.TAIL:
			_action_remaining_seconds = tail_windup_seconds
			_visual.set_pose(&"tail", _locked_direction)
			_spawn_hazard(
				global_position + _locked_direction * 2.9,
				TAIL_RADIUS_METERS,
				tail_windup_seconds,
				0.12,
				2.0,
				false
			)
		Action.FANG:
			_action_remaining_seconds = fang_windup_seconds
			var hair_bite := absf(_locked_direction.x) > absf(_locked_direction.z)
			_visual.set_pose(&"fang_hair" if hair_bite else &"fang", _locked_direction)
			var side := Vector3(-_locked_direction.z, 0.0, _locked_direction.x)
			var offset := side * 0.85 if hair_bite else Vector3.ZERO
			_spawn_hazard(
				global_position + _locked_direction * 4.1 + offset,
				FANG_RADIUS_METERS,
				fang_windup_seconds,
				0.12,
				2.0,
				false,
				&"fang_hair" if hair_bite else &"fang"
			)
		Action.VENOM:
			_action_remaining_seconds = venom_windup_seconds
			_visual.set_pose(&"venom", _locked_direction)
			_spawn_venom_line()
		Action.HUNT:
			_action_remaining_seconds = hunt_windup_seconds
			_visual.set_pose(&"hunt", _locked_direction)
			var spot := _clamp_to_arena(target.global_position)
			if _is_mud(spot) or not _has_walkable_floor(spot):
				spot = _clamp_to_arena(global_position + _locked_direction * 6.0)
			if _has_walkable_floor(spot) and not _is_mud(spot):
				_spawn_hazard(
					spot, HUNT_RADIUS_METERS, hunt_windup_seconds, 0.14, 2.0, false, &"hunt"
				)
	_windup_duration_seconds = _action_remaining_seconds
	_visual.set_charge(0.0)


func _spawn_venom_line() -> void:
	var center := _clamp_to_arena(target.global_position)
	var side := Vector3(-_locked_direction.z, 0.0, _locked_direction.x)
	var spawned := 0
	for offset in [-2.5, 0.0, 2.5]:
		if _active_poison_count() >= 3:
			break
		var spot := _clamp_to_arena(center + side * offset)
		if not _is_valid_venom_spot(spot):
			continue
		_spawn_hazard(
			spot,
			VENOM_RADIUS_METERS,
			venom_windup_seconds,
			VENOM_POOL_SECONDS,
			0.45,
			true,
			&"venom"
		)
		spawned += 1
		if spawned >= 3:
			break
	if spawned == 0:
		var fallback := _clamp_to_arena(global_position + _locked_direction * 8.0)
		if _is_valid_venom_spot(fallback):
			_spawn_hazard(
				fallback,
				VENOM_RADIUS_METERS,
				venom_windup_seconds,
				VENOM_POOL_SECONDS,
				0.45,
				true,
				&"venom"
			)


func _spawn_hazard(
	spot: Vector3,
	radius: float,
	warning: float,
	duration: float,
	damage: float,
	poison: bool,
	kind: StringName = &"tail"
) -> void:
	_prune_hazards()
	var hazard := HAZARD.new() as SeraphinaHazard
	hazard.source = self
	hazard.radius_meters = radius
	hazard.warning_seconds = warning
	hazard.active_seconds = duration
	hazard.damage_hp = damage
	hazard.poison = poison
	hazard.kind = kind
	hazard.travel_origin = global_position + Vector3.UP * (4.3 if poison else 0.08)
	get_parent().add_child(hazard)
	hazard.global_position = Vector3(spot.x, global_position.y, spot.z)
	_hazards.append(hazard)


func _start_mantle() -> void:
	_action = Action.MANTLE
	_action_remaining_seconds = MANTLE_WINDUP_SECONDS + MANTLE_HOLD_SECONDS
	_mantle_cooldown_seconds = MANTLE_COOLDOWN_SECONDS
	_ranged_hits = 0
	_shield_direction = _locked_direction
	_visual.set_pose(&"mantle", _locked_direction)


func _begin_impact() -> void:
	_action = Action.IMPACT
	_action_remaining_seconds = IMPACT_POSE_SECONDS
	_visual.set_charge(1.0)


func _begin_recovery() -> void:
	_action = Action.RECOVERY
	_action_remaining_seconds = recovery_seconds
	_visual.set_pose(&"idle", _locked_direction)


func _cancel_action() -> void:
	_clear_hazards()
	_action = Action.IDLE
	_action_remaining_seconds = _current_interval()
	_visual.set_pose(&"idle", _locked_direction)


func _clear_hazards() -> void:
	for hazard in _hazards:
		if is_instance_valid(hazard):
			hazard.queue_free()
	_hazards.clear()


func _active_poison_count() -> int:
	_prune_hazards()
	var count := 0
	for hazard in _hazards:
		if hazard.poison:
			count += 1
	return count


func _prune_hazards() -> void:
	for index in range(_hazards.size() - 1, -1, -1):
		if not is_instance_valid(_hazards[index]) or _hazards[index].is_queued_for_deletion():
			_hazards.remove_at(index)


func _current_interval() -> float:
	return boss_data.phases[phase_index].skill_interval


func _camera_focus() -> Vector3:
	return global_position.lerp(target.global_position, 0.5)


func _camera_distance_scale() -> float:
	var distance := global_position.distance_to(target.global_position)
	return clampf(
		CAMERA_MIN_SCALE + distance * CAMERA_SCALE_PER_METER, CAMERA_MIN_SCALE, CAMERA_MAX_SCALE
	)


func _clamp_to_arena(point: Vector3) -> Vector3:
	return Vector3(
		clampf(point.x, -MAX_ARENA_COORDINATE_METERS, MAX_ARENA_COORDINATE_METERS),
		global_position.y,
		clampf(point.z, -MAX_ARENA_COORDINATE_METERS, MAX_ARENA_COORDINATE_METERS)
	)


func _is_mud(point: Vector3) -> bool:
	for node in get_tree().get_nodes_in_group("mud_zones"):
		if node is MudZone and (node as MudZone).contains_world_point(point):
			return true
	return false


func _is_valid_venom_spot(point: Vector3) -> bool:
	if _is_mud(point) or not _has_walkable_floor(point):
		return false
	if point.distance_to(global_position) < TAIL_RANGE_METERS:
		return false
	_prune_hazards()
	for hazard in _hazards:
		if hazard.poison and hazard.global_position.distance_to(point) < VENOM_RADIUS_METERS * 2.4:
			return false
	return true


func _has_walkable_floor(point: Vector3) -> bool:
	var from := point + Vector3.UP * 2.0
	var to := point - Vector3.UP * 3.0
	var query := PhysicsRayQueryParameters3D.create(from, to, CombatLayers.WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and (hit.normal as Vector3).dot(Vector3.UP) > 0.7
