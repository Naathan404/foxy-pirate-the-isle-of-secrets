class_name SeraphinaShedDecoy
extends Node3D
## Shed serpent skin husk that bursts into green toxic mist applying slow and green dizzy status.

signal cleared(decoy: SeraphinaShedDecoy)

const GROUND_MIST_SHADER := preload("res://gameplay/enemies/mushroom/spore_ground_mist.gdshader")
const SMOKE_TEXTURE := preload("res://assets/sprites/effects/smoke/smoke_04.png")
const TAIL_MESH := preload("res://gameplay/bosses/seraphina/seraphina_tail_mesh.gd")
const TAIL_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_body_scale.gdshader")

const PLAYER_GROUP := &"player"
const HUSK_SEGMENT_COUNT := 32
const HUSK_CENTER_HEIGHT_METERS := 0.55
const HUSK_START_RADIUS_METERS := 0.55
const HUSK_END_RADIUS_METERS := 0.30
const HUSK_VISIBLE_CEILING_METERS := 10.0
const HUSK_TINT := Color(0.72, 0.84, 0.72, 0.62)
const MIST_OUTER_COLOR := Color(0.14, 0.50, 0.24, 1.0)
const MIST_CORE_COLOR := Color(0.36, 0.94, 0.46, 1.0)
const MIST_OPACITY := 0.78
const STATUS_TICK_INTERVAL := 0.90
const SNARE_DURATION := 1.60
const SNARE_SPEED_MULT := 0.62
const DIZZY_DURATION := 1.25
const DIZZY_WAVE_STRENGTH := 0.72
const DIZZY_GREEN_WAVE := Color(0.20, 0.84, 0.34, 1.0)
const DIZZY_GREEN_GLOW := Color(0.58, 1.0, 0.44, 1.0)
const MIST_LIGHT_DAMAGE_HP := 0.25

var _owner_node: Node
var _spawn_world_pos: Vector3
var _mist_radius: float = 3.6
var _mist_duration: float = 5.0
var _husk_delay: float = 1.2
var _elapsed: float = 0.0
var _mist_active: bool = false
var _closing: bool = false
var _tick_cooldown: float = 0.0

var _husk_root: Node3D
var _mist_plane: MeshInstance3D
var _mist_material: ShaderMaterial
var _smoke_particles: CPUParticles3D


func setup(
	owner_node: Node,
	world_pos: Vector3,
	mist_radius: float = 3.6,
	mist_duration: float = 5.0,
	husk_delay: float = 1.2,
) -> void:
	_owner_node = owner_node
	_spawn_world_pos = world_pos
	if is_inside_tree():
		global_position = world_pos
	_mist_radius = maxf(1.5, mist_radius)
	_mist_duration = maxf(1.0, mist_duration)
	_husk_delay = maxf(0.2, husk_delay)


func _ready() -> void:
	global_position = _spawn_world_pos
	add_to_group(TimeDilation.GROUP)
	_build_husk_visual()
	_build_green_mist_visual()


func _physics_process(delta: float) -> void:
	if _closing:
		return
	var step := maxf(delta, 0.0)
	_elapsed += step
	if not _mist_active:
		if is_instance_valid(_husk_root):
			_husk_root.position.x = sin(_elapsed * 32.0) * 0.05 * (_elapsed / _husk_delay)
		if _elapsed >= _husk_delay:
			_activate_green_mist()
		return

	var mist_elapsed := _elapsed - _husk_delay
	var remaining := maxf(0.0, _mist_duration - mist_elapsed)
	if is_instance_valid(_mist_material):
		var ramp_in := clampf(mist_elapsed / 0.35, 0.0, 1.0)
		var fade_out := clampf(remaining / 0.75, 0.0, 1.0)
		_mist_material.set_shader_parameter(&"opacity", MIST_OPACITY * ramp_in * fade_out)

	_tick_cooldown -= step
	if _tick_cooldown <= 0.0:
		_tick_cooldown += STATUS_TICK_INTERVAL
		_pulse_mist_status()

	if mist_elapsed >= _mist_duration:
		cancel()


func is_mist_active() -> bool:
	return _mist_active and not _closing


func cancel() -> void:
	if _closing:
		return
	_closing = true
	if is_instance_valid(_smoke_particles):
		_smoke_particles.emitting = false
	cleared.emit(self)
	queue_free()


func _activate_green_mist() -> void:
	_mist_active = true
	_tick_cooldown = STATUS_TICK_INTERVAL
	if is_instance_valid(_husk_root):
		_husk_root.visible = false
	if is_instance_valid(_mist_plane):
		_mist_plane.visible = true
	if is_instance_valid(_smoke_particles):
		_smoke_particles.emitting = true
	_pulse_mist_status()


func _pulse_mist_status() -> void:
	if not is_inside_tree():
		return
	for node: Node in get_tree().get_nodes_in_group(PLAYER_GROUP):
		var player := node as Player
		if player == null or not is_instance_valid(player) or player.dead:
			continue
		var planar := (
			Vector2(
				player.global_position.x - global_position.x,
				player.global_position.z - global_position.z
			)
			. length()
		)
		if planar <= _mist_radius:
			_apply_mist_status(player)


func _apply_mist_status(player: Player) -> void:
	player.apply_snare(SNARE_DURATION, SNARE_SPEED_MULT)
	player.apply_dizzy(DIZZY_DURATION)
	player.apply_dizzy_wave(SNARE_DURATION, DIZZY_WAVE_STRENGTH, DIZZY_GREEN_WAVE, DIZZY_GREEN_GLOW)
	# Future blind-system hook: call player blind API here once integrated into Player.
	var ctx := DamageContext.new()
	ctx.source = _owner_node if is_instance_valid(_owner_node) else self
	ctx.source_team = CombatTeams.ENEMY
	ctx.base_amount_hp = MIST_LIGHT_DAMAGE_HP
	ctx.amount_hp = MIST_LIGHT_DAMAGE_HP
	ctx.tag = &"seraphina_mist"
	ctx.origin = global_position
	ctx.knockback_multiplier = 0.0
	var hurt := player.get_node_or_null("HurtBox") as HurtBox
	if hurt != null:
		hurt.take_damage(ctx)
	elif player.has_method("receive_damage"):
		player.receive_damage(ctx)


func _build_husk_visual() -> void:
	_husk_root = Node3D.new()
	_husk_root.name = "ShedHusk"
	add_child(_husk_root)
	var points := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i: int in range(HUSK_SEGMENT_COUNT):
		var frac := float(i) / float(HUSK_SEGMENT_COUNT - 1)
		var theta := frac * TAU * 1.35
		var rad := lerpf(0.45, 1.35, frac)
		points.append(Vector3(sin(theta) * rad, HUSK_CENTER_HEIGHT_METERS, cos(theta) * rad))
		radii.append(lerpf(HUSK_START_RADIUS_METERS, HUSK_END_RADIUS_METERS, frac))
	var mesh := ArrayMesh.new()
	TAIL_MESH.update(mesh, points, radii, HUSK_VISIBLE_CEILING_METERS, false)
	var mat := ShaderMaterial.new()
	mat.shader = TAIL_SHADER
	mat.set_shader_parameter(&"body_color", HUSK_TINT)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = mat
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_husk_root.add_child(visual)


func _build_green_mist_visual() -> void:
	_mist_material = ShaderMaterial.new()
	_mist_material.shader = GROUND_MIST_SHADER
	_mist_material.set_shader_parameter(&"outer_mist_color", MIST_OUTER_COLOR)
	_mist_material.set_shader_parameter(&"spore_core_color", MIST_CORE_COLOR)
	_mist_material.set_shader_parameter(&"opacity", 0.0)
	_mist_material.set_shader_parameter(&"drift_speed", 0.22)
	_mist_material.set_shader_parameter(&"seed_offset", randf() * 12.0)

	var plane := PlaneMesh.new()
	plane.size = Vector2(_mist_radius * 2.0, _mist_radius * 2.0)
	_mist_plane = MeshInstance3D.new()
	_mist_plane.name = "GreenToxicMist"
	_mist_plane.mesh = plane
	_mist_plane.material_override = _mist_material
	_mist_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mist_plane.position = Vector3(0.0, 0.045, 0.0)
	_mist_plane.visible = false
	add_child(_mist_plane)

	_smoke_particles = CPUParticles3D.new()
	_smoke_particles.name = "GreenMistSmoke"
	_smoke_particles.amount = 22
	_smoke_particles.lifetime = 1.4
	_smoke_particles.emitting = false
	_smoke_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_smoke_particles.emission_ring_axis = Vector3.UP
	_smoke_particles.emission_ring_radius = _mist_radius * 0.75
	_smoke_particles.emission_ring_inner_radius = 0.35
	_smoke_particles.emission_ring_height = 0.25
	_smoke_particles.direction = Vector3.UP
	_smoke_particles.spread = 32.0
	_smoke_particles.gravity = Vector3(0.0, 0.35, 0.0)
	_smoke_particles.initial_velocity_min = 0.25
	_smoke_particles.initial_velocity_max = 0.65
	_smoke_particles.scale_amount_min = 0.7
	_smoke_particles.scale_amount_max = 1.25
	var grad := Gradient.new()
	grad.colors = PackedColorArray(
		[
			Color(0.32, 0.92, 0.44, 0.42),
			Color(0.16, 0.56, 0.26, 0.0),
		]
	)
	_smoke_particles.color_ramp = grad
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = SMOKE_TEXTURE
	var quad := QuadMesh.new()
	quad.size = Vector2(1.05, 1.05)
	quad.material = mat
	_smoke_particles.mesh = quad
	add_child(_smoke_particles)


