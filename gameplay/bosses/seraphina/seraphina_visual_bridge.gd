@tool
class_name SeraphinaVisualBridge
extends Node3D
## Manages Seraphina's neck-synced upper sprite, tail chain, and editor alignment preview.

enum VisualState {
	COILED_IDLE,
	PATROL_SLITHER,
	COBRA_CHARGE,
	COBRA_SLAM,
	SPRING_COIL,
	SPRING_AIRBORNE,
	SPRING_LAND,
	VENOM_REAR,
	VENOM_SPIT,
	WHIP_WINDUP,
	WHIP_SWEEP,
	RING_ENCIRCLE,
	SHED_DECOY,
	GAZE_REAR,
	STAGGER,
	DEATH,
}

const TAIL_CHAIN_SCRIPT := preload("res://gameplay/bosses/seraphina/seraphina_tail_chain.gd")
const VEIN_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_venom_veins.gdshader")
const SPARK_TEXTURE := preload("res://assets/sprites/enemies/firefly/firefly_spark_mote.png")
const SPRITE_SLITHER := "res://assets/sprites/bosses/seraphina_v2/upper_slither.png"
const SPRITE_LUNGE := "res://assets/sprites/bosses/seraphina_v2/upper_lunge.png"
const SPRITE_WHIP := "res://assets/sprites/bosses/seraphina_v2/upper_whip.png"
const SPRITE_SPIT := "res://assets/sprites/bosses/seraphina_v2/upper_spit.png"
const SPRITE_STAGGER := "res://assets/sprites/bosses/seraphina_v2/upper_stagger.png"

const UPPER_PIXEL_SIZE := 0.0108
const UPPER_NECK_ATTACH_Y := 1.45
const UPPER_RENDER_PRIORITY := 6
const COILED_THRONE_EXTRA_Y_METERS := 0.55
const UPPER_BOB_AMP_METERS := 0.10
const HIT_FLASH_DECAY := 5.5
const MOUTH_LOCAL_OFFSET := Vector3(0.0, 2.55, 0.35)
const MOTE_QUAD_SIZE := Vector2(0.16, 0.16)
const MOTE_COUNT := 18
const MOTE_LIFETIME_SECONDS := 2.4
const TAIL_TRAVEL_NEAR_INDEX := 36
const TAIL_TRAVEL_FAR_INDEX := 52

@export_group("Torso Alignment")
@export_range(0.004, 0.025, 0.0002) var upper_pixel_size: float = UPPER_PIXEL_SIZE:
	set(value):
		upper_pixel_size = value
		if is_instance_valid(_upper_sprite):
			_upper_sprite.pixel_size = value
		_animate_upper_pose()
@export var upper_neck_offset: Vector3 = Vector3(0.0, UPPER_NECK_ATTACH_Y, 0.0):
	set(value):
		upper_neck_offset = value
		_animate_upper_pose()
@export_range(-2.0, 2.0, 0.05) var upper_camera_drape: float = 0.35:
	set(value):
		upper_camera_drape = value
		_animate_upper_pose()
@export_range(-2.0, 2.0, 0.05) var coiled_extra_y: float = 0.0:
	set(value):
		coiled_extra_y = value
		_animate_upper_pose()

@export_group("Editor Preview")
@export var editor_preview_enabled: bool = true:
	set(value):
		editor_preview_enabled = value
		_sync_editor_preview(true)
@export var editor_preview_pose: VisualState = VisualState.COILED_IDLE:
	set(value):
		editor_preview_pose = value
		_sync_editor_preview(true)
@export_range(0.0, 1.0, 0.02) var editor_preview_progress: float = 1.0:
	set(value):
		editor_preview_progress = value
		_sync_editor_preview(true)
@export_range(0, 2, 1) var editor_preview_phase: int = 0:
	set(value):
		editor_preview_phase = clampi(value, 0, 2)
		_sync_editor_preview(true)
@export var editor_preview_flip_h: bool = false:
	set(value):
		editor_preview_flip_h = value
		_sync_editor_preview(true)

var _state: VisualState = VisualState.COILED_IDLE
var _facing_dir: Vector3 = Vector3.BACK
var _phase_index: int = 0
var _hit_flash: float = 0.0
var _submerge_ratio: float = 0.0
var _clock_seconds: float = 0.0
var _whip_active: bool = false
var _cobra_active: bool = false
var _spring_stage: int = 0
var _state_progress_value: float = 0.0
var _last_editor_pos: Vector3 = Vector3.ZERO
var _textures: Dictionary[VisualState, Texture2D] = {}

var _upper_sprite: Sprite3D
var _upper_material: ShaderMaterial
var _tail_chain: SeraphinaTailChain
var _curse_light: OmniLight3D
var _luminous_motes: CPUParticles3D
var _mote_material: StandardMaterial3D


func _ready() -> void:
	_clear_procedural_children()
	_load_pose_textures()
	_build_upper_sprite()
	_build_tail_chain()
	_build_curse_light()
	_build_luminous_motes()
	if Engine.is_editor_hint():
		if is_instance_valid(_luminous_motes):
			_luminous_motes.emitting = false
		_last_editor_pos = global_position
		_sync_editor_preview(true)
		return
	set_phase_visual(0)
	play_state(VisualState.COILED_IDLE, Vector3.BACK)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		if global_position.distance_squared_to(_last_editor_pos) > 0.0001:
			_last_editor_pos = global_position
			_sync_editor_preview(true)
		_animate_upper_pose()
		return
	_clock_seconds += delta
	if _hit_flash > 0.0:
		_hit_flash = maxf(0.0, _hit_flash - delta * HIT_FLASH_DECAY)
		if is_instance_valid(_upper_material):
			_upper_material.set_shader_parameter(&"hit_flash", _hit_flash)
		if is_instance_valid(_tail_chain):
			_tail_chain.set_hit_flash(_hit_flash)
	_animate_upper_pose()


func play_state(state: VisualState, facing_dir: Vector3) -> void:
	_state = state
	if state != VisualState.COBRA_CHARGE and state != VisualState.COBRA_SLAM:
		_cobra_active = false
	if (
		state != VisualState.SPRING_COIL
		and state != VisualState.SPRING_AIRBORNE
		and state != VisualState.SPRING_LAND
	):
		_spring_stage = 0
	if not facing_dir.is_zero_approx():
		_facing_dir = Vector3(facing_dir.x, 0.0, facing_dir.z).normalized()
	var tex: Texture2D = _textures.get(state, _textures.get(VisualState.PATROL_SLITHER))
	if is_instance_valid(_upper_sprite) and tex != null:
		_upper_sprite.texture = tex
		_upper_material.set_shader_parameter(&"albedo_texture", tex)
		_upper_sprite.flip_h = _facing_dir.x < -0.05
	_animate_upper_pose()


func set_phase_visual(phase_index: int) -> void:
	_phase_index = clampi(phase_index, 0, 2)
	var glow := 0.0
	var vein_col := Color(0.24, 0.95, 0.40, 1.0)
	var rim_col := Color(0.25, 0.85, 0.42, 1.0)
	var rim_str := 0.14
	var corrupt := Color(1.0, 1.0, 1.0, 1.0)
	var contrast := 1.14
	var light_col := Color(0.32, 0.90, 0.48, 1.0)
	var light_energy := 1.4
	var light_range := 10.5
	var mote_color := Color(0.45, 0.96, 0.65, 0.62)

	if _phase_index == 1:
		glow = 0.85
		vein_col = Color(0.28, 0.98, 0.42, 1.0)
		rim_col = Color(0.30, 0.98, 0.45, 1.0)
		rim_str = 0.34
		corrupt = Color(0.92, 0.96, 0.90, 1.0)
		contrast = 1.24
		light_col = Color(0.30, 1.0, 0.44, 1.0)
		light_energy = 2.1
		light_range = 12.5
		mote_color = Color(0.42, 1.0, 0.56, 0.72)
	elif _phase_index >= 2:
		glow = 1.25
		vein_col = Color(0.98, 0.22, 0.26, 1.0)
		rim_col = Color(1.0, 0.25, 0.30, 1.0)
		rim_str = 0.48
		corrupt = Color(0.84, 0.78, 0.82, 1.0)
		contrast = 1.38
		light_col = Color(0.98, 0.26, 0.28, 1.0)
		light_energy = 2.8
		light_range = 14.0
		mote_color = Color(1.0, 0.42, 0.46, 0.78)

	if is_instance_valid(_upper_material):
		_upper_material.set_shader_parameter(&"phase_glow_strength", glow)
		_upper_material.set_shader_parameter(&"vein_color", vein_col)
		_upper_material.set_shader_parameter(&"rim_color", rim_col)
		_upper_material.set_shader_parameter(&"rim_strength", rim_str)
		_upper_material.set_shader_parameter(&"corrupt_tint", corrupt)
		_upper_material.set_shader_parameter(&"shadow_contrast", contrast)
	if is_instance_valid(_curse_light):
		_curse_light.light_color = light_col
		_curse_light.light_energy = light_energy
		_curse_light.omni_range = light_range
	if is_instance_valid(_luminous_motes):
		_luminous_motes.color_ramp = _build_fade_gradient(mote_color)
		_luminous_motes.amount = MOTE_COUNT + _phase_index * 5
	if is_instance_valid(_tail_chain):
		_tail_chain.set_phase_visual(_phase_index)


func reset_tail(head_pos: Vector3, facing_dir: Vector3) -> void:
	if is_instance_valid(_tail_chain):
		_tail_chain.set_mode(_tail_mode_for_state(), facing_dir, 0.0)
		_tail_chain.reset_chain(head_pos, facing_dir)


func seed_perimeter_trail(anchor_pos: Vector3, orbit_sign: float) -> void:
	if is_instance_valid(_tail_chain):
		_tail_chain.seed_perimeter_trail(anchor_pos, orbit_sign)


func update_tail_path(
	head_pos: Vector3, velocity: Vector3, submerge_ratio: float, delta: float
) -> void:
	_submerge_ratio = clampf(submerge_ratio, 0.0, 1.0)
	if is_instance_valid(_upper_material):
		_upper_material.set_shader_parameter(&"submerge_ratio", _submerge_ratio * 0.25)
	var head_visible := true
	if is_instance_valid(_tail_chain):
		_tail_chain.set_visual_facing(_facing_dir, delta)
		if not _whip_active and not _cobra_active and _spring_stage == 0:
			_tail_chain.set_mode(_tail_mode_for_state(), _facing_dir, _state_progress_value)
		_tail_chain.update_chain(head_pos, velocity, _submerge_ratio, delta)
		head_visible = _tail_chain.is_head_visible()
	var sprite_on := head_visible and _state != VisualState.DEATH and _submerge_ratio <= 0.92
	if is_instance_valid(_upper_sprite):
		_upper_sprite.visible = sprite_on
	if is_instance_valid(_luminous_motes):
		_luminous_motes.emitting = sprite_on
	_animate_upper_pose()


func set_cobra_pose(
	pivot_pos: Vector3,
	dir: Vector3,
	is_slam: bool,
	progress: float,
	arc_radius: float = 5.4,
) -> void:
	_cobra_active = true
	_state_progress_value = clampf(progress, 0.0, 1.0)
	if is_instance_valid(_tail_chain):
		_tail_chain.set_cobra_pose(pivot_pos, dir, is_slam, _state_progress_value, arc_radius)


func set_spring_pose(
	stage: int,
	progress: float,
	launch_pos: Vector3 = Vector3.ZERO,
	target_pos: Vector3 = Vector3.ZERO,
) -> void:
	_spring_stage = stage
	_state_progress_value = clampf(progress, 0.0, 1.0)
	if not is_instance_valid(_tail_chain):
		return
	_tail_chain.set_spring_low_coil(stage == 1 and _state == VisualState.SPRING_COIL)
	if stage >= 1 and (not launch_pos.is_zero_approx() or not target_pos.is_zero_approx()):
		_tail_chain.set_spring_leap_anchors(launch_pos, target_pos)
	match stage:
		1:
			_tail_chain.set_mode(
				SeraphinaTailChain.TailMode.SPRING_COIL_CHARGE, _facing_dir, _state_progress_value
			)
		2:
			_tail_chain.set_mode(
				SeraphinaTailChain.TailMode.SPRING_AIRBORNE, _facing_dir, _state_progress_value
			)
		3:
			_tail_chain.set_mode(
				SeraphinaTailChain.TailMode.SPRING_LAND_SLAM, _facing_dir, _state_progress_value
			)


func begin_ring_encircle(center: Vector3, radius: float, direction: float) -> void:
	if is_instance_valid(_tail_chain):
		_tail_chain.begin_ring_encircle(center, radius, direction)


func set_neck_charge_progress(progress: float) -> void:
	_state_progress_value = clampf(progress, 0.0, 1.0)


func set_tail_lash_pose(
	active: bool,
	origin: Vector3,
	forward_dir: Vector3,
	reach_meters: float,
	side_sign: float,
	is_lash: bool,
	progress: float,
) -> void:
	_whip_active = active
	_state_progress_value = clampf(progress, 0.0, 1.0)
	if is_instance_valid(_tail_chain):
		_tail_chain.set_tail_lash_pose(
			active, origin, forward_dir, reach_meters, side_sign, is_lash, progress
		)


func set_whip_pose(
	active: bool, origin: Vector3, sweep_angle_rad: float, reach_meters: float
) -> void:
	var dir := Vector3(sin(sweep_angle_rad), 0.0, cos(sweep_angle_rad))
	set_tail_lash_pose(active, origin, dir, reach_meters, 1.0, true, 1.0)


func set_tail_colliders_enabled(enabled: bool) -> void:
	if is_instance_valid(_tail_chain):
		_tail_chain.set_colliders_enabled(enabled)


func get_active_tail_collider_count() -> int:
	if not is_instance_valid(_tail_chain):
		return 0
	return _tail_chain.get_active_tail_collider_count()


func is_spring_coil_ready() -> bool:
	return is_instance_valid(_tail_chain) and _tail_chain.is_spring_coil_ready()


func is_cobra_rear_ready() -> bool:
	return is_instance_valid(_tail_chain) and _tail_chain.is_cobra_rear_ready()


func get_tail_tip_height() -> float:
	if not is_instance_valid(_tail_chain):
		return 0.0
	return _tail_chain.get_tail_tip_height()


func trigger_hit_flash() -> void:
	_hit_flash = 1.0
	if is_instance_valid(_upper_material):
		_upper_material.set_shader_parameter(&"hit_flash", _hit_flash)
	if is_instance_valid(_tail_chain):
		_tail_chain.set_hit_flash(_hit_flash)


func get_mouth_world_position() -> Vector3:
	if is_instance_valid(_upper_sprite):
		return _upper_sprite.global_position + Vector3(0.0, 0.45, 0.0)
	return global_position + MOUTH_LOCAL_OFFSET


func get_tail_segment_count() -> int:
	return TAIL_CHAIN_SCRIPT.SEGMENT_COUNT


func get_tail_segment_spacing() -> float:
	return TAIL_CHAIN_SCRIPT.SEGMENT_SPACING_METERS


func get_tail_positions() -> PackedVector3Array:
	if not is_instance_valid(_tail_chain):
		return PackedVector3Array()
	return _tail_chain.get_segment_world_positions()


func coordinate_patrol(
	boss_pos: Vector3, desired: Vector3, heading: Vector3, delta: float
) -> Vector3:
	if not is_instance_valid(_tail_chain):
		return desired
	return _tail_chain.coordinate_patrol(
		boss_pos, desired, heading, get_tail_travel_direction(), delta
	)


func get_tail_travel_direction() -> Vector3:
	if not is_instance_valid(_tail_chain):
		return Vector3.ZERO
	var points := _tail_chain.get_segment_world_positions()
	if points.size() <= TAIL_TRAVEL_FAR_INDEX:
		return Vector3.ZERO
	var direction := points[TAIL_TRAVEL_NEAR_INDEX] - points[TAIL_TRAVEL_FAR_INDEX]
	direction.y = 0.0
	return direction.normalized()


func get_phase_glow_strength() -> float:
	if not is_instance_valid(_upper_material):
		return 0.0
	return float(_upper_material.get_shader_parameter(&"phase_glow_strength"))


func _tail_mode_for_state() -> SeraphinaTailChain.TailMode:
	match _state:
		VisualState.COILED_IDLE:
			return SeraphinaTailChain.TailMode.COILED_THRONE
		VisualState.COBRA_CHARGE:
			return SeraphinaTailChain.TailMode.COBRA_REAR_CHARGE
		VisualState.COBRA_SLAM:
			return SeraphinaTailChain.TailMode.COBRA_OVERHEAD_SLAM
		VisualState.SPRING_COIL:
			return SeraphinaTailChain.TailMode.SPRING_COIL_CHARGE
		VisualState.SPRING_AIRBORNE:
			return SeraphinaTailChain.TailMode.SPRING_AIRBORNE
		VisualState.SPRING_LAND:
			return SeraphinaTailChain.TailMode.SPRING_LAND_SLAM
		VisualState.RING_ENCIRCLE:
			return SeraphinaTailChain.TailMode.RING_ENCIRCLE
		VisualState.VENOM_REAR, VisualState.VENOM_SPIT:
			return SeraphinaTailChain.TailMode.VENOM_REAR
		VisualState.GAZE_REAR:
			return SeraphinaTailChain.TailMode.GAZE_REAR
		_:
			return SeraphinaTailChain.TailMode.SLITHER


func _build_upper_sprite() -> void:
	_upper_sprite = Sprite3D.new()
	_upper_sprite.name = "UpperSprite"
	var init_tex: Texture2D = _textures.get(VisualState.PATROL_SLITHER)
	_upper_sprite.texture = init_tex
	_upper_sprite.pixel_size = upper_pixel_size
	_upper_sprite.position = Vector3(0.0, 3.05, 0.0)
	_upper_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_upper_sprite.render_priority = UPPER_RENDER_PRIORITY

	_upper_material = ShaderMaterial.new()
	_upper_material.shader = VEIN_SHADER
	_upper_material.render_priority = UPPER_RENDER_PRIORITY
	_upper_material.set_shader_parameter(&"albedo_texture", init_tex)
	_upper_material.set_shader_parameter(&"use_billboard", true)
	_upper_sprite.material_override = _upper_material
	add_child(_upper_sprite)


func _build_tail_chain() -> void:
	_tail_chain = TAIL_CHAIN_SCRIPT.new()
	_tail_chain.name = "TailChain"
	add_child(_tail_chain)


func _build_curse_light() -> void:
	_curse_light = OmniLight3D.new()
	_curse_light.name = "CurseLight"
	_curse_light.position = Vector3(0.0, 2.8, 0.4)
	_curse_light.light_energy = 1.4
	_curse_light.omni_range = 10.5
	add_child(_curse_light)


func _build_luminous_motes() -> void:
	_luminous_motes = CPUParticles3D.new()
	_luminous_motes.name = "LuminousMotes"
	_luminous_motes.position = Vector3(0.0, 2.2, 0.0)
	_luminous_motes.amount = MOTE_COUNT
	_luminous_motes.lifetime = MOTE_LIFETIME_SECONDS
	_luminous_motes.preprocess = 0.8
	_luminous_motes.randomness = 0.55
	_luminous_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_luminous_motes.emission_ring_axis = Vector3.UP
	_luminous_motes.emission_ring_radius = 1.65
	_luminous_motes.emission_ring_inner_radius = 0.55
	_luminous_motes.emission_ring_height = 2.4
	_luminous_motes.direction = Vector3.UP
	_luminous_motes.spread = 32.0
	_luminous_motes.gravity = Vector3(0.0, 0.16, 0.0)
	_luminous_motes.initial_velocity_min = 0.25
	_luminous_motes.initial_velocity_max = 0.68
	_luminous_motes.scale_amount_min = 0.55
	_luminous_motes.scale_amount_max = 1.15
	_luminous_motes.scale_amount_curve = _build_scale_curve(0.0, 1.0, 0.0)
	_luminous_motes.color_ramp = _build_fade_gradient(Color(0.45, 0.96, 0.65, 0.62))

	var quad := QuadMesh.new()
	quad.size = MOTE_QUAD_SIZE
	_mote_material = _create_particle_material(SPARK_TEXTURE, true)
	quad.material = _mote_material
	_luminous_motes.mesh = quad
	add_child(_luminous_motes)


func _create_particle_material(tex: Texture2D, additive: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = tex
	return mat


func _build_fade_gradient(mid_color: Color) -> Gradient:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.3, 0.72, 1.0])
	grad.colors = PackedColorArray(
		[
			Color(mid_color.r, mid_color.g, mid_color.b, 0.0),
			mid_color,
			mid_color,
			Color(mid_color.r, mid_color.g, mid_color.b, 0.0),
		]
	)
	return grad


func _build_scale_curve(start_s: float, peak_s: float, end_s: float) -> Curve:
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, start_s))
	curve.add_point(Vector2(0.42, peak_s))
	curve.add_point(Vector2(1.0, end_s))
	return curve


func _animate_upper_pose() -> void:
	if not is_instance_valid(_upper_sprite):
		return
	var in_editor := Engine.is_editor_hint()
	var bob := 0.0 if in_editor else sin(_clock_seconds * 3.1) * UPPER_BOB_AMP_METERS
	var neck_pos := Vector3.ZERO
	if is_instance_valid(_tail_chain):
		var head_world := _tail_chain.get_head_world_position()
		neck_pos = to_local(head_world) if is_inside_tree() else (head_world - global_position)
	var pos := neck_pos + upper_neck_offset + Vector3(0.0, bob, 0.0)
	var scale_vec := Vector3.ONE

	match _state:
		VisualState.COILED_IDLE:
			var idle_bob := 0.0 if in_editor else sin(_clock_seconds * 1.9) * 0.08
			pos = neck_pos + upper_neck_offset + Vector3(0.0, coiled_extra_y + idle_bob, 0.0)
			scale_vec = Vector3(1.0, 1.02, 1.0)
		VisualState.COBRA_CHARGE:
			scale_vec = Vector3(0.96, 1.12, 1.0)
		VisualState.COBRA_SLAM:
			scale_vec = Vector3(1.12, 0.90, 1.0)
		VisualState.SPRING_COIL:
			pos.y -= 0.45 * _state_progress_value
			scale_vec = Vector3(1.08, 0.88, 1.0)
		VisualState.SPRING_AIRBORNE:
			if _state_progress_value < 0.30:
				scale_vec = Vector3(0.86, 1.24, 1.0)
			elif _state_progress_value >= 0.72:
				scale_vec = Vector3(0.90, 1.18, 1.0)
		VisualState.SPRING_LAND:
			var bounce := clampf(_state_progress_value * 2.2, 0.0, 1.0)
			scale_vec = Vector3(lerpf(1.16, 1.0, bounce), lerpf(0.84, 1.0, bounce), 1.0)
		VisualState.STAGGER, VisualState.DEATH:
			pos.y -= 0.45
			scale_vec = Vector3(1.04, 0.92, 1.0)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var cam_fwd_xz := (
		Vector3(cam.global_basis.z.x, 0.0, cam.global_basis.z.z)
		if is_instance_valid(cam)
		else Vector3.BACK
	)
	if not cam_fwd_xz.is_zero_approx() and not is_zero_approx(upper_camera_drape):
		var drape := cam_fwd_xz.normalized() * upper_camera_drape
		pos += to_local(global_position + drape) if is_inside_tree() else drape
	_upper_sprite.position = pos
	_upper_sprite.scale = scale_vec
	var roll_z := 0.0
	if is_instance_valid(_tail_chain) and _state == VisualState.SPRING_LAND:
		var neck_vec := _tail_chain.get_front_axis()
		var cam_right := cam.global_basis.x if is_instance_valid(cam) else Vector3.RIGHT
		var cam_up := cam.global_basis.y if is_instance_valid(cam) else Vector3.UP
		roll_z = atan2(-neck_vec.dot(cam_right), neck_vec.dot(cam_up))
	_upper_sprite.rotation.z = lerpf(_upper_sprite.rotation.z, roll_z, 0.25)


func _clear_procedural_children() -> void:
	for child_name: String in ["UpperSprite", "TailChain", "CurseLight", "LuminousMotes"]:
		var existing := get_node_or_null(child_name)
		if existing != null:
			remove_child(existing)
			existing.queue_free()


func _sync_editor_preview(force_reset: bool) -> void:
	if (
		not Engine.is_editor_hint()
		or not is_inside_tree()
		or not is_instance_valid(_tail_chain)
		or not is_instance_valid(_upper_sprite)
	):
		return
	_upper_sprite.visible = editor_preview_enabled
	_tail_chain.visible = editor_preview_enabled
	if is_instance_valid(_curse_light):
		_curse_light.visible = editor_preview_enabled
	if not editor_preview_enabled:
		return
	set_phase_visual(editor_preview_phase)
	var facing := Vector3.LEFT if editor_preview_flip_h else Vector3.RIGHT
	play_state(editor_preview_pose, facing)
	_upper_sprite.flip_h = editor_preview_flip_h
	_cobra_active = false
	_spring_stage = 0
	_whip_active = false
	var anchor := global_position
	var prog := clampf(editor_preview_progress, 0.0, 1.0)
	match editor_preview_pose:
		VisualState.COILED_IDLE:
			_tail_chain.set_mode(SeraphinaTailChain.TailMode.COILED_THRONE, Vector3.BACK, 0.0)
			_tail_chain.reset_chain(anchor, Vector3.BACK)
		VisualState.COBRA_CHARGE, VisualState.COBRA_SLAM:
			if force_reset:
				_tail_chain.set_mode(SeraphinaTailChain.TailMode.COILED_THRONE, Vector3.BACK, 0.0)
				_tail_chain.reset_chain(anchor, Vector3.BACK)
			set_cobra_pose(
				anchor, Vector3.BACK, editor_preview_pose == VisualState.COBRA_SLAM, prog, 5.4
			)
			_tail_chain.update_chain(anchor, Vector3.ZERO, 0.0, 0.016)
		VisualState.SPRING_COIL, VisualState.SPRING_AIRBORNE, VisualState.SPRING_LAND:
			if force_reset:
				_tail_chain.set_mode(SeraphinaTailChain.TailMode.COILED_THRONE, Vector3.BACK, 0.0)
				_tail_chain.reset_chain(anchor, Vector3.BACK)
			var stage := 1
			if editor_preview_pose == VisualState.SPRING_AIRBORNE:
				stage = 2
			elif editor_preview_pose == VisualState.SPRING_LAND:
				stage = 3
			set_spring_pose(stage, prog, anchor, anchor + Vector3(0.0, 0.0, 4.0))
			_tail_chain.update_chain(anchor, Vector3.ZERO, 0.0, 0.016)
		VisualState.VENOM_REAR, VisualState.VENOM_SPIT, VisualState.GAZE_REAR:
			if force_reset:
				_tail_chain.set_mode(SeraphinaTailChain.TailMode.COILED_THRONE, Vector3.BACK, 0.0)
				_tail_chain.reset_chain(anchor, Vector3.BACK)
			set_neck_charge_progress(prog)
			_tail_chain.set_mode(_tail_mode_for_state(), Vector3.BACK, prog)
			_tail_chain.update_chain(anchor, Vector3.ZERO, 0.0, 0.016)
		VisualState.WHIP_WINDUP, VisualState.WHIP_SWEEP:
			if force_reset:
				_tail_chain.set_mode(SeraphinaTailChain.TailMode.COILED_THRONE, Vector3.BACK, 0.0)
				_tail_chain.reset_chain(anchor, Vector3.BACK)
			set_tail_lash_pose(
				true,
				anchor,
				Vector3.BACK,
				7.0,
				1.0,
				editor_preview_pose == VisualState.WHIP_SWEEP,
				prog,
			)
			_tail_chain.update_chain(anchor, Vector3.ZERO, 0.0, 0.016)
		_:
			_tail_chain.set_mode(SeraphinaTailChain.TailMode.SLITHER, Vector3.BACK, 0.0)
			_tail_chain.reset_chain(anchor, Vector3.BACK)
	_animate_upper_pose()


func _load_pose_textures() -> void:
	var slither_tex := _load_texture_safe(SPRITE_SLITHER)
	var lunge_tex := _load_texture_safe(SPRITE_LUNGE)
	var whip_tex := _load_texture_safe(SPRITE_WHIP)
	var spit_tex := _load_texture_safe(SPRITE_SPIT)
	var stagger_tex := _load_texture_safe(SPRITE_STAGGER)
	_textures[VisualState.COILED_IDLE] = slither_tex
	_textures[VisualState.PATROL_SLITHER] = slither_tex
	_textures[VisualState.COBRA_CHARGE] = lunge_tex
	_textures[VisualState.COBRA_SLAM] = lunge_tex
	_textures[VisualState.SPRING_COIL] = stagger_tex
	_textures[VisualState.SPRING_AIRBORNE] = lunge_tex
	_textures[VisualState.SPRING_LAND] = lunge_tex
	_textures[VisualState.VENOM_REAR] = spit_tex
	_textures[VisualState.VENOM_SPIT] = spit_tex
	_textures[VisualState.WHIP_WINDUP] = whip_tex
	_textures[VisualState.WHIP_SWEEP] = whip_tex
	_textures[VisualState.RING_ENCIRCLE] = slither_tex
	_textures[VisualState.SHED_DECOY] = slither_tex
	_textures[VisualState.GAZE_REAR] = spit_tex
	_textures[VisualState.STAGGER] = stagger_tex
	_textures[VisualState.DEATH] = stagger_tex


func _load_texture_safe(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path) and FileAccess.file_exists(res_path + ".import"):
		var loaded := ResourceLoader.load(res_path) as Texture2D
		if loaded != null:
			return loaded
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null
