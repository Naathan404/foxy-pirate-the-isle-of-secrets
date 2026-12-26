class_name BlubberbeardSkydiveController
extends Node3D
## Điều khiển cú nhảy parabol hạng nặng đến thẳng vị trí Player.

const PROPS_SHEET := preload("res://assets/sprites/bosses/blubberbeard/blubberbeard_props.png")
const SKYDIVE_RETICLE_FRAME := 3
const HIGH_AIR_THRESHOLD_METERS := 2.2
const SAFE_LANDING_STEPS := 8
## A caught player gets control back before the next landing marker is locked.
const HIT_ESCAPE_SECONDS := 0.2

var target_position: Vector3 = Vector3.ZERO
var is_high_airborne: bool = false
## Share of the flight covered, from 0 at take-off to 1 at the landing.
var leap_progress: float = 0.0
var rebounding: bool = false

var _boss: BossBase
var _visual: BlubberbeardVisual
var _reticle: Sprite3D
var _shadow: MeshInstance3D
var _ground_y: float = 0.0
var _leap_elapsed: float = 0.0
var _leap_duration: float = 0.82
var _peak_height: float = 5.4
var _start_pos: Vector3 = Vector3.ZERO
var _jumps_left: int = 0
var _rebound_left: float = 0.0
var _hit_player: Player
var _escape_left: float = 0.0


func setup(owner_boss: BossBase, boss_visual: BlubberbeardVisual) -> void:
	_boss = owner_boss
	_visual = boss_visual
	_build_markers()
	hide_all()


func begin_windup(ground_y: float) -> void:
	_ground_y = ground_y
	_leap_elapsed = 0.0
	is_high_airborne = false
	_visual.airborne_height = 0.0
	_shadow.visible = true
	_reticle.visible = false
	update_shadow(0.0)


func begin_sequence(jump_count: int) -> void:
	_jumps_left = maxi(1, jump_count)
	rebounding = false
	_hit_player = null
	_escape_left = 0.0


func register_landing_hit(player: Player) -> void:
	_hit_player = player
	_escape_left = HIT_ESCAPE_SECONDS


func queue_next_leap(rebound_seconds: float) -> bool:
	_jumps_left -= 1
	if _jumps_left <= 0:
		return false
	rebounding = true
	_rebound_left = rebound_seconds
	_visual.begin_recovery(BlubberbeardSkillData.Kind.SKY_DIVE, rebound_seconds)
	return true


func tick_rebound(delta: float) -> bool:
	_rebound_left = maxf(0.0, _rebound_left - delta)
	if is_instance_valid(_hit_player) and not _hit_player.dead:
		var hit_state := _hit_player.fsm.states.get("hit") as FsmState
		if not _hit_player.is_on_floor() or _hit_player.fsm.current_state == hit_state:
			_escape_left = HIT_ESCAPE_SECONDS
			return false
		_escape_left = maxf(0.0, _escape_left - delta)
		if _escape_left > 0.0:
			return false
	if _rebound_left > 0.0:
		return false
	rebounding = false
	return true


func cancel_sequence() -> void:
	_jumps_left = 0
	rebounding = false
	_hit_player = null
	_escape_left = 0.0
	hide_all()


func begin_leap(
	target_node: Node3D,
	lead_offset: Vector3,
	max_range: float,
	peak_height: float,
	leap_duration: float,
	impact_radius: float,
	body_scale: float = 1.0
) -> Vector3:
	_hit_player = null
	_escape_left = 0.0
	_peak_height = maxf(1.5, peak_height)
	_leap_duration = maxf(0.25, leap_duration)
	_leap_elapsed = 0.0
	leap_progress = 0.0
	_start_pos = _boss.global_position
	_start_pos.y = _ground_y
	var dest := (
		target_node.global_position if is_instance_valid(target_node) else _boss.global_position
	)
	var delta_xz := dest + lead_offset - _boss.global_position
	delta_xz.y = 0.0
	if delta_xz.length() > max_range:
		delta_xz = delta_xz.normalized() * max_range
	target_position = Vector3(
		_boss.global_position.x + delta_xz.x, _ground_y, _boss.global_position.z + delta_xz.z
	)
	# Follow-up jumps must also respect the shore after Foxy moves during the combo.
	var boss := _boss as BlubberbeardBoss
	if boss != null and boss.crosses_boundary(target_position):
		target_position = _start_pos
		for index in range(SAFE_LANDING_STEPS - 1, -1, -1):
			var candidate := _start_pos + delta_xz * float(index) / float(SAFE_LANDING_STEPS)
			if not boss.crosses_boundary(candidate):
				target_position = candidate
				break
	_reticle.global_position = target_position + Vector3.UP * 0.05
	_reticle.pixel_size = (impact_radius * 2.05) / 360.0
	_reticle.visible = true
	if is_instance_valid(_shadow):
		var cyl := _shadow.mesh as CylinderMesh
		if cyl != null:
			cyl.top_radius = 1.45 * body_scale
			cyl.bottom_radius = 1.45 * body_scale
	_shadow.visible = true
	_visual.begin_active(BlubberbeardVisual.Clip.SKYDIVE_ASCEND)
	return target_position


func tick_leap(delta: float) -> bool:
	var prev_t := _leap_elapsed / _leap_duration
	_leap_elapsed = minf(_leap_elapsed + maxf(0.0, delta), _leap_duration)
	var t := _leap_elapsed / _leap_duration
	leap_progress = t
	_visual.airborne_height = 4.0 * _peak_height * t * (1.0 - t)
	is_high_airborne = _visual.airborne_height > HIGH_AIR_THRESHOLD_METERS
	_update_parabolic_pose(t)
	var step_xz := (target_position - _start_pos) * (t - prev_t)
	step_xz.y = 0.0
	var collision := _boss.move_and_collide(step_xz)
	if collision != null:
		var remain := collision.get_remainder()
		remain.y = 0.0
		_boss.move_and_collide(remain.slide(collision.get_normal()))
	update_shadow(_visual.airborne_height)
	if is_instance_valid(_reticle):
		_reticle.rotate_y(delta * 1.8)
	if t >= 1.0:
		target_position = Vector3(_boss.global_position.x, _ground_y, _boss.global_position.z)
		_visual.airborne_height = 0.0
		hide_all()
		return true
	return false


func hide_all() -> void:
	is_high_airborne = false
	if is_instance_valid(_reticle):
		_reticle.visible = false
	if is_instance_valid(_shadow):
		_shadow.visible = false


func update_shadow(height: float) -> void:
	if not is_instance_valid(_shadow) or not is_instance_valid(_boss):
		return
	_shadow.global_position = Vector3(
		_boss.global_position.x, _ground_y + 0.04, _boss.global_position.z
	)
	var s := clampf(1.25 - height * 0.08, 0.55, 1.35)
	_shadow.scale = Vector3(s, 1.0, s)


func _update_parabolic_pose(progress: float) -> void:
	if progress < 0.28:
		if _visual.clip != BlubberbeardVisual.Clip.SKYDIVE_ASCEND:
			_visual.begin_active(BlubberbeardVisual.Clip.SKYDIVE_ASCEND)
	elif progress < 0.55:
		if _visual.clip != BlubberbeardVisual.Clip.SKYDIVE_GLIDE:
			_visual.begin_active(BlubberbeardVisual.Clip.SKYDIVE_GLIDE)
	elif progress < 0.72:
		if _visual.clip != BlubberbeardVisual.Clip.SKYDIVE_LOCK:
			_visual.begin_active(BlubberbeardVisual.Clip.SKYDIVE_LOCK)
	else:
		if _visual.clip != BlubberbeardVisual.Clip.SKYDIVE_DIVE:
			_visual.begin_active(BlubberbeardVisual.Clip.SKYDIVE_DIVE)


func _build_markers() -> void:
	_shadow = MeshInstance3D.new()
	_shadow.name = "SkydiveGroundShadow"
	_shadow.top_level = true
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.45
	cyl.bottom_radius = 1.45
	cyl.height = 0.02
	_shadow.mesh = cyl
	var shadow_mat := StandardMaterial3D.new()
	shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow_mat.albedo_color = Color(0.03, 0.04, 0.07, 0.56)
	_shadow.material_override = shadow_mat
	add_child(_shadow)

	_reticle = Sprite3D.new()
	_reticle.name = "SkydiveLockReticle"
	_reticle.top_level = true
	_reticle.texture = PROPS_SHEET
	_reticle.hframes = 2
	_reticle.vframes = 2
	_reticle.frame = SKYDIVE_RETICLE_FRAME
	_reticle.rotation.x = -PI * 0.5
	_reticle.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_reticle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_reticle)
