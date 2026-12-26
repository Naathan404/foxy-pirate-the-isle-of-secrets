extends RefCounted
## Seraphina calls cursed roots out of the ground.

const LOCOMOTION := preload("res://gameplay/bosses/seraphina/seraphina_locomotion.gd")
const VFX := preload("res://gameplay/bosses/seraphina/seraphina_combat_vfx.gd")
const REAR := preload("res://gameplay/bosses/seraphina/seraphina_rear_combat.gd")
const FEEDBACK := preload("res://gameplay/bosses/seraphina/seraphina_feedback.gd")
const VINE_SCRIPT := preload("res://gameplay/bosses/seraphina/seraphina_cursed_vine.gd")

const SIGNATURE_GAP_SECONDS := 5.5
const MAX_ACTIVE_VINES := 3

const VINE_MIN_RADIUS_METERS := 6.0
const VINE_MAX_RADIUS_METERS := 9.0
const VINE_WARN_ALPHA := 0.78


static func begin_cursed_vines(boss: Variant) -> void:
	boss._set_cooldown(boss.SkillKind.CURSED_VINES, 15.0)
	boss._signature_gap_left = SIGNATURE_GAP_SECONDS
	boss._state = boss.State.VINE_SUMMON
	var windup := float(boss._skill_val(boss.SkillKind.CURSED_VINES, &"windup", 0.6))
	boss._state_duration_seconds = maxf(0.35, windup)
	boss._state_remaining_seconds = boss._state_duration_seconds
	boss.velocity = Vector3.ZERO
	_prune_vines(boss._active_vines)
	var want_count := int(boss._skill_val(boss.SkillKind.CURSED_VINES, &"count", 2))
	var slots := mini(want_count, MAX_ACTIVE_VINES - boss._active_vines.size())
	var spots := PackedVector3Array()
	if slots > 0:
		var base_ang := randf() * TAU
		var target_pos: Vector3 = boss._target_position()
		for i: int in range(slots):
			var ang := base_ang + (TAU * float(i) / float(slots))
			var dist := lerpf(
			VINE_MIN_RADIUS_METERS, VINE_MAX_RADIUS_METERS, fmod(float(i) * 0.5, 1.0)
		)
			var raw := target_pos + Vector3(cos(ang) * dist, 0.0, sin(ang) * dist)
			var safe := LOCOMOTION.filter_landing_spot(boss, raw, boss._ground_y)
			safe.y = boss._ground_y
			spots.append(safe)
	boss._vine_spawn_spots = spots
	boss._visual_bridge.play_state(
		boss.VISUAL_BRIDGE_SCRIPT.VisualState.SHED_DECOY, boss._dir_to_target()
	)
	boss._telegraph.show_spot_rings(
		spots, Color(VFX.warning(boss.phase_index), VINE_WARN_ALPHA)
	)


static func tick_vine_summon(boss: Variant, delta: float) -> void:
	boss._state_remaining_seconds -= delta
	if boss._state_remaining_seconds > 0.0:
		return
	boss._telegraph.clear_all()
	var life := float(boss._skill_val(boss.SkillKind.CURSED_VINES, &"secondary_duration", 11.0))
	var dmg := float(boss._skill_val(boss.SkillKind.CURSED_VINES, &"damage", 1.5))
	var parent: Node = boss.get_parent()
	if is_instance_valid(parent):
		for spot: Vector3 in boss._vine_spawn_spots:
			var vine := VINE_SCRIPT.new() as SeraphinaCursedVine
			vine.setup(boss, spot, life, dmg)
			vine.cleared.connect(func(v: SeraphinaCursedVine) -> void: boss._active_vines.erase(v))
			parent.add_child(vine)
			boss._active_vines.append(vine)
			FEEDBACK.play_vine_summon(boss, spot)
	boss._vine_spawn_spots = PackedVector3Array()
	var rec := float(boss._skill_val(boss.SkillKind.CURSED_VINES, &"recovery", 0.55))
	boss._enter_idle_state(true, rec)


static func cancel_active_vines(active_vines: Array) -> void:
	while not active_vines.is_empty():
		var vine: Variant = active_vines.pop_back()
		if is_instance_valid(vine) and vine.has_method("cancel"):
			vine.call("cancel")


static func _prune_vines(active_vines: Array) -> void:
	var keep := 0
	for i: int in range(active_vines.size()):
		if is_instance_valid(active_vines[i]):
			active_vines[keep] = active_vines[i]
			keep += 1
	active_vines.resize(keep)
