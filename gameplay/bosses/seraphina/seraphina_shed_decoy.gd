class_name SeraphinaShedDecoy
extends Node3D
## The skin Seraphina leaves at the hole she dives into. It bursts into toxic mist that hides
## her, slows and dizzies.

signal cleared(decoy: SeraphinaShedDecoy)

const MIST_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_shed_mist.gdshader")
const MIST := preload("res://gameplay/bosses/seraphina/seraphina_mist_vfx.gd")

const PLAYER_GROUP := &"player"
const APPEAR_SECONDS := 0.40
const HUSK_HURTBOX_RADIUS_METERS := 1.35
const HUSK_HURTBOX_HEIGHT_METERS := 1.60
const MIST_BURST_SECONDS := 0.30
const MIST_FADE_SECONDS := 0.75
# Above the mud and fog painted on the ground.
const MIST_RENDER_PRIORITY := 2
const MIST_LIFT_METERS := 0.06
const PUFF_COUNT := 34
const PUFF_SECONDS := 1.7
const PUFF_COLOR := Color(0.40, 0.92, 0.34, 0.50)
const PUFF_END_COLOR := Color(0.10, 0.42, 0.18, 0.0)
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

var _husk: SeraphinaShedHusk
var _husk_hurtbox: HurtBox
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
	_build_hurtbox()
	_build_green_mist_visual()


func _physics_process(delta: float) -> void:
	if _closing:
		return
	var step := maxf(delta, 0.0)
	_elapsed += step
	if not _mist_active:
		_show_warning()
		if _elapsed >= _husk_delay:
			_activate_green_mist()
		return

	var mist_elapsed := _elapsed - _husk_delay
	var remaining := maxf(0.0, _mist_duration - mist_elapsed)
	if is_instance_valid(_mist_material):
		_mist_material.set_shader_parameter(
			&"burst", smoothstep(0.0, MIST_BURST_SECONDS, mist_elapsed)
		)
		_mist_material.set_shader_parameter(
			&"opacity", clampf(remaining / MIST_FADE_SECONDS, 0.0, 1.0)
		)
	if is_instance_valid(_smoke_particles) and remaining < PUFF_SECONDS * 0.5:
		_smoke_particles.emitting = false

	_tick_cooldown -= step
	if _tick_cooldown <= 0.0:
		_tick_cooldown += STATUS_TICK_INTERVAL
		_pulse_mist_status()

	if mist_elapsed >= _mist_duration:
		cancel()


func wear_skin(
	points: PackedVector3Array, radii: PackedFloat32Array, phase_index: int
) -> void:
	## Leaves a copy of the whole body where it lies now. The living body slides on without it.
	_husk = SeraphinaShedHusk.new()
	add_child(_husk)
	_husk.wear(points, radii, phase_index)


func is_mist_active() -> bool:
	return _mist_active and not _closing


func receive_damage(damage: DamageContext) -> float:
	if _closing or _mist_active or damage == null or damage.amount_hp <= 0.0:
		return 0.0
	if damage.source_team != CombatTeams.PLAYER:
		return 0.0
	_activate_green_mist()
	return damage.amount_hp


func cancel() -> void:
	if _closing:
		return
	_closing = true
	_disable_husk_hurtbox()
	if is_instance_valid(_smoke_particles):
		_smoke_particles.emitting = false
	cleared.emit(self)
	queue_free()


func _activate_green_mist() -> void:
	_mist_active = true
	# A blow can burst the skin early. The mist then starts from this moment.
	_husk_delay = _elapsed
	_tick_cooldown = STATUS_TICK_INTERVAL
	_disable_husk_hurtbox()
	if is_instance_valid(_husk):
		_husk.crumble()
	if is_instance_valid(_smoke_particles):
		_smoke_particles.emitting = true
	_pulse_mist_status()


func _show_warning() -> void:
	_mist_material.set_shader_parameter(&"opacity", smoothstep(0.0, APPEAR_SECONDS, _elapsed))
	_mist_material.set_shader_parameter(&"charge", clampf(_elapsed / _husk_delay, 0.0, 1.0))


func _disable_husk_hurtbox() -> void:
	if is_instance_valid(_husk_hurtbox):
		_husk_hurtbox.enabled = false
		_husk_hurtbox.set_deferred(&"monitorable", false)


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


func _build_hurtbox() -> void:
	_husk_hurtbox = HurtBox.new()
	_husk_hurtbox.name = "ShedHuskHurtBox"
	_husk_hurtbox.actor = self
	_husk_hurtbox.team = CombatTeams.ENEMY
	_husk_hurtbox.collision_layer = CombatLayers.ENEMY_HURTBOX
	_husk_hurtbox.collision_mask = CombatLayers.PLAYER_ATTACK
	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = HUSK_HURTBOX_RADIUS_METERS
	cyl.height = HUSK_HURTBOX_HEIGHT_METERS
	col.shape = cyl
	col.position = Vector3(0.0, HUSK_HURTBOX_HEIGHT_METERS * 0.5, 0.0)
	_husk_hurtbox.add_child(col)
	add_child(_husk_hurtbox)


func _build_green_mist_visual() -> void:
	_mist_material = ShaderMaterial.new()
	_mist_material.shader = MIST_SHADER
	_mist_material.render_priority = MIST_RENDER_PRIORITY
	_mist_material.set_shader_parameter(&"opacity", 0.0)
	_mist_material.set_shader_parameter(&"radius_meters", _mist_radius)
	_mist_material.set_shader_parameter(&"seed_offset", randf() * 12.0)

	var plane := PlaneMesh.new()
	plane.size = Vector2(_mist_radius * 2.0, _mist_radius * 2.0)
	_mist_plane = MeshInstance3D.new()
	_mist_plane.name = "GreenToxicMist"
	_mist_plane.mesh = plane
	_mist_plane.material_override = _mist_material
	_mist_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mist_plane.position = Vector3(0.0, MIST_LIFT_METERS, 0.0)
	add_child(_mist_plane)

	_smoke_particles = CPUParticles3D.new()
	_smoke_particles.name = "GreenMistSmoke"
	_smoke_particles.amount = PUFF_COUNT
	_smoke_particles.lifetime = PUFF_SECONDS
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
		[Color(PUFF_COLOR, 0.0), PUFF_COLOR, PUFF_END_COLOR]
	)
	grad.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	_smoke_particles.color_ramp = grad
	_smoke_particles.mesh = MIST.puff_mesh()
	add_child(_smoke_particles)
