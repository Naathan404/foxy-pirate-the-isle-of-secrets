class_name SeraphinaVisual
extends Node3D
## Drives serpentine idle undulation and pose transitions for Queen Seraphina.

const POSE_BLEND_SPEED := 8.0
const IDLE_TEXTURE := preload(
	"res://assets/sprites/bosses/seraphina/seraphina_idle_rooted_4frame.png"
)
const IDLE_SERPENT_SHADER := preload(
	"res://gameplay/bosses/seraphina/seraphina_idle_serpent.gdshader"
)
const GROUND_SHADOW_SHADER := preload("res://world/objects/destructible_ground_shadow.gdshader")
const THRONE_AURA_SHADER := preload(
	"res://gameplay/bosses/seraphina/seraphina_throne_aura.gdshader"
)
const UPPER_HALO_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_upper_halo.gdshader")
const SMOKE_CLOUD_SHADER := preload(
	"res://gameplay/bosses/seraphina/seraphina_smoke_billboard.gdshader"
)
const SMOKE_NOISE_TEXTURE := preload("res://world/gimmick/fog/fog_noise.tres")
const MOTE_SHADER := preload("res://world/gimmick/fog/dense_fog_mote.gdshader")
const MOTE_TEXTURE := preload("res://assets/sprites/effects/fog/fog_mote.png")
const GROUND_SHADOW_OFFSET := Vector2(-0.68, -0.28)
const GROUND_SHADOW_COLOR := Color(0.015, 0.03, 0.025, 0.78)
const AURA_BASE_SIZE_METERS := 15.2
const IDLE_PIXEL_SIZE := 0.012
const POSE_PIXEL_SIZE := 0.006
const IDLE_CYCLE_SECONDS := 2.6
const IDLE_TAIL_CURL_SECONDS := 0.75
const IDLE_BLINK_SECONDS := 1.4
const IDLE_TAIL_RETURN_SECONDS := 1.56
const TAIL_TEXTURE := preload("res://assets/sprites/bosses/seraphina/seraphina_tail_cartoon.png")
const FANG_TEXTURE := preload("res://assets/sprites/bosses/seraphina/seraphina_fang_cartoon.png")
const FANG_HAIR_TEXTURE := preload(
	"res://assets/sprites/bosses/seraphina/seraphina_fang_hair_cartoon.png"
)
const VENOM_TEXTURE := preload("res://assets/sprites/bosses/seraphina/seraphina_venom_4frame.png")
const HUNT_TEXTURE := preload("res://assets/sprites/bosses/seraphina/seraphina_hunt_cartoon.png")

@export_group("Idle Subtle Feel")
@export_range(0.5, 6.0, 0.05) var idle_sway_speed: float = 2.1
@export_range(0.0, 0.1, 0.002) var idle_spine_sway: float = 0.010
@export_range(0.0, 0.06, 0.002) var idle_coil_breathe: float = 0.008
@export_range(0.0, 0.04, 0.001) var idle_hair_writhe: float = 0.007

@export_group("Presence & Mood")
@export_range(0.0, 1.0, 0.02) var mood_darken: float = 0.36
@export_range(0.0, 1.5, 0.05) var curse_glow_strength: float = 0.48
@export_range(0.0, 2.5, 0.05) var toxic_smoke_density: float = 0.95
@export_range(0.0, 2.5, 0.05) var upper_halo_intensity: float = 0.72

var _clock: float = 0.0
var _pose: StringName = &"idle"
var _pose_strength: float = 0.0
var _target_strength: float = 0.0
var _phase_index: int = 0
var _attack_direction: Vector3 = Vector3.BACK
var _base_sprite_position: Vector3 = Vector3(0.0, 3.96, 0.0)
var _base_sprite_scale: Vector3 = Vector3.ONE
var _serpent_material: ShaderMaterial
var _ground_shadow: MeshInstance3D
var _shadow_material: ShaderMaterial
var _throne_aura: MeshInstance3D
var _aura_material: ShaderMaterial
var _upper_halo: MeshInstance3D
var _halo_material: ShaderMaterial
var _smoke_clouds: Array[Dictionary] = []
var _smoke_motes: GPUParticles3D
var _mote_material: ShaderMaterial

@onready var sprite: Sprite3D = $Sprite3D
@onready var _root_mantle: Node3D = $RootMantle


func _ready() -> void:
	_base_sprite_position = sprite.position
	_base_sprite_scale = sprite.scale
	_serpent_material = ShaderMaterial.new()
	_serpent_material.shader = IDLE_SERPENT_SHADER
	sprite.material_override = _serpent_material
	_setup_throne_aura()
	_setup_ground_shadow()
	_setup_upper_halo()
	_setup_toxic_smoke()
	_sync_serpent_shader(0.0)


func _process(delta: float) -> void:
	_clock += delta
	if sprite.texture == IDLE_TEXTURE:
		var idle_time := fposmod(_clock, IDLE_CYCLE_SECONDS)
		if idle_time < IDLE_TAIL_CURL_SECONDS:
			sprite.frame = 0
		elif idle_time < IDLE_BLINK_SECONDS:
			sprite.frame = 1
		elif idle_time < IDLE_TAIL_RETURN_SECONDS:
			sprite.frame = 2
		else:
			sprite.frame = 3
	_pose_strength = move_toward(_pose_strength, _target_strength, delta * POSE_BLEND_SPEED)

	sprite.position = _base_sprite_position
	sprite.scale = _base_sprite_scale
	sprite.rotation.z = 0.0
	sprite.rotation.y = 0.0
	sprite.modulate = Color.WHITE
	_sync_serpent_shader(0.0)
	if _root_mantle.visible:
		_root_mantle.scale.y = maxf(0.05, _pose_strength)


func set_phase(index: int) -> void:
	_phase_index = clampi(index, 0, 2)


func set_pose(pose: StringName, direction: Vector3) -> void:
	_pose = pose
	_attack_direction = direction
	_target_strength = 1.0 if pose == &"mantle" else 0.0
	_root_mantle.visible = pose == &"mantle"
	if _root_mantle.visible:
		_root_mantle.position = direction * 2.35
		_root_mantle.rotation.y = atan2(direction.x, direction.z)
		_root_mantle.scale.y = 0.05
	_set_sprite_texture(IDLE_TEXTURE)


func set_charge(progress: float) -> void:
	var charge := clampf(progress, 0.0, 1.0)
	_target_strength = smoothstep(0.0, 1.0, charge)
	if _pose == &"venom":
		_set_sprite_texture(VENOM_TEXTURE)
		sprite.frame = _venom_frame_for_charge(charge)
		return
	if charge < 0.25:
		_set_sprite_texture(IDLE_TEXTURE)
		return
	match _pose:
		&"tail":
			_set_sprite_texture(TAIL_TEXTURE)
		&"fang":
			_set_sprite_texture(FANG_TEXTURE)
		&"fang_hair":
			_set_sprite_texture(FANG_HAIR_TEXTURE)
		&"hunt":
			_set_sprite_texture(HUNT_TEXTURE)
		_:
			_set_sprite_texture(IDLE_TEXTURE)


func _venom_frame_for_charge(charge: float) -> int:
	if charge < 0.35:
		return 0
	if charge < 0.65:
		return 1
	if charge < 0.9:
		return 2
	return 3


func _set_sprite_texture(next_texture: Texture2D) -> void:
	if sprite.texture == next_texture:
		return
	sprite.texture = next_texture
	if next_texture == IDLE_TEXTURE or next_texture == VENOM_TEXTURE:
		sprite.hframes = 2
		sprite.vframes = 2
		sprite.pixel_size = IDLE_PIXEL_SIZE
	else:
		sprite.hframes = 1
		sprite.vframes = 1
		sprite.pixel_size = POSE_PIXEL_SIZE
	sprite.frame = 0


func _sync_serpent_shader(lean_angle: float) -> void:
	if _serpent_material == null or not is_instance_valid(sprite) or sprite.texture == null:
		return
	var cols := maxi(1, sprite.hframes)
	var rows := maxi(1, sprite.vframes)
	var frame_idx := clampi(sprite.frame, 0, cols * rows - 1)
	var col := frame_idx % cols
	var row := frame_idx / cols
	var uv_size := Vector2(1.0 / float(cols), 1.0 / float(rows))
	var uv_offset := Vector2(float(col) * uv_size.x, float(row) * uv_size.y)
	var idle_weight := 1.0 - _pose_strength if sprite.texture == IDLE_TEXTURE else 0.0
	var glow_color := _phase_glow_color()
	_serpent_material.set_shader_parameter(&"sprite_texture", sprite.texture)
	_serpent_material.set_shader_parameter(&"frame_uv_offset", uv_offset)
	_serpent_material.set_shader_parameter(&"frame_uv_size", uv_size)
	_serpent_material.set_shader_parameter(&"idle_weight", idle_weight)
	_serpent_material.set_shader_parameter(&"sway_speed", idle_sway_speed)
	_serpent_material.set_shader_parameter(&"spine_sway_amplitude", idle_spine_sway)
	_serpent_material.set_shader_parameter(&"coil_breathe_amplitude", idle_coil_breathe)
	_serpent_material.set_shader_parameter(&"hair_writhe_amplitude", idle_hair_writhe)
	_serpent_material.set_shader_parameter(&"lean_angle", lean_angle)
	_serpent_material.set_shader_parameter(&"curse_glow_color", glow_color)
	_serpent_material.set_shader_parameter(
		&"curse_glow_strength", curse_glow_strength + float(_phase_index) * 0.14
	)
	_serpent_material.set_shader_parameter(&"mood_darken", mood_darken)
	_sync_ground_visuals(uv_offset, uv_size)


func _setup_throne_aura() -> void:
	_aura_material = ShaderMaterial.new()
	_aura_material.shader = THRONE_AURA_SHADER
	_aura_material.set_shader_parameter(&"noise_texture", SMOKE_NOISE_TEXTURE)
	var plane := PlaneMesh.new()
	var span := AURA_BASE_SIZE_METERS * maxf(_base_sprite_scale.x, 1.0)
	plane.size = Vector2(span, span)
	_throne_aura = MeshInstance3D.new()
	_throne_aura.name = "ThroneAura"
	_throne_aura.mesh = plane
	_throne_aura.material_override = _aura_material
	_throne_aura.position = Vector3(0.0, _ground_overlay_local_y(0.28), 0.0)
	_throne_aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_throne_aura)


func _setup_ground_shadow() -> void:
	_shadow_material = ShaderMaterial.new()
	_shadow_material.shader = GROUND_SHADOW_SHADER
	_shadow_material.set_shader_parameter(&"shadow_offset_per_meter", GROUND_SHADOW_OFFSET)
	_shadow_material.set_shader_parameter(&"shadow_color", GROUND_SHADOW_COLOR)
	_shadow_material.set_shader_parameter(&"ground_lift_meters", _ground_overlay_local_y(0.29))
	_shadow_material.set_shader_parameter(&"tip_opacity", 0.42)
	_ground_shadow = MeshInstance3D.new()
	_ground_shadow.name = "GroundShadow"
	_ground_shadow.mesh = QuadMesh.new()
	_ground_shadow.material_override = _shadow_material
	_ground_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ground_shadow)


func _ground_overlay_local_y(target_world_y: float) -> float:
	return maxf(0.05, target_world_y - global_position.y)


func _sync_ground_visuals(uv_offset: Vector2, uv_size: Vector2) -> void:
	if _shadow_material != null and is_instance_valid(_ground_shadow):
		var frame_pixels := Vector2(sprite.texture.get_size()) * uv_size
		var width := frame_pixels.x * sprite.pixel_size * _base_sprite_scale.x
		var height := frame_pixels.y * sprite.pixel_size * _base_sprite_scale.y
		var left := _base_sprite_position.x - width * 0.5
		var bottom := maxf(0.0, _base_sprite_position.y - height * 0.5)
		_shadow_material.set_shader_parameter(&"sprite_texture", sprite.texture)
		_shadow_material.set_shader_parameter(
			&"frame_uv", Vector4(uv_offset.x, uv_offset.y, uv_size.x, uv_size.y)
		)
		_shadow_material.set_shader_parameter(&"sprite_rect", Vector4(left, bottom, width, height))
		var tip := GROUND_SHADOW_OFFSET * (bottom + height)
		var base := GROUND_SHADOW_OFFSET * bottom
		var bounds := AABB(Vector3(left, -0.1, 0.0), Vector3(width, 0.2, 0.0))
		for shift: Vector2 in [tip, base]:
			bounds = bounds.merge(
				AABB(Vector3(left + shift.x, -0.1, shift.y), Vector3(width, 0.2, 0.0))
			)
		_ground_shadow.custom_aabb = bounds.grow(0.2)

	if _aura_material != null:
		var aura_color := _phase_aura_color()
		var intensity := 1.05 + float(_phase_index) * 0.28 + _pose_strength * 0.55
		_aura_material.set_shader_parameter(&"curse_color", aura_color)
		_aura_material.set_shader_parameter(&"curse_intensity", intensity)
		_aura_material.set_shader_parameter(
			&"swirl_speed", 0.26 + float(_phase_index) * 0.1 + _pose_strength * 0.22
		)
	_sync_toxic_smoke()


func _setup_upper_halo() -> void:
	var scale_factor := maxf(_base_sprite_scale.x, 1.0)
	_halo_material = ShaderMaterial.new()
	_halo_material.shader = UPPER_HALO_SHADER
	_halo_material.render_priority = -4
	_halo_material.set_shader_parameter(&"noise_texture", SMOKE_NOISE_TEXTURE)
	_halo_material.set_shader_parameter(&"billboard_offset", Vector2(0.0, 1.65 * scale_factor))
	var quad := QuadMesh.new()
	quad.size = Vector2(12.6, 12.6) * scale_factor
	_upper_halo = MeshInstance3D.new()
	_upper_halo.name = "UpperHalo"
	_upper_halo.mesh = quad
	_upper_halo.material_override = _halo_material
	_upper_halo.position = _base_sprite_position
	_upper_halo.extra_cull_margin = 4.0
	_upper_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_upper_halo)


func _setup_toxic_smoke() -> void:
	var scale_factor := maxf(_base_sprite_scale.x, 1.0)
	var floor_y := _ground_overlay_local_y(0.32)
	var specs: Array[Dictionary] = [
		{
			"offset": Vector2(-3.0, 1.85) * scale_factor,
			"size": Vector2(5.6, 4.6) * scale_factor,
			"opacity": 0.48,
			"priority": -3,
			"seed": 1.3,
		},
		{
			"offset": Vector2(3.1, 1.65) * scale_factor,
			"size": Vector2(5.4, 4.4) * scale_factor,
			"opacity": 0.46,
			"priority": -3,
			"seed": 4.7,
		},
		{
			"offset": Vector2(-3.6, -0.35) * scale_factor,
			"size": Vector2(5.0, 4.0) * scale_factor,
			"opacity": 0.46,
			"priority": -2,
			"seed": 8.1,
		},
		{
			"offset": Vector2(3.7, -0.35) * scale_factor,
			"size": Vector2(5.0, 4.0) * scale_factor,
			"opacity": 0.46,
			"priority": -2,
			"seed": 12.6,
		},
	]
	for index in specs.size():
		var spec := specs[index]
		var mat := ShaderMaterial.new()
		mat.shader = SMOKE_CLOUD_SHADER
		mat.render_priority = int(spec["priority"])
		mat.set_shader_parameter(&"noise_texture", SMOKE_NOISE_TEXTURE)
		mat.set_shader_parameter(&"base_cloud_opacity", float(spec["opacity"]))
		mat.set_shader_parameter(&"seed_offset", float(spec["seed"]))
		mat.set_shader_parameter(&"morph_speed", 0.28)
		mat.set_shader_parameter(&"billboard_offset", spec["offset"])
		var quad := QuadMesh.new()
		quad.size = spec["size"] as Vector2
		quad.material = mat
		var node := MeshInstance3D.new()
		node.name = "ToxicSmoke_%d" % index
		node.mesh = quad
		node.position = _base_sprite_position
		node.extra_cull_margin = 4.0
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_smoke_clouds.append({"node": node, "mat": mat, "base_offset": spec["offset"]})

	_setup_toxic_motes(scale_factor, floor_y)


func _setup_toxic_motes(scale_factor: float, _floor_y: float) -> void:
	var particles := GPUParticles3D.new()
	particles.name = "ToxicMotes"
	particles.amount = 56
	particles.lifetime = 3.6
	particles.preprocess = 3.0
	particles.local_coords = true
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.position = Vector3(0.0, _base_sprite_position.y + 0.6 * scale_factor, 0.0)
	particles.visibility_aabb = AABB(
		Vector3(-6.5 * scale_factor, -5.5 * scale_factor, -4.5 * scale_factor),
		Vector3(13.0 * scale_factor, 12.0 * scale_factor, 9.0 * scale_factor)
	)
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(
		4.3 * scale_factor, 3.4 * scale_factor, 1.6 * scale_factor
	)
	process.direction = Vector3.UP
	process.spread = 32.0
	process.initial_velocity_min = 0.25
	process.initial_velocity_max = 0.72
	process.gravity = Vector3(0.0, 0.14, 0.0)
	process.tangential_accel_min = -0.45
	process.tangential_accel_max = 0.45
	process.scale_min = 0.75
	process.scale_max = 1.55
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
	grad.colors = PackedColorArray(
		[
			Color(1.0, 1.0, 1.0, 0.0),
			Color(1.0, 1.0, 1.0, 0.72),
			Color(1.0, 1.0, 1.0, 0.55),
			Color(1.0, 1.0, 1.0, 0.0),
		]
	)
	var ramp := GradientTexture1D.new()
	ramp.gradient = grad
	process.color_ramp = ramp
	particles.process_material = process

	_mote_material = ShaderMaterial.new()
	_mote_material.shader = MOTE_SHADER
	_mote_material.render_priority = 3
	_mote_material.set_shader_parameter(&"mote_texture", MOTE_TEXTURE)
	_mote_material.set_shader_parameter(&"use_fog_field", 0.0)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.42, 0.42) * scale_factor
	quad.material = _mote_material
	particles.draw_pass_1 = quad
	particles.emitting = true
	add_child(particles)
	_smoke_motes = particles


func _sync_toxic_smoke() -> void:
	var smoke_lit := Color(0.56, 0.92, 0.44, 1.0)
	var smoke_shadow := Color(0.09, 0.24, 0.15, 1.0)
	var mote_tint := Color(0.62, 1.0, 0.30, 0.94)
	if _phase_index >= 2:
		smoke_lit = Color(0.95, 0.32, 0.36, 1.0)
		smoke_shadow = Color(0.18, 0.04, 0.08, 1.0)
		mote_tint = Color(1.0, 0.30, 0.26, 0.96)
	elif _phase_index == 1:
		smoke_lit = Color(0.64, 1.0, 0.40, 1.0)
		smoke_shadow = Color(0.11, 0.28, 0.16, 1.0)
		mote_tint = Color(0.72, 1.0, 0.36, 0.96)
	var density := toxic_smoke_density * (1.0 + float(_phase_index) * 0.18 + _pose_strength * 0.25)
	for index in _smoke_clouds.size():
		var entry := _smoke_clouds[index]
		var mat := entry["mat"] as ShaderMaterial
		var base_offset := entry["base_offset"] as Vector2
		var phase := float(index) * 1.37
		if mat != null:
			var drift := Vector2(
				sin(_clock * 0.55 + phase) * 0.35, cos(_clock * 0.42 + phase) * 0.16
			)
			mat.set_shader_parameter(&"billboard_offset", base_offset + drift)
			mat.set_shader_parameter(&"fog_color", smoke_lit)
			mat.set_shader_parameter(&"fog_shadow_color", smoke_shadow)
			mat.set_shader_parameter(&"fog_density", density)
			mat.set_shader_parameter(&"fog_time", _clock)
	if _mote_material != null:
		_mote_material.set_shader_parameter(&"mote_color", mote_tint)
	if is_instance_valid(_smoke_motes):
		_smoke_motes.emitting = toxic_smoke_density > 0.01
	if _halo_material != null:
		var halo_core := Color(0.54, 1.0, 0.34, 0.76)
		var halo_outer := Color(0.16, 0.56, 0.24, 0.60)
		var halo_eclipse := Color(0.02, 0.05, 0.04, 0.64)
		if _phase_index >= 2:
			halo_core = Color(1.0, 0.28, 0.22, 0.86)
			halo_outer = Color(0.62, 0.08, 0.16, 0.72)
			halo_eclipse = Color(0.06, 0.02, 0.04, 0.70)
		elif _phase_index == 1:
			halo_core = Color(0.62, 1.0, 0.40, 0.82)
			halo_outer = Color(0.22, 0.72, 0.26, 0.68)
		var halo_strength := (
			upper_halo_intensity * (1.0 + float(_phase_index) * 0.26 + _pose_strength * 0.45)
		)
		_halo_material.set_shader_parameter(&"core_color", halo_core)
		_halo_material.set_shader_parameter(&"outer_color", halo_outer)
		_halo_material.set_shader_parameter(&"eclipse_color", halo_eclipse)
		_halo_material.set_shader_parameter(&"halo_intensity", halo_strength)
		_halo_material.set_shader_parameter(
			&"spin_speed", 0.24 + float(_phase_index) * 0.1 + _pose_strength * 0.2
		)


func _phase_glow_color() -> Color:
	if _phase_index >= 2:
		return Color(1.0, 0.22, 0.18, 1.0)
	if _phase_index == 1:
		return Color(0.52, 1.0, 0.22, 1.0)
	return Color(0.45, 1.0, 0.16, 1.0)


func _phase_aura_color() -> Color:
	if _phase_index >= 2:
		return Color(0.84, 0.14, 0.12, 0.68)
	if _phase_index == 1:
		return Color(0.32, 0.88, 0.16, 0.62)
	return Color(0.20, 0.68, 0.14, 0.50)
