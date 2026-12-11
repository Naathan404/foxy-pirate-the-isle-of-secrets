class_name SeraphinaBoss
extends BossBase
## Seraphina, the Venomous: 2/3-perimeter patrol, cobra overhead slam, spring leap, and 3 phases.

enum State {
	PATROL,
	COBRA_CHARGE,
	COBRA_TELEGRAPH_FLASH,
	COBRA_SLAM,
	WHIP_CHARGE,
	WHIP_SWEEP,
	WHIP_RETREAT,
	VENOM_REAR,
	VENOM_SPIT,
	LEAP_COIL_CHARGE,
	LEAP_AIRBORNE,
	LEAP_LAND_SLAM,
	RING_ENCIRCLE,
	SHED_CHARGE,
	SHED_EVADE,
	GAZE_CHARGE,
	GAZE_PULSE,
	VULNERABLE,
	RECOVERY,
	STAGGERED,
}

enum SkillKind {
	COBRA_SLAM,
	COILING_WHIP,
	VENOM_SPIT,
	SPRING_LEAP,
	CLINGING_RING,
	SHED_DECOY,
	VENOMOUS_GAZE,
}

const AI_CLASS := preload("res://gameplay/bosses/seraphina/seraphina_ai.gd")
const LOCOMOTION := preload("res://gameplay/bosses/seraphina/seraphina_locomotion.gd")
const VISUAL_BRIDGE_SCRIPT := preload("res://gameplay/bosses/seraphina/seraphina_visual_bridge.gd")
const COMBAT_VFX := preload("res://gameplay/bosses/seraphina/seraphina_combat_vfx.gd")

const CAMERA_BLEND_SECONDS := 0.45

const COBRA_REACH_DEFAULT := 7.2
const COBRA_HALF_WIDTH_METERS := 1.45
const COBRA_SLAM_SECONDS := 0.28
const COBRA_FLASH_SECONDS := 0.28
const COBRA_TRAIL_RADIUS := 1.2
const COBRA_TRAIL_DURATION := 3.5

const WHIP_SWEEP_SECONDS := 0.26
const WHIP_RETREAT_SECONDS := 0.42
const WHIP_RETREAT_DISTANCE := 1.8
const WHIP_SLAM_HALF_WIDTH := 1.45

const VENOM_SHOT_INTERVAL := 0.30
const VENOM_POOL_CAP_BY_PHASE := [3, 3, 4]

const LEAP_PREDICT_LEAD_SECONDS := 0.45
const LEAP_PREDICT_MAX_METERS := 5.5
const LEAP_LAND_SECONDS := 0.50
const LEAP_LAND_DAMAGE_SECONDS := 0.28

const RING_RADIUS_METERS := 6.5
const RING_ENCIRCLE_SECONDS := 4.4
const RING_CIRCLE_FRACTION := 0.70
const RING_CIRCLE_TURNS := 1.05
const RING_HEAD_SPEED_METERS_PER_SECOND := 22.0
const RING_GAP_COUNT_BY_PHASE := [3, 3, 2]
const VULNERABLE_STAGGER_MULT := 1.35

const SHED_EVADE_SECONDS := 0.45
const SHED_EVADE_DISTANCE := 6.5
const GAZE_PULSE_SECONDS := 0.25
const GAZE_FACING_DOT_THRESHOLD := 0.25

const COUNTER_HIT_THRESHOLD := 5
const COUNTER_WINDOW_SECONDS := 2.2
const COUNTER_COOLDOWN_SECONDS := 8.0
const COUNTER_WINDUP_SECONDS := 0.72

const WARNING_COLOR_TOXIC := Color(0.28, 0.96, 0.38, 0.38)
const WARNING_COLOR_CRIMSON := Color(1.0, 0.24, 0.18, 0.44)
const PATROL_FOCUS_FOLLOW_RATE := 0.65
const EVADE_TURN_RATE_RAD := 4.8

var _state: State = State.PATROL
var _state_remaining_seconds: float = 0.8
var _state_duration_seconds: float = 0.8
var _clock_seconds: float = 0.0
var _orbit_sign: float = 1.0
var _move_heading: Vector3 = Vector3.BACK
var _patrol_focus: Vector3 = Vector3.ZERO
var _ground_y: float = 0.3
var _attack_id_counter: int = 1
var _last_skill: int = -1
var _desperate_triggered: bool = false
var _desperate_leap_pending: bool = false
var _stagger_vulnerability_mult: float = 1.0

var _cobra_pivot: Vector3 = Vector3.ZERO
var _cobra_dir: Vector3 = Vector3.BACK
var _cobra_reach: float = COBRA_REACH_DEFAULT
var _cobras_remaining: int = 1
var _cobra_impact_done: bool = false

var _whip_base_angle: float = 0.0
var _whip_arc_rad: float = deg_to_rad(210.0)
var _whip_dir: Vector3 = Vector3.BACK
var _whip_reach: float = 7.0
var _whip_side_sign: float = 1.0
var _whip_impact_done: bool = false
var _whip_retreat_dir: Vector3 = Vector3.BACK

var _venom_shots_left: int = 0
var _venom_shot_cd: float = 0.0

var _leap_launch_pos: Vector3 = Vector3.ZERO
var _leap_target_pos: Vector3 = Vector3.ZERO
var _leap_radius: float = 3.2
var _leaps_remaining: int = 1
var _leap_wave_done: bool = false

var _ring_center: Vector3 = Vector3.ZERO
var _ring_start_angle: float = 0.0
var _ring_start_radius: float = 0.0
var _active_encircle_ring: SeraphinaThornRing

var _shed_evade_dir: Vector3 = Vector3.BACK
var _gaze_dir: Vector3 = Vector3.BACK
var _gaze_range: float = 10.5
var _gaze_cone_deg: float = 72.0
var _gaze_damage: float = 0.5
var _gaze_pulsed: bool = false

var _counter_hits: int = 0
var _counter_window_left: float = 0.0
var _counter_cooldown_left: float = 0.0
var _skill_cooldowns: Dictionary[int, float] = {}

var _fight_camera: BoundedFollowCamera3D
var _cam_state: Dictionary = {}
var _active_projectiles: Array[VenomPoolProjectile] = []
var _active_pools: Array[VenomAcidPool] = []
var _active_bolts: Array[SeraphinaHairBolt] = []
var _active_rings: Array[SeraphinaThornRing] = []
var _active_waves: Array[SeraphinaShockwave] = []
var _active_decoys: Array[SeraphinaShedDecoy] = []

@onready var _visual_bridge: SeraphinaVisualBridge = $VisualBridge
@onready var _telegraph: SeraphinaTelegraph = $Telegraph
@onready var _body_shape: CollisionShape3D = $CollisionShape3D
@onready var _attack_hitbox: HitBox = $AttackHitBox
@onready var _attack_shape: CollisionShape3D = $AttackHitBox/CollisionShape3D


func _ready() -> void:
	activation_enabled = false
	super()
	_ground_y = global_position.y
	if is_instance_valid(_attack_hitbox):
		_attack_hitbox.actor = self
		_attack_hitbox.team = CombatTeams.ENEMY
		_attack_hitbox.collision_layer = CombatLayers.ENEMY_ATTACK
		_attack_hitbox.collision_mask = CombatLayers.PLAYER_HURTBOX
	damaged.connect(_on_boss_damaged)
	if is_instance_valid(_visual_bridge):
		_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.COILED_IDLE, Vector3.BACK)
		_visual_bridge.reset_tail(global_position, Vector3.BACK)


func _physics_process(delta: float) -> void:
	super(delta)
	if (not fighting) and is_instance_valid(_visual_bridge):
		_visual_bridge.update_tail_path(global_position, Vector3.ZERO, 0.0, delta)


func receive_damage(damage: DamageContext) -> float:
	if damage == null or _stagger_vulnerability_mult <= 1.0:
		return super(damage)
	var base_stagger := damage.stagger_damage
	damage.stagger_damage = base_stagger * _stagger_vulnerability_mult
	var applied := super(damage)
	damage.stagger_damage = base_stagger
	return applied


func _on_fight_started() -> void:
	_state = State.PATROL
	_state_remaining_seconds = 3.8
	_desperate_triggered = false
	_desperate_leap_pending = false
	_stagger_vulnerability_mult = 1.0
	_set_airborne_collision(false)
	_move_heading = _dir_to_target()
	_patrol_focus = _target_position()
	_visual_bridge.set_phase_visual(phase_index)
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.PATROL_SLITHER, _dir_to_target())
	_fight_camera = get_viewport().get_camera_3d() as BoundedFollowCamera3D
	_cam_state.clear()
	_update_fight_camera(true, 0.0)


func _on_fight_tick(delta: float) -> void:
	super(delta)
	_clock_seconds += delta
	_tick_timers(delta)
	_update_fight_camera(false, delta)
	if is_staggered():
		_handle_stagger_tick(delta)
		return
	if _state == State.STAGGERED:
		_enter_idle_state(false, _get_skill_interval())
	_advance_state(delta)
	_visual_bridge.update_tail_path(global_position, velocity, 0.0, delta)


func _on_can_receive_damage(_damage: DamageContext) -> bool:
	return (
		_state != State.LEAP_AIRBORNE
		and _state != State.COBRA_TELEGRAPH_FLASH
		and not (_state == State.COBRA_CHARGE and _state_progress() >= 0.45)
	)


func _on_phase_entered(index: int) -> void:
	_visual_bridge.set_phase_visual(index)
	_request_screen_shake(9.0, 0.28)
	if index == 2 and not _desperate_triggered:
		_trigger_desperate_open()


func _on_fight_ended() -> void:
	_reset_combat_posture(false)
	_visual_bridge.set_tail_colliders_enabled(false)
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.DEATH, _dir_to_target())
	_visual_bridge.update_tail_path(global_position, Vector3.ZERO, 0.0, 0.0)
	_cleanup_active_hazards(true)
	if is_instance_valid(_fight_camera):
		_fight_camera.end_area_framing(self, CAMERA_BLEND_SECONDS)
		_fight_camera = null


func get_visual_bridge() -> SeraphinaVisualBridge:
	return _visual_bridge


func get_current_state_name() -> String:
	return State.keys()[_state]


func trigger_skill_for_test(skill_kind: int) -> void:
	_desperate_leap_pending = false
	_reset_combat_posture(true)
	_start_skill(skill_kind)


func get_combat_counts() -> Dictionary:
	return {
		"rings": _active_rings.size(),
		"bolts": _active_bolts.size(),
		"pools": _active_pools.size(),
		"projectiles": _active_projectiles.size(),
		"waves": _active_waves.size(),
		"decoys": _active_decoys.size(),
		"desperate_embrace": _desperate_triggered,
		"stagger_mult": _stagger_vulnerability_mult,
	}


func _tick_timers(delta: float) -> void:
	_counter_cooldown_left = maxf(0.0, _counter_cooldown_left - delta)
	if _counter_window_left > 0.0:
		_counter_window_left = maxf(0.0, _counter_window_left - delta)
		if _counter_window_left <= 0.0:
			_counter_hits = 0
	for key: int in _skill_cooldowns.keys():
		_skill_cooldowns[key] = maxf(0.0, _skill_cooldowns[key] - delta)


func _handle_stagger_tick(delta: float) -> void:
	if _state != State.STAGGERED:
		_reset_combat_posture(true)
		_cleanup_active_hazards(false)
		_state = State.STAGGERED
		_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.STAGGER, _dir_to_target())
	velocity = Vector3.ZERO
	_visual_bridge.update_tail_path(global_position, velocity, 0.0, delta)


func _reset_combat_posture(restore_colliders: bool) -> void:
	_end_hitbox()
	_telegraph.clear_all()
	_visual_bridge.set_tail_lash_pose(false, global_position, Vector3.BACK, 0.0, 1.0, false, 0.0)
	_visual_bridge.set_spring_pose(0, 0.0)
	_stagger_vulnerability_mult = 1.0
	if restore_colliders:
		_set_airborne_collision(false)


func _set_hurtbox_enabled(enabled: bool) -> void:
	if is_instance_valid(hurtbox):
		hurtbox.enabled = enabled
		hurtbox.set_deferred(&"monitorable", enabled)


func _set_airborne_collision(airborne: bool) -> void:
	if is_instance_valid(_body_shape):
		_body_shape.disabled = airborne
	collision_layer = 0 if airborne else CombatLayers.ENEMY_BODY
	_set_hurtbox_enabled(not airborne)
	if is_instance_valid(_visual_bridge):
		_visual_bridge.set_tail_colliders_enabled(not airborne)


func _advance_state(delta: float) -> void:
	match _state:
		State.PATROL:
			_tick_patrol(delta)
		State.COBRA_CHARGE:
			_tick_cobra_charge(delta)
		State.COBRA_TELEGRAPH_FLASH:
			_tick_cobra_flash(delta)
		State.COBRA_SLAM:
			_tick_cobra_slam(delta)
		State.WHIP_CHARGE:
			_tick_whip_charge(delta)
		State.WHIP_SWEEP:
			_tick_whip_sweep(delta)
		State.WHIP_RETREAT:
			_tick_whip_retreat(delta)
		State.VENOM_REAR:
			_tick_venom_rear(delta)
		State.VENOM_SPIT:
			_tick_venom_spit(delta)
		State.LEAP_COIL_CHARGE:
			_tick_leap_charge(delta)
		State.LEAP_AIRBORNE:
			_tick_leap_airborne(delta)
		State.LEAP_LAND_SLAM:
			_tick_leap_land(delta)
		State.RING_ENCIRCLE:
			_tick_ring_encircle(delta)
		State.SHED_CHARGE:
			_tick_shed_charge(delta)
		State.SHED_EVADE:
			_tick_shed_evade(delta)
		State.GAZE_CHARGE:
			_tick_gaze_charge(delta)
		State.GAZE_PULSE:
			_tick_gaze_pulse(delta)
		State.VULNERABLE, State.RECOVERY:
			_tick_wait_to_patrol(delta)


func _tick_patrol(delta: float) -> void:
	_patrol_focus = _patrol_focus.lerp(
		_target_position(), clampf(delta * PATROL_FOCUS_FOLLOW_RATE, 0.0, 1.0)
	)
	var vel := LOCOMOTION.compute_perimeter_patrol_velocity(
		global_position, phase_index, _clock_seconds, _orbit_sign, _patrol_focus
	)
	vel = _visual_bridge.coordinate_patrol(global_position, vel, _move_heading, delta)
	if not vel.is_zero_approx():
		_move_heading = vel.normalized()
	_move_planar(vel, delta)
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.PATROL_SLITHER, velocity)
	_state_remaining_seconds -= delta
	if _state_remaining_seconds > 0.0:
		return
	var in_mud_and_poison := (
		target is Player and (target as Player).is_in_mud() and (target as Player).is_poisoned()
	)
	var picked: int = AI_CLASS.choose_skill(
		_flat_distance_to_target(), phase_index, _last_skill, _skill_cooldowns, in_mud_and_poison
	)
	_start_skill(picked)


func _start_skill(skill_kind: int) -> void:
	_last_skill = skill_kind
	_reset_combat_posture(true)
	match skill_kind:
		SkillKind.COBRA_SLAM:
			_begin_cobra_charge(true)
		SkillKind.COILING_WHIP:
			_begin_whip_charge(false)
		SkillKind.VENOM_SPIT:
			_begin_venom_rear()
		SkillKind.SPRING_LEAP:
			_begin_spring_leap(true)
		SkillKind.CLINGING_RING:
			_begin_ring_encircle()
		SkillKind.SHED_DECOY:
			_begin_shed_charge()
		SkillKind.VENOMOUS_GAZE:
			_begin_gaze_charge()


func _begin_cobra_charge(reset_sequence: bool = false) -> void:
	if reset_sequence:
		_cobras_remaining = int(_skill_val(SkillKind.COBRA_SLAM, &"count", 1))
		_set_cooldown(SkillKind.COBRA_SLAM, 6.0)
	_state = State.COBRA_CHARGE
	var windup := float(_skill_val(SkillKind.COBRA_SLAM, &"windup", 0.95))
	_state_duration_seconds = maxf(0.35, windup - COBRA_FLASH_SECONDS)
	_state_remaining_seconds = _state_duration_seconds
	_cobra_pivot = global_position
	_cobra_dir = _dir_to_target()
	_cobra_reach = float(_skill_val(SkillKind.COBRA_SLAM, &"reach_meters", COBRA_REACH_DEFAULT))
	_cobra_impact_done = false
	velocity = Vector3.ZERO
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.COBRA_CHARGE, _cobra_dir)
	_visual_bridge.set_spring_pose(1, 0.0, _cobra_pivot, _cobra_pivot)


func _tick_cobra_charge(delta: float) -> void:
	_state_remaining_seconds -= delta
	var prog := _state_progress()
	if prog >= 0.45:
		_set_hurtbox_enabled(false)
	_visual_bridge.set_spring_pose(1, prog, _cobra_pivot, _cobra_pivot)
	if _state_remaining_seconds > 0.0:
		return
	if not _visual_bridge.is_spring_coil_ready():
		return
	_state = State.COBRA_TELEGRAPH_FLASH
	_state_duration_seconds = COBRA_FLASH_SECONDS
	_state_remaining_seconds = COBRA_FLASH_SECONDS
	_set_hurtbox_enabled(false)
	_flash_cobra_beam(0.1)


func _tick_cobra_flash(delta: float) -> void:
	_state_remaining_seconds -= delta
	_visual_bridge.set_spring_pose(1, 1.0, _cobra_pivot, _cobra_pivot)
	_flash_cobra_beam(_state_progress())
	if _state_remaining_seconds > 0.0:
		return
	_telegraph.clear_all()
	_state = State.COBRA_SLAM
	_state_duration_seconds = COBRA_SLAM_SECONDS
	_state_remaining_seconds = COBRA_SLAM_SECONDS
	_set_hurtbox_enabled(true)
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.COBRA_SLAM, _cobra_dir)
	_visual_bridge.set_spring_pose(0, 0.0)
	_visual_bridge.set_cobra_pose(_cobra_pivot, _cobra_dir, true, 0.0, _cobra_reach * 0.72)
	var dmg := float(_skill_val(SkillKind.COBRA_SLAM, &"damage", 1.5))
	_activate_hitbox(
		dmg, DamageContext.POISON_CONTACT_TAG, COBRA_HALF_WIDTH_METERS + 0.4, Vector3.ZERO
	)


func _tick_cobra_slam(delta: float) -> void:
	_state_remaining_seconds -= delta
	var prog := _state_progress()
	_visual_bridge.set_cobra_pose(_cobra_pivot, _cobra_dir, true, prog, _cobra_reach * 0.72)
	var slam_spot := LOCOMOTION.clamp_to_arena(_cobra_pivot + _cobra_dir * (_cobra_reach * 0.72))
	slam_spot.y = _ground_y
	global_position = _cobra_pivot.lerp(slam_spot, smoothstep(0.0, 0.85, prog))
	var hit_center := _cobra_pivot + _cobra_dir * (_cobra_reach * clampf(prog * 1.15, 0.0, 1.0))
	hit_center.y = _ground_y
	_attack_hitbox.global_position = hit_center
	if not _cobra_impact_done and prog >= 0.80:
		_cobra_impact_done = true
		_request_screen_shake(4.0, 0.18)
		COMBAT_VFX.spawn_slam_impact(get_parent(), slam_spot, _cobra_dir)
		_emit_wave(slam_spot, 1.0, 4.2, 0.30, 0.0)
		if phase_index >= 1:
			_spawn_trail_pool(slam_spot)
	if _state_remaining_seconds > 0.0:
		return
	_end_hitbox()
	_cobras_remaining -= 1
	if _cobras_remaining > 0:
		_begin_cobra_charge()
	else:
		_enter_idle_state(true, float(_skill_val(SkillKind.COBRA_SLAM, &"recovery", 1.4)))


func _begin_spring_leap(reset_sequence: bool = false, count_override: int = -1) -> void:
	if reset_sequence:
		var base_count := int(_skill_val(SkillKind.SPRING_LEAP, &"count", 1))
		_leaps_remaining = count_override if count_override > 0 else base_count
		_set_cooldown(SkillKind.SPRING_LEAP, 9.0)
	_state = State.LEAP_COIL_CHARGE
	_state_duration_seconds = float(_skill_val(SkillKind.SPRING_LEAP, &"windup", 0.85))
	_state_remaining_seconds = _state_duration_seconds
	_leap_launch_pos = global_position
	_leap_radius = float(_skill_val(SkillKind.SPRING_LEAP, &"reach_meters", 3.2))
	_leap_wave_done = false
	velocity = Vector3.ZERO
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.SPRING_COIL, _dir_to_target())
	_visual_bridge.set_spring_pose(1, 0.0, _leap_launch_pos, _leap_launch_pos)


func _tick_leap_charge(delta: float) -> void:
	_state_remaining_seconds -= delta
	_visual_bridge.set_spring_pose(1, _state_progress(), _leap_launch_pos, _leap_launch_pos)
	if _state_remaining_seconds > 0.0:
		return
	if not _visual_bridge.is_spring_coil_ready():
		return
	if phase_index >= 1:
		COMBAT_VFX.spawn_shed_decoy(get_parent(), self, global_position, 3.6, 5.0, _active_decoys)
	COMBAT_VFX.spawn_slam_impact(get_parent(), _leap_launch_pos, Vector3.UP)
	_request_screen_shake(4.5, 0.16)
	_state = State.LEAP_AIRBORNE
	_state_duration_seconds = float(_skill_val(SkillKind.SPRING_LEAP, &"secondary_duration", 1.10))
	_state_remaining_seconds = _state_duration_seconds
	_leap_target_pos = LOCOMOTION.predict_player_landing_pos(
		target, LEAP_PREDICT_LEAD_SECONDS, LEAP_PREDICT_MAX_METERS, _ground_y
	)
	_set_airborne_collision(true)
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.SPRING_AIRBORNE, _dir_to_target())
	_visual_bridge.set_spring_pose(2, 0.0, _leap_launch_pos, _leap_target_pos)


func _tick_leap_airborne(delta: float) -> void:
	_state_remaining_seconds -= delta
	var prog := _state_progress()
	var glide_pos := _leap_launch_pos.lerp(_leap_target_pos, smoothstep(0.15, 0.78, prog))
	global_position = Vector3(glide_pos.x, _ground_y, glide_pos.z)
	_visual_bridge.set_spring_pose(2, prog, _leap_launch_pos, _leap_target_pos)
	_telegraph.show_surge_ring(_leap_target_pos, _leap_radius, prog, _warning_color())
	if _state_remaining_seconds > 0.0:
		return
	_telegraph.clear_all()
	_state = State.LEAP_LAND_SLAM
	_state_duration_seconds = LEAP_LAND_SECONDS
	_state_remaining_seconds = LEAP_LAND_SECONDS
	global_position = Vector3(_leap_target_pos.x, _ground_y, _leap_target_pos.z)
	_set_airborne_collision(false)
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.SPRING_LAND, _dir_to_target())
	_visual_bridge.set_spring_pose(3, 0.0, _leap_launch_pos, _leap_target_pos)
	_request_screen_shake(5.0, 0.22)
	var dmg := float(_skill_val(SkillKind.SPRING_LEAP, &"damage", 2.0))
	_activate_hitbox(dmg, DamageContext.POISON_CONTACT_TAG, _leap_radius, Vector3.ZERO, 1.2, true)


func _tick_leap_land(delta: float) -> void:
	_state_remaining_seconds -= delta
	var prog := _state_progress()
	_visual_bridge.set_spring_pose(3, prog, _leap_launch_pos, _leap_target_pos)
	if not _leap_wave_done and prog >= 0.05:
		_leap_wave_done = true
		COMBAT_VFX.spawn_slam_impact(get_parent(), global_position, Vector3.UP)
		_emit_wave(global_position, _leap_radius * 0.35, _leap_radius, 0.45, 0.0)
	if _state_remaining_seconds <= LEAP_LAND_SECONDS - LEAP_LAND_DAMAGE_SECONDS:
		_end_hitbox()
	if _state_remaining_seconds > 0.0:
		return
	_end_hitbox()
	_visual_bridge.set_spring_pose(0, 0.0)
	_leaps_remaining -= 1
	if _leaps_remaining > 0:
		_begin_spring_leap()
	elif _desperate_leap_pending:
		_desperate_leap_pending = false
		_enter_vulnerable_window(1.80)
	else:
		_enter_idle_state(true, float(_skill_val(SkillKind.SPRING_LEAP, &"recovery", 1.45)))


func _begin_venom_rear() -> void:
	_state = State.VENOM_REAR
	_state_duration_seconds = float(_skill_val(SkillKind.VENOM_SPIT, &"windup", 0.80))
	_state_remaining_seconds = _state_duration_seconds
	_set_cooldown(SkillKind.VENOM_SPIT, 7.5)
	velocity = Vector3.ZERO
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.VENOM_REAR, _dir_to_target())
	_visual_bridge.set_neck_charge_progress(0.0)


func _tick_venom_rear(delta: float) -> void:
	_state_remaining_seconds -= delta
	_visual_bridge.set_neck_charge_progress(_state_progress())
	if _state_remaining_seconds > 0.0:
		return
	_state = State.VENOM_SPIT
	_venom_shots_left = int(_skill_val(SkillKind.VENOM_SPIT, &"count", 3))
	_venom_shot_cd = 0.0
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.VENOM_SPIT, _dir_to_target())


func _tick_venom_spit(delta: float) -> void:
	velocity = Vector3.ZERO
	_visual_bridge.set_neck_charge_progress(1.0)
	_venom_shot_cd -= delta
	if _venom_shots_left > 0 and _venom_shot_cd <= 0.0:
		_venom_shots_left -= 1
		_venom_shot_cd = VENOM_SHOT_INTERVAL
		_spawn_venom_shot()
	if _venom_shots_left <= 0 and _venom_shot_cd <= -0.25:
		_enter_idle_state(true, float(_skill_val(SkillKind.VENOM_SPIT, &"recovery", 1.25)))


func _begin_whip_charge(is_counter: bool) -> void:
	_state = State.WHIP_CHARGE
	var normal_windup := float(_skill_val(SkillKind.COILING_WHIP, &"windup", 0.90))
	_state_duration_seconds = COUNTER_WINDUP_SECONDS if is_counter else normal_windup
	_state_remaining_seconds = _state_duration_seconds
	_set_cooldown(SkillKind.COILING_WHIP, 5.5)
	_whip_dir = _dir_to_target()
	_whip_base_angle = atan2(_whip_dir.x, _whip_dir.z)
	var arc_deg := float(_skill_val(SkillKind.COILING_WHIP, &"arc_degrees", 200.0))
	_whip_arc_rad = deg_to_rad(arc_deg)
	_whip_reach = float(_skill_val(SkillKind.COILING_WHIP, &"reach_meters", 7.0))
	_whip_side_sign = -_whip_side_sign
	_whip_impact_done = false
	velocity = Vector3.ZERO
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.WHIP_WINDUP, _whip_dir)
	_sync_whip_pose(true, false, 0.0)
	_telegraph.show_whip_arc(global_position, _whip_dir, arc_deg, _whip_reach, _warning_color())


func _tick_whip_charge(delta: float) -> void:
	_state_remaining_seconds -= delta
	_sync_whip_pose(true, false, _state_progress())
	if _state_remaining_seconds > 0.0:
		return
	_telegraph.clear_all()
	_state = State.WHIP_SWEEP
	_state_duration_seconds = WHIP_SWEEP_SECONDS
	_state_remaining_seconds = WHIP_SWEEP_SECONDS
	_request_screen_shake(6.5, 0.24)
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.WHIP_SWEEP, _whip_dir)
	var dmg := float(_skill_val(SkillKind.COILING_WHIP, &"damage", 1.5))
	_activate_hitbox(dmg, &"seraphina_whip", WHIP_SLAM_HALF_WIDTH * 1.35, Vector3.ZERO, 1.35)


func _tick_whip_sweep(delta: float) -> void:
	_state_remaining_seconds -= delta
	var prog := _state_progress()
	_sync_whip_pose(true, true, prog)
	var ang := (
		_whip_base_angle + lerpf(-_whip_arc_rad * 0.5, _whip_arc_rad * 0.5, prog) * _whip_side_sign
	)
	_attack_hitbox.global_position = (
		global_position + Vector3(sin(ang), 0.0, cos(ang)) * (_whip_reach * 0.62)
	)
	if not _whip_impact_done and prog >= 0.48:
		_whip_impact_done = true
		COMBAT_VFX.spawn_slam_impact(
			get_parent(), global_position + _whip_dir * (_whip_reach * 0.65), _whip_dir
		)
	if _state_remaining_seconds > 0.0:
		return
	_end_hitbox()
	_sync_whip_pose(false, false, 0.0)
	if phase_index >= 1:
		(
			COMBAT_VFX
			. spawn_whip_fan_bolts(
				get_parent(),
				self,
				_visual_bridge.get_mouth_world_position(),
				_whip_base_angle,
				phase_index >= 2,
				_active_bolts,
			)
		)
	_state = State.WHIP_RETREAT
	_state_remaining_seconds = WHIP_RETREAT_SECONDS
	var away := -_dir_to_target()
	_whip_retreat_dir = (away + Vector3(-away.z, 0.0, away.x) * _orbit_sign * 0.5).normalized()
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.PATROL_SLITHER, _dir_to_target())


func _tick_whip_retreat(delta: float) -> void:
	_state_remaining_seconds -= delta
	var dir := LOCOMOTION.apply_serpent_weave(_whip_retreat_dir, _clock_seconds)
	var desired := dir * (WHIP_RETREAT_DISTANCE / WHIP_RETREAT_SECONDS)
	var coordinated := _visual_bridge.coordinate_patrol(global_position, desired, _move_heading, delta)
	if not coordinated.is_zero_approx():
		_move_heading = coordinated.normalized()
	_move_planar(coordinated, delta)
	if _state_remaining_seconds <= 0.0:
		_enter_idle_state(true, float(_skill_val(SkillKind.COILING_WHIP, &"recovery", 1.15)))


func _begin_ring_encircle() -> void:
	_state = State.RING_ENCIRCLE
	_state_duration_seconds = RING_ENCIRCLE_SECONDS
	_state_remaining_seconds = RING_ENCIRCLE_SECONDS
	_set_cooldown(SkillKind.CLINGING_RING, 14.0)
	_ring_center = LOCOMOTION.clamp_to_arena(_target_position())
	_ring_center.y = _ground_y
	var initial_offset := global_position - _ring_center
	_ring_start_angle = atan2(initial_offset.z, initial_offset.x)
	_ring_start_radius = Vector2(initial_offset.x, initial_offset.z).length()
	_visual_bridge.begin_ring_encircle(_ring_center, RING_RADIUS_METERS, _orbit_sign)
	var gap_count := int(RING_GAP_COUNT_BY_PHASE[mini(phase_index, 2)])
	var dur := float(_skill_val(SkillKind.CLINGING_RING, &"secondary_duration", 5.0))
	_active_encircle_ring = COMBAT_VFX.spawn_ring_encircle(
		self, _ring_center, RING_RADIUS_METERS, dur, gap_count, phase_index >= 2, _active_rings
	)
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.RING_ENCIRCLE, _dir_to_target())


func _tick_ring_encircle(delta: float) -> void:
	var progress := _state_progress()
	var circle := smoothstep(0.0, RING_CIRCLE_FRACTION, progress)
	var retract := smoothstep(RING_CIRCLE_FRACTION, 1.0, progress)
	var angle := _ring_start_angle + _orbit_sign * TAU * RING_CIRCLE_TURNS * circle * (1.0 - retract)
	var radius := lerpf(_ring_start_radius, RING_RADIUS_METERS, circle * (1.0 - retract))
	var destination := _ring_center + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
	var displacement := destination - global_position
	displacement.y = 0.0
	var vel := displacement / maxf(delta, 0.001)
	_move_planar(vel.limit_length(RING_HEAD_SPEED_METERS_PER_SECOND), delta)
	if not velocity.is_zero_approx():
		_move_heading = velocity.normalized()
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.RING_ENCIRCLE, velocity)
	_visual_bridge.set_neck_charge_progress(progress)
	if is_instance_valid(_active_encircle_ring):
		var boss_ang := atan2(
			global_position.z - _ring_center.z, global_position.x - _ring_center.x
		)
		_active_encircle_ring.erupt_near_angle(boss_ang)
	_state_remaining_seconds -= delta
	if _state_remaining_seconds > 0.0:
		return
	if is_instance_valid(_active_encircle_ring):
		_active_encircle_ring.erupt_all_remaining()
	_active_encircle_ring = null
	if _desperate_leap_pending:
		_begin_spring_leap(true, 2)
	elif _flat_distance_to_target() <= 8.0:
		_begin_cobra_charge(false)
		_cobras_remaining = 1
	else:
		_begin_venom_rear()


func _begin_shed_charge() -> void:
	_state = State.SHED_CHARGE
	_state_duration_seconds = float(_skill_val(SkillKind.SHED_DECOY, &"windup", 0.45))
	_state_remaining_seconds = _state_duration_seconds
	_set_cooldown(SkillKind.SHED_DECOY, 11.5)
	velocity = Vector3.ZERO
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.SHED_DECOY, _dir_to_target())


func _tick_shed_charge(delta: float) -> void:
	_state_remaining_seconds -= delta
	if _state_remaining_seconds > 0.0:
		return
	var r := float(_skill_val(SkillKind.SHED_DECOY, &"reach_meters", 3.6))
	var dur := float(_skill_val(SkillKind.SHED_DECOY, &"secondary_duration", 5.0))
	COMBAT_VFX.spawn_shed_decoy(get_parent(), self, global_position, r, dur, _active_decoys)
	_state = State.SHED_EVADE
	_state_duration_seconds = SHED_EVADE_SECONDS
	_state_remaining_seconds = SHED_EVADE_SECONDS
	var away := -_dir_to_target()
	_shed_evade_dir = (away + Vector3(-away.z, 0.0, away.x) * _orbit_sign * 0.85).normalized()
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.PATROL_SLITHER, _shed_evade_dir)


func _tick_shed_evade(delta: float) -> void:
	_state_remaining_seconds -= delta
	var dir := LOCOMOTION.apply_serpent_weave(_shed_evade_dir, _clock_seconds)
	_steer_and_move(dir * (SHED_EVADE_DISTANCE / SHED_EVADE_SECONDS), EVADE_TURN_RATE_RAD, delta)
	if _state_remaining_seconds <= 0.0:
		_enter_idle_state(true, float(_skill_val(SkillKind.SHED_DECOY, &"recovery", 0.55)))


func _begin_gaze_charge() -> void:
	_state = State.GAZE_CHARGE
	_state_duration_seconds = float(_skill_val(SkillKind.VENOMOUS_GAZE, &"windup", 1.05))
	_state_remaining_seconds = _state_duration_seconds
	_set_cooldown(SkillKind.VENOMOUS_GAZE, 12.0)
	_gaze_dir = _dir_to_target()
	_gaze_range = float(_skill_val(SkillKind.VENOMOUS_GAZE, &"reach_meters", 10.5))
	_gaze_cone_deg = float(_skill_val(SkillKind.VENOMOUS_GAZE, &"arc_degrees", 72.0))
	_gaze_damage = float(_skill_val(SkillKind.VENOMOUS_GAZE, &"damage", 0.5))
	_gaze_pulsed = false
	velocity = Vector3.ZERO
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.GAZE_REAR, _gaze_dir)
	_visual_bridge.set_neck_charge_progress(0.0)


func _tick_gaze_charge(delta: float) -> void:
	_state_remaining_seconds -= delta
	var prog := _state_progress()
	_visual_bridge.set_neck_charge_progress(prog)
	_telegraph.show_gaze_cone(
		global_position, _gaze_dir, _gaze_cone_deg, _gaze_range, prog, WARNING_COLOR_CRIMSON
	)
	if _state_remaining_seconds > 0.0:
		return
	_telegraph.clear_all()
	_state = State.GAZE_PULSE
	_state_remaining_seconds = GAZE_PULSE_SECONDS


func _tick_gaze_pulse(delta: float) -> void:
	if not _gaze_pulsed:
		_gaze_pulsed = true
		_apply_gaze_effect()
	_state_remaining_seconds -= delta
	if _state_remaining_seconds <= 0.0:
		_enter_idle_state(true, float(_skill_val(SkillKind.VENOMOUS_GAZE, &"recovery", 1.25)))


func _apply_gaze_effect() -> void:
	COMBAT_VFX.apply_venomous_gaze(
		self,
		target,
		_gaze_dir,
		_gaze_cone_deg,
		_gaze_range,
		_gaze_damage,
		GAZE_FACING_DOT_THRESHOLD
	)


func _trigger_desperate_open() -> void:
	_desperate_triggered = true
	_desperate_leap_pending = true
	_reset_combat_posture(true)
	_request_screen_shake(11.0, 0.35)
	COMBAT_VFX.show_phase3_banner(get_parent())
	_begin_ring_encircle()


func _enter_vulnerable_window(duration_seconds: float) -> void:
	_state = State.VULNERABLE
	_state_remaining_seconds = duration_seconds
	_stagger_vulnerability_mult = VULNERABLE_STAGGER_MULT
	velocity = Vector3.ZERO
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.STAGGER, _dir_to_target())


func _tick_wait_to_patrol(delta: float) -> void:
	_state_remaining_seconds -= delta
	if _state_remaining_seconds <= 0.0:
		_enter_idle_state(false, _get_skill_interval())


func _enter_idle_state(is_recovery: bool, duration_seconds: float) -> void:
	_state = State.RECOVERY if is_recovery else State.PATROL
	_state_remaining_seconds = duration_seconds
	_stagger_vulnerability_mult = 1.0
	if is_recovery:
		velocity = Vector3.ZERO
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.PATROL_SLITHER, _dir_to_target())


func _sync_whip_pose(active: bool, is_lash: bool, progress: float) -> void:
	_visual_bridge.set_tail_lash_pose(
		active, global_position, _whip_dir, _whip_reach, _whip_side_sign, is_lash, progress
	)


func _flash_cobra_beam(prog: float) -> void:
	_telegraph.show_overhead_slam_beam(
		_cobra_pivot, _cobra_dir, _cobra_reach, COBRA_HALF_WIDTH_METERS, prog, _warning_color()
	)


func _emit_wave(pos: Vector3, start_r: float, end_r: float, dur: float, dmg: float) -> void:
	COMBAT_VFX.spawn_shockwave(
		get_parent(), self, pos, start_r, end_r, dur, dmg, _warning_color(), _active_waves
	)


func _set_cooldown(kind: int, fallback: float) -> void:
	_skill_cooldowns[kind] = float(_skill_val(kind, &"cooldown_seconds", fallback))


func _spawn_trail_pool(world_pos: Vector3) -> void:
	var cap := int(VENOM_POOL_CAP_BY_PHASE[mini(phase_index, 2)])
	var safe_pos := LOCOMOTION.filter_landing_spot(self, world_pos, _ground_y)
	COMBAT_VFX.spawn_acid_trail_pool(
		get_parent(),
		self,
		safe_pos,
		_ground_y,
		COBRA_TRAIL_RADIUS,
		COBRA_TRAIL_DURATION,
		_active_pools,
		cap
	)


func _spawn_venom_shot() -> void:
	var cap := int(VENOM_POOL_CAP_BY_PHASE[mini(phase_index, 2)])
	(
		COMBAT_VFX
		. spawn_venom_shot_for_boss(
			self,
			target,
			_visual_bridge.get_mouth_world_position(),
			_ground_y,
			_active_projectiles,
			_active_pools,
			cap,
		)
	)


func _on_boss_damaged(_applied_hp: float) -> void:
	_visual_bridge.trigger_hit_flash()
	if (_state != State.PATROL and _state != State.RECOVERY) or _counter_cooldown_left > 0.0:
		return
	_counter_hits += 1
	_counter_window_left = COUNTER_WINDOW_SECONDS
	if _counter_hits >= COUNTER_HIT_THRESHOLD:
		_counter_hits = 0
		_counter_window_left = 0.0
		_counter_cooldown_left = COUNTER_COOLDOWN_SECONDS
		_telegraph.clear_all()
		_begin_whip_charge(true)


func _activate_hitbox(
	amount_hp: float,
	tag: StringName,
	radius_meters: float,
	local_offset: Vector3,
	kb: float = 1.0,
	ground_disc: bool = false,
) -> void:
	_attack_id_counter += 1
	(
		COMBAT_VFX
		. begin_sphere_attack(
			_attack_hitbox,
			_attack_shape,
			self,
			_attack_id_counter,
			amount_hp,
			tag,
			radius_meters,
			local_offset,
			kb,
			ground_disc,
		)
	)


func _end_hitbox() -> void:
	if is_instance_valid(_attack_hitbox):
		_attack_hitbox.end_attack()


func _steer_and_move(desired_vel: Vector3, turn_rate: float, delta: float) -> void:
	var spd := Vector2(desired_vel.x, desired_vel.z).length()
	if spd < 0.01:
		_move_planar(Vector3.ZERO, delta)
		return
	_move_heading = LOCOMOTION.steer_heading(_move_heading, desired_vel, turn_rate, delta)
	_move_planar(_move_heading * spd, delta)


func _move_planar(planar_velocity: Vector3, delta: float) -> void:
	velocity = Vector3(planar_velocity.x, 0.0, planar_velocity.z)
	var next_pos := LOCOMOTION.clamp_to_arena(global_position + velocity * delta)
	next_pos.y = _ground_y
	global_position = next_pos


func _cleanup_active_hazards(include_pools: bool) -> void:
	(
		COMBAT_VFX
		. cleanup_boss_hazards(
			include_pools,
			_active_bolts,
			_active_rings,
			_active_waves,
			_active_projectiles,
			_active_pools,
			_active_decoys,
		)
	)


func _skill_val(kind: int, prop: StringName, fallback: Variant) -> Variant:
	if boss_data != null and not boss_data.phases.is_empty():
		var p := clampi(phase_index, 0, boss_data.phases.size() - 1)
		for base_skill: BossSkillData in boss_data.phases[p].skills:
			var skill := base_skill as SeraphinaSkillData
			if skill != null and int(skill.kind) == kind:
				return skill.get(prop)
	return fallback


func _state_progress() -> float:
	return 1.0 - clampf(_state_remaining_seconds / maxf(0.01, _state_duration_seconds), 0.0, 1.0)


func _dir_to_target() -> Vector3:
	if not is_instance_valid(target):
		return Vector3.BACK
	var dir := target.global_position - global_position
	dir.y = 0.0
	return dir.normalized() if not dir.is_zero_approx() else Vector3.BACK


func _target_position() -> Vector3:
	return target.global_position if is_instance_valid(target) else global_position


func _flat_distance_to_target() -> float:
	var diff := _target_position() - global_position
	return Vector2(diff.x, diff.z).length()


func _get_skill_interval() -> float:
	if boss_data != null and phase_index >= 0 and phase_index < boss_data.phases.size():
		return boss_data.phases[phase_index].skill_interval
	return 1.25


func _warning_color() -> Color:
	return WARNING_COLOR_CRIMSON if phase_index >= 2 else WARNING_COLOR_TOXIC


func _request_screen_shake(pixels: float, duration: float) -> void:
	var shaker := get_node_or_null("/root/ScreenShakeController")
	if shaker != null:
		shaker.call("request", pixels, duration)


func _update_fight_camera(begin: bool, delta: float = 0.016) -> void:
	var t_pos := _target_position()
	COMBAT_VFX.update_boss_camera(
		_fight_camera, self, t_pos, is_instance_valid(target), begin, delta, _cam_state
	)
