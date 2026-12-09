class_name SeraphinaBoss
extends BossBase
## Slithering swamp boss: S-curve predator movement, 5 skills, and Phase 3 Desperate Embrace.

enum State {
	SLITHER,
	LUNGE_WINDUP,
	LUNGE_DASH,
	WHIP_WINDUP,
	WHIP_SWEEP,
	WHIP_RETREAT,
	VENOM_WINDUP,
	VENOM_GLIDE,
	SUBMERGE_DIVE,
	SUBMERGE_TRAVEL,
	EMERGE_TELEGRAPH,
	EMERGE_STRIKE,
	GRASP_COIL,
	GRASP_BOLT_TELEGRAPH,
	GRASP_BOLT_FIRE,
	GRASP_VULNERABLE,
	DESPERATE_WAVE_1,
	DESPERATE_WAVE_2,
	RECOVERY,
	STAGGERED,
}

enum SkillKind {
	SLITHER_LUNGE,
	COILING_WHIP,
	VENOM_GLIDE,
	MIRE_SUBMERGE,
	CLINGING_GRASP,
}

const AI_CLASS := preload("res://gameplay/bosses/seraphina/seraphina_ai.gd")
const LOCOMOTION := preload("res://gameplay/bosses/seraphina/seraphina_locomotion.gd")
const VISUAL_BRIDGE_SCRIPT := preload("res://gameplay/bosses/seraphina/seraphina_visual_bridge.gd")
const HAIR_BOLT_SCRIPT := preload("res://gameplay/bosses/seraphina/seraphina_hair_bolt.gd")
const THORN_RING_SCRIPT := preload("res://gameplay/bosses/seraphina/seraphina_thorn_ring.gd")
const PROJECTILE_SCRIPT := preload("res://gameplay/enemies/venom_vine/venom_pool_projectile.gd")
const ACID_POOL_SCRIPT := preload("res://gameplay/enemies/venom_vine/venom_acid_pool.gd")

const CAMERA_MIN_SCALE := 1.24
const CAMERA_MAX_SCALE := 1.55
const CAMERA_SCALE_PER_METER := 0.015
const CAMERA_BLEND_SECONDS := 0.45

const PHASE3_BANNER_TITLE_KEY := &"SERAPHINA_PHASE3_BANNER_TITLE"
const PHASE3_BANNER_SUBTITLE_KEY := &"SERAPHINA_PHASE3_BANNER_SUBTITLE"
const PHASE3_BANNER_COLOR := Color(0.92, 0.16, 0.22, 1.0)
const PHASE3_BANNER_HOLD_SECONDS := 2.4

const LUNGE_LENGTH_METERS := 10.5
const LUNGE_AMPLITUDE_METERS := 1.45
const LUNGE_HIT_RADIUS_METERS := 1.95
const LUNGE_TRAIL_RADIUS_METERS := 1.2
const LUNGE_TRAIL_DURATION_SECONDS := 3.5

const WHIP_SWEEP_SECONDS := 0.34
const WHIP_RETREAT_SECONDS := 0.42
const WHIP_RETREAT_DISTANCE_METERS := 4.5
const WHIP_FAN_BOLT_SPREAD_DEG := 28.0
const WHIP_FAN_BOLT_RANGE_METERS := 6.0
const WHIP_FAN_BOLT_SPEED_METERS := 14.5
const WHIP_FAN_BOLT_DAMAGE_HP := 1.5
const COUNTER_HIT_THRESHOLD := 5
const COUNTER_WINDOW_SECONDS := 2.2
const COUNTER_COOLDOWN_SECONDS := 6.5
const COUNTER_WINDUP_SECONDS := 0.55

const VENOM_SHOT_INTERVAL_SECONDS := 0.34
const VENOM_DIRECT_DAMAGE_HP := 1.5
const VENOM_POOL_CFG := {
	"pool_radius": 1.75,
	"pool_duration_seconds": 5.5,
	"tick_interval_seconds": 0.90,
	"tick_damage_hp": 0.5,
	"snare_slow_ratio": 0.0,
	"split_pod_count": 0,
	"use_thorny_pod": false,
}

const VENOM_POOL_CAP_BY_PHASE := [3, 3, 4]
const VENOM_FLIGHT_SECONDS := 0.62
const VENOM_ARC_HEIGHT_METERS := 2.6

const SUBMERGE_DIVE_SECONDS := 0.45
const SUBMERGE_RADIUS_METERS := 2.4
const SUBMERGE_TRAVEL_SPEED_METERS := 12.5
const SUBMERGE_STRIKE_SECONDS := 0.28

const GRASP_RING_RADIUS_METERS := 6.5
const GRASP_GAP_COUNT_BY_PHASE := [3, 3, 2]
const GRASP_BOLT_TELEGRAPH_SECONDS := 0.45
const GRASP_BOLT_FIRE_SECONDS := 0.20
const GRASP_BOLT_RANGE_METERS := 13.5
const GRASP_VULNERABLE_SECONDS := 1.10
const GRASP_VULNERABLE_STAGGER_MULT := 1.35

const DESPERATE_WAVE_TELEGRAPH_SECONDS := 0.55
const DESPERATE_WAVE_RING_DURATION := 4.0
const DESPERATE_WAVE_RADIUS_METERS := 6.2
const DESPERATE_WAVE_DAMAGE_HP := 2.0
const DESPERATE_RECOVERY_SECONDS := 0.75

const WARNING_COLOR_TOXIC := Color(0.28, 0.96, 0.38, 0.36)
const WARNING_COLOR_CRIMSON := Color(1.0, 0.24, 0.18, 0.42)

var _state: State = State.SLITHER
var _state_remaining_seconds: float = 0.8
var _state_duration_seconds: float = 0.8
var _clock_seconds: float = 0.0
var _orbit_sign: float = 1.0
var _ground_y: float = 0.3
var _attack_id_counter: int = 1
var _last_skill: int = -1
var _desperate_embrace_triggered: bool = false
var _stagger_vulnerability_mult: float = 1.0

var _lunge_start_pos: Vector3 = Vector3.ZERO
var _lunge_dir: Vector3 = Vector3.BACK
var _lunge_lateral_sign: float = 1.0
var _lunges_remaining: int = 1
var _lunge_trail_stage: int = 0

var _whip_base_angle: float = 0.0
var _whip_arc_rad: float = PI
var _whip_reach_meters: float = 4.8
var _whip_retreat_dir: Vector3 = Vector3.BACK

var _venom_shots_remaining: int = 0
var _venom_shot_cooldown: float = 0.0

var _submerge_target_pos: Vector3 = Vector3.ZERO
var _surges_remaining: int = 1
var _submerge_ratio: float = 0.0

var _grasp_center: Vector3 = Vector3.ZERO
var _grasp_start_angle: float = 0.0
var _grasp_bolt_dirs: Array[Vector3] = []

var _counter_hits: int = 0
var _counter_window_left: float = 0.0
var _counter_cooldown_left: float = 0.0
var _skill_cooldowns: Dictionary[int, float] = {}

var _fight_camera: BoundedFollowCamera3D
var _active_projectiles: Array[VenomPoolProjectile] = []
var _active_pools: Array[VenomAcidPool] = []
var _active_bolts: Array[SeraphinaHairBolt] = []
var _active_rings: Array[SeraphinaThornRing] = []

@onready var _visual_bridge: SeraphinaVisualBridge = $VisualBridge
@onready var _telegraph: SeraphinaTelegraph = $Telegraph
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
		_visual_bridge.reset_tail(global_position, Vector3.BACK)


func receive_damage(damage: DamageContext) -> float:
	if damage == null or _stagger_vulnerability_mult <= 1.0:
		return super(damage)
	var base_stagger := damage.stagger_damage
	damage.stagger_damage = base_stagger * _stagger_vulnerability_mult
	var applied := super(damage)
	damage.stagger_damage = base_stagger
	return applied


func _on_fight_started() -> void:
	_state = State.SLITHER
	_state_remaining_seconds = 0.9
	_desperate_embrace_triggered = false
	_stagger_vulnerability_mult = 1.0
	_visual_bridge.set_phase_visual(phase_index)
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.SLITHER_MOVE, _dir_to_target())
	_fight_camera = get_viewport().get_camera_3d() as BoundedFollowCamera3D
	_update_fight_camera(true)


func _on_fight_tick(delta: float) -> void:
	super(delta)
	_clock_seconds += delta
	_tick_timers(delta)
	_update_fight_camera(false)
	if is_staggered():
		_handle_stagger_tick(delta)
		return
	if _state == State.STAGGERED:
		_enter_idle_state(false, _get_skill_interval())
	_advance_state(delta)
	_visual_bridge.update_tail_path(global_position, velocity, _submerge_ratio, delta)


func _on_can_receive_damage(_damage: DamageContext) -> bool:
	return _state != State.SUBMERGE_TRAVEL


func _on_phase_entered(index: int) -> void:
	_visual_bridge.set_phase_visual(index)
	_request_screen_shake(9.0, 0.28)
	if index == 2 and not _desperate_embrace_triggered:
		_trigger_desperate_embrace()


func _on_fight_ended() -> void:
	_end_hitbox()
	_telegraph.clear_all()
	_visual_bridge.set_whip_pose(false, global_position, 0.0, 0.0)
	_submerge_ratio = 0.0
	_stagger_vulnerability_mult = 1.0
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
	_start_skill(skill_kind)


func get_combat_counts() -> Dictionary:
	return {
		"rings": _active_rings.size(),
		"bolts": _active_bolts.size(),
		"pools": _active_pools.size(),
		"projectiles": _active_projectiles.size(),
		"desperate_embrace": _desperate_embrace_triggered,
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
		_end_hitbox()
		_telegraph.clear_all()
		_visual_bridge.set_whip_pose(false, global_position, 0.0, 0.0)
		_submerge_ratio = 0.0
		_stagger_vulnerability_mult = 1.0
		_cleanup_active_hazards(false)
		_state = State.STAGGERED
		_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.STAGGER, _dir_to_target())
	velocity = Vector3.ZERO
	_visual_bridge.update_tail_path(global_position, velocity, 0.0, delta)


func _advance_state(delta: float) -> void:
	match _state:
		State.SLITHER:
			_tick_slither(delta)
		State.LUNGE_WINDUP:
			_tick_lunge_windup(delta)
		State.LUNGE_DASH:
			_tick_lunge_dash(delta)
		State.WHIP_WINDUP:
			_tick_whip_windup(delta)
		State.WHIP_SWEEP:
			_tick_whip_sweep(delta)
		State.WHIP_RETREAT:
			_tick_whip_retreat(delta)
		State.VENOM_WINDUP:
			_tick_venom_windup(delta)
		State.VENOM_GLIDE:
			_tick_venom_glide(delta)
		State.SUBMERGE_DIVE:
			_tick_submerge_dive(delta)
		State.SUBMERGE_TRAVEL:
			_tick_submerge_travel(delta)
		State.EMERGE_TELEGRAPH:
			_tick_emerge_telegraph(delta)
		State.EMERGE_STRIKE:
			_tick_emerge_strike(delta)
		State.GRASP_COIL:
			_tick_grasp_coil(delta)
		State.GRASP_BOLT_TELEGRAPH:
			_tick_grasp_bolt_telegraph(delta)
		State.GRASP_BOLT_FIRE:
			_tick_grasp_bolt_fire(delta)
		State.GRASP_VULNERABLE, State.RECOVERY:
			_tick_wait_to_slither(delta)
		State.DESPERATE_WAVE_1, State.DESPERATE_WAVE_2:
			_tick_desperate_wave(delta, _state == State.DESPERATE_WAVE_1)


func _tick_slither(delta: float) -> void:
	_step_slither(delta, 1.0)
	_state_remaining_seconds -= delta
	if _state_remaining_seconds <= 0.0 and is_instance_valid(target):
		_start_skill(
			AI_CLASS.choose_skill(
				_flat_distance_to_target(),
				phase_index,
				_last_skill,
				_skill_cooldowns,
				_is_target_mud_and_poisoned()
			)
		)


func _start_skill(skill_kind: int) -> void:
	_last_skill = skill_kind
	_end_hitbox()
	_telegraph.clear_all()
	_stagger_vulnerability_mult = 1.0
	_visual_bridge.set_whip_pose(false, global_position, 0.0, 0.0)
	match skill_kind:
		SkillKind.SLITHER_LUNGE:
			_prepare_single_lunge(true)
		SkillKind.COILING_WHIP:
			_begin_whip_windup(false)
		SkillKind.VENOM_GLIDE:
			_begin_venom_windup()
		SkillKind.MIRE_SUBMERGE:
			_begin_submerge_dive()
		SkillKind.CLINGING_GRASP:
			_begin_grasp_coil()


func _prepare_single_lunge(reset_sequence: bool = false) -> void:
	if reset_sequence:
		_lunges_remaining = int(_skill_val(SkillKind.SLITHER_LUNGE, &"count", phase_index + 1))
		_skill_cooldowns[SkillKind.SLITHER_LUNGE] = float(
			_skill_val(SkillKind.SLITHER_LUNGE, &"cooldown_seconds", 5.5)
		)
	_state = State.LUNGE_WINDUP
	_state_duration_seconds = float(_skill_val(SkillKind.SLITHER_LUNGE, &"windup", 0.65))
	_state_remaining_seconds = _state_duration_seconds
	_lunge_start_pos = global_position
	_lunge_dir = _dir_to_target()
	_lunge_lateral_sign = -_lunge_lateral_sign
	_lunge_trail_stage = 0
	velocity = Vector3.ZERO
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.LUNGE_PREPARE, _lunge_dir)
	_telegraph.show_lunge_curve(
		_lunge_start_pos,
		_lunge_dir,
		_lunge_lateral_sign,
		LUNGE_LENGTH_METERS,
		LUNGE_AMPLITUDE_METERS,
		_warning_color()
	)


func _tick_lunge_windup(delta: float) -> void:
	_state_remaining_seconds -= delta
	if _state_remaining_seconds > 0.0:
		return
	_telegraph.clear_all()
	_state = State.LUNGE_DASH
	var speed := float(_skill_val(SkillKind.SLITHER_LUNGE, &"speed_meters", 15.5))
	var dmg := float(_skill_val(SkillKind.SLITHER_LUNGE, &"damage", 2.0))
	_state_duration_seconds = LUNGE_LENGTH_METERS / speed
	_state_remaining_seconds = _state_duration_seconds
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.LUNGE_BITE, _lunge_dir)
	_request_screen_shake(5.0, 0.18)
	_activate_hitbox(dmg, DamageContext.POISON_CONTACT_TAG, LUNGE_HIT_RADIUS_METERS, Vector3.ZERO)


func _tick_lunge_dash(delta: float) -> void:
	_state_remaining_seconds -= delta
	var progress := _state_progress()
	var next_pos := LOCOMOTION.sample_s_curve_lunge(
		_lunge_start_pos,
		_lunge_dir,
		_lunge_lateral_sign,
		progress,
		LUNGE_LENGTH_METERS,
		LUNGE_AMPLITUDE_METERS
	)
	next_pos.y = _ground_y
	velocity = (next_pos - global_position) / maxf(delta, 0.001)
	global_position = next_pos
	_attack_hitbox.global_position = global_position + _lunge_dir * 0.9
	if (
		phase_index >= 1
		and (
			(_lunge_trail_stage == 0 and progress >= 0.35)
			or (_lunge_trail_stage == 1 and progress >= 0.70)
		)
	):
		_lunge_trail_stage += 1
		_spawn_lunge_trail_pool(global_position)
	if _state_remaining_seconds > 0.0:
		return
	_end_hitbox()
	_lunges_remaining -= 1
	if _lunges_remaining > 0:
		_prepare_single_lunge()
	else:
		_enter_idle_state(true, float(_skill_val(SkillKind.SLITHER_LUNGE, &"recovery", 0.85)))


func _begin_whip_windup(is_counter: bool) -> void:
	_state = State.WHIP_WINDUP
	var normal_windup := float(_skill_val(SkillKind.COILING_WHIP, &"windup", 0.65))
	_state_duration_seconds = COUNTER_WINDUP_SECONDS if is_counter else normal_windup
	_state_remaining_seconds = _state_duration_seconds
	_skill_cooldowns[SkillKind.COILING_WHIP] = float(
		_skill_val(SkillKind.COILING_WHIP, &"cooldown_seconds", 5.0)
	)
	var dir := _dir_to_target()
	_whip_base_angle = atan2(dir.x, dir.z)
	var arc_deg := float(_skill_val(SkillKind.COILING_WHIP, &"arc_degrees", 210.0))
	_whip_arc_rad = deg_to_rad(arc_deg)
	_whip_reach_meters = float(_skill_val(SkillKind.COILING_WHIP, &"reach_meters", 4.8))
	velocity = Vector3.ZERO
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.WHIP_SWEEP, dir)
	_telegraph.show_whip_arc(global_position, dir, arc_deg, _whip_reach_meters, _warning_color())


func _tick_whip_windup(delta: float) -> void:
	_state_remaining_seconds -= delta
	if _state_remaining_seconds > 0.0:
		return
	_telegraph.clear_all()
	_state = State.WHIP_SWEEP
	_state_duration_seconds = WHIP_SWEEP_SECONDS
	_state_remaining_seconds = WHIP_SWEEP_SECONDS
	_request_screen_shake(6.0, 0.22)
	var dmg := float(_skill_val(SkillKind.COILING_WHIP, &"damage", 2.0))
	_activate_hitbox(dmg, &"seraphina_whip", _whip_reach_meters * 0.55, Vector3.ZERO, 1.35)


func _tick_whip_sweep(delta: float) -> void:
	_state_remaining_seconds -= delta
	var sweep_ang := lerpf(
		_whip_base_angle - _whip_arc_rad * 0.5,
		_whip_base_angle + _whip_arc_rad * 0.5,
		_state_progress()
	)
	_visual_bridge.set_whip_pose(true, global_position, sweep_ang, _whip_reach_meters)
	var sweep_dir := Vector3(sin(sweep_ang), 0.0, cos(sweep_ang))
	_attack_hitbox.global_position = global_position + sweep_dir * (_whip_reach_meters * 0.5)
	if _state_remaining_seconds > 0.0:
		return
	_end_hitbox()
	_visual_bridge.set_whip_pose(false, global_position, 0.0, 0.0)
	if phase_index >= 1:
		HAIR_BOLT_SCRIPT.spawn_fan_in(
			get_parent(),
			self,
			_visual_bridge.get_mouth_world_position(),
			_whip_base_angle,
			WHIP_FAN_BOLT_SPREAD_DEG,
			WHIP_FAN_BOLT_SPEED_METERS,
			WHIP_FAN_BOLT_RANGE_METERS,
			WHIP_FAN_BOLT_DAMAGE_HP,
			phase_index >= 2,
			_active_bolts
		)
	_state = State.WHIP_RETREAT
	_state_remaining_seconds = WHIP_RETREAT_SECONDS
	var away := -_dir_to_target()
	_whip_retreat_dir = (away + Vector3(-away.z, 0.0, away.x) * _orbit_sign * 0.5).normalized()
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.SLITHER_MOVE, _dir_to_target())


func _tick_whip_retreat(delta: float) -> void:
	_state_remaining_seconds -= delta
	_move_planar(_whip_retreat_dir * (WHIP_RETREAT_DISTANCE_METERS / WHIP_RETREAT_SECONDS), delta)
	if _state_remaining_seconds <= 0.0:
		_enter_idle_state(true, float(_skill_val(SkillKind.COILING_WHIP, &"recovery", 0.75)))


func _begin_venom_windup() -> void:
	_state = State.VENOM_WINDUP
	_state_remaining_seconds = float(_skill_val(SkillKind.VENOM_GLIDE, &"windup", 0.60))
	_skill_cooldowns[SkillKind.VENOM_GLIDE] = float(
		_skill_val(SkillKind.VENOM_GLIDE, &"cooldown_seconds", 7.0)
	)
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.VENOM_SPIT, _dir_to_target())


func _tick_venom_windup(delta: float) -> void:
	_step_slither(delta, 0.75)
	_state_remaining_seconds -= delta
	if _state_remaining_seconds <= 0.0:
		_state = State.VENOM_GLIDE
		_venom_shots_remaining = int(_skill_val(SkillKind.VENOM_GLIDE, &"count", 3 + phase_index))
		_venom_shot_cooldown = 0.0


func _tick_venom_glide(delta: float) -> void:
	_step_slither(delta, 1.0, VISUAL_BRIDGE_SCRIPT.VisualState.VENOM_SPIT)
	_venom_shot_cooldown -= delta
	if _venom_shot_cooldown <= 0.0 and _venom_shots_remaining > 0:
		_spawn_venom_shot()
		_venom_shots_remaining -= 1
		_venom_shot_cooldown = VENOM_SHOT_INTERVAL_SECONDS
	if _venom_shots_remaining <= 0:
		_enter_idle_state(true, float(_skill_val(SkillKind.VENOM_GLIDE, &"recovery", 0.80)))


func _begin_submerge_dive() -> void:
	_state = State.SUBMERGE_DIVE
	_state_duration_seconds = SUBMERGE_DIVE_SECONDS
	_state_remaining_seconds = SUBMERGE_DIVE_SECONDS
	_skill_cooldowns[SkillKind.MIRE_SUBMERGE] = float(
		_skill_val(SkillKind.MIRE_SUBMERGE, &"cooldown_seconds", 9.0)
	)
	_surges_remaining = int(
		_skill_val(SkillKind.MIRE_SUBMERGE, &"count", 2 if phase_index >= 1 else 1)
	)
	velocity = Vector3.ZERO
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.SUBMERGE, _dir_to_target())


func _tick_submerge_dive(delta: float) -> void:
	_state_remaining_seconds -= delta
	_submerge_ratio = _state_progress()
	if _state_remaining_seconds <= 0.0:
		_state = State.SUBMERGE_TRAVEL
		_submerge_ratio = 1.0
		_state_remaining_seconds = float(
			_skill_val(SkillKind.MIRE_SUBMERGE, &"secondary_duration", 1.4)
		)
		_submerge_target_pos = _target_position()


func _tick_submerge_travel(delta: float) -> void:
	_submerge_target_pos = _target_position()
	var to_target := _submerge_target_pos - global_position
	to_target.y = 0.0
	var vel := (
		to_target.normalized() * SUBMERGE_TRAVEL_SPEED_METERS
		if to_target.length() > 0.35
		else Vector3.ZERO
	)
	_move_planar(vel, delta)
	_state_remaining_seconds -= delta
	if _state_remaining_seconds <= 0.0 or to_target.length() <= 1.2:
		_state = State.EMERGE_TELEGRAPH
		_state_duration_seconds = float(_skill_val(SkillKind.MIRE_SUBMERGE, &"windup", 0.78))
		_state_remaining_seconds = _state_duration_seconds
		_submerge_target_pos = LOCOMOTION.clamp_to_arena(global_position)
		velocity = Vector3.ZERO


func _tick_emerge_telegraph(delta: float) -> void:
	_state_remaining_seconds -= delta
	_telegraph.show_surge_ring(
		_submerge_target_pos, SUBMERGE_RADIUS_METERS, _state_progress(), _warning_color()
	)
	if _state_remaining_seconds > 0.0:
		return
	_telegraph.clear_all()
	_state = State.EMERGE_STRIKE
	_state_duration_seconds = SUBMERGE_STRIKE_SECONDS
	_state_remaining_seconds = SUBMERGE_STRIKE_SECONDS
	_submerge_ratio = 0.0
	global_position = Vector3(_submerge_target_pos.x, _ground_y, _submerge_target_pos.z)
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.EMERGE, _dir_to_target())
	_request_screen_shake(8.0, 0.25)
	var dmg := float(_skill_val(SkillKind.MIRE_SUBMERGE, &"damage", 2.5))
	_activate_hitbox(dmg, DamageContext.POISON_CONTACT_TAG, SUBMERGE_RADIUS_METERS, Vector3.ZERO)


func _tick_emerge_strike(delta: float) -> void:
	_state_remaining_seconds -= delta
	if _state_remaining_seconds > 0.0:
		return
	_end_hitbox()
	_surges_remaining -= 1
	if _surges_remaining > 0:
		_begin_submerge_dive()
	else:
		_enter_idle_state(true, float(_skill_val(SkillKind.MIRE_SUBMERGE, &"recovery", 0.95)))


func _begin_grasp_coil() -> void:
	_state = State.GRASP_COIL
	_state_duration_seconds = float(_skill_val(SkillKind.CLINGING_GRASP, &"windup", 1.15))
	_state_remaining_seconds = _state_duration_seconds
	_skill_cooldowns[SkillKind.CLINGING_GRASP] = float(
		_skill_val(SkillKind.CLINGING_GRASP, &"cooldown_seconds", 14.0)
	)
	_grasp_center = LOCOMOTION.clamp_to_arena(_target_position())
	_grasp_center.y = _ground_y
	var to_boss := global_position - _grasp_center
	_grasp_start_angle = atan2(to_boss.z, to_boss.x)
	var gap_count := int(GRASP_GAP_COUNT_BY_PHASE[mini(phase_index, 2)])
	var layout := THORN_RING_SCRIPT.compute_ring_layout(
		_grasp_center, GRASP_RING_RADIUS_METERS, gap_count, LOCOMOTION.collect_mud_zones(self)
	)
	_telegraph.show_ring_slots(
		_grasp_center, GRASP_RING_RADIUS_METERS, layout["segment_angles"], _warning_color()
	)
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.CLINGING_ROAR, _dir_to_target())


func _tick_grasp_coil(delta: float) -> void:
	_state_remaining_seconds -= delta
	var angle := _grasp_start_angle + _orbit_sign * _state_progress() * TAU
	var desired := _grasp_center + Vector3(cos(angle), 0.0, sin(angle)) * GRASP_RING_RADIUS_METERS
	desired = LOCOMOTION.clamp_to_arena(desired)
	desired.y = _ground_y
	velocity = (desired - global_position) / maxf(delta, 0.001)
	global_position = desired
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.SLITHER_MOVE, _dir_to_target())
	if _state_remaining_seconds > 0.0:
		return
	_telegraph.clear_all()
	THORN_RING_SCRIPT.spawn_ring_in(
		get_parent(),
		self,
		_grasp_center,
		GRASP_RING_RADIUS_METERS,
		float(_skill_val(SkillKind.CLINGING_GRASP, &"secondary_duration", 4.5)),
		int(GRASP_GAP_COUNT_BY_PHASE[mini(phase_index, 2)]),
		float(_skill_val(SkillKind.CLINGING_GRASP, &"damage", 1.5)),
		LOCOMOTION.collect_mud_zones(self),
		phase_index >= 2,
		_active_rings
	)
	_prepare_grasp_bolts()


func _prepare_grasp_bolts() -> void:
	var count := int(_skill_val(SkillKind.CLINGING_GRASP, &"count", 3 if phase_index < 2 else 5))
	var aim := _dir_to_target()
	_grasp_bolt_dirs = LOCOMOTION.compute_fan_directions(
		aim, count, 52.0 if phase_index < 2 else 76.0
	)
	_state = State.GRASP_BOLT_TELEGRAPH
	_state_remaining_seconds = GRASP_BOLT_TELEGRAPH_SECONDS
	velocity = Vector3.ZERO
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.VENOM_SPIT, aim)
	_telegraph.show_bolt_lines(
		global_position, _grasp_bolt_dirs, GRASP_BOLT_RANGE_METERS, _warning_color()
	)


func _tick_grasp_bolt_telegraph(delta: float) -> void:
	_state_remaining_seconds -= delta
	if _state_remaining_seconds > 0.0:
		return
	_telegraph.clear_all()
	_state = State.GRASP_BOLT_FIRE
	_state_remaining_seconds = GRASP_BOLT_FIRE_SECONDS
	var dmg := float(
		_skill_val(SkillKind.CLINGING_GRASP, &"damage", 1.5 if phase_index < 2 else 2.0)
	)
	var speed := float(_skill_val(SkillKind.CLINGING_GRASP, &"speed_meters", 15.0))
	var mouth := _visual_bridge.get_mouth_world_position()
	for dir: Vector3 in _grasp_bolt_dirs:
		HAIR_BOLT_SCRIPT.spawn_in(
			get_parent(),
			self,
			mouth,
			dir,
			speed,
			GRASP_BOLT_RANGE_METERS,
			dmg,
			phase_index >= 2,
			_active_bolts
		)


func _tick_grasp_bolt_fire(delta: float) -> void:
	_state_remaining_seconds -= delta
	if _state_remaining_seconds > 0.0:
		return
	_state = State.GRASP_VULNERABLE
	_state_remaining_seconds = float(
		_skill_val(SkillKind.CLINGING_GRASP, &"recovery", GRASP_VULNERABLE_SECONDS)
	)
	_stagger_vulnerability_mult = GRASP_VULNERABLE_STAGGER_MULT
	velocity = Vector3.ZERO
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.STAGGER, _dir_to_target())


func _tick_wait_to_slither(delta: float) -> void:
	_state_remaining_seconds -= delta
	if _state_remaining_seconds <= 0.0:
		_enter_idle_state(false, _get_skill_interval())


func _trigger_desperate_embrace() -> void:
	_desperate_embrace_triggered = true
	_end_hitbox()
	_telegraph.clear_all()
	_stagger_vulnerability_mult = 1.0
	_visual_bridge.set_whip_pose(false, global_position, 0.0, 0.0)
	_submerge_ratio = 0.0
	_request_screen_shake(11.0, 0.35)
	var stage := get_parent().get_node_or_null("BossCutsceneStage") if get_parent() else null
	if stage != null and stage.has_method("show_banner"):
		stage.call(
			"show_banner",
			tr(PHASE3_BANNER_TITLE_KEY),
			tr(PHASE3_BANNER_SUBTITLE_KEY),
			PHASE3_BANNER_COLOR,
			PHASE3_BANNER_HOLD_SECONDS
		)
	_grasp_center = LOCOMOTION.clamp_to_arena(_target_position())
	_grasp_center.y = _ground_y
	_start_desperate_wave(true)


func _start_desperate_wave(is_first: bool) -> void:
	_state = State.DESPERATE_WAVE_1 if is_first else State.DESPERATE_WAVE_2
	_state_remaining_seconds = DESPERATE_WAVE_TELEGRAPH_SECONDS
	velocity = Vector3.ZERO
	var phase_offset := 0.0 if is_first else PI / 3.0
	var preview := PackedFloat32Array()
	for group_idx in range(3):
		var base_ang := phase_offset + float(group_idx) * (TAU / 3.0)
		preview.append(base_ang)
		preview.append(base_ang + TAU / 12.0)
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.CLINGING_ROAR, _dir_to_target())
	_telegraph.show_ring_slots(
		_grasp_center, DESPERATE_WAVE_RADIUS_METERS, preview, WARNING_COLOR_CRIMSON
	)


func _tick_desperate_wave(delta: float, is_first: bool) -> void:
	_state_remaining_seconds -= delta
	if _state_remaining_seconds > 0.0:
		return
	_telegraph.clear_all()
	THORN_RING_SCRIPT.spawn_arc_in(
		get_parent(),
		self,
		_grasp_center,
		DESPERATE_WAVE_RADIUS_METERS,
		DESPERATE_WAVE_RING_DURATION,
		0.0 if is_first else PI / 3.0,
		DESPERATE_WAVE_DAMAGE_HP,
		_active_rings
	)
	_request_screen_shake(7.5, 0.22)
	if is_first:
		_start_desperate_wave(false)
	else:
		_enter_idle_state(true, DESPERATE_RECOVERY_SECONDS)


func _enter_idle_state(is_recovery: bool, duration_seconds: float) -> void:
	_state = State.RECOVERY if is_recovery else State.SLITHER
	_state_remaining_seconds = duration_seconds
	_stagger_vulnerability_mult = 1.0
	if is_recovery:
		velocity = Vector3.ZERO
		_orbit_sign = -_orbit_sign
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.SLITHER_MOVE, _dir_to_target())


func _step_slither(
	delta: float,
	speed_mult: float,
	visual_state: int = VISUAL_BRIDGE_SCRIPT.VisualState.SLITHER_MOVE,
) -> void:
	var vel := LOCOMOTION.compute_predator_slither_velocity(
		global_position, target.global_position, phase_index, _clock_seconds, _orbit_sign
	)
	_move_planar(vel * speed_mult, delta)
	_visual_bridge.play_state(visual_state, _dir_to_target())


func _spawn_lunge_trail_pool(world_pos: Vector3) -> void:
	var parent := get_parent()
	if not is_instance_valid(parent):
		return
	var safe_pos := LOCOMOTION.filter_landing_spot(self, world_pos, _ground_y)
	var pool := ACID_POOL_SCRIPT.new() as VenomAcidPool
	pool.position = Vector3(safe_pos.x, _ground_y, safe_pos.z)
	pool.setup(
		self,
		CombatTeams.ENEMY,
		LUNGE_TRAIL_RADIUS_METERS,
		LUNGE_TRAIL_DURATION_SECONDS,
		float(VENOM_POOL_CFG["tick_interval_seconds"]),
		float(VENOM_POOL_CFG["tick_damage_hp"])
	)
	parent.add_child(pool)
	_active_pools.append(pool)
	_enforce_pool_cap()


func _spawn_venom_shot() -> void:
	var parent := get_parent()
	if not is_instance_valid(parent):
		return
	var lead := Vector3.ZERO
	if target is CharacterBody3D:
		var vel := (target as CharacterBody3D).velocity
		vel.y = 0.0
		lead = (vel * 0.35).limit_length(2.4)
	var proj := PROJECTILE_SCRIPT.new() as VenomPoolProjectile
	proj.setup(
		self,
		CombatTeams.ENEMY,
		_visual_bridge.get_mouth_world_position(),
		LOCOMOTION.filter_landing_spot(self, _target_position() + lead, _ground_y),
		VENOM_FLIGHT_SECONDS,
		VENOM_ARC_HEIGHT_METERS,
		VENOM_DIRECT_DAMAGE_HP,
		VENOM_POOL_CFG
	)
	proj.impacted.connect(
		func(_landing: Vector3, pool: VenomAcidPool) -> void:
			_active_projectiles.erase(proj)
			if is_instance_valid(pool):
				_active_pools.append(pool)
				_enforce_pool_cap()
	)
	parent.add_child(proj)
	_active_projectiles.append(proj)


func _enforce_pool_cap() -> void:
	var cap := int(VENOM_POOL_CAP_BY_PHASE[mini(phase_index, 2)])
	var live: Array[VenomAcidPool] = []
	for idx in range(_active_pools.size()):
		var pool: Variant = _active_pools[idx]
		if is_instance_valid(pool) and not pool.is_fading():
			live.append(pool as VenomAcidPool)
	_active_pools = live
	while _active_pools.size() > cap:
		var oldest := _active_pools.pop_front() as VenomAcidPool
		if is_instance_valid(oldest):
			oldest.begin_fade_out()


func _on_boss_damaged(_applied_hp: float) -> void:
	_visual_bridge.trigger_hit_flash()
	if (_state != State.SLITHER and _state != State.RECOVERY) or _counter_cooldown_left > 0.0:
		return
	_counter_hits += 1
	_counter_window_left = COUNTER_WINDOW_SECONDS
	if _counter_hits >= COUNTER_HIT_THRESHOLD:
		_counter_hits = 0
		_counter_window_left = 0.0
		_counter_cooldown_left = COUNTER_COOLDOWN_SECONDS
		_telegraph.clear_all()
		_begin_whip_windup(true)


func _activate_hitbox(
	amount_hp: float,
	tag: StringName,
	radius_meters: float,
	local_offset: Vector3,
	knockback_mult: float = 1.0,
) -> void:
	if not is_instance_valid(_attack_hitbox) or not is_instance_valid(_attack_shape):
		return
	var sphere := _attack_shape.shape as SphereShape3D
	if sphere != null:
		sphere.radius = radius_meters
	_attack_hitbox.global_position = global_position + local_offset
	var ctx := DamageContext.new()
	ctx.source = self
	ctx.source_team = CombatTeams.ENEMY
	ctx.base_amount_hp = amount_hp
	ctx.amount_hp = amount_hp
	_attack_id_counter += 1
	ctx.attack_id = _attack_id_counter
	ctx.tag = tag
	ctx.origin = global_position
	ctx.knockback_multiplier = knockback_mult
	_attack_hitbox.begin_attack_with_context(ctx)
	_attack_hitbox.sample_shape()


func _end_hitbox() -> void:
	if is_instance_valid(_attack_hitbox):
		_attack_hitbox.end_attack()


func _move_planar(planar_velocity: Vector3, delta: float) -> void:
	velocity = Vector3(planar_velocity.x, 0.0, planar_velocity.z)
	var next_pos := LOCOMOTION.clamp_to_arena(global_position + velocity * delta)
	next_pos.y = _ground_y
	global_position = next_pos


func _clear_hazard_list(items: Array, method: StringName) -> void:
	while not items.is_empty():
		var item: Variant = items.pop_back()
		if is_instance_valid(item):
			item.call(method)


func _cleanup_active_hazards(include_pools: bool) -> void:
	_clear_hazard_list(_active_bolts, &"cancel")
	_clear_hazard_list(_active_rings, &"retract_all")
	if include_pools:
		_clear_hazard_list(_active_projectiles, &"cancel")
		_clear_hazard_list(_active_pools, &"begin_fade_out")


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
	return (
		target.global_position
		if is_instance_valid(target)
		else global_position + Vector3.BACK * 4.0
	)


func _flat_distance_to_target() -> float:
	if not is_instance_valid(target):
		return 0.0
	var diff := target.global_position - global_position
	return Vector2(diff.x, diff.z).length()


func _is_target_mud_and_poisoned() -> bool:
	var player := target as Player
	return player != null and player.is_in_mud() and player.is_poisoned()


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


func _update_fight_camera(begin: bool) -> void:
	if not is_instance_valid(_fight_camera):
		return
	var valid_target := is_instance_valid(target)
	var tpos := target.global_position if valid_target else global_position
	var focus := global_position.lerp(tpos, 0.45)
	var dist := global_position.distance_to(tpos)
	var cam_scale := clampf(
		CAMERA_MIN_SCALE + dist * CAMERA_SCALE_PER_METER, CAMERA_MIN_SCALE, CAMERA_MAX_SCALE
	)
	if begin:
		_fight_camera.begin_area_framing(self, focus, cam_scale, CAMERA_BLEND_SECONDS)
	elif valid_target:
		_fight_camera.update_area_framing(self, focus, cam_scale)
