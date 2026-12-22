extends SceneTree
## Quick checks of how Seraphina decides, answers pressure and lays out her hazards.

const BOSS_SCENE := preload("res://gameplay/bosses/seraphina/seraphina.tscn")
const LOCOMOTION := preload("res://gameplay/bosses/seraphina/seraphina_locomotion.gd")
const PRESSURE := preload("res://gameplay/bosses/seraphina/seraphina_pressure.gd")
const AI_SCRIPT := preload("res://gameplay/bosses/seraphina/seraphina_ai.gd")
const PHASE_SKIN := preload("res://gameplay/bosses/seraphina/seraphina_phase_skin.gd")
const WAIST := preload("res://gameplay/bosses/seraphina/seraphina_waist.gd")
const FOXY_SCENE := preload("res://gameplay/player/foxy.tscn")
const CURSED_VINE_SCRIPT := preload("res://gameplay/bosses/seraphina/seraphina_cursed_vine.gd")
const MIST_DIRECTOR_SCRIPT := preload("res://gameplay/bosses/seraphina/seraphina_mist_director.gd")
const BOSS_DATA := preload("res://data/bosses/seraphina_data.tres")
const STEP := 1.0 / 60.0
const START := Vector3(5.0, 0.3, -5.0)
# Two pools side by side, less the overlap that still looks like two.
const MIN_VENOM_GAP_SHARE := 1.95
const FOXY_HP := 8.0
const MIN_HITS_TO_FALL := 4
const RING_SECTORS := 36
const MIN_CLOSED_SECTORS := 32
const MAX_FRAMES := 1200
const RING_TOLERANCE_METERS := 0.35
const FOXY_SPEED_METERS := 10.0
const MAX_LEAP_ATTEMPTS := 8
const MAX_UNCOIL_SECONDS := 2.0

var _failures := PackedStringArray()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(42)
	var parts := {
		"1": [
			_check_pressure_module,
			_check_ai_reads_the_situation,
			_check_ai_signature_guards,
			_check_damage,
			_check_venom_spreads,
			_check_cursed_vine,
			_check_mist_director,
			_check_ring_surrounds_foxy,
			_check_strikes_when_foxy_slips_out,
			_check_coil_stomp,
			_check_skin_changes,
			_check_spit_avoids_body,
			_check_blockers_push_sideways,
		],
		"2": [
			_check_venom_skin,
			_check_leap_stops_beside_foxy,
			_check_leap_warning_covers_coil,
			_check_second_landing_has_effects,
			_check_uncoils_quickly,
			_check_gaze,
		],
	}
	# Without an argument every part runs.
	var chosen := OS.get_cmdline_user_args()
	for part: String in parts:
		if chosen.is_empty() or part in chosen:
			for check: Callable in parts[part]:
				check.call()
	await process_frame
	if _failures.is_empty():
		print("PASS: Seraphina tactics")
	for message: String in _failures:
		push_error(message)
	quit(0 if _failures.is_empty() else 1)


func _check_damage() -> void:
	for phase: BossPhaseData in (BOSS_DATA as BossData).phases:
		for skill: BossSkillData in phase.skills:
			var label := str(SeraphinaBoss.SkillKind.find_key(skill.kind))
			_check(ceilf(FOXY_HP / skill.damage) >= float(MIN_HITS_TO_FALL), label + " hits too hard")


func _check_ring_surrounds_foxy() -> void:
	var boss := _fighting_boss(Vector3(2.0, START.y, 2.0), 1)
	boss.trigger_skill_for_test(SeraphinaBoss.SkillKind.CLINGING_RING)
	var tail := boss.get_visual_bridge().get_node(^"TailChain") as SeraphinaTailChain
	var closed := {}
	for _frame: int in range(MAX_FRAMES):
		if boss.get_current_state_name() != "RING_ENCIRCLE":
			break
		closed.clear()
		boss._on_fight_tick(STEP)
		for point: Vector3 in tail.get_segment_world_positions():
			var from_center := point - boss._ring_center
			var angle := atan2(from_center.z, from_center.x) + PI
			closed[int(angle / TAU * RING_SECTORS) % RING_SECTORS] = true
	_check(closed.size() >= MIN_CLOSED_SECTORS, "the body must close around Foxy")
	for point: Vector3 in tail.get_segment_world_positions():
		_check(LOCOMOTION.planar_distance(point, boss._ring_center)
				> SeraphinaBoss.RING_THORN_RADIUS_METERS,
			"the body must stay outside of the thorns")
	boss.get_parent().free()


func _check_leap_stops_beside_foxy() -> void:
	var boss := _fighting_boss(Vector3(1.0, START.y, -3.0), 2)
	boss.trigger_skill_for_test(SeraphinaBoss.SkillKind.SPRING_LEAP)
	var visited := PackedStringArray()
	for _frame: int in range(MAX_FRAMES):
		boss._on_fight_tick(STEP)
		visited.append(boss.get_current_state_name())
		if visited[-1] == "VULNERABLE":
			break
	_check("LEAP_LAND_SLAM" in visited, "the leap must land")
	_check("LEAP_REBOUND" not in visited, "a leap must not follow while Foxy is close")
	boss.get_parent().free()


func _check_leap_warning_covers_coil() -> void:
	var boss := _fighting_boss(Vector3(1.0, START.y, 8.0), 0)
	var tail := boss.get_visual_bridge().get_node(^"TailChain") as SeraphinaTailChain
	boss.trigger_skill_for_test(SeraphinaBoss.SkillKind.SPRING_LEAP)
	for _frame: int in range(MAX_FRAMES):
		boss._on_fight_tick(STEP)
		if boss.get_current_state_name() == "LEAP_LAND_SLAM":
			break
	var reach := 0.0
	var body := tail.get_segment_world_positions()
	for i: int in range(body.size()):
		reach = maxf(reach, LOCOMOTION.planar_distance(body[i], boss._leap_ring_center)
			+ tail.body_radii[i])
	_check(absf(reach - boss._leap_radius) <= RING_TOLERANCE_METERS,
		"the landing ring is %.2f m but the coil covers %.2f m" % [boss._leap_radius, reach])
	var shape := boss._attack_shape.shape as CylinderShape3D
	_check(shape != null and is_equal_approx(shape.radius, boss._leap_radius),
		"the landing must hurt exactly inside of its ring")
	boss.get_parent().free()


func _check_strikes_when_foxy_slips_out() -> void:
	for phase: int in range(3):
		var boss := _fighting_boss(Vector3(1.0, START.y, 1.0), phase)
		boss._constrict.begin_wrap(boss)
		var answer := ""
		for _frame: int in range(MAX_FRAMES):
			boss.target.global_position = boss.target.global_position.move_toward(
				Vector3(-11.0, START.y, 9.0), FOXY_SPEED_METERS * STEP
			)
			boss._on_fight_tick(STEP)
			answer = boss.get_current_state_name()
			if answer not in ["CONSTRICT_WRAP", "CONSTRICT_RELEASE"]:
				break
		_check(answer in ["TAIL_WHIP_CHARGE", "COBRA_CHARGE", "LUNGE_COIL_TELEGRAPH"],
			"P%d must strike a Foxy that slipped out, not %s" % [phase + 1, answer])
		boss.get_parent().free()


func _fighting_boss(foxy: Vector3, phase: int) -> SeraphinaBoss:
	var arena := Node3D.new()
	root.add_child(arena)
	var player := Node3D.new()
	arena.add_child(player)
	player.position = foxy
	var boss := BOSS_SCENE.instantiate() as SeraphinaBoss
	boss.position = START
	arena.add_child(boss)
	boss.start_fight(player)
	boss.set_physics_process(false)
	boss.phase_index = phase
	for _frame: int in range(MAX_FRAMES):
		boss._state_remaining_seconds = 1.0
		boss._on_fight_tick(STEP)
		if not boss.get_visual_bridge().body_tied_up:
			break
	return boss


func _check_pressure_module() -> void:
	var pressure := PRESSURE.new()
	pressure.observe(STEP, Vector3.ZERO, Vector3(0.0, 0.0, 5.0), true, 1.0)
	pressure.observe(STEP, Vector3.ZERO, Vector3(0.5, 0.0, 5.0), true, 1.0)
	_check(pressure.lead_offset(0.5, 4.0).x > 0.5, "pressure should track positive x velocity")
	for _i: int in range(4):
		pressure.record_player_hit(3.0, 2.0, 175.0)
	_check(pressure.consume_counter_response(0, 3.0, 175.0, {}, false) == &"tail_whip",
		"4 melee hits in P1 must deterministically trigger tail_whip")
	_check(pressure.consume_counter_response(0, 3.0, 175.0, {}, false) == &"",
		"counter cooldown must prevent instant repeat")
	var ranged := PRESSURE.new()
	for _i: int in range(3):
		ranged.record_player_hit(9.5, 2.0, 175.0)
	_check(ranged.has_ranged_pressure(), "3 ranged hits must raise ranged pressure")
	_check(ranged.consume_counter_response(0, 9.5, 175.0, {}, false) == &"serpent_lunge",
		"3 ranged hits in P1 must trigger serpent_lunge")
	_check(ranged.consume_counter_response(2, 9.5, 175.0, {}, false) == &"",
		"ranged counter must respect cooldown")


func _check_venom_skin() -> void:
	for phase: int in [1, 2]:
		var boss := _fighting_boss(Vector3(2.0, START.y, 2.0), phase)
		var foxy := FOXY_SCENE.instantiate() as Player
		boss.get_parent().add_child(foxy)
		foxy.set_physics_process(false)
		boss.trigger_skill_for_test(SeraphinaBoss.SkillKind.SHED_DECOY)
		while boss._active_skins.is_empty():
			boss._on_fight_tick(STEP)
		var sacs := boss._active_skins[0].get_sacs()
		_check(sacs.size() >= 2, "P%d grew only %d sacs" % [phase + 1, sacs.size()])
		var hit := DamageContext.new()
		hit.source_team = CombatTeams.PLAYER
		hit.amount_hp = 1.0
		foxy.global_position = sacs[-1].global_position
		var full: float = foxy.hp.get_current_hp()
		var pools := boss._active_pools.size()
		sacs[-1].receive_damage(hit)
		_check(is_equal_approx(foxy.hp.get_current_hp(), full) and boss._active_pools.size() == pools,
			"a sac popped early must be harmless")
		foxy.global_position = sacs[0].global_position
		while sacs[0].charge < 1.0:
			sacs[0]._physics_process(STEP)
		_check(foxy.hp.get_current_hp() < full, "a ripe sac must hurt Foxy")
		_check(boss._active_pools.size() == pools + 1, "a ripe sac must leave a pool")
		boss.get_parent().free()


func _check_second_landing_has_effects() -> void:
	var seen := {}
	for attempt: int in range(MAX_LEAP_ATTEMPTS):
		if seen.size() == 2:
			break
		var boss := _fighting_boss(Vector3(-9.0, START.y, 5.0), 1 + attempt % 2)
		boss.trigger_skill_for_test(SeraphinaBoss.SkillKind.SPRING_LEAP)
		var landings := 0
		var last := ""
		for _frame: int in range(MAX_FRAMES):
			var waves := boss._active_waves.size()
			boss._on_fight_tick(STEP)
			var state := boss.get_current_state_name()
			if state == "LEAP_LAND_SLAM" and state != last:
				landings += 1
				_check(boss._active_waves.size() > waves, "landing %d has no wave" % landings)
				boss.target.position.x = -signf(boss.position.x) * 9.0
			last = state
			if state in ["VULNERABLE", "RECOVERY", "PATROL"]:
				break
		seen[landings] = true
		boss.get_parent().free()
	_check(seen.keys().all(func(count: int) -> bool: return count in [1, 2]),
		"she must leap once or twice, not %s" % [seen.keys()])
	_check(seen.size() == 2, "the number of leaps must vary")


func _check_coil_stomp() -> void:
	for phase: int in [1, 2]:
		var boss := _fighting_boss(Vector3(2.0, START.y, 2.0), phase)
		boss.trigger_skill_for_test(SeraphinaBoss.SkillKind.COIL_STOMP)
		var stomps := 0
		var highest := 0.0
		for _frame: int in range(MAX_FRAMES):
			var struck := boss._coil_stomp._done
			boss._on_fight_tick(STEP)
			var body := boss.get_visual_bridge().body_skin[0] as PackedVector3Array
			if boss.get_current_state_name() == "STOMP_SLAM":
				highest = maxf(highest, body[90].y - boss.position.y)
			if boss._coil_stomp._done > struck:
				var wave := boss._active_waves[-1]
				var edge := boss._coil_stomp._edge
				_check(is_equal_approx(wave._start_radius, edge), "the wave must leave the coil's edge")
				var ring := boss._coil_stomp.ring_of(stomps, edge)
				_check(is_equal_approx(wave.harmless_radius, ring.x)
						and is_equal_approx(wave._end_radius, ring.y),
					"the wave must hurt where the warning was")
				stomps += 1
			if boss.get_current_state_name() == "RECOVERY":
				break
		_check(stomps == phase + 2, "P%d stomped %d times" % [phase + 1, stomps])
		_check(highest > 2.0, "the whole coil must leave the ground")
		boss.get_parent().free()


func _check_gaze() -> void:
	var foxy := FOXY_SCENE.instantiate() as Player
	root.add_child(foxy)
	foxy.set_physics_process(false)
	var gaze := SeraphinaBoss.GAZE.new()
	var far := gaze.reach_meters
	foxy.global_position = gaze.direction * 5.0
	foxy.last_facing_direction = -gaze.direction
	_check(gaze.catches(foxy, far), "a Foxy looking into her eyes must be hit")
	_check(not gaze.catches(foxy, 3.0), "the light must reach Foxy first")
	foxy.last_facing_direction = gaze.direction
	_check(not gaze.catches(foxy, far), "turning away must save Foxy")
	foxy.global_position = -gaze.direction * 5.0
	foxy.last_facing_direction = gaze.direction
	_check(not gaze.catches(foxy, far), "the gaze must not reach behind her")
	foxy.free()


func _check_spit_avoids_body() -> void:
	var boss := _fighting_boss(Vector3(1.0, START.y, 8.0), 1)
	var skin := boss.get_visual_bridge().body_skin
	for i: int in range(24):
		boss.target.position = Vector3(12.0, START.y, 0.0).rotated(Vector3.UP, TAU * i / 24.0)
		boss._spawn_venom_fan(3, SeraphinaBoss.VENOM_FAN_SPAN_P2_DEG)
		for shot: VenomPoolProjectile in boss._active_projectiles.duplicate():
			for joint: int in range((skin[0] as PackedVector3Array).size()):
				_check(LOCOMOTION.planar_distance(shot.get_landing_position(), skin[0][joint])
						> skin[1][joint], "she must not spit on her own body")
			shot.free()
		boss._active_projectiles.clear()
	boss.get_parent().free()


func _check_blockers_push_sideways() -> void:
	var boss := _fighting_boss(Vector3(1.0, START.y, 8.0), 1)
	var tail := boss.get_visual_bridge().get_node(^"TailChain") as SeraphinaTailChain
	for body: AnimatableBody3D in tail._collider_bodies:
		_check(body.global_basis.y.is_equal_approx(Vector3.UP),
			"a leaning blocker would press Foxy into the ground")
	boss.get_parent().free()


func _check_uncoils_quickly() -> void:
	var boss := _fighting_boss(Vector3(1.0, START.y, 8.0), 0)
	boss.trigger_skill_for_test(SeraphinaBoss.SkillKind.SPRING_LEAP)
	var seconds := 0.0
	for _frame: int in range(MAX_FRAMES):
		boss._on_fight_tick(STEP)
		if boss.get_current_state_name() in ["RECOVERY", "PATROL"]:
			if not boss.get_visual_bridge().body_tied_up:
				break
			seconds += STEP
	_check(seconds > 0.0 and seconds <= MAX_UNCOIL_SECONDS, "she took %.1f s to uncoil" % seconds)
	boss.get_parent().free()


func _check_skin_changes() -> void:
	var skin := PHASE_SKIN.new()
	var body := ShaderMaterial.new()
	body.next_pass = ShaderMaterial.new()
	skin.bind(body)
	for phase: int in [1, 2]:
		# The next phase may start before the last change is over.
		skin.wear(phase, true)
		skin.advance(STEP)
		_check(skin.is_changing(), "the colors must change over gradually")
	for _frame: int in range(120):
		skin.advance(STEP)
	_check(not skin.is_changing() and skin.phase == 2, "the last skin must win")
	_check(body.get_shader_parameter(&"body_color") == PHASE_SKIN.skin(2)["body_color"],
		"phase three must show its own scales")
	var boss := _fighting_boss(Vector3(2.0, START.y, 2.0), 0)
	var joints := boss.get_visual_bridge().body_skin[0] as PackedVector3Array
	var waist := WAIST.rings(joints)
	_check(waist[-1].distance_to(joints[0]) <= SeraphinaTailChain.SEGMENT_SPACING_METERS,
		"the waist must join the body without a gap")
	boss.get_parent().free()


func _check_cursed_vine() -> void:
	var vine := CURSED_VINE_SCRIPT.new()
	vine.setup(null, Vector3.ZERO, 10.0, 1.5)
	root.add_child(vine)
	var cleared_flag := [false]
	vine.cleared.connect(func(_v: Node) -> void: cleared_flag[0] = true)
	var dmg := DamageContext.new()
	dmg.source_team = CombatTeams.PLAYER
	dmg.amount_hp = 5.0
	_check(vine.get_hits_remaining() == 2, "cursed vine must start with 2 hits remaining")
	vine.receive_damage(dmg)
	_check(vine.get_hits_remaining() == 1, "first player hit must leave 1 hit remaining")
	vine.receive_damage(dmg)
	_check(vine.get_hits_remaining() == 0 and cleared_flag[0], "second hit must clear cursed vine")
	vine.free()


func _check_mist_director() -> void:
	var director := MIST_DIRECTOR_SCRIPT.new()
	root.add_child(director)
	director.apply_phase_for_test(1)
	var p2_state: Dictionary = director.get_debug_state()
	_check(int(p2_state["phase"]) == 1 and bool(p2_state["banner_p2_shown"]),
		"mist director must enter phase 2 and mark banner shown")
	director.apply_phase_for_test(2)
	_check(int(director.get_debug_state()["phase"]) == 2, "mist director must enter phase 3")
	director.finish_for_test()
	var end_state: Dictionary = director.get_debug_state()
	_check(not bool(end_state["fighting"]) and int(end_state["phase"]) == 0,
		"mist director must reset on fight finish")
	director.free()


func _check_ai_reads_the_situation() -> void:
	const KIND := SeraphinaBoss.SkillKind
	for phase: int in range(3):
		var near := _situation(phase, 3.0)
		_check(is_zero_approx(AI_SCRIPT.skill_score(KIND.SPRING_LEAP, near)),
			"a leap makes no sense while Foxy is close")
		var far := _situation(phase, 12.0)
		_check(is_zero_approx(AI_SCRIPT.skill_score(KIND.COBRA_SLAM, far)),
			"a slam cannot reach a distant Foxy")
		_check(AI_SCRIPT.choose_skill(far, {}) >= 0, "she must have an answer from afar")
		_check(is_zero_approx(AI_SCRIPT.skill_score(KIND.TAIL_WHIP, near)),
			"a tail out of reach must not whip")
	var clear := _situation(1, 7.0)
	var venom := _situation(1, 7.0)
	venom.target_in_venom = true
	_check(AI_SCRIPT.skill_score(KIND.VENOM_SPIT, venom)
			< AI_SCRIPT.skill_score(KIND.VENOM_SPIT, clear) * 0.5,
		"venom on a Foxy already standing in venom is wasted")
	var cornered := _situation(1, 5.0)
	cornered.room_for_ring = false
	_check(is_zero_approx(AI_SCRIPT.skill_score(KIND.CLINGING_RING, cornered)),
		"the ring needs room around Foxy")
	var crowded := _situation(1, 5.0)
	crowded.crowded = true
	_check(AI_SCRIPT.skill_score(KIND.CLINGING_RING, crowded)
			> AI_SCRIPT.skill_score(KIND.CLINGING_RING, _situation(1, 5.0)),
		"a crowded head should surround Foxy")
	var pressure := PRESSURE.new()
	for _i: int in range(PRESSURE.MELEE_HIT_THRESHOLD):
		pressure.record_player_hit(3.0, 2.0, 175.0)
	_check(pressure.consume_counter_response(0, 3.0, 175.0, {}, false, true) == &"encircle",
		"repeated melee hits must make her close in around Foxy")


func _check_ai_signature_guards() -> void:
	var guarded := _situation(1, 7.0)
	guarded.signature_gap_left = AI_SCRIPT.SIGNATURE_GAP_SECONDS
	var sig_pick := AI_SCRIPT.choose_skill(guarded, {})
	_check(sig_pick not in AI_SCRIPT.SIGNATURE_KINDS,
		"AI must respect SIGNATURE_GAP_SECONDS between signature skills")
	var vine_cds := {
		SeraphinaBoss.SkillKind.COBRA_SLAM: 9.0,
		SeraphinaBoss.SkillKind.TAIL_WHIP: 9.0,
		SeraphinaBoss.SkillKind.VENOM_SPIT: 9.0,
		SeraphinaBoss.SkillKind.SPRING_LEAP: 9.0,
		SeraphinaBoss.SkillKind.CLINGING_RING: 9.0,
		SeraphinaBoss.SkillKind.SHED_DECOY: 9.0,
		SeraphinaBoss.SkillKind.SERPENT_LUNGE: 9.0,
		SeraphinaBoss.SkillKind.MIST_AMBUSH: 9.0,
		SeraphinaBoss.SkillKind.COIL_STOMP: 9.0,
	}
	var capped := _situation(1, 7.0)
	capped.vine_count = AI_SCRIPT.MAX_ACTIVE_VINES
	var capped_pick := AI_SCRIPT.choose_skill(capped, vine_cds)
	_check(capped_pick != SeraphinaBoss.SkillKind.CURSED_VINES,
		"AI must not summon cursed vines past MAX_ACTIVE_VINES")


func _situation(phase: int, distance: float) -> SeraphinaAI.Situation:
	var situation := SeraphinaAI.Situation.new()
	situation.phase_index = phase
	situation.distance_meters = distance
	return situation


func _check_venom_spreads() -> void:
	var owner := Node3D.new()
	root.add_child(owner)
	var shots: Array[VenomPoolProjectile] = []
	var pools: Array[VenomAcidPool] = []
	var target := Node3D.new()
	owner.add_child(target)
	target.position = Vector3(0.0, START.y, 6.0)
	var mouth := Vector3(0.0, START.y + 2.0, 0.0)
	for i: int in range(3):
		SeraphinaCombatVfx.spawn_venom_shot_for_boss(owner, target, mouth, START.y, shots, pools, 3, i)
	_check(shots.size() == 3, "a burst must fire every shot")
	for shot: VenomPoolProjectile in shots:
		var mark := shot.get_node_or_null(^"VenomLandingMark") as MeshInstance3D
		_check(mark != null and SeraphinaLocomotion.planar_distance(
			mark.global_position, shot.get_landing_position()) < 0.01,
			"every shot must mark the ground where it lands")
	var pool_radius := float(SeraphinaCombatVfx.DEFAULT_VENOM_POOL_CFG["pool_radius"])
	for i: int in range(shots.size()):
		for j: int in range(i):
			var gap := shots[i].get_landing_position().distance_to(shots[j].get_landing_position())
			_check(gap >= pool_radius * MIN_VENOM_GAP_SHARE, "venom landed on venom (%.1f m apart)" % gap)
	for shot: VenomPoolProjectile in shots.duplicate():
		shot.free()
	owner.free()


func _check(condition: bool, message: String) -> void:
	if not condition and message not in _failures:
		_failures.append(message)
