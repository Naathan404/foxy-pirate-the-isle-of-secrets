class_name SeraphinaVisualBridge
extends Node3D
## Spine-ready visual bridge owning Seraphina's Option A upper-body sprites & tail chain.

enum VisualState {
	SLITHER_MOVE,
	LUNGE_PREPARE,
	LUNGE_BITE,
	WHIP_SWEEP,
	VENOM_SPIT,
	SUBMERGE,
	EMERGE,
	CLINGING_ROAR,
	STAGGER,
	DEATH,
}

const TAIL_CHAIN_SCRIPT := preload("res://gameplay/bosses/seraphina/seraphina_tail_chain.gd")
const VEIN_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_venom_veins.gdshader")
const SPRITE_SLITHER := "res://assets/sprites/bosses/seraphina_v2/upper_slither.png"
const SPRITE_LUNGE := "res://assets/sprites/bosses/seraphina_v2/upper_lunge.png"
const SPRITE_WHIP := "res://assets/sprites/bosses/seraphina_v2/upper_whip.png"
const SPRITE_SPIT := "res://assets/sprites/bosses/seraphina_v2/upper_spit.png"
const SPRITE_STAGGER := "res://assets/sprites/bosses/seraphina_v2/upper_stagger.png"

const UPPER_PIXEL_SIZE := 0.0108
const UPPER_BASE_Y_METERS := 2.55
const MOUTH_HEIGHT_METERS := 3.85
const MOUTH_FORWARD_METERS := 1.05
const HIT_FLASH_DECAY_PER_SEC := 5.5
const SLITHER_BOB_SPEED := 5.2
const SLITHER_BOB_METERS := 0.14
const SHADOW_RADIUS_METERS := 3.2
const MIASMA_PARTICLE_COUNT := 22

var _state: VisualState = VisualState.SLITHER_MOVE
var _facing_dir: Vector3 = Vector3.BACK
var _phase_index: int = 0
var _hit_flash: float = 0.0
var _submerge_ratio: float = 0.0
var _clock_seconds: float = 0.0
var _whip_active: bool = false
var _textures: Dictionary[VisualState, Texture2D] = {}

var _upper_sprite: Sprite3D
var _upper_material: ShaderMaterial
var _tail_chain: SeraphinaTailChain
var _ground_shadow: MeshInstance3D
var _curse_light: OmniLight3D
var _miasma_particles: CPUParticles3D
var _miasma_material: StandardMaterial3D


func _ready() -> void:
	_load_pose_textures()
	_build_ground_shadow()
	_build_curse_light()
	_build_miasma_particles()
	_build_upper_sprite()
	_build_tail_chain()
	set_phase_visual(0)


func _process(delta: float) -> void:
	_clock_seconds += delta
	if _hit_flash > 0.0:
		_hit_flash = maxf(0.0, _hit_flash - delta * HIT_FLASH_DECAY_PER_SEC)
		_upper_material.set_shader_parameter(&"hit_flash", _hit_flash)
		_tail_chain.set_hit_flash(_hit_flash)
	_animate_upper_pose()


func play_state(state: VisualState, facing_dir: Vector3) -> void:
	_state = state
	if not Vector3(facing_dir.x, 0.0, facing_dir.z).is_zero_approx():
		_facing_dir = Vector3(facing_dir.x, 0.0, facing_dir.z).normalized()
	var tex: Texture2D = _textures.get(state, _textures.get(VisualState.SLITHER_MOVE))
	if is_instance_valid(_upper_sprite) and tex != null:
		_upper_sprite.texture = tex
		_upper_material.set_shader_parameter(&"albedo_texture", tex)
		_upper_sprite.flip_h = _facing_dir.x < -0.05


func set_phase_visual(phase_index: int) -> void:
	_phase_index = phase_index
	var glow := 0.38
	var vein_col := Color(0.22, 0.85, 0.34, 1.0)
	var rim_col := Color(0.16, 0.82, 0.32, 1.0)
	var rim_str := 0.45
	var corrupt := Color(0.86, 0.92, 0.86, 1.0)
	var contrast := 1.18
	var light_col := Color(0.22, 0.95, 0.38)
	var light_energy := 1.4
	var light_range := 10.5
	var miasma_col := Color(0.12, 0.42, 0.16, 0.72)

	if phase_index == 1:
		glow = 1.45
		vein_col = Color(0.25, 1.0, 0.42, 1.0)
		rim_col = Color(0.28, 1.0, 0.44, 1.0)
		rim_str = 0.85
		corrupt = Color(0.82, 0.95, 0.82, 1.0)
		contrast = 1.24
		light_col = Color(0.25, 1.0, 0.42)
		light_energy = 2.2
		light_range = 12.5
		miasma_col = Color(0.18, 0.72, 0.24, 0.82)
	elif phase_index >= 2:
		glow = 2.15
		vein_col = Color(1.0, 0.14, 0.14, 1.0)
		rim_col = Color(1.0, 0.16, 0.12, 1.0)
		rim_str = 1.35
		corrupt = Color(0.68, 0.58, 0.62, 1.0)
		contrast = 1.32
		light_col = Color(1.0, 0.18, 0.14)
		light_energy = 3.0
		light_range = 14.0
		miasma_col = Color(0.75, 0.12, 0.14, 0.86)

	if _upper_material != null:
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
	if is_instance_valid(_miasma_material):
		_miasma_material.albedo_color = miasma_col
	if is_instance_valid(_tail_chain):
		_tail_chain.set_phase_visual(phase_index)


func reset_tail(head_pos: Vector3, facing_dir: Vector3) -> void:
	if is_instance_valid(_tail_chain):
		_tail_chain.reset_at(head_pos, facing_dir)


func update_tail_path(
	head_pos: Vector3,
	velocity: Vector3,
	submerge_ratio: float,
	delta: float,
) -> void:
	_submerge_ratio = clampf(submerge_ratio, 0.0, 1.0)
	if _upper_material != null:
		_upper_material.set_shader_parameter(&"submerge_ratio", _submerge_ratio)
	if is_instance_valid(_upper_sprite):
		_upper_sprite.visible = _submerge_ratio < 0.98
	var surface_active := _submerge_ratio <= 0.8 and _state != VisualState.DEATH
	if is_instance_valid(_ground_shadow):
		_ground_shadow.visible = surface_active
	if is_instance_valid(_curse_light):
		_curse_light.visible = surface_active
	if is_instance_valid(_miasma_particles):
		_miasma_particles.emitting = surface_active
	if is_instance_valid(_tail_chain) and not _whip_active:
		_tail_chain.update_slither(head_pos, velocity, _submerge_ratio, delta)


func set_whip_pose(
	active: bool,
	center_pos: Vector3,
	sweep_angle_rad: float,
	reach_meters: float,
) -> void:
	_whip_active = active
	if active and is_instance_valid(_tail_chain):
		_tail_chain.update_whip_sweep(center_pos, sweep_angle_rad, reach_meters)


func trigger_hit_flash() -> void:
	_hit_flash = 1.0
	if _upper_material != null:
		_upper_material.set_shader_parameter(&"hit_flash", _hit_flash)
	if is_instance_valid(_tail_chain):
		_tail_chain.set_hit_flash(_hit_flash)


func get_mouth_world_position() -> Vector3:
	return (
		global_position
		+ Vector3(0.0, MOUTH_HEIGHT_METERS, 0.0)
		+ _facing_dir * MOUTH_FORWARD_METERS
	)


func get_tail_segment_count() -> int:
	return _tail_chain.get_segment_world_positions().size() if is_instance_valid(_tail_chain) else 0


func get_phase_glow_strength() -> float:
	if _upper_material == null:
		return 0.0
	return float(_upper_material.get_shader_parameter(&"phase_glow_strength"))


func _build_upper_sprite() -> void:
	_upper_sprite = Sprite3D.new()
	_upper_sprite.name = "UpperSprite"
	var init_tex: Texture2D = _textures[VisualState.SLITHER_MOVE]
	_upper_sprite.texture = init_tex
	_upper_sprite.pixel_size = UPPER_PIXEL_SIZE
	_upper_sprite.position = Vector3(0.0, UPPER_BASE_Y_METERS, 0.0)
	_upper_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_upper_material = ShaderMaterial.new()
	_upper_material.shader = VEIN_SHADER
	_upper_material.set_shader_parameter(&"albedo_texture", init_tex)
	_upper_material.set_shader_parameter(&"use_billboard", true)
	_upper_sprite.material_override = _upper_material
	add_child(_upper_sprite)


func _build_tail_chain() -> void:
	_tail_chain = TAIL_CHAIN_SCRIPT.new()
	_tail_chain.name = "TailChain"
	_tail_chain.top_level = true
	add_child(_tail_chain)


func _build_ground_shadow() -> void:
	_ground_shadow = MeshInstance3D.new()
	_ground_shadow.name = "GroundShadow"
	var mesh := CylinderMesh.new()
	mesh.top_radius = SHADOW_RADIUS_METERS
	mesh.bottom_radius = SHADOW_RADIUS_METERS
	mesh.height = 0.02
	mesh.radial_segments = 28
	_ground_shadow.mesh = mesh
	_ground_shadow.position = Vector3(0.0, 0.04, 0.0)
	_ground_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.01, 0.025, 0.02, 0.74)
	_ground_shadow.material_override = mat
	add_child(_ground_shadow)


func _build_curse_light() -> void:
	_curse_light = OmniLight3D.new()
	_curse_light.name = "CurseLight"
	_curse_light.position = Vector3(0.0, 3.1, 0.4)
	_curse_light.light_color = Color(0.22, 0.95, 0.38)
	_curse_light.light_energy = 1.4
	_curse_light.omni_range = 10.5
	add_child(_curse_light)


func _build_miasma_particles() -> void:
	_miasma_particles = CPUParticles3D.new()
	_miasma_particles.name = "MiasmaParticles"
	_miasma_particles.position = Vector3(0.0, 1.6, 0.0)
	_miasma_particles.amount = MIASMA_PARTICLE_COUNT
	_miasma_particles.lifetime = 1.6
	_miasma_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_miasma_particles.emission_sphere_radius = 1.9
	_miasma_particles.direction = Vector3.UP
	_miasma_particles.spread = 55.0
	_miasma_particles.gravity = Vector3(0.0, 0.65, 0.0)
	_miasma_particles.initial_velocity_min = 0.6
	_miasma_particles.initial_velocity_max = 1.6

	_miasma_material = StandardMaterial3D.new()
	_miasma_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_miasma_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_miasma_material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_miasma_material.albedo_color = Color(0.12, 0.42, 0.16, 0.72)

	var quad := QuadMesh.new()
	quad.size = Vector2(0.85, 0.85)
	quad.material = _miasma_material
	_miasma_particles.mesh = quad
	add_child(_miasma_particles)


func _animate_upper_pose() -> void:
	if not is_instance_valid(_upper_sprite):
		return
	var bob := sin(_clock_seconds * SLITHER_BOB_SPEED) * SLITHER_BOB_METERS
	var breathe := 1.0 + sin(_clock_seconds * 3.1) * 0.035
	var y_offset := UPPER_BASE_Y_METERS + bob - _submerge_ratio * 1.55
	var scale_vec := Vector3(breathe, breathe, 1.0)
	match _state:
		VisualState.LUNGE_PREPARE:
			scale_vec = Vector3(1.14, 0.84, 1.0)
			y_offset -= 0.24
		VisualState.LUNGE_BITE:
			scale_vec = Vector3(1.18, 1.04, 1.0)
		VisualState.WHIP_SWEEP:
			scale_vec = Vector3(1.12, 1.02, 1.0)
		VisualState.STAGGER, VisualState.DEATH:
			y_offset -= 0.42
			scale_vec = Vector3(1.06, 0.88, 1.0)
	_upper_sprite.position.y = y_offset
	_upper_sprite.scale = scale_vec


func _load_pose_textures() -> void:
	var slither_tex := _load_texture_safe(SPRITE_SLITHER)
	var lunge_tex := _load_texture_safe(SPRITE_LUNGE)
	var whip_tex := _load_texture_safe(SPRITE_WHIP)
	var spit_tex := _load_texture_safe(SPRITE_SPIT)
	var stagger_tex := _load_texture_safe(SPRITE_STAGGER)
	_textures[VisualState.SLITHER_MOVE] = slither_tex
	_textures[VisualState.LUNGE_PREPARE] = lunge_tex
	_textures[VisualState.LUNGE_BITE] = lunge_tex
	_textures[VisualState.WHIP_SWEEP] = whip_tex
	_textures[VisualState.VENOM_SPIT] = spit_tex
	_textures[VisualState.SUBMERGE] = slither_tex
	_textures[VisualState.EMERGE] = lunge_tex
	_textures[VisualState.CLINGING_ROAR] = spit_tex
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
	var fallback := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	fallback.fill(Color(0.28, 0.56, 0.36, 1.0))
	return ImageTexture.create_from_image(fallback)
