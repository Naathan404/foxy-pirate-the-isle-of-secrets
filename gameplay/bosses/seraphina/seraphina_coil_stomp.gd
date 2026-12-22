extends RefCounted
## Seraphina winds into a coil, heaves it off the ground and stomps it down several times.
## Every stomp crushes the ground below the coil and sends a wave out from its edge. The waves
## strike a near and a far ring in turn, so Foxy steps from one ring into the other.

const LEAP := preload("res://gameplay/bosses/seraphina/seraphina_leap.gd")
const REAR := preload("res://gameplay/bosses/seraphina/seraphina_rear_combat.gd")
const SPRING := preload("res://gameplay/bosses/seraphina/seraphina_spring_coil.gd")
const VFX := preload("res://gameplay/bosses/seraphina/seraphina_combat_vfx.gd")
const IMPACT := preload("res://gameplay/bosses/seraphina/seraphina_impact_vfx.gd")
const FEEDBACK := preload("res://gameplay/bosses/seraphina/seraphina_feedback.gd")
const AI := preload("res://gameplay/bosses/seraphina/seraphina_ai.gd")

const COOLDOWN_SECONDS := 14.0
const DEFAULT_STOMP_SECONDS := 0.95
# Wide enough to stand in safely between the coil and the far ring.
const RING_WIDTH_METERS := 2.8
const NEAR_WAVE_SECONDS := 0.32
const FAR_WAVE_SECONDS := 0.50
const CRUSH_KNOCKBACK := 1.2
const IMPACT_FRACTION := 0.4

var _center := Vector3.ZERO
var _edge := 5.0
var _done := 0
var _total := 3
var _struck := false


static func ring_of(stomp: int, edge: float) -> Vector2:
	## Where the wave of this stomp hurts: from and to, seen from the middle of the coil.
	var from := edge + (0.0 if stomp % 2 == 0 else RING_WIDTH_METERS)
	return Vector2(from, from + RING_WIDTH_METERS)


func begin(boss: Variant) -> void:
	boss._set_cooldown(boss.SkillKind.COIL_STOMP, COOLDOWN_SECONDS)
	boss._signature_gap_left = AI.SIGNATURE_GAP_SECONDS
	_total = int(boss._skill_val(boss.SkillKind.COIL_STOMP, &"count", 3))
	_done = 0
	boss._leap_coil_speed_scale = 1.0
	boss._state = boss.State.STOMP_COIL
	LEAP.begin_winding(boss)
	FEEDBACK.play_coil_wind(boss, boss.global_position)


func tick(boss: Variant, delta: float) -> void:
	if boss._state == boss.State.STOMP_COIL:
		if LEAP.tick_winding(boss, delta):
			_rise(boss)
		return
	boss._state_remaining_seconds -= delta
	var progress := REAR.state_progress(boss)
	boss._visual_bridge.set_neck_charge_progress(progress)
	if not _struck:
		var charge := progress / SPRING.STOMP_CONTACT
		if charge < 1.0:
			_show_warning(boss, charge)
			return
		_strike(boss)
	if boss._state_remaining_seconds > 0.0:
		return
	boss._end_hitbox()
	if _done < _total:
		_rise(boss)
		return
	boss._move_heading = boss._visual_bridge.coil_exit_heading()
	boss._enter_idle_state(
		true, float(boss._skill_val(boss.SkillKind.COIL_STOMP, &"recovery", 0.8))
	)


func _rise(boss: Variant) -> void:
	_struck = false
	boss.velocity = Vector3.ZERO
	boss._state = boss.State.STOMP_SLAM
	boss._state_duration_seconds = float(
		boss._skill_val(boss.SkillKind.COIL_STOMP, &"secondary_duration", DEFAULT_STOMP_SECONDS)
	)
	boss._state_remaining_seconds = boss._state_duration_seconds
	var circle: Array[Vector3] = boss._visual_bridge.body_attack_cmd(&"coil_circle")
	_center = boss.global_position + circle[0]
	_center.y = boss._ground_y
	_edge = circle[0].distance_to(circle[1])
	boss._visual_bridge.play_state(
		boss.VISUAL_BRIDGE_SCRIPT.VisualState.COIL_STOMP, boss._dir_to_target()
	)
	boss._visual_bridge.set_neck_charge_progress(0.0)


func _show_warning(boss: Variant, charge: float) -> void:
	var ring := ring_of(_done, _edge)
	var color := VFX.warning(boss.phase_index)
	# The ground below the coil is hit every time. In the near case both make one disc.
	var disc := ring.y if is_equal_approx(ring.x, _edge) else _edge
	boss._telegraph.show_concentric_ring(_center, disc * 0.5, disc, charge, color)
	if ring.x > _edge:
		boss._telegraph.show_concentric_ring(
			_center, (ring.x + ring.y) * 0.5, RING_WIDTH_METERS, charge, color, false
		)


func _strike(boss: Variant) -> void:
	_struck = true
	boss._telegraph.clear_all()
	var ring := ring_of(_done, _edge)
	var damage := float(boss._skill_val(boss.SkillKind.COIL_STOMP, &"damage", 1.0))
	boss._activate_hitbox(
		damage, DamageContext.POISON_CONTACT_TAG, _edge, _center - boss.global_position,
		CRUSH_KNOCKBACK, true
	)
	var wave := VFX.spawn_shockwave(
		boss.get_parent(), boss, _center, _edge, ring.y,
		NEAR_WAVE_SECONDS if is_equal_approx(ring.x, _edge) else FAR_WAVE_SECONDS,
		damage, boss._active_waves
	)
	wave.harmless_radius = ring.x
	IMPACT.body_slam(boss.get_parent(), _center, _edge, VFX.warning(boss.phase_index), true)
	boss._visual_bridge.body_attack_cmd(&"impact", [IMPACT_FRACTION])
	FEEDBACK.play_coil_stomp(boss, _center)
	_done += 1
	if _done >= _total:
		# The coil comes to rest the way it does after a leap.
		boss._visual_bridge.play_state(
			boss.VISUAL_BRIDGE_SCRIPT.VisualState.SPRING_LAND, boss._dir_to_target()
		)
		boss._state_remaining_seconds = LEAP.LAND_SECONDS
