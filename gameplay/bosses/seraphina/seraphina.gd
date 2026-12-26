class_name SeraphinaBoss
extends BossBase
## Seraphina, the Venomous: 2/3-perimeter patrol, cobra overhead slam, spring leap, and 3 phases.

enum State {
	PATROL,
	COBRA_CHARGE,
	COBRA_TELEGRAPH_FLASH,
	COBRA_SLAM,
	VENOM_REAR,
	VENOM_SPIT,
	LEAP_COIL_CHARGE,
	LEAP_AIRBORNE,
	LEAP_LAND_SLAM,
	LEAP_REBOUND,
	RING_ENCIRCLE,
	SHED_CHARGE,
	SHED_EVADE,
	GAZE_CHARGE,
	GAZE_PULSE,
	TAIL_WHIP_CHARGE,
	TAIL_WHIP_SWEEP,
	LUNGE_COIL_TELEGRAPH,
	LUNGE_DASH,
	COIL_GUARD,
	MIST_DIVE,
	MIST_STALK,
	MIST_ERUPT,
	STOMP_COIL,
	STOMP_SLAM,
	VINE_SUMMON,
	CONSTRICT_WRAP,
	CONSTRICT_RELEASE,
	VULNERABLE,
	RECOVERY,
	STAGGERED,
	REAR_REBOUND,
	REAR_LOWER,
}

enum SkillKind {
	COBRA_SLAM = 0,
	TAIL_WHIP = 1,
	VENOM_SPIT = 2,
	SPRING_LEAP = 3,
	CLINGING_RING = 4,
	SHED_DECOY = 5,
	VENOMOUS_GAZE = 6,
	SERPENT_LUNGE = 7,
	MIST_AMBUSH = 8,
	COIL_STOMP = 9,
	CURSED_VINES = 10,
}

const REAR := preload("res://gameplay/bosses/seraphina/seraphina_rear_combat.gd")
const BODY_ATTACKS := preload("res://gameplay/bosses/seraphina/seraphina_body_attacks.gd")
const LEAP := preload("res://gameplay/bosses/seraphina/seraphina_leap.gd")
const CURSE_SKILLS := preload("res://gameplay/bosses/seraphina/seraphina_curse_skills.gd")
const CONSTRICT := preload("res://gameplay/bosses/seraphina/seraphina_constrict.gd")
const COIL_STOMP := preload("res://gameplay/bosses/seraphina/seraphina_coil_stomp.gd")
const GAZE := preload("res://gameplay/bosses/seraphina/seraphina_gaze.gd")
const BURROW := preload("res://gameplay/bosses/seraphina/seraphina_burrow.gd")
const IMPACT := preload("res://gameplay/bosses/seraphina/seraphina_impact_vfx.gd")
const DEFEAT := preload("res://gameplay/bosses/seraphina/seraphina_defeat.gd")
const FEEDBACK := preload("res://gameplay/bosses/seraphina/seraphina_feedback.gd")
const PRESSURE := preload("res://gameplay/bosses/seraphina/seraphina_pressure.gd")
const AI_CLASS := preload("res://gameplay/bosses/seraphina/seraphina_ai.gd")
const LOCOMOTION := preload("res://gameplay/bosses/seraphina/seraphina_locomotion.gd")
const VISUAL_BRIDGE_SCRIPT := preload("res://gameplay/bosses/seraphina/seraphina_visual_bridge.gd")
const VFX := preload("res://gameplay/bosses/seraphina/seraphina_combat_vfx.gd")
const PHASE_THREE_TALK := preload("res://gameplay/bosses/seraphina/seraphina_phase_three_talk.gd")

const CAMERA_BLEND_SECONDS := 0.45

const COBRA_REACH_DEFAULT := 7.2
const COBRA_IMPACT_RADIUS_METERS := 2.3
const COBRA_DESCENT_SECONDS := 0.36
const COBRA_CONTACT_SECONDS := 0.12
const COBRA_FINAL_WAVE_RADIUS_METERS := 5.5
const COBRA_IMPACT_WAVE_SECONDS := 0.25
const COBRA_REBOUND_SECONDS := 0.45
const REAR_LOWER_SECONDS := 0.6
const COBRA_FLASH_SECONDS_BY_STEP := [0.44, 0.34, 0.28]
const COBRA_LEAD_SECONDS := 0.30
const COBRA_LEAD_MAX_METERS := 2.8
const COBRA_TRAIL_RADIUS := 1.2
const COBRA_TRAIL_DURATION := 3.5

const VENOM_SHOT_INTERVAL := 0.30
const VENOM_P3_WAVE_GAP_SECONDS := 0.38
const VENOM_FAN_SPAN_P2_DEG := 38.0
const VENOM_FAN_SPAN_P3_WIDE_DEG := 52.0
const VENOM_POOL_CAP_BY_PHASE := [3, 3, 4]

const RING_RADIUS_METERS := 6.5
const RING_ENCIRCLE_SECONDS := 4.4
const RING_THORN_RADIUS_METERS := 4.6
const RING_CIRCLE_TURNS := 1.30
const RING_HEAD_SPEED_METERS_PER_SECOND := 22.0
const RING_GAP_COUNT_BY_PHASE := [3, 3, 2]
const VULNERABLE_STAGGER_MULT := 1.35

const SHED_EVADE_SECONDS := 0.45
const SHED_EVADE_DISTANCE := 6.5
const SHED_EVADE_INVULN_SECONDS := 0.22
const SHED_BODY_PUSH_METERS := 0.48

const PATROL_FOCUS_FOLLOW_RATE := 0.65
const OPENING_UNWIND_SECONDS := 2.15
const OPENING_SPEED_RATIO := 0.15
const EVADE_TURN_RATE_RAD := 4.8

var _state: State = State.PATROL
var _state_remaining_seconds: float = 0.8
var _state_duration_seconds: float = 0.8
var _opening_unwind_left := 0.0
var _clock_seconds: float = 0.0
var _orbit_sign: float = 1.0
var _move_heading: Vector3 = Vector3.BACK
var _patrol_focus: Vector3 = Vector3.ZERO
var _slither_state: Dictionary = {}
var _ground_y: float = 0.3
var _attack_id_counter: int = 1
var _last_skill: int = -1
var _desperate_triggered: bool = false
var _desperate_leap_pending: bool = false
var _embrace_waiting: bool = false
var _stagger_vulnerability_mult: float = 1.0

var _cobra_impact_position := Vector3.ZERO
var _cobra_dir: Vector3 = Vector3.BACK
var _cobra_reach: float = COBRA_REACH_DEFAULT
var _cobras_remaining: int = 1
var _cobra_combo_step: int = 0
var _cobra_flash_seconds: float = 0.44
var _cobra_impact_done: bool = false
var _rear_recovery_seconds := 0.0

var _whip_impact_done: bool = false
var _whip_progress: float = 0.5
var _lunge_dir: Vector3 = Vector3.BACK
var _lunge_pools_left: int = 0
var _lunge_fx_timer: float = 0.0

var _venom_shots_left: int = 0
var _venom_wave: int = 0
var _venom_shot_cd: float = 0.0

var _leap_launch_pos: Vector3 = Vector3.ZERO
var _leap_entry_velocity := Vector3.ZERO
var _leap_target_pos: Vector3 = Vector3.ZERO
# The circle covered by the whole coil, which the warning, the hit and the marks share.
var _leap_radius: float = 5.5
var _leap_ring_center := Vector3.ZERO
var _leaps_remaining: int = 1
var _leap_coil_speed_scale: float = 1.0
var _leap_resume_pending := false

var _ring_center: Vector3 = Vector3.ZERO
var _ring_start_angle: float = 0.0
var _ring_start_radius: float = 0.0
var _active_encircle_ring: SeraphinaThornRing

var _shed_evade_dir: Vector3 = Vector3.BACK
var _shed_to_cobra_pending: bool = false
var _shed_invuln_left: float = 0.0
var _signature_gap_left: float = 0.0
var _vine_spawn_spots := PackedVector3Array()

var _pressure := PRESSURE.new()
var _constrict := CONSTRICT.new()
var _burrow := BURROW.new()
var _gaze := GAZE.new()
var _coil_stomp := COIL_STOMP.new()
var _last_head_hit_attack_id: int = -1
var _counter_from_player := false
var _skill_cooldowns: Dictionary[int, float] = {}

var _fight_camera: BoundedFollowCamera3D
var _cam_state: Dictionary = {}
var _active_projectiles: Array[VenomPoolProjectile] = []
var _active_pools: Array[VenomAcidPool] = []
var _active_rings: Array[SeraphinaThornRing] = []
var _active_waves: Array[SeraphinaShockwave] = []
var _active_decoys: Array[SeraphinaShedDecoy] = []
var _active_skins: Array[SeraphinaVenomSkin] = []
var _active_vines: Array[SeraphinaCursedVine] = []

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
		_visual_bridge.body_attack_cmd(&"bind_hit", [Callable(self, "_on_tail_body_hit")])
		_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.COILED_IDLE, Vector3.BACK)
		_visual_bridge.reset_tail(global_position, Vector3.BACK)


func _physics_process(delta: float) -> void:
	super(delta)
	if not fighting and not dead and is_instance_valid(_visual_bridge):
		_visual_bridge.update_tail_path(global_position, Vector3.ZERO, 0.0, delta)


func receive_damage(damage: DamageContext) -> float:
	if damage == null:
		return 0.0
	_counter_from_player = damage.source_team == CombatTeams.PLAYER
	var base_amount := damage.amount_hp
	var base_stagger := damage.stagger_damage
	var guard_mult := BODY_ATTACKS.filter_guarded_damage(self, damage)
	if guard_mult < 1.0:
		FEEDBACK.play_guard_deflect(self, global_position)
	damage.amount_hp = base_amount * guard_mult
	damage.stagger_damage = base_stagger * _stagger_vulnerability_mult * guard_mult
	var applied := super.receive_damage(damage)
	damage.amount_hp = base_amount
	damage.stagger_damage = base_stagger
	if _counter_from_player and applied > 0.0 and is_instance_valid(target):
		_last_head_hit_attack_id = damage.attack_id
		var dist := LOCOMOTION.planar_distance(global_position, _target_position())
		var max_hp: float = boss_data.max_hp if boss_data != null else 200.0
		_pressure.record_player_hit(dist, applied, max_hp)
	_counter_from_player = false
	return applied


func _on_fight_started() -> void:
	_state = State.PATROL
	_state_remaining_seconds = 2.4
	_opening_unwind_left = OPENING_UNWIND_SECONDS
	_desperate_triggered = false
	_desperate_leap_pending = false
	_embrace_waiting = false
	_stagger_vulnerability_mult = 1.0
	_pressure.reset()
	_constrict.reset()
	_last_head_hit_attack_id = -1
	_shed_to_cobra_pending = false
	_shed_invuln_left = 0.0
	_set_airborne_collision(false)
	_move_heading = _visual_bridge.coil_exit_heading()
	_patrol_focus = _target_position()
	_slither_state.clear()
	_visual_bridge.set_phase_visual(phase_index)
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.PATROL_SLITHER, _dir_to_target())
	_fight_camera = get_viewport().get_camera_3d() as BoundedFollowCamera3D
	_cam_state.clear()
	_update_fight_camera(true, 0.0)


func _on_fight_tick(delta: float) -> void:
	super(delta)
	_clock_seconds += delta
	_tick_timers(delta)
	_pressure.observe(
		delta, global_position, _target_position(), is_instance_valid(target), _orbit_sign
	)
	if _pressure.should_flip_orbit():
		_orbit_sign = -_orbit_sign
	_update_fight_camera(false, delta)
	if is_staggered() or (_state == State.STAGGERED and _rear_recovery_seconds < 0.0):
		_handle_stagger_tick(delta)
		return
	if _state == State.STAGGERED:
		_enter_idle_state(false, AI_CLASS.skill_interval(boss_data, phase_index, 1.25))
	_advance_state(delta)
	_visual_bridge.update_tail_path(global_position, velocity, _burrow.head_height, delta)
	_burrow.tick_effects(self, delta)
	if _state == State.COBRA_SLAM:
		_resolve_cobra_slam()
	REAR.sync_hurtbox(self)
	if _state == State.REAR_LOWER and _visual_bridge.is_rear_lowered():
		REAR.finish_lower(self)


func _on_can_receive_damage(_damage: DamageContext) -> bool:
	return (
		_state != State.LEAP_AIRBORNE
		and _state != State.COBRA_TELEGRAPH_FLASH
		and _shed_invuln_left <= 0.0
		and not (_state == State.COBRA_CHARGE and REAR.state_progress(self) >= 0.45)
	)


func _on_can_stagger_break() -> bool:
	# A head below the ground or in the air has nowhere to rest. She comes down first.
	return is_zero_approx(_burrow.head_height)


func _on_phase_entered(index: int) -> void:
	REAR.phase_entered(self, index)


func _on_fight_ended() -> void:
	var head_height := _burrow.head_height
	var in_the_air := _state == State.LEAP_AIRBORNE
	REAR.begin_interrupt(self)
	_reset_combat_posture(false)
	_state = State.STAGGERED
	velocity = Vector3.ZERO
	_visual_bridge.set_tail_colliders_enabled(false)
	var defeat := DEFEAT.new()
	defeat.name = "Defeat"
	add_child(defeat)
	defeat.finished.connect(_on_defeat_finished)
	defeat.begin(self, head_height, in_the_air)
	_cleanup_active_hazards(true)
	if is_instance_valid(_fight_camera):
		_fight_camera.end_area_framing(self, CAMERA_BLEND_SECONDS)
		_fight_camera = null


func _should_spawn_reward_on_death() -> bool:
	# The chest waits until the body is gone.
	return false


func _on_defeat_finished() -> void:
	_burrow.close_holes()
	_visual_bridge.visible = false
	_visual_bridge.process_mode = Node.PROCESS_MODE_DISABLED
	_spawn_reward()


func get_visual_bridge() -> SeraphinaVisualBridge:
	return _visual_bridge


func get_current_state_name() -> String:
	return State.keys()[_state]


func trigger_skill_for_test(skill_kind: int) -> void:
	_desperate_leap_pending = false
	_reset_combat_posture(true)
	_start_skill(skill_kind)


func _tick_timers(delta: float) -> void:
	_shed_invuln_left = maxf(0.0, _shed_invuln_left - delta)
	_signature_gap_left = maxf(0.0, _signature_gap_left - delta)
	_constrict.tick_cooldowns(delta, self)
	for key: int in _skill_cooldowns.keys():
		_skill_cooldowns[key] = maxf(0.0, _skill_cooldowns[key] - delta)


func _handle_stagger_tick(delta: float) -> void:
	if _state != State.STAGGERED:
		REAR.begin_interrupt(self)
		_reset_combat_posture(true)
		_cleanup_active_hazards(false)
		_state = State.STAGGERED
		FEEDBACK.play_stagger(self, global_position)
		_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.STAGGER, _dir_to_target())
	velocity = Vector3.ZERO
	REAR.tick_interrupt(self, delta)
	_visual_bridge.update_tail_path(global_position, velocity, 0.0, delta)
	REAR.sync_hurtbox(self)


func _reset_combat_posture(restore_colliders: bool) -> void:
	_leap_resume_pending = false
	_shed_to_cobra_pending = false
	_burrow.cancel()
	_gaze.cancel(self)
	_constrict.clear_trap()
	_end_hitbox()
	_telegraph.clear_all()
	_stagger_vulnerability_mult = 1.0
	if is_instance_valid(_visual_bridge):
		_visual_bridge.body_attack_cmd(&"guard", [0.0])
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
		State.REAR_REBOUND:
			REAR.tick_rebound(self, delta)
		State.REAR_LOWER:
			REAR.tick_lower(self, delta)
		State.VENOM_REAR:
			_tick_venom_rear(delta)
		State.VENOM_SPIT:
			_tick_venom_spit(delta)
		State.LEAP_COIL_CHARGE:
			LEAP.tick_charge(self, delta)
		State.LEAP_AIRBORNE:
			LEAP.tick_airborne(self, delta)
		State.LEAP_LAND_SLAM:
			LEAP.tick_land(self, delta)
		State.LEAP_REBOUND:
			LEAP.tick_rebound(self, delta)
		State.RING_ENCIRCLE:
			BODY_ATTACKS.tick_ring_encircle(self, delta)
		State.SHED_CHARGE:
			BODY_ATTACKS.tick_shed_charge(self, delta)
		State.SHED_EVADE:
			BODY_ATTACKS.tick_shed_evade(self, delta)
		State.GAZE_CHARGE:
			_gaze.tick_charge(self, delta)
		State.GAZE_PULSE:
			_gaze.tick_sweep(self, delta)
		State.TAIL_WHIP_CHARGE:
			BODY_ATTACKS.tick_tail_whip_charge(self, delta)
		State.TAIL_WHIP_SWEEP:
			BODY_ATTACKS.tick_tail_whip_sweep(self, delta)
		State.LUNGE_COIL_TELEGRAPH:
			BODY_ATTACKS.tick_lunge_telegraph(self, delta)
		State.LUNGE_DASH:
			BODY_ATTACKS.tick_lunge_dash(self, delta)
		State.COIL_GUARD:
			BODY_ATTACKS.tick_coil_guard(self, delta)
		State.MIST_DIVE, State.MIST_STALK, State.MIST_ERUPT:
			_burrow.tick(self, delta)
		State.STOMP_COIL, State.STOMP_SLAM:
			_coil_stomp.tick(self, delta)
		State.VINE_SUMMON:
			CURSE_SKILLS.tick_vine_summon(self, delta)
		State.CONSTRICT_WRAP, State.CONSTRICT_RELEASE:
			_constrict.tick(self, delta)
		State.VULNERABLE, State.RECOVERY:
			_tick_wait_to_patrol(delta)


func _tick_patrol(delta: float) -> void:
	_patrol_focus = _patrol_focus.lerp(
		_target_position(), clampf(delta * PATROL_FOCUS_FOLLOW_RATE, 0.0, 1.0)
	)
	REAR.tick_patrol_move(self, delta)
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.PATROL_SLITHER, velocity)
	_state_remaining_seconds -= delta
	if (_state_remaining_seconds > 0.0 or not _visual_bridge.front_free
			or not REAR.has_slowed(self)):
		return
	REAR.choose_patrol_action(self)


func _start_skill(skill_kind: int) -> void:
	_last_skill = skill_kind
	_reset_combat_posture(true)
	match skill_kind:
		SkillKind.COBRA_SLAM:
			_begin_cobra_charge(true)
		SkillKind.TAIL_WHIP:
			BODY_ATTACKS.begin_tail_whip(self)
		SkillKind.VENOM_SPIT:
			_begin_venom_rear()
		SkillKind.SPRING_LEAP:
			LEAP.begin(self, true)
		SkillKind.CLINGING_RING:
			_begin_ring_encircle()
		SkillKind.SHED_DECOY:
			_shed_to_cobra_pending = false
			_begin_shed_charge()
		SkillKind.VENOMOUS_GAZE:
			_gaze.begin(self)
		SkillKind.SERPENT_LUNGE:
			BODY_ATTACKS.begin_serpent_lunge(self)
		SkillKind.MIST_AMBUSH:
			_burrow.begin(self)
		SkillKind.COIL_STOMP:
			_coil_stomp.begin(self)
		SkillKind.CURSED_VINES:
			CURSE_SKILLS.begin_cursed_vines(self)


func _begin_cobra_charge(reset_sequence: bool = false) -> void:
	if reset_sequence:
		_cobras_remaining = mini(phase_index + 1, 3)
		_cobra_combo_step = 0
		_set_cooldown(SkillKind.COBRA_SLAM, 6.0)
	_state = State.COBRA_CHARGE
	var windup := float(_skill_val(SkillKind.COBRA_SLAM, &"windup", 0.95))
	_state_duration_seconds = maxf(0.35, windup)
	_state_remaining_seconds = _state_duration_seconds
	_cobra_dir = REAR.cobra_offset(self, _target_position()).normalized()
	_cobra_reach = float(_skill_val(SkillKind.COBRA_SLAM, &"reach_meters", COBRA_REACH_DEFAULT))
	velocity = Vector3.ZERO
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.COBRA_CHARGE, _cobra_dir)
	_visual_bridge.set_neck_charge_progress(0.0)


func _tick_cobra_charge(delta: float) -> void:
	_state_remaining_seconds -= delta
	var prog := REAR.state_progress(self)
	if prog >= 0.45:
		_set_hurtbox_enabled(false)
	_visual_bridge.set_neck_charge_progress(prog)
	if _state_remaining_seconds > 0.0:
		return
	_begin_cobra_telegraph()


func _begin_cobra_telegraph() -> void:
	var support := _visual_bridge.get_cobra_support_position()
	var predicted := _target_position()
	if _cobra_combo_step > 0:
		predicted += _pressure.lead_offset(COBRA_LEAD_SECONDS, COBRA_LEAD_MAX_METERS)
	var aim := REAR.slam_offset(self, support, predicted)
	_cobra_impact_position = LOCOMOTION.clamp_to_arena(support + aim)
	var direction := _cobra_impact_position - support
	if not direction.is_zero_approx():
		_cobra_dir = direction.normalized()
	_cobra_impact_done = false
	_cobra_flash_seconds = float(
		COBRA_FLASH_SECONDS_BY_STEP[mini(_cobra_combo_step, COBRA_FLASH_SECONDS_BY_STEP.size() - 1)]
	)
	_state = State.COBRA_TELEGRAPH_FLASH
	_state_duration_seconds = _cobra_flash_seconds
	_state_remaining_seconds = _cobra_flash_seconds
	_set_hurtbox_enabled(false)
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.COBRA_CHARGE, _cobra_dir)
	_visual_bridge.set_neck_charge_progress(1.0)
	_telegraph.show_cobra_impact(
		_cobra_impact_position, COBRA_IMPACT_RADIUS_METERS, VFX.warning(phase_index),
		COBRA_FINAL_WAVE_RADIUS_METERS if _is_final_p3_slam() else 0.0
	)


func _tick_cobra_flash(delta: float) -> void:
	_state_remaining_seconds -= delta
	_update_cobra_warning(maxf(0.0, _state_remaining_seconds) + COBRA_DESCENT_SECONDS)
	if _state_remaining_seconds > 0.0:
		return
	_state = State.COBRA_SLAM
	_state_duration_seconds = COBRA_DESCENT_SECONDS + COBRA_CONTACT_SECONDS
	_state_remaining_seconds = _state_duration_seconds
	_set_hurtbox_enabled(true)
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.COBRA_SLAM, _cobra_dir)
	_visual_bridge.set_cobra_target(_cobra_impact_position)


func _tick_cobra_slam(delta: float) -> void:
	_state_remaining_seconds -= delta
	var until_impact := maxf(0.0, _state_remaining_seconds - COBRA_CONTACT_SECONDS)
	_visual_bridge.set_neck_charge_progress(1.0 - until_impact / COBRA_DESCENT_SECONDS)
	if not _cobra_impact_done:
		_update_cobra_warning(until_impact)


func _is_final_p3_slam() -> bool:
	return phase_index >= 2 and _cobras_remaining <= 1


func _resolve_cobra_slam() -> void:
	if not _cobra_impact_done and _state_remaining_seconds <= COBRA_CONTACT_SECONDS:
		_cobra_impact_done = true
		_telegraph.clear_all()
		var damage := float(_skill_val(SkillKind.COBRA_SLAM, &"damage", 1.5))
		_activate_hitbox(
			damage, DamageContext.POISON_CONTACT_TAG, COBRA_IMPACT_RADIUS_METERS,
			_cobra_impact_position - global_position, 1.0, true
		)
		_end_hitbox()
		var is_final_p3_slam := _is_final_p3_slam()
		FEEDBACK.play_slam(self, _cobra_impact_position, is_final_p3_slam)
		VFX.spawn_slam_impact(get_parent(), _cobra_impact_position, _cobra_dir)
		IMPACT.body_slam(
			get_parent(), _cobra_impact_position, COBRA_IMPACT_RADIUS_METERS,
			VFX.warning(phase_index), is_final_p3_slam
		)
		_visual_bridge.body_attack_cmd(&"impact", [0.0])
		_emit_wave(
			_cobra_impact_position,
			COBRA_IMPACT_RADIUS_METERS * 0.4,
			COBRA_FINAL_WAVE_RADIUS_METERS if is_final_p3_slam else COBRA_IMPACT_RADIUS_METERS,
			0.38 if is_final_p3_slam else COBRA_IMPACT_WAVE_SECONDS,
			1.0 if is_final_p3_slam else 0.0,
		)
		if phase_index >= 1:
			_spawn_trail_pool(_cobra_impact_position)
	if _state_remaining_seconds > 0.0:
		return
	_cobras_remaining -= 1
	_state = State.REAR_REBOUND
	_state_duration_seconds = COBRA_REBOUND_SECONDS
	_state_remaining_seconds = COBRA_REBOUND_SECONDS
	_visual_bridge.set_rear_phase(false, 0.0)


func _begin_venom_rear() -> void:
	_state = State.VENOM_REAR
	_state_duration_seconds = float(_skill_val(SkillKind.VENOM_SPIT, &"windup", 0.80))
	_state_remaining_seconds = _state_duration_seconds
	_set_cooldown(SkillKind.VENOM_SPIT, 7.5)
	velocity = Vector3.ZERO
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.VENOM_REAR, REAR.venom_direction(self))
	_visual_bridge.set_neck_charge_progress(0.0)


func _tick_venom_rear(delta: float) -> void:
	_state_remaining_seconds -= delta
	_visual_bridge.set_neck_charge_progress(REAR.state_progress(self))
	if _state_remaining_seconds > 0.0:
		return
	_state = State.VENOM_SPIT
	_venom_shots_left = int(_skill_val(SkillKind.VENOM_SPIT, &"count", 3))
	_venom_wave = 0
	_venom_shot_cd = 0.0
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.VENOM_SPIT, REAR.venom_direction(self))
	_visual_bridge.set_neck_charge_progress(1.0)


func _tick_venom_spit(delta: float) -> void:
	velocity = Vector3.ZERO
	_visual_bridge.set_neck_charge_progress(1.0)
	_venom_shot_cd -= delta
	if phase_index == 1 and _venom_wave == 0 and _venom_shot_cd <= 0.0:
		_venom_wave = 1
		_venom_shots_left = 0
		_venom_shot_cd = VENOM_SHOT_INTERVAL
		_spawn_venom_fan(3, VENOM_FAN_SPAN_P2_DEG)
	elif phase_index >= 2 and _venom_wave < 2 and _venom_shot_cd <= 0.0:
		_venom_wave += 1
		_venom_shots_left = 0
		_venom_shot_cd = VENOM_P3_WAVE_GAP_SECONDS
		_spawn_venom_fan(2, 18.0 if _venom_wave == 1 else VENOM_FAN_SPAN_P3_WIDE_DEG)
	elif phase_index == 0 and _venom_shots_left > 0 and _venom_shot_cd <= 0.0:
		_venom_shots_left -= 1
		_venom_shot_cd = VENOM_SHOT_INTERVAL
		_spawn_venom_shot()
	if _venom_shots_left <= 0 and (phase_index == 0 or _venom_wave >= phase_index):
		if _venom_shot_cd <= -0.25:
			REAR.begin_lower(self, float(_skill_val(SkillKind.VENOM_SPIT, &"recovery", 1.0)))


func _begin_ring_encircle() -> void:
	BODY_ATTACKS.begin_ring_encircle(self)


func _begin_shed_charge() -> void:
	BODY_ATTACKS.begin_shed_charge(self)


func _trigger_desperate_open() -> void:
	_desperate_triggered = true
	_desperate_leap_pending = true
	_reset_combat_posture(true)
	_request_screen_shake(11.0, 0.35)
	_cleanup_active_hazards(true)
	PHASE_THREE_TALK.play(self, REAR.open_phase_three.bind(self))


func _enter_vulnerable_window(duration_seconds: float) -> void:
	_state = State.VULNERABLE
	_state_remaining_seconds = duration_seconds
	_stagger_vulnerability_mult = VULNERABLE_STAGGER_MULT
	velocity = Vector3.ZERO
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.STAGGER, _dir_to_target())


func _tick_wait_to_patrol(delta: float) -> void:
	if _state in [State.RECOVERY, State.VULNERABLE]:
		REAR.drift(self, delta)
	_state_remaining_seconds -= delta
	if _state_remaining_seconds <= 0.0:
		REAR.finish_wait(self)


func _enter_idle_state(is_recovery: bool, duration_seconds: float) -> void:
	_state = State.RECOVERY if is_recovery else State.PATROL
	_state_remaining_seconds = duration_seconds
	_stagger_vulnerability_mult = 1.0
	_visual_bridge.play_state(VISUAL_BRIDGE_SCRIPT.VisualState.PATROL_SLITHER, _dir_to_target())


func _update_cobra_warning(until_impact: float) -> void:
	var total := _cobra_flash_seconds + COBRA_DESCENT_SECONDS
	var progress := 1.0 - until_impact / maxf(0.01, total)
	_telegraph.set_cobra_impact_progress(progress)


func _emit_wave(pos: Vector3, start_r: float, end_r: float, dur: float, dmg: float) -> void:
	VFX.spawn_shockwave(get_parent(), self, pos, start_r, end_r, dur, dmg, _active_waves)


func _set_cooldown(kind: int, fallback: float) -> void:
	_skill_cooldowns[kind] = float(_skill_val(kind, &"cooldown_seconds", fallback))


func _spawn_trail_pool(world_pos: Vector3) -> void:
	var cap := int(VENOM_POOL_CAP_BY_PHASE[mini(phase_index, 2)])
	VFX.spawn_filtered_trail_pool(
		self, world_pos, _ground_y, COBRA_TRAIL_RADIUS, COBRA_TRAIL_DURATION, _active_pools, cap
	)


func _spawn_venom_shot() -> void:
	var cap := int(VENOM_POOL_CAP_BY_PHASE[mini(phase_index, 2)])
	var origin := FEEDBACK.play_spit(self, _visual_bridge)
	VFX.spawn_venom_shot_for_boss(
		self, target, origin, _ground_y,
		_active_projectiles, _active_pools, cap, _venom_shots_left,
		REAR.venom_turn(self), REAR.venom_obstacles(self)
	)


func _spawn_venom_fan(count: int, span_degrees: float) -> void:
	var cap := int(VENOM_POOL_CAP_BY_PHASE[mini(phase_index, 2)])
	var origin := FEEDBACK.play_spit(self, _visual_bridge)
	var aim_pos := _target_position() + _pressure.lead_offset(0.42, 2.5)
	var aim_dir := aim_pos - global_position
	aim_dir.y = 0.0
	aim_dir = aim_dir.rotated(Vector3.UP, REAR.venom_turn(self))
	var dist := aim_dir.length()
	VFX.spawn_venom_fan_for_boss(
		self, aim_dir, origin, _ground_y, dist,
		count, span_degrees, _active_projectiles, _active_pools, cap, REAR.venom_obstacles(self)
	)


func _on_boss_damaged(_applied_hp: float) -> void:
	REAR.on_boss_damaged(self)


func _on_tail_body_hit(damage: DamageContext, hit_pos: Vector3, seg_idx: int) -> float:
	return _constrict.on_body_hit(self, damage, hit_pos, seg_idx)


func _apply_body_chip_damage(damage: DamageContext) -> float:
	return super.receive_damage(damage)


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
		VFX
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
	var cur_spd := Vector2(velocity.x, velocity.z).length()
	var max_turn_rate := minf(turn_rate, LOCOMOTION.body_turn_rate(cur_spd))
	var safe_dir := LOCOMOTION.steer_inside_arena(
		global_position, _move_heading, desired_vel,
		maxf(LOCOMOTION.BODY_TURN_RADIUS_METERS, cur_spd / turn_rate)
	)
	_move_heading = LOCOMOTION.steer_heading(_move_heading, safe_dir, max_turn_rate, delta)
	var next_spd := lerpf(cur_spd, spd, 1.0 - exp(-7.5 * delta))
	_move_planar(_move_heading * next_spd, delta)


func _move_planar(planar_velocity: Vector3, delta: float) -> void:
	velocity = Vector3(planar_velocity.x, 0.0, planar_velocity.z)
	var next_pos := LOCOMOTION.clamp_to_arena(global_position + velocity * delta)
	next_pos.y = _ground_y
	global_position = next_pos


func _cleanup_active_hazards(include_pools: bool) -> void:
	VFX.cleanup_boss_hazards(
		include_pools, _active_rings, _active_waves,
		_active_projectiles, _active_pools, _active_decoys, _active_skins
	)
	if include_pools:
		CURSE_SKILLS.cancel_active_vines(_active_vines)


func _skill_val(kind: int, prop: StringName, fallback: Variant) -> Variant:
	return AI_CLASS.skill_value(boss_data, phase_index, kind, prop, fallback)


func _dir_to_target() -> Vector3:
	if not is_instance_valid(target):
		return Vector3.BACK
	var dir := target.global_position - global_position
	dir.y = 0.0
	return dir.normalized() if not dir.is_zero_approx() else Vector3.BACK


func _target_position() -> Vector3:
	return target.global_position if is_instance_valid(target) else global_position


func _request_screen_shake(pixels: float, duration: float) -> void:
	var shaker := get_node_or_null("/root/ScreenShakeController")
	if shaker != null:
		shaker.call("request", pixels, duration)


func _update_fight_camera(begin: bool, delta: float = 0.016) -> void:
	var t_pos := _target_position()
	var boss_focus := Vector3.INF
	if is_instance_valid(_visual_bridge) and _state != State.LEAP_AIRBORNE:
		boss_focus = global_position.lerp(_visual_bridge.get_tail_head_position(), 0.5)
	VFX.update_boss_camera(
		_fight_camera, self, t_pos, is_instance_valid(target), begin, delta, _cam_state, boss_focus
	)
