extends RefCounted
## Seraphina's venomous gaze. Light sweeps out of her eyes over the marked cone and catches
## Foxy when it arrives, unless Foxy has turned away.

const VFX := preload("res://gameplay/bosses/seraphina/seraphina_combat_vfx.gd")
const REAR := preload("res://gameplay/bosses/seraphina/seraphina_rear_combat.gd")
const FEEDBACK := preload("res://gameplay/bosses/seraphina/seraphina_feedback.gd")
const BEAM := preload("res://gameplay/bosses/seraphina/seraphina_gaze_beam.gd")
const MARK_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_gaze_mark.gdshader")

const SWEEP_SECONDS := 0.45
# The light reaches the far edge here, then stays for the rest of the sweep and fades.
const REACHED_SHARE := 0.72
const FACING_DOT_THRESHOLD := 0.25
const MIN_DISTANCE_METERS := 0.05
const MARK_HEIGHT_METERS := 2.9
const MARK_SIZE_METERS := Vector2(1.8, 1.2)
const MARK_RENDER_PRIORITY := 120
const MARK_BLINK_PER_SECOND := 9.0
const SNARE_SECONDS := 1.5
const SNARE_SPEED := 0.55
const DIZZY_SECONDS := 1.1
const WAVE_SECONDS := 1.4
const WAVE_STRENGTH := 0.82
const WAVE_COLOR := Color(0.95, 0.22, 0.28, 1.0)
const WAVE_GLOW := Color(1.0, 0.48, 0.52, 1.0)

var direction := Vector3.BACK
var reach_meters := 10.5
var cone_degrees := 72.0

var _origin := Vector3.ZERO
var _damage_hp := 0.5
var _has_hit := false
var _beam: BEAM
var _mark: MeshInstance3D
var _mark_open := 1.0


func begin(boss: Variant) -> void:
	boss._state = boss.State.GAZE_CHARGE
	var kind: int = boss.SkillKind.VENOMOUS_GAZE
	boss._state_duration_seconds = float(boss._skill_val(kind, &"windup", 0.95))
	boss._state_remaining_seconds = boss._state_duration_seconds
	boss._set_cooldown(kind, 11.0)
	direction = boss._dir_to_target()
	reach_meters = float(boss._skill_val(kind, &"reach_meters", 10.5))
	cone_degrees = float(boss._skill_val(kind, &"arc_degrees", 72.0))
	_damage_hp = float(boss._skill_val(kind, &"damage", 0.5))
	_origin = boss.global_position
	_has_hit = false
	boss.velocity = Vector3.ZERO
	boss._visual_bridge.play_state(boss.VISUAL_BRIDGE_SCRIPT.VisualState.GAZE_REAR, direction)
	boss._visual_bridge.set_neck_charge_progress(0.0)


func tick_charge(boss: Variant, delta: float) -> void:
	boss._state_remaining_seconds -= delta
	var progress := REAR.state_progress(boss)
	boss._visual_bridge.set_neck_charge_progress(progress)
	boss._visual_bridge.eye_charge = progress
	boss._telegraph.show_gaze_cone(
		_origin, direction, cone_degrees, reach_meters, progress, VFX.WARNING_COLOR_CRIMSON
	)
	_update_mark(boss.target as Player, delta)
	if boss._state_remaining_seconds > 0.0:
		return
	boss._telegraph.clear_all()
	boss._visual_bridge.set_neck_charge_progress(1.0)
	boss._state = boss.State.GAZE_PULSE
	boss._state_duration_seconds = SWEEP_SECONDS
	boss._state_remaining_seconds = SWEEP_SECONDS
	_beam = BEAM.new()
	boss.get_parent().add_child(_beam)
	_beam.setup(boss._visual_bridge.eye_position, _origin, direction, cone_degrees, reach_meters)
	FEEDBACK.play_gaze(boss, _origin)


func tick_sweep(boss: Variant, delta: float) -> void:
	boss._state_remaining_seconds -= delta
	var progress := REAR.state_progress(boss)
	var front := clampf(progress / REACHED_SHARE, 0.0, 1.0)
	_beam.set_front(front)
	_beam.set_fade(smoothstep(REACHED_SHARE, 1.0, progress))
	var player := boss.target as Player
	_update_mark(player, delta)
	if not _has_hit and catches(player, front * reach_meters):
		_has_hit = true
		_hit(boss, player)
	if boss._state_remaining_seconds > 0.0:
		return
	cancel(boss)
	REAR.begin_lower(
		boss, float(boss._skill_val(boss.SkillKind.VENOMOUS_GAZE, &"recovery", 1.15))
	)


func cancel(boss: Variant) -> void:
	if is_instance_valid(_beam):
		_beam.queue_free()
	_beam = null
	if is_instance_valid(_mark):
		_mark.queue_free()
	_mark = null
	if is_instance_valid(boss._visual_bridge):
		boss._visual_bridge.eye_charge = 0.0


func catches(player: Player, lit_meters: float) -> bool:
	return covers(player, lit_meters) and is_watching(player)


func covers(player: Player, lit_meters: float) -> bool:
	if not is_instance_valid(player) or player.dead:
		return false
	var offset := _offset_to(player)
	var distance := offset.length()
	return (
		distance >= MIN_DISTANCE_METERS and distance <= lit_meters
		and offset.normalized().dot(direction) >= cos(deg_to_rad(cone_degrees * 0.5))
	)


func is_watching(player: Player) -> bool:
	var facing := Vector3(player.last_facing_direction.x, 0.0, player.last_facing_direction.z)
	return facing.normalized().dot(-_offset_to(player).normalized()) >= FACING_DOT_THRESHOLD


func _offset_to(player: Player) -> Vector3:
	var offset := player.global_position - _origin
	return Vector3(offset.x, 0.0, offset.z)


func _update_mark(player: Player, delta: float) -> void:
	if not covers(player, reach_meters) or _has_hit:
		if is_instance_valid(_mark):
			_mark.visible = false
		return
	if not is_instance_valid(_mark):
		_mark = _build_mark()
		player.get_parent().add_child(_mark)
	_mark.visible = true
	_mark.global_position = player.global_position + Vector3.UP * MARK_HEIGHT_METERS
	var goal := 1.0 if is_watching(player) else 0.0
	_mark_open = move_toward(_mark_open, goal, delta * MARK_BLINK_PER_SECOND)
	var material := _mark.material_override as ShaderMaterial
	material.set_shader_parameter(&"open", _mark_open)


func _build_mark() -> MeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = MARK_SHADER
	material.render_priority = MARK_RENDER_PRIORITY
	var quad := QuadMesh.new()
	quad.size = MARK_SIZE_METERS
	var mark := MeshInstance3D.new()
	mark.name = "SeraphinaGazeMark"
	mark.mesh = quad
	mark.material_override = material
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mark


func _hit(boss: Variant, player: Player) -> void:
	player.apply_snare(SNARE_SECONDS, SNARE_SPEED)
	player.apply_dizzy(DIZZY_SECONDS)
	player.apply_dizzy_wave(WAVE_SECONDS, WAVE_STRENGTH, WAVE_COLOR, WAVE_GLOW)
	var damage := DamageContext.new()
	damage.source = boss
	damage.source_team = CombatTeams.ENEMY
	damage.base_amount_hp = _damage_hp
	damage.amount_hp = _damage_hp
	damage.tag = &"seraphina_gaze"
	damage.origin = _origin
	var hurt := player.get_node_or_null("HurtBox") as HurtBox
	if hurt != null:
		hurt.take_damage(damage)
	else:
		player.receive_damage(damage)
