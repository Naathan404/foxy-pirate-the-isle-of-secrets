class_name BlubberbeardBoss
extends BossBase
## Điều khiển hành vi chiến đấu, bộ kỹ năng và AI động của Captain Blubberbeard.

signal channel_started
signal channel_ended

enum State {
	WAIT,
	WINDUP,
	SKYDIVE_LEAP,
	SPIKY_HOLD,
	WHIRLWIND,
	COUNTER_SHOCK,
	STAGGERED,
	RECOVERY,
	CHANNEL,
	CUTSCENE,
}

const AI_CLASS = preload("res://gameplay/bosses/blubberbeard/blubberbeard_ai.gd")
const SKYDIVE_CTRL = preload("res://gameplay/bosses/blubberbeard/blubberbeard_skydive.gd")
const SIZE_RIG = preload("res://gameplay/bosses/blubberbeard/blubberbeard_size_rig.gd")
const HAZARD = preload("res://gameplay/bosses/blubberbeard/boss_hazard.gd")
const VENOM_HAZARD = preload("res://gameplay/bosses/blubberbeard/blubberbeard_venom_hazard.gd")
const WHIRLWIND_RIG = preload("res://gameplay/bosses/blubberbeard/anchor_whirlwind_rig.gd")
const EFFECTS = preload("res://gameplay/bosses/boss_effects.gd")
const LOCOMOTION = preload("res://gameplay/bosses/blubberbeard/blubberbeard_locomotion.gd")
const AREA_ATTACKS = preload("res://gameplay/bosses/blubberbeard/blubberbeard_area_attacks.gd")
const BARRAGE = preload("res://gameplay/bosses/blubberbeard/blubberbeard_barrage.gd")
const PATTERNS = preload("res://gameplay/bosses/blubberbeard/blubberbeard_patterns.gd")
const LAST_STAND = preload("res://gameplay/bosses/blubberbeard/blubberbeard_last_stand.gd")

const COUNTER_SHOCK_DURATION := 0.22
const DEATH_CINEMATIC_CAMERA_HOLD := 2.75
const COUNTER_SHOCK_RECOIL_SPEED := 4.2
const COUNTER_PUFF_WINDUP := 0.68
const SPIKY_THORN_BODY_RADIUS := 2.15
const FINAL_PHASE_INDEX := 2
const FOLLOW_UP_WAIT_SECONDS := 0.18
## Share of his walking speed kept while he swings the anchor round.
const WHIRLWIND_CHASE_RATIO := 0.25
const CUTSCENE_RELEASE_WAIT_SECONDS := 1.0

@export_group("Movement & AI")
@export_range(0.5, 2.0, 0.05) var boss_size_scale: float = 1.0:
	set(value):
		boss_size_scale = clampf(value, 0.5, 2.0)
		if is_instance_valid(_size_rig):
			_size_rig.apply_base_scale(boss_size_scale)
@export_range(1.0, 100.0, 1.0) var recovery_deceleration: float = 80.0
@export_range(0.0, 12.0, 0.1, "suffix:m/s") var move_speed: float = 5.6
@export_range(1.0, 20.0, 0.5, "suffix:m") var preferred_distance: float = 2.8
@export_range(3.0, 20.0, 0.5, "suffix:m") var circle_outer_distance: float = 7.4
@export_range(0.0, 0.5, 0.02) var wait_jitter: float = 0.22
@export var smart_skill_selection: bool = true
@export_range(0.0, 1.0, 0.05) var phase1_chain_chance: float = 0.3
@export_range(0.0, 1.0, 0.05) var phase2_chain_chance: float = 0.55
@export_range(0.0, 1.0, 0.05) var final_phase_chain_chance: float = 0.8
## Attacks the final phase may add to one chain; earlier phases add a single one.
@export_range(1, 3, 1) var final_phase_chain_links: int = 2
## Share of a leap's flight time the boss aims ahead of Foxy's movement, from phase two on.
@export_range(0.0, 1.0, 0.05) var leap_lead_ratio: float = 0.7
@export_range(2.0, 8.0, 0.1, "suffix:m") var ai_close_range: float = 4.5
@export_range(5.0, 15.0, 0.5, "suffix:m") var ai_mid_range: float = 9.5
@export_range(1.0, 8.0, 0.2, "suffix:m") var ai_boundary_margin: float = 3.6

@export_group("Spiky Counter & Armor")
@export var super_armor_during_attacks: bool = true
## Số hit trúng ở trạng thái hở đòn trước khi đòn tiếp theo kích hoạt Phình Gai phản công.
@export_range(0, 20, 1) var hits_before_counter: int = 5
@export_range(0.5, 15.0, 0.1, "suffix:s") var counter_cooldown: float = 6.5
@export_range(0.0, 10.0, 0.1, "suffix:m") var spiky_close_burst_radius: float = 3.1
@export_range(0.3, 3.0, 0.05, "suffix:s") var spiky_hold_duration: float = 1.25

@export_group("Anchor Slam")
@export var anchor_slam_enabled: bool = true
@export_range(1.0, 12.0, 0.1, "suffix:m") var anchor_slam_trigger_range: float = 2.8
@export_range(1.0, 10.0, 0.1, "suffix:m") var anchor_slam_radius: float = 2.6
@export_range(0.0, 5.0, 0.1, "suffix:m") var anchor_slam_forward_offset: float = 1.25
@export_range(0.5, 20.0, 0.5) var anchor_slam_damage: float = 1.5
@export_range(0.5, 20.0, 0.5) var anchor_slam_enraged_damage: float = 2.0
@export_range(0.2, 3.0, 0.05, "suffix:s") var anchor_slam_windup: float = 0.65
@export_range(0.2, 3.0, 0.05, "suffix:s") var anchor_slam_enraged_windup: float = 0.57
@export_range(0.1, 3.0, 0.05, "suffix:s") var anchor_slam_recovery: float = 0.55
@export_range(0.5, 15.0, 0.1, "suffix:s") var anchor_slam_cooldown: float = 7.5

@export_group("Final Phase")
## Reach of the anchor slam and spike body in the final phase (data skills carry their own).
@export_range(1.0, 2.0, 0.01) var final_reach_scale: float = 1.15
@export_range(0.0, 1.0, 0.01, "suffix:s") var final_slam_windup_bonus: float = 0.05

var state: State = State.WAIT
var timer: float = 0.85
var skill: BlubberbeardSkillData
var next_skill: int = 0
var forced_skill_index: int = -1
var aim_direction: Vector3 = Vector3.BACK
var visual: BlubberbeardVisual
var feedback: BlubberbeardFeedback
var charge_hitbox: HitBox
var barrage: BlubberbeardBarrage
## Set while a cutscene owns the boss: he neither attacks nor takes damage.
var held: bool = false
var patterns: BlubberbeardPatterns
var sound: AudioStreamPlayer3D
var dust: CPUParticles3D

var _ai: BlubberbeardAI
var _skydive: BlubberbeardSkydiveController
var _whirlwind_rig: BlubberbeardWhirlwindRig
var _hits_since_counter: int = 0
var _counter_cooldown_left: float = 0.0
var _counter_shock_velocity: Vector3 = Vector3.ZERO
var _pending_counter_burst: bool = false
var _hurt_remaining: float = 0.0
var _hurt_flinch_cooldown_left: float = 0.0
var _locomotion: BlubberbeardLocomotion
var _area_attacks: BlubberbeardAreaAttacks
var _last_stand := LAST_STAND.new()
var _queued_follow_up: int = -1
var _chain_links: int = 0
var _anchor_slam_active: bool = false
var _anchor_slam_cooldown_left: float = 0.0
var _ground_y: float = 0.0
var _size_rig: BlubberbeardSizeRig


func _on_boss_setup() -> void:
	visual = get_node("Visual") as BlubberbeardVisual
	feedback = get_node("Feedback") as BlubberbeardFeedback
	feedback.setup(self, visual)
	charge_hitbox = get_node("ChargeHitBox") as HitBox
	sound = get_node("Sound") as AudioStreamPlayer3D
	charge_hitbox.actor = self
	charge_hitbox.team = CombatTeams.ENEMY
	charge_hitbox.collision_layer = CombatLayers.ENEMY_ATTACK
	charge_hitbox.collision_mask = CombatLayers.PLAYER_HURTBOX
	charge_hitbox.damage_applied.connect(_on_attack_damage_applied)
	damaged.connect(_hit_feedback)
	_ground_y = global_position.y
	_ai = AI_CLASS.new()
	_ai.close_range_meters = ai_close_range
	_ai.mid_range_meters = ai_mid_range
	_skydive = SKYDIVE_CTRL.new()
	_skydive.name = "SkydiveController"
	add_child(_skydive)
	_skydive.setup(self, visual)
	barrage = BARRAGE.new()
	barrage.setup(self)
	_locomotion = LOCOMOTION.new()
	_locomotion.setup(self)
	_area_attacks = AREA_ATTACKS.new()
	_area_attacks.name = "AreaAttacks"
	add_child(_area_attacks)
	_area_attacks.setup(self, anchor_slam_radius, _on_attack_damage_applied)
	patterns = PATTERNS.new()
	patterns.name = "Patterns"
	add_child(patterns)
	patterns.setup(self)
	patterns.rings.ring_struck.connect(_on_thunder_ring_struck)
	feedback.create_slam_warning()
	_create_whirlwind_rig()
	dust = feedback.create_dust_emitter()
	_size_rig = SIZE_RIG.new()
	_size_rig.setup(self, visual)
	_size_rig.apply_base_scale(boss_size_scale)


func _on_fight_started() -> void:
	_ground_y = global_position.y
	_ai.reset()
	feedback.fight_started()


func _on_can_receive_damage(_damage: DamageContext) -> bool:
	if held or _last_stand.running:
		return false
	# Thunder Rings stay protected from their windup until the channel enters recovery.
	if (
		(state == State.WINDUP or state == State.CHANNEL)
		and skill != null
		and skill.kind == BlubberbeardSkillData.Kind.THUNDER_RINGS
	):
		return false
	return not (state == State.SKYDIVE_LEAP and _skydive.is_high_airborne)


func _on_fight_tick(delta: float) -> void:
	fight_tick(delta)


func fight_tick(delta: float) -> void:
	var step := maxf(0.0, delta)
	update_stagger(step)
	_ai.anchor_planted = patterns.is_wheel_active()
	_ai.pattern_zones_live = patterns.has_ground_zones()
	_ai.barrels_live = barrage.has_live_barrels()
	_ai.tick(step)
	_hurt_flinch_cooldown_left = maxf(0.0, _hurt_flinch_cooldown_left - step)
	_counter_cooldown_left = maxf(0.0, _counter_cooldown_left - step)
	_anchor_slam_cooldown_left = maxf(0.0, _anchor_slam_cooldown_left - step)
	_apply_gravity_to_floor(step)
	if held:
		_halt_locomotion()
		move_and_slide()
		return
	_observe_target(step)
	if _last_stand.pending and state != State.SKYDIVE_LEAP:
		_begin_last_stand()
	if state == State.STAGGERED:
		_update_staggered(step)
		return
	if state == State.COUNTER_SHOCK:
		_update_counter_shock(step)
		return
	if _hurt_remaining > 0.0:
		_hurt_remaining = maxf(0.0, _hurt_remaining - step)
		_halt_locomotion()
		move_and_slide()
		return
	timer -= step
	match state:
		State.SKYDIVE_LEAP:
			_update_skydive_leap(step)
			return
		State.SPIKY_HOLD:
			_update_spiky_hold()
			return
		State.WHIRLWIND:
			_update_whirlwind_spin(step)
			return
		State.CHANNEL:
			_update_channel(step)
			return
	if state == State.WINDUP:
		_halt_locomotion()
		move_and_slide()
		if _anchor_slam_active:
			_area_attacks.update_slam_windup()
		elif skill != null and skill.kind == BlubberbeardSkillData.Kind.POWDER_BARREL:
			barrage.update(step)
		else:
			_update_standard_windup()
		return
	if timer > 0.0:
		if state == State.WAIT:
			_locomotion.patrol(step)
		else:
			_halt_locomotion()
		move_and_slide()
		if state == State.WAIT and is_on_wall():
			_locomotion.reverse_strafe()
		return
	if state == State.RECOVERY:
		_enter_wait()
		return
	_choose_next_action()


func current_phase() -> BossPhaseData:
	if boss_data == null or boss_data.phases.is_empty():
		return null
	return boss_data.phases[mini(phase_index, boss_data.phases.size() - 1)]


func get_ground_y() -> float:
	return _ground_y


## Ends the running attack and opens the recovery window.
func finish_attack() -> void:
	_enter_recovery()


func play_voice(pitch: float) -> void:
	_play_sound(pitch)


func is_final_phase() -> bool:
	return phase_index >= FINAL_PHASE_INDEX


## Freezes the boss for a cutscene: attacks and hazards are withdrawn and nothing can hurt
## either side until `release_from_cutscene()`.
func hold_for_cutscene() -> void:
	held = true
	_cancel_active_attacks_for_interrupt()
	if is_inside_tree():
		get_tree().call_group(VENOM_HAZARD.HAZARD_GROUP, "queue_free")
		get_tree().call_group(HAZARD.HAZARD_GROUP, "queue_free")
	_hurt_remaining = 0.0
	_hits_since_counter = 0
	_pending_counter_burst = false
	_queued_follow_up = -1
	state = State.CUTSCENE
	skill = null
	_halt_locomotion()
	velocity = Vector3.ZERO
	visual.airborne_height = 0.0
	visual.begin_recovery(BlubberbeardSkillData.Kind.POWDER_BARREL)


## `opening_kind` forces the first skill after the cutscene when the phase has it.
func release_from_cutscene(opening_kind: int = -1) -> void:
	if not held:
		return
	held = false
	_enter_wait()
	timer = CUTSCENE_RELEASE_WAIT_SECONDS
	forced_skill_index = _find_skill_slot(opening_kind)
	visual.begin_recovery(BlubberbeardSkillData.Kind.POWDER_BARREL)
	_size_rig.sync(boss_size_scale)


## Pose of a held boss gathering power; `progress` goes from 0 to 1.
func show_power_up(progress: float) -> void:
	if not held:
		return
	visual.show_power_up(progress)


func restore_fight_camera() -> void:
	feedback.emit_skill_cue(&"fight_camera", global_position)


func face_point(world_point: Vector3) -> void:
	aim_direction = _flat_direction_to(world_point)
	visual.face_direction(aim_direction)


func get_debug_combat_summary() -> String:
	var armor := "ON" if _has_super_armor() else "OFF"
	return (
		"%s | Armor: %s | Counter: %d/%d"
		% [State.keys()[state], armor, _hits_since_counter, hits_before_counter]
	)


func _choose_next_action() -> void:
	if _last_stand.running:
		if _last_stand.has_next():
			_begin_skill(_last_stand.take_next(boss_data))
		else:
			_enter_wait()
		return
	if forced_skill_index < 0 and _area_attacks.wants_slam():
		_area_attacks.begin_slam()
		return
	_choose_skill()


func _choose_skill() -> void:
	_hurt_remaining = 0.0
	var phase := current_phase()
	if phase == null or phase.skills.is_empty() or not is_instance_valid(target):
		state = State.WAIT
		timer = 0.25
		return
	var chosen_idx := _pick_skill_slot(phase)
	next_skill = (chosen_idx + 1) % phase.skills.size()
	_begin_skill(phase.skills[chosen_idx] as BlubberbeardSkillData)


func _begin_skill(chosen: BlubberbeardSkillData) -> void:
	_hurt_remaining = 0.0
	skill = chosen
	if skill == null or not is_instance_valid(target):
		state = State.WAIT
		timer = 0.25
		return
	_ai.mark_used(skill.kind)
	_anchor_slam_active = false
	_pending_counter_burst = false
	feedback.hide_slam_warning()
	state = State.WINDUP
	timer = skill.windup
	face_point(target.global_position)
	visual.begin_windup(PATTERNS.pose_kind(skill.kind))
	match skill.kind:
		BlubberbeardSkillData.Kind.POWDER_BARREL:
			barrage.begin()
		BlubberbeardSkillData.Kind.SKY_DIVE, BlubberbeardSkillData.Kind.TIDAL_QUAKE:
			_skydive.begin_windup(_ground_y)
			_play_sound(1.0)
		BlubberbeardSkillData.Kind.THUNDER_SPIRAL:
			feedback.emit_skill_cue(&"anchor_windup", global_position)
		BlubberbeardSkillData.Kind.POWDER_SHOW:
			_play_sound(1.3)
		BlubberbeardSkillData.Kind.SPIKY_INFLATION:
			_show_aoe_warning(global_position, _current_spike_burst_radius())
			_play_sound(1.1)
		BlubberbeardSkillData.Kind.ANCHOR_SLAM:
			_area_attacks.begin_slam()
		BlubberbeardSkillData.Kind.ANCHOR_WHIRLWIND:
			var reach := maxf(2.0, skill.whirlwind_reach_radius * _current_damage_size_scale())
			_whirlwind_rig.begin_windup(reach, _whirlwind_start_angle())
			feedback.emit_skill_cue(&"whirlwind_windup", global_position)
		BlubberbeardSkillData.Kind.VENOM_SPIT:
			_play_sound(1.25)
		BlubberbeardSkillData.Kind.THUNDER_RINGS:
			feedback.emit_skill_cue(&"thunder_charge", global_position)


func _pick_skill_slot(phase: BossPhaseData) -> int:
	if forced_skill_index >= 0 and forced_skill_index < phase.skills.size():
		var idx := forced_skill_index
		forced_skill_index = -1
		return idx
	if not smart_skill_selection:
		return next_skill % phase.skills.size()
	_ai.close_range_meters = ai_close_range
	_ai.mid_range_meters = ai_mid_range
	var near_boundary := (
		_is_position_near_boundary(target.global_position, ai_boundary_margin)
		if is_instance_valid(target)
		else false
	)
	return _ai.select_skill_index(
		phase, phase_index, _flat_distance_to_target(), next_skill, near_boundary
	)


func _execute_skill() -> void:
	_hurt_remaining = 0.0
	if skill == null:
		_enter_recovery()
		return
	match skill.kind:
		BlubberbeardSkillData.Kind.SKY_DIVE, BlubberbeardSkillData.Kind.TIDAL_QUAKE:
			_enter_skydive_leap()
		BlubberbeardSkillData.Kind.SPIKY_INFLATION:
			_execute_spiky_burst()
		BlubberbeardSkillData.Kind.ANCHOR_WHIRLWIND:
			_enter_whirlwind_spin()
		BlubberbeardSkillData.Kind.VENOM_SPIT:
			_execute_venom_spit()
		BlubberbeardSkillData.Kind.THUNDER_RINGS:
			_enter_channel()
		BlubberbeardSkillData.Kind.POWDER_SHOW, BlubberbeardSkillData.Kind.THUNDER_SPIRAL:
			patterns.launch(skill)
			_enter_recovery()
		_:
			_enter_recovery()


func _update_standard_windup() -> void:
	if timer > 0.0:
		if skill == null:
			return
		var progress := 1.0 - clampf(timer / maxf(0.05, skill.windup), 0.0, 1.0)
		visual.windup_progress = progress
		match skill.kind:
			BlubberbeardSkillData.Kind.ANCHOR_WHIRLWIND:
				_whirlwind_rig.update_windup(progress)
			BlubberbeardSkillData.Kind.SPIKY_INFLATION:
				feedback.update_slam_warning(progress)
		return
	_execute_skill()


func _enter_skydive_leap() -> void:
	state = State.SKYDIVE_LEAP
	var rad := (skill.radius if skill != null else 2.5) * _current_damage_size_scale()
	var duration := skill.skydive_leap_duration if skill != null else 0.88
	var leap_pos := _skydive.begin_leap(
		target,
		predicted_lead(duration * leap_lead_ratio),
		skill.skydive_max_range if skill != null else 13.5,
		skill.skydive_peak_height if skill != null else 4.2,
		duration,
		rad,
		_current_damage_size_scale()
	)
	aim_direction = _flat_direction_to(leap_pos)
	visual.face_direction(aim_direction)
	_show_aoe_warning(leap_pos, rad)
	feedback.emit_skill_cue(&"skydive_launch", global_position)


func _update_skydive_leap(delta: float) -> void:
	feedback.skydive_flight_tick(delta, visual.airborne_height, aim_direction)
	var landed := _skydive.tick_leap(delta)
	feedback.update_slam_warning(_skydive.leap_progress)
	if landed:
		feedback.hide_slam_warning()
		var dmg := skill.damage if skill != null else 2.0
		var rad := (skill.radius if skill != null else 2.5) * _current_damage_size_scale()
		var impact_pos := _skydive.target_position
		_area_attacks.burst(impact_pos, rad, dmg, &"boss_skydive", 1.75)
		visual.impact(0.34, 0.34)
		feedback.emit_skill_cue(&"skydive_slam", impact_pos, rad)
		var quake := skill != null and skill.kind == BlubberbeardSkillData.Kind.TIDAL_QUAKE
		_enter_recovery()
		if quake:
			patterns.launch_quake(impact_pos, skill)


## The anchor starts behind him, so it has to come round before it reaches Foxy.
func _whirlwind_start_angle() -> float:
	return atan2(-aim_direction.z, aim_direction.x) + PI


func _enter_whirlwind_spin() -> void:
	state = State.WHIRLWIND
	var r_min := mini(skill.whirlwind_rotations_min, skill.whirlwind_rotations_max)
	var r_max := maxi(skill.whirlwind_rotations_min, skill.whirlwind_rotations_max)
	var rotations := randi_range(maxi(1, r_min), maxi(1, r_max))
	var reach := maxf(2.0, skill.whirlwind_reach_radius * _current_damage_size_scale())
	var ang_speed := maxf(2.0, skill.whirlwind_angular_speed)
	_whirlwind_rig.begin_spin(
		reach, _whirlwind_start_angle(), ang_speed, rotations, skill.damage
	)
	visual.face_direction(aim_direction)
	visual.begin_active(BlubberbeardVisual.Clip.WHIRLWIND_SPIN)


func _update_whirlwind_spin(delta: float) -> void:
	if is_instance_valid(target):
		var step_dir := _flat_direction_to(target.global_position)
		_set_horizontal_velocity(step_dir * move_speed * WHIRLWIND_CHASE_RATIO)
		visual.face_direction(step_dir)
	else:
		_halt_locomotion()
	move_and_slide()
	feedback.whirlwind_spin_tick(delta, global_position)
	var spinning := _whirlwind_rig.tick_spin(delta)
	visual.set_spin_angle(_whirlwind_rig.get_current_angle())
	_whirlwind_rig.attach_chain(visual.get_anchor_hand_world_position())
	if not spinning:
		_whirlwind_rig.hide_all()
		visual.impact(0.22, 0.24)
		_enter_recovery()


func _execute_spiky_burst() -> void:
	feedback.spikes_release()
	visual.impact(0.28, 0.30)
	_play_sound(1.55)
	var dmg := skill.damage if skill != null else (2.0 if phase_index > 0 else 1.5)
	var rad := _current_spike_burst_radius()
	var hold_dur := _current_spiky_hold_duration()
	var thorn_rad := SPIKY_THORN_BODY_RADIUS * _current_damage_size_scale() * _reach_scale()
	_area_attacks.burst(global_position, rad, dmg, &"boss_spiky_burst", 1.8)
	_area_attacks.begin_thorns(dmg, thorn_rad)
	state = State.SPIKY_HOLD
	timer = hold_dur
	visual.begin_spike_burst(hold_dur)
	_size_rig.sync(boss_size_scale)
	_show_aoe_warning(global_position, thorn_rad)
	feedback.update_slam_warning(1.0)
	_pending_counter_burst = false


func _update_spiky_hold() -> void:
	_halt_locomotion()
	move_and_slide()
	if timer <= 0.0:
		_area_attacks.stop()
		feedback.hide_slam_warning()
		_enter_recovery()


func _execute_venom_spit() -> void:
	if not is_instance_valid(get_parent()) or skill == null:
		_enter_recovery()
		return
	var origin := visual.get_venom_release_world_position()
	aim_direction = VENOM_HAZARD.fire_fan_volley(
		self, target, origin, _ground_y, skill, boss_size_scale, _on_venom_splashed
	)
	visual.face_direction(aim_direction)
	feedback.emit_skill_cue(&"venom_spit", global_position)
	_enter_recovery()


func _begin_spiky_counter() -> void:
	_hits_since_counter = 0
	_hurt_remaining = 0.0
	_counter_cooldown_left = counter_cooldown
	_pending_counter_burst = true
	_counter_shock_velocity = (
		-_flat_direction_to(target.global_position) * COUNTER_SHOCK_RECOIL_SPEED
	)
	state = State.COUNTER_SHOCK
	timer = COUNTER_SHOCK_DURATION
	visual.begin_counter_shock()
	feedback.emit_skill_cue(&"spiky_counter_shock", global_position)


func _update_counter_shock(delta: float) -> void:
	_counter_shock_velocity = _counter_shock_velocity.move_toward(Vector3.ZERO, 24.0 * delta)
	_set_horizontal_velocity(_counter_shock_velocity)
	move_and_slide()
	timer -= delta
	if timer <= 0.0:
		_halt_locomotion()
		skill = _find_spike_skill()
		state = State.WINDUP
		timer = COUNTER_PUFF_WINDUP
		visual.begin_windup(BlubberbeardSkillData.Kind.SPIKY_INFLATION)
		_show_aoe_warning(global_position, _current_spike_burst_radius())


func _enter_recovery() -> void:
	_cancel_active_attacks_for_interrupt(false)
	var prev_kind := skill.kind if skill != null else BlubberbeardSkillData.Kind.POWDER_BARREL
	_size_rig.sync(boss_size_scale)
	state = State.RECOVERY
	var is_slam := prev_kind == BlubberbeardSkillData.Kind.ANCHOR_SLAM
	timer = anchor_slam_recovery if is_slam else (skill.recovery if skill != null else 0.55)
	visual.begin_recovery(PATTERNS.pose_kind(prev_kind), timer)
	_plan_follow_up(prev_kind)


func _plan_follow_up(finished_kind: int) -> void:
	_queued_follow_up = -1
	# Chains are capped, so every one still ends in a punish window.
	var max_links := final_phase_chain_links if is_final_phase() else 1
	if _chain_links >= max_links or not smart_skill_selection or not is_instance_valid(target):
		return
	var chance := phase1_chain_chance
	if is_final_phase():
		chance = final_phase_chain_chance
	elif phase_index > 0:
		chance = phase2_chain_chance
	if randf() >= chance:
		return
	_queued_follow_up = _ai.pick_follow_up(
		current_phase(),
		phase_index,
		finished_kind,
		_flat_distance_to_target(),
		_is_position_near_boundary(target.global_position, ai_boundary_margin)
	)


func _enter_wait() -> void:
	state = State.WAIT
	var phase := current_phase()
	var base_wait := phase.skill_interval if phase != null else 1.5
	timer = maxf(
		0.3, randf_range(base_wait * (1.0 - wait_jitter), base_wait * (1.0 + wait_jitter))
	)
	if _queued_follow_up >= 0:
		forced_skill_index = _queued_follow_up
		_queued_follow_up = -1
		_chain_links += 1
		timer = FOLLOW_UP_WAIT_SECONDS
	else:
		_chain_links = 0
	if _last_stand.running:
		# Each pattern clears before the next; the captain tires once the last has played out.
		var busy := patterns.busy_seconds()
		if _last_stand.has_next():
			timer = maxf(LAST_STAND.GAP_SECONDS, busy)
		elif busy > 0.0:
			timer = busy
		else:
			_on_stagger_broken(LAST_STAND.EXHAUSTED_SECONDS)
	_locomotion.reset_strafe()


func _has_super_armor() -> bool:
	if not super_armor_during_attacks:
		return false
	return (
		state
		in [
			State.WINDUP,
			State.SKYDIVE_LEAP,
			State.SPIKY_HOLD,
			State.WHIRLWIND,
			State.COUNTER_SHOCK,
			State.CHANNEL,
		]
	)


func _on_can_accumulate_stagger(_amount: float) -> bool:
	return not held


func _on_can_stagger_break() -> bool:
	if held or _last_stand.running:
		return false
	return not (state == State.SKYDIVE_LEAP and position.y > _ground_y + 0.35)


func _on_stagger_broken(duration_seconds: float) -> void:
	_cancel_active_attacks_for_interrupt()
	_hits_since_counter = 0
	_hurt_remaining = 0.0
	_pending_counter_burst = false
	_queued_follow_up = -1
	state = State.STAGGERED
	if _last_stand.running:
		_last_stand.finish()
		duration_seconds = maxf(duration_seconds, LAST_STAND.EXHAUSTED_SECONDS)
	timer = duration_seconds
	_halt_locomotion()
	if is_instance_valid(visual):
		visual.begin_staggered(duration_seconds)
	if is_instance_valid(feedback):
		feedback.emit_skill_cue(&"stagger_broken", global_position)


func _update_staggered(delta: float) -> void:
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(
		Vector3.ZERO, recovery_deceleration * delta
	)
	_set_horizontal_velocity(horizontal)
	move_and_slide()
	timer -= delta
	if timer <= 0.0:
		_enter_wait()


func _cancel_active_attacks_for_interrupt(clear_barrels: bool = true) -> void:
	charge_hitbox.end_attack()
	_area_attacks.stop()
	if patterns.cancel(clear_barrels):
		channel_ended.emit()
	if is_instance_valid(_whirlwind_rig):
		_whirlwind_rig.hide_all()
	if is_instance_valid(_skydive):
		_skydive.hide_all()
	if clear_barrels:
		barrage.clear_pending()
	_anchor_slam_active = false
	feedback.hide_slam_warning()
	dust.emitting = false


func _hit_feedback(_amount: float) -> void:
	# The blow that opens a cutscene must not start a counter or flinch inside it.
	if dead or held:
		return
	feedback.emit_skill_cue(&"boss_hurt", global_position)
	visual.flash_hit()
	_last_stand.notice_health(hp.current_hp / hp.get_max_hp())
	if state == State.STAGGERED:
		return
	var can_counter := not _has_super_armor()
	if _hits_since_counter < hits_before_counter:
		_hits_since_counter += 1
	elif can_counter and _counter_cooldown_left <= 0.0 and is_instance_valid(target):
		_begin_spiky_counter()
		return
	var in_open_state := state == State.WAIT or state == State.RECOVERY
	if can_counter and _hurt_flinch_cooldown_left <= 0.0 and in_open_state:
		_hurt_remaining = visual.HURT_DURATION
		_hurt_flinch_cooldown_left = 2.4


func _on_phase_entered(index: int) -> void:
	_queued_follow_up = -1
	visual.final_form = index >= FINAL_PHASE_INDEX
	visual.set_enraged(index > 0)
	_size_rig.sync(boss_size_scale)
	feedback.phase_changed()
	visual.impact(0.32, 0.45)
	EFFECTS.shockwave(get_parent(), global_position, 3.0, Color(0.9, 0.2, 0.4, 0.8))
	_play_sound(0.55)


func _should_spawn_reward_on_death() -> bool:
	return false


func _on_fight_ended() -> void:
	_cancel_active_attacks_for_interrupt()
	if is_inside_tree():
		get_tree().call_group(VENOM_HAZARD.HAZARD_GROUP, "queue_free")
	feedback.death(DEATH_CINEMATIC_CAMERA_HOLD)
	EFFECTS.shockwave(get_parent(), global_position, 3.0, Color(1.0, 0.65, 0.2, 0.8))
	_play_sound(0.4)
	visual.play_death(_finish_death_sequence)


func _finish_death_sequence() -> void:
	if is_instance_valid(feedback):
		feedback.emit_skill_cue(&"death_transform", global_position)
	var chest := _spawn_reward()
	if is_instance_valid(chest):
		chest.scale = Vector3(0.25, 0.25, 0.25)
		var tween := chest.create_tween()
		(
			tween
			. tween_property(chest, "scale", Vector3.ONE, 0.42)
			. set_trans(Tween.TRANS_BACK)
			. set_ease(Tween.EASE_OUT)
		)
	queue_free()


func _enter_channel() -> void:
	state = State.CHANNEL
	patterns.rings.begin(Vector3(global_position.x, _ground_y, global_position.z), skill)
	visual.begin_active(BlubberbeardVisual.Clip.THUNDER_CHANNEL)
	channel_started.emit()


func _update_channel(delta: float) -> void:
	_halt_locomotion()
	move_and_slide()
	if patterns.rings.tick(delta):
		channel_ended.emit()
		visual.impact(0.3, 0.3)
		_enter_recovery()


## A hacked-loose anchor or a returned barrel knocks the captain off balance. False when
## nothing can topple him right now.
func stagger_from_pattern(duration_seconds: float) -> bool:
	if dead or held or (state == State.SKYDIVE_LEAP and position.y > _ground_y + 0.35):
		return false
	_on_stagger_broken(duration_seconds)
	return true


func _begin_last_stand() -> void:
	_cancel_active_attacks_for_interrupt()
	_last_stand.start()
	_queued_follow_up = -1
	_hurt_remaining = 0.0
	_pending_counter_burst = false
	state = State.WAIT
	timer = LAST_STAND.INTRO_SECONDS
	_halt_locomotion()
	visual.begin_recovery(BlubberbeardSkillData.Kind.POWDER_BARREL)
	feedback.emit_skill_cue(&"power_up", global_position, 1.0)


func _observe_target(delta: float) -> void:
	if is_instance_valid(target):
		_ai.reading.observe(
			delta, global_position, target.global_position, ai_close_range, ai_mid_range
		)


## Where Foxy is heading, once the boss is angry enough to aim ahead of her.
func predicted_lead(seconds: float) -> Vector3:
	return _ai.reading.lead_offset(seconds) if phase_index > 0 else Vector3.ZERO


func _find_skill_slot(kind: int) -> int:
	var phase := current_phase()
	if phase == null or kind < 0:
		return -1
	for index in phase.skills.size():
		var candidate := phase.skills[index] as BlubberbeardSkillData
		if candidate != null and candidate.kind == kind:
			return index
	return -1


func _reach_scale() -> float:
	return final_reach_scale if is_final_phase() else 1.0


func _apply_gravity_to_floor(delta: float) -> void:
	if state == State.SKYDIVE_LEAP:
		velocity.y = 0.0
		return
	if not is_on_floor():
		velocity += get_gravity() * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0


func _set_horizontal_velocity(horizontal: Vector3) -> void:
	velocity.x = horizontal.x
	velocity.z = horizontal.z


func _halt_locomotion() -> void:
	visual.moving = false
	dust.emitting = false
	_locomotion.stop()
	_set_horizontal_velocity(Vector3.ZERO)


func _find_spike_skill() -> BlubberbeardSkillData:
	var phase := current_phase()
	if phase != null:
		for candidate in phase.skills:
			var data := candidate as BlubberbeardSkillData
			if data != null and data.kind == BlubberbeardSkillData.Kind.SPIKY_INFLATION:
				return data
	var fallback := BlubberbeardSkillData.new()
	fallback.kind = BlubberbeardSkillData.Kind.SPIKY_INFLATION
	fallback.damage = 2.0 if phase_index > 0 else 1.5
	fallback.radius = spiky_close_burst_radius
	fallback.spiky_hold_duration = spiky_hold_duration
	return fallback


func _current_damage_size_scale() -> float:
	if _size_rig == null:
		return boss_size_scale
	return _size_rig.get_damage_scale(boss_size_scale, phase_index)


func _current_spike_burst_radius() -> float:
	var base := spiky_close_burst_radius
	if skill != null and skill.kind == BlubberbeardSkillData.Kind.SPIKY_INFLATION:
		base = maxf(spiky_close_burst_radius, skill.radius)
	return base * boss_size_scale


func _current_spiky_hold_duration() -> float:
	var is_spiky := skill != null and skill.kind == BlubberbeardSkillData.Kind.SPIKY_INFLATION
	return maxf(0.4, skill.spiky_hold_duration) if is_spiky else spiky_hold_duration


func _flat_distance_to_target() -> float:
	if not is_instance_valid(target):
		return 0.0
	var flat := target.global_position - global_position
	flat.y = 0.0
	return flat.length()


func _flat_direction_to(world_pos: Vector3) -> Vector3:
	var flat := world_pos - global_position
	flat.y = 0.0
	return flat.normalized() if not flat.is_zero_approx() else aim_direction


func _is_position_near_boundary(pos: Vector3, margin_meters: float) -> bool:
	var space := get_world_3d().direct_space_state if is_inside_tree() and get_world_3d() else null
	return AI_CLASS.is_position_near_boundary(space, pos, _ground_y, margin_meters, _ray_excludes())


## True when walking from here to `candidate` would leave the island or hit its boundary.
func crosses_boundary(candidate: Vector3) -> bool:
	var space := get_world_3d().direct_space_state if is_inside_tree() and get_world_3d() else null
	return AI_CLASS.spot_crosses_boundary(
		space, global_position, candidate, _ground_y, _ray_excludes()
	)


func _ray_excludes() -> Array[RID]:
	var excluded: Array[RID] = [get_rid()]
	if is_instance_valid(target) and target is CollisionObject3D:
		excluded.append((target as CollisionObject3D).get_rid())
	return excluded


func on_barrel_detonated(hazard: Node3D, radius: float) -> void:
	if is_instance_valid(hazard) and not dead:
		feedback.barrel_explosion(hazard.global_position, radius)


func _on_venom_splashed(at: Vector3, pool_radius: float) -> void:
	if not dead:
		feedback.emit_skill_cue(&"venom_splash", at, pool_radius)


## Shake and flash only when Foxy is hit; attacks also break seaweed and other props.
func _on_attack_damage_applied(_damage: DamageContext, hit_target: Node, _amount: float) -> void:
	if hit_target is Player:
		feedback.aoe_hit(hit_target)


func _on_whirlwind_hit(hit_target: Node) -> void:
	if hit_target is Player:
		feedback.emit_skill_cue(&"whirlwind_hit", global_position, 0.0, hit_target)


func _on_thunder_ring_struck(_index: int, _center: Vector3, _outer_radius: float) -> void:
	visual.pulse_thunder()


func _play_sound(pitch: float) -> void:
	if is_instance_valid(sound):
		sound.pitch_scale = pitch
		sound.play()


func _create_whirlwind_rig() -> void:
	_whirlwind_rig = WHIRLWIND_RIG.new()
	_whirlwind_rig.name = "WhirlwindRig"
	add_child(_whirlwind_rig)
	_whirlwind_rig.setup(self)
	_whirlwind_rig.whirlwind_hit.connect(_on_whirlwind_hit)


func _show_aoe_warning(at: Vector3, radius: float) -> void:
	feedback.show_slam_warning(at, _ground_y, radius)
