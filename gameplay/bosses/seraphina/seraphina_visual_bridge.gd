@tool
class_name SeraphinaVisualBridge
extends Node3D
## Manages Seraphina's neck-synced upper rig, tail chain, and editor alignment preview.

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
	RING_ENCIRCLE,
	SHED_DECOY,
	GAZE_REAR,
	TAIL_WHIP,
	SERPENT_LUNGE,
	COIL_GUARD,
	STAGGER,
	DEATH,
	LUNGE_WINDUP,
	MIST_ERUPT,
	CONSTRICT,
	COIL_STOMP,
}

const TAIL_CHAIN_SCRIPT := preload("res://gameplay/bosses/seraphina/seraphina_tail_chain.gd")
const WAIST := preload("res://gameplay/bosses/seraphina/seraphina_waist.gd")
const UPPER_RIG := preload("res://gameplay/bosses/seraphina/seraphina_upper_rig.gd")
const SPARK_TEXTURE := preload("res://assets/sprites/enemies/firefly/firefly_spark_mote.png")
const MOTIONS := {
	VisualState.COILED_IDLE: UPPER_RIG.Motion.COILED,
	VisualState.COBRA_CHARGE: UPPER_RIG.Motion.WINDUP,
	VisualState.COBRA_SLAM: UPPER_RIG.Motion.STRIKE,
	VisualState.SPRING_COIL: UPPER_RIG.Motion.WINDUP,
	VisualState.SPRING_AIRBORNE: UPPER_RIG.Motion.FLIGHT,
	VisualState.SPRING_LAND: UPPER_RIG.Motion.LAND,
	VisualState.VENOM_REAR: UPPER_RIG.Motion.VENOM_READY,
	VisualState.VENOM_SPIT: UPPER_RIG.Motion.SPIT,
	VisualState.RING_ENCIRCLE: UPPER_RIG.Motion.GUARD,
	VisualState.SHED_DECOY: UPPER_RIG.Motion.STAGGER,
	VisualState.GAZE_REAR: UPPER_RIG.Motion.GAZE,
	VisualState.TAIL_WHIP: UPPER_RIG.Motion.WHIP,
	VisualState.SERPENT_LUNGE: UPPER_RIG.Motion.DASH,
	VisualState.COIL_GUARD: UPPER_RIG.Motion.GUARD,
	VisualState.STAGGER: UPPER_RIG.Motion.STAGGER,
	VisualState.DEATH: UPPER_RIG.Motion.FALL,
	VisualState.LUNGE_WINDUP: UPPER_RIG.Motion.WINDUP,
	VisualState.MIST_ERUPT: UPPER_RIG.Motion.ERUPT,
	VisualState.CONSTRICT: UPPER_RIG.Motion.GUARD,
	VisualState.COIL_STOMP: UPPER_RIG.Motion.WINDUP,
}

const UPPER_PIXEL_SIZE := 0.0108
const UPPER_SUBMERGE_METERS := 2.4
const UPPER_SINK_METERS := 2.4
const TURN_DEADBAND := 0.12
# The drawing falls over when it leans further than this.
const MAX_LEAN_RADIANS := 0.50
const MIN_UPRIGHT_SHARE := 0.45
const TONE_SECONDS := 0.35
const PREVIEW_COBRA_REACH_METERS := 7.2
const HIT_FLASH_DECAY := 5.5
const MOUTH_LOCAL_OFFSET := Vector3(0.0, 2.55, 0.35)
const MOTE_QUAD_SIZE := Vector2(0.16, 0.16)
const MOTE_COUNT := 18
const MOTE_LIFETIME_SECONDS := 2.4
const SHROUD_COLOR := Color(0.07, 0.12, 0.12)
const SHROUD_RIM_COLOR := Color(0.42, 0.56, 0.54)
const SHROUD_RIM_STRENGTH := 0.3
const SHROUD_EYE_COLOR := Color(1.0, 0.86, 0.3)
# The eyes open first, then the shape around them.
const SHROUD_EYES_OPEN_AT := 0.3
const SHROUD_SHAPE_FROM := 0.35

@export_group("Torso Alignment")
@export_range(0.004, 0.025, 0.0002) var upper_pixel_size: float = UPPER_PIXEL_SIZE:
	set(value):
		upper_pixel_size = value
		_animate_upper_pose()
@export var upper_neck_offset: Vector3 = Vector3(0.0, -0.14, 0.0):
	set(value):
		upper_neck_offset = value
		_animate_upper_pose()
@export_range(-2.0, 2.0, 0.05) var upper_camera_drape: float = 0.55:
	set(value):
		upper_camera_drape = value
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

var eye_charge: float:
	set(value):
		_upper_rig.eye_charge = value
	get:
		return _upper_rig.eye_charge
# What an empty copy of the body needs: its joints, their radii, and the phase of its skin.
var body_skin: Array:
	get:
		return [
			_tail_chain.get_segment_world_positions(), _tail_chain.body_radii,
			_tail_chain.skin_phase,
		]
var eye_position: Vector3:
	get:
		return _upper_rig.eye_position()
var tail_lash: TAIL_CHAIN_SCRIPT.LASH:
	get:
		return _tail_chain.lash

var body_tied_up: bool:
	get:
		return is_instance_valid(_tail_chain) and _tail_chain.body_tied_up
var front_free: bool:
	get:
		return is_instance_valid(_tail_chain) and _tail_chain.front_free
var neck_heading: Vector3:
	get:
		return _tail_chain.neck_heading
var uncoiling: bool:
	get:
		return is_instance_valid(_tail_chain) and _tail_chain.uncoiling

# Set once she is in the tree to show only a dark shape with glowing eyes, for a glimpse in the
# mist. There is no way back: the fight uses its own instance.
var is_shrouded := false:
	set(value):
		is_shrouded = value
		if value:
			_shroud()
# With the shroud: 0 hides her upper body, then the eyes open and the shape follows up to 1.
var shroud_reveal := 1.0:
	set(value):
		shroud_reveal = value
		_upper_rig.eye_charge = smoothstep(0.0, SHROUD_EYES_OPEN_AT, value)
		_upper_rig.set_ink_parameter(&"shroud_reveal", smoothstep(SHROUD_SHAPE_FROM, 1.0, value))
# With the shroud: her long body breaks up into the mist, from the neck to the tail; 1 leaves
# nothing.
var shroud_dissolve := 0.0:
	set(value):
		shroud_dissolve = value
		_tail_chain.decay(0.0, value)

var _state: VisualState = VisualState.COILED_IDLE
var _rear_phase := -1
var _facing_dir: Vector3 = Vector3.BACK
var _phase_index: int = 0
var _hit_flash: float = 0.0
var _submerge_ratio: float = 0.0
var _clock_seconds: float = 0.0
var _state_progress_value: float = 0.0
var _last_editor_pos: Vector3 = Vector3.ZERO
var _state_seconds := 0.0
var _facing_left := false
var _upper_rig: SeraphinaUpperRig
var _tail_chain: SeraphinaTailChain
var _tone := Color.WHITE
var _tone_step := 0.0
var _tone_goal := Color.WHITE
var _curse_light: OmniLight3D
var _light_energy := 0.0
var _luminous_motes: CPUParticles3D
var _mote_material: StandardMaterial3D


func _ready() -> void:
	_clear_procedural_children()
	_upper_rig = UPPER_RIG.new()
	_upper_rig.name = "UpperRig"
	add_child(_upper_rig)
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
	_state_seconds += delta
	if _tone_step < 1.0:
		_tone_step = minf(1.0, _tone_step + delta / TONE_SECONDS)
		_upper_rig.set_ink_parameter(&"corrupt_tint", _tone.lerp(_tone_goal, _tone_step))
		if _tone_step >= 1.0:
			_tone = _tone_goal
	if _hit_flash > 0.0:
		_hit_flash = maxf(0.0, _hit_flash - delta * HIT_FLASH_DECAY)
		if is_instance_valid(_upper_rig):
			_upper_rig.set_ink_parameter(&"hit_flash", _hit_flash)
	_animate_upper_pose(delta)


func play_state(state: VisualState, facing_dir: Vector3) -> void:
	if _state != state:
		_state_progress_value = 0.0
		_state_seconds = 0.0
	_state = state
	_rear_phase = -1
	if not facing_dir.is_zero_approx():
		_facing_dir = Vector3(facing_dir.x, 0.0, facing_dir.z).normalized()
	_animate_upper_pose()


func set_phase_visual(phase_index: int, animated: bool = false) -> void:
	## Animated, the new skin runs down the body while the torso changes its tone.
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
		corrupt = Color(0.80, 0.88, 0.76, 1.0)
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
		corrupt = Color(0.72, 0.63, 0.67, 1.0)
		contrast = 1.38
		light_col = Color(0.98, 0.26, 0.28, 1.0)
		light_energy = 2.8
		light_range = 14.0
		mote_color = Color(1.0, 0.42, 0.46, 0.78)

	if is_instance_valid(_upper_rig):
		_upper_rig.set_ink_parameter(&"phase_glow_strength", glow)
		_upper_rig.set_ink_parameter(&"vein_color", vein_col)
		_upper_rig.set_ink_parameter(&"rim_color", rim_col)
		_upper_rig.set_ink_parameter(&"rim_strength", rim_str)
		_tone_goal = corrupt
		_tone_step = 0.0 if animated else 1.0
		if not animated:
			_tone = corrupt
			_upper_rig.set_ink_parameter(&"corrupt_tint", _tone)
		_upper_rig.set_ink_parameter(&"shadow_contrast", contrast)
		_upper_rig.set_ink_parameter(&"phase_eyes", _phase_index >= 2)
	if is_instance_valid(_curse_light):
		_curse_light.light_color = light_col
		_curse_light.light_energy = light_energy
		_light_energy = light_energy
		_curse_light.omni_range = light_range
	if is_instance_valid(_luminous_motes):
		_luminous_motes.color_ramp = _build_fade_gradient(mote_color)
		_luminous_motes.amount = MOTE_COUNT + _phase_index * 5
	if is_instance_valid(_tail_chain):
		_tail_chain.set_phase_visual(_phase_index, animated)


func _shroud() -> void:
	_upper_rig.set_ink_parameter(&"shroud", 1.0)
	_upper_rig.set_ink_parameter(&"shroud_color", SHROUD_COLOR)
	_upper_rig.set_ink_parameter(&"rim_color", SHROUD_RIM_COLOR)
	_upper_rig.set_ink_parameter(&"rim_strength", SHROUD_RIM_STRENGTH)
	_upper_rig.eye_glow_color = SHROUD_EYE_COLOR
	_tail_chain.is_shrouded = true
	var joint_view := get_tail_debug_view()
	if joint_view != null:
		joint_view.visible = false
	_curse_light.visible = false
	_luminous_motes.visible = false


func _decay(pale: float, crumble: float) -> void:
	## The end of the fight: the color drains, then the whole body falls apart.
	_tail_chain.decay(pale, crumble)
	_upper_rig.set_ink_parameter(&"pale", pale)
	_upper_rig.set_ink_parameter(&"crumble", crumble)
	_curse_light.light_energy = _light_energy * (1.0 - pale)


func reset_tail(head_pos: Vector3, facing_dir: Vector3) -> void:
	if is_instance_valid(_tail_chain):
		_tail_chain.set_mode(_tail_mode_for_state(), facing_dir, 0.0)
		_tail_chain.reset_chain(head_pos, facing_dir)


func get_tail_debug_view() -> SeraphinaTailDebug:
	if not is_instance_valid(_tail_chain):
		return null
	return _tail_chain.get_node_or_null("TailDebug") as SeraphinaTailDebug


func update_tail_path(
	head_pos: Vector3, velocity: Vector3, head_height: float, delta: float
) -> void:
	_submerge_ratio = clampf(-head_height / UPPER_SUBMERGE_METERS, 0.0, 1.0)
	if is_instance_valid(_upper_rig):
		_upper_rig.set_ink_parameter(&"clip_below_ground", _submerge_ratio > 0.0)
		if _submerge_ratio > 0.0:
			_upper_rig.set_ink_parameter(&"ground_height", head_pos.y)
	var head_visible := true
	if is_instance_valid(_tail_chain):
		_tail_chain.set_mode(_tail_mode_for_state(), _facing_dir, _state_progress_value)
		_tail_chain.update_chain(head_pos, velocity, head_height, delta)
		head_visible = _tail_chain.is_head_visible()
	var upper_visible := head_visible and _submerge_ratio <= 0.92
	if is_instance_valid(_upper_rig):
		_upper_rig.visible = upper_visible
	if is_instance_valid(_luminous_motes):
		_luminous_motes.emitting = upper_visible and _state != VisualState.DEATH
	_animate_upper_pose()


func get_rear_support_position() -> Vector3:
	if is_instance_valid(_tail_chain):
		return _tail_chain.get_rear_support_position()
	return global_position


func get_cobra_support_position() -> Vector3:
	return _tail_chain.get_cobra_support_position()


func set_cobra_target(point: Vector3) -> void:
	_tail_chain.set_cobra_target(point)


func set_spring_anchors(launch: Vector3, landing: Vector3, heading: Vector3) -> void:
	_tail_chain.set_spring_anchors(launch, landing, heading)


func set_neck_charge_progress(progress: float) -> void:
	_state_progress_value = clampf(progress, 0.0, 1.0)


func push_tail_sideways(displacement: Vector3) -> void:
	_tail_chain.push_sideways(_tail_chain.get_rear_support_position(), displacement)


func set_tail_colliders_enabled(enabled: bool) -> void:
	if is_instance_valid(_tail_chain):
		_tail_chain.set_colliders_enabled(enabled)


func is_spring_coil_ready() -> bool:
	return is_instance_valid(_tail_chain) and _tail_chain.is_spring_coil_ready()


func set_rear_phase(lowering: bool, progress: float) -> void:
	_rear_phase = SeraphinaTailChain.TailMode.REAR_LOWER if lowering else (
		SeraphinaTailChain.TailMode.REAR_REBOUND
	)
	set_neck_charge_progress(progress)


func body_attack_cmd(cmd: StringName, args: Array = []) -> Array[Vector3]:
	if not is_instance_valid(_tail_chain):
		return []
	if cmd == &"guard":
		_tail_chain.set_guard_sheen(float(args[0]))
		return []
	if cmd == &"decay":
		_decay(float(args[0]), float(args[1]))
		return []
	if cmd == &"arches":
		_tail_chain.ring_arch_count = clampi(int(args[0]), 0, 2)
		return []
	if cmd == &"bind_hit":
		if not args.is_empty() and args[0] is Callable:
			_tail_chain.body_hit_callback = args[0] as Callable
		return []
	if cmd == &"push":
		if args.size() >= 2:
			_tail_chain.push_sideways(args[0] as Vector3, args[1] as Vector3)
		return []
	if cmd == &"body":
		var body: Array[Vector3] = []
		body.assign(Array(_tail_chain.get_segment_world_positions()))
		return body
	if cmd == &"coil_circle":
		return SeraphinaLocomotion.coil_circle(
			_tail_chain.get_segment_world_positions(), _tail_chain.body_radii
		)
	if cmd in [&"impact", &"wind_around", &"plan_whip"]:
		match cmd:
			&"impact":
				_tail_chain.impact_at = float(args[0])
			&"wind_around":
				_tail_chain.coil_center = args[0] as Vector3
			&"plan_whip":
				_tail_chain.plan_lash(args[0] as Vector3)
		return []
	if cmd == &"strike_head":
		_tail_chain.set_mode(SeraphinaTailChain.TailMode.LUNGE_WINDUP, args[0] as Vector3, 0.0)
		return _tail_chain.get_tail_combat_samples(cmd)
	if cmd == &"heading":
		var neck := _tail_chain.get_segment_world_positions()
		var link := neck[0] - neck[1]
		return [Vector3(link.x, 0.0, link.z).normalized()]
	var spine_idx := int(args[0]) if not args.is_empty() else 0
	return _tail_chain.get_tail_combat_samples(cmd, spine_idx)


func get_tail_head_position() -> Vector3:
	return _tail_chain.get_head_world_position() if is_instance_valid(_tail_chain) else global_position


func coil_exit_heading() -> Vector3:
	return _tail_chain.coil_exit_heading()


func is_rear_lowered() -> bool:
	return is_instance_valid(_tail_chain) and _tail_chain.is_rear_lowered()


func trigger_hit_flash() -> void:
	## Only the torso flashes. The scales keep their colors, or a hit looks like an attack.
	_hit_flash = 1.0
	if is_instance_valid(_upper_rig):
		_upper_rig.set_ink_parameter(&"hit_flash", _hit_flash)


func begin_spit_recoil() -> Vector3:
	if not is_instance_valid(_upper_rig):
		return global_position + MOUTH_LOCAL_OFFSET
	return _upper_rig.spit_origin()


func _tail_mode_for_state() -> SeraphinaTailChain.TailMode:
	if _rear_phase >= 0:
		return _rear_phase as SeraphinaTailChain.TailMode
	var mode := SeraphinaTailChain.TailMode.SLITHER
	match _state:
		VisualState.COILED_IDLE:
			mode = SeraphinaTailChain.TailMode.COILED_THRONE
		VisualState.COBRA_CHARGE:
			mode = SeraphinaTailChain.TailMode.COBRA_REAR_CHARGE
		VisualState.COBRA_SLAM:
			mode = SeraphinaTailChain.TailMode.COBRA_OVERHEAD_SLAM
		VisualState.SPRING_COIL:
			mode = SeraphinaTailChain.TailMode.SPRING_COIL_CHARGE
		VisualState.SPRING_AIRBORNE:
			mode = SeraphinaTailChain.TailMode.SPRING_AIRBORNE
		VisualState.SPRING_LAND:
			mode = SeraphinaTailChain.TailMode.SPRING_LAND_SLAM
		VisualState.COIL_STOMP:
			mode = SeraphinaTailChain.TailMode.COIL_STOMP
		VisualState.STAGGER, VisualState.DEATH:
			mode = SeraphinaTailChain.TailMode.REST
		VisualState.RING_ENCIRCLE:
			mode = SeraphinaTailChain.TailMode.RING_ENCIRCLE
		VisualState.VENOM_REAR, VisualState.VENOM_SPIT:
			mode = SeraphinaTailChain.TailMode.VENOM_REAR
		VisualState.GAZE_REAR:
			mode = SeraphinaTailChain.TailMode.GAZE_REAR
		VisualState.TAIL_WHIP:
			mode = SeraphinaTailChain.TailMode.TAIL_WHIP
		VisualState.SERPENT_LUNGE:
			mode = SeraphinaTailChain.TailMode.SERPENT_LUNGE
		VisualState.COIL_GUARD:
			mode = SeraphinaTailChain.TailMode.COIL_GUARD
		VisualState.LUNGE_WINDUP:
			mode = SeraphinaTailChain.TailMode.LUNGE_WINDUP
		VisualState.CONSTRICT:
			mode = SeraphinaTailChain.TailMode.CONSTRICT
	return mode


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


func _animate_upper_pose(delta: float = 0.0) -> void:
	if not is_instance_valid(_upper_rig) or not is_instance_valid(_tail_chain):
		return
	var view := _get_view_basis()
	var facing_on_screen := view.x.dot(_facing_dir)
	if Engine.is_editor_hint():
		_facing_left = editor_preview_flip_h
	elif absf(facing_on_screen) > TURN_DEADBAND:
		_facing_left = facing_on_screen < 0.0
	var side := -1.0 if _facing_left else 1.0
	var root_scale := Vector3(side, 1.0, 1.0) * upper_pixel_size
	var body := _tail_chain.get_segment_world_positions()
	var hem := WAIST.rings(body)[0]
	var up := WAIST.torso_up((body[0] - body[1]).normalized())
	var lean := clampf(
		atan2(-up.dot(view.x), maxf(up.dot(view.y), MIN_UPRIGHT_SHARE)),
		-MAX_LEAN_RADIANS, MAX_LEAN_RADIANS
	)
	var waist_world := hem + view * (
		upper_neck_offset + Vector3.BACK * upper_camera_drape
	)
	waist_world.y -= UPPER_SINK_METERS * smoothstep(0.0, 1.0, _submerge_ratio)
	_upper_rig.global_transform = Transform3D(
		(view * Basis(Vector3.BACK, lean)).scaled_local(root_scale), waist_world
	)
	var progress := _state_progress_value
	if _state == VisualState.COILED_IDLE and not Engine.is_editor_hint():
		progress = 0.0
	var motion: UPPER_RIG.Motion = MOTIONS.get(_state, UPPER_RIG.Motion.SLITHER)
	if _state == VisualState.DEATH:
		pass
	elif _rear_phase == SeraphinaTailChain.TailMode.REAR_LOWER:
		motion = UPPER_RIG.Motion.LOWER
	elif _rear_phase == SeraphinaTailChain.TailMode.REAR_REBOUND:
		motion = UPPER_RIG.Motion.REBOUND
	var seconds := editor_preview_progress if Engine.is_editor_hint() else _clock_seconds
	_upper_rig.pose(motion, progress, seconds, _state_seconds, delta)


func _get_view_basis() -> Basis:
	var camera := get_viewport().get_camera_3d()
	if camera == null and Engine.is_editor_hint():
		camera = EditorInterface.get_editor_viewport_3d().get_camera_3d()
	return camera.global_basis.orthonormalized() if is_instance_valid(camera) else Basis.IDENTITY


func _clear_procedural_children() -> void:
	for child_name: String in ["UpperRig", "UpperSprite", "TailChain", "CurseLight", "LuminousMotes"]:
		var existing := get_node_or_null(child_name)
		if existing != null:
			remove_child(existing)
			existing.queue_free()


func _sync_editor_preview(force_reset: bool) -> void:
	if (
		not Engine.is_editor_hint()
		or not is_inside_tree()
		or not is_instance_valid(_tail_chain)
		or not is_instance_valid(_upper_rig)
	):
		return
	_upper_rig.visible = editor_preview_enabled
	_tail_chain.visible = editor_preview_enabled
	if is_instance_valid(_curse_light):
		_curse_light.visible = editor_preview_enabled
	if not editor_preview_enabled:
		return
	set_phase_visual(editor_preview_phase)
	var facing := Vector3.LEFT if editor_preview_flip_h else Vector3.RIGHT
	play_state(editor_preview_pose, facing)
	var anchor := global_position
	if force_reset:
		reset_tail(anchor, facing)
	set_neck_charge_progress(editor_preview_progress)
	match editor_preview_pose:
		VisualState.COBRA_SLAM:
			set_cobra_target(get_cobra_support_position() + facing * PREVIEW_COBRA_REACH_METERS)
		VisualState.SPRING_COIL, VisualState.SPRING_AIRBORNE, VisualState.SPRING_LAND:
			set_spring_anchors(anchor, anchor + Vector3(0.0, 0.0, 4.0), facing)
	update_tail_path(anchor, Vector3.ZERO, 0.0, 0.016)
