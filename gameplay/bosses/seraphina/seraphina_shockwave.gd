class_name SeraphinaShockwave
extends Node3D
## Expanding ground shockwave ring emitted on Seraphina's spring-leap landing and heavy slams.

signal finished(wave: SeraphinaShockwave)

const PLAYER_GROUP := &"player"
const RING_SEGMENTS := 36
const RING_INNER_FRAC := 0.78
const RING_HALF_BAND_METERS := 0.85
const RING_GROUND_Y := 0.06
const MAX_JUMP_CLEARANCE_METERS := 1.1

var _owner_node: Node
var _spawn_world_pos: Vector3
var _start_radius: float = 1.2
var _end_radius: float = 7.5
var _duration_seconds: float = 0.45
var _elapsed_seconds: float = 0.0
var _damage_hp: float = 1.0
var _base_color: Color = Color(0.32, 0.96, 0.48, 0.85)
var _hit_done: bool = false
var _closing: bool = false

var _ring_mesh: MeshInstance3D
var _ring_material: StandardMaterial3D


func setup(
	owner_node: Node,
	origin: Vector3,
	start_radius: float,
	end_radius: float,
	duration_seconds: float,
	damage_hp: float,
	color: Color,
) -> void:
	_owner_node = owner_node
	_spawn_world_pos = origin
	if is_inside_tree():
		global_position = origin
	_start_radius = maxf(0.4, start_radius)
	_end_radius = maxf(_start_radius + 0.5, end_radius)
	_duration_seconds = maxf(0.15, duration_seconds)
	_damage_hp = maxf(0.0, damage_hp)
	_base_color = color


func _ready() -> void:
	global_position = _spawn_world_pos
	add_to_group(TimeDilation.GROUP)
	_build_ring_visual()


func _physics_process(delta: float) -> void:
	if _closing:
		return
	_elapsed_seconds += maxf(delta, 0.0)
	var progress := clampf(_elapsed_seconds / _duration_seconds, 0.0, 1.0)
	var eased := 1.0 - pow(1.0 - progress, 2.2)
	var cur_radius := lerpf(_start_radius, _end_radius, eased)
	if is_instance_valid(_ring_mesh):
		_ring_mesh.scale = Vector3(cur_radius, 1.0, cur_radius)
	if is_instance_valid(_ring_material):
		_ring_material.albedo_color.a = _base_color.a * (1.0 - progress)
	_check_ring_hit(cur_radius)
	if progress >= 1.0:
		cancel()


func cancel() -> void:
	if _closing:
		return
	_closing = true
	finished.emit(self)
	queue_free()


func _build_ring_visual() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(RING_SEGMENTS):
		var a0 := float(i) / float(RING_SEGMENTS) * TAU
		var a1 := float(i + 1) / float(RING_SEGMENTS) * TAU
		var in0 := Vector3(cos(a0) * RING_INNER_FRAC, 0.0, sin(a0) * RING_INNER_FRAC)
		var out0 := Vector3(cos(a0), 0.0, sin(a0))
		var out1 := Vector3(cos(a1), 0.0, sin(a1))
		var in1 := Vector3(cos(a1) * RING_INNER_FRAC, 0.0, sin(a1) * RING_INNER_FRAC)
		_add_quad(st, in0, out0, out1, in1)

	_ring_material = StandardMaterial3D.new()
	_ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ring_material.albedo_color = _base_color

	_ring_mesh = MeshInstance3D.new()
	_ring_mesh.name = "ShockwaveRing"
	_ring_mesh.mesh = st.commit()
	_ring_mesh.material_override = _ring_material
	_ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring_mesh.position = Vector3(0.0, RING_GROUND_Y, 0.0)
	_ring_mesh.scale = Vector3(_start_radius, 1.0, _start_radius)
	add_child(_ring_mesh)


func _check_ring_hit(cur_radius: float) -> void:
	if _hit_done or _damage_hp <= 0.0 or not is_inside_tree():
		return
	for node: Node in get_tree().get_nodes_in_group(PLAYER_GROUP):
		var player := node as Node3D
		if player == null or not is_instance_valid(player):
			continue
		if player.global_position.y > global_position.y + MAX_JUMP_CLEARANCE_METERS:
			continue
		var planar_dist := (
			Vector2(
				player.global_position.x - global_position.x,
				player.global_position.z - global_position.z
			)
			. length()
		)
		if absf(planar_dist - cur_radius) > RING_HALF_BAND_METERS:
			continue
		_hit_done = true
		var ctx := DamageContext.new()
		ctx.source = _owner_node if is_instance_valid(_owner_node) else self
		ctx.source_team = CombatTeams.ENEMY
		ctx.base_amount_hp = _damage_hp
		ctx.amount_hp = _damage_hp
		ctx.tag = &"seraphina_shockwave"
		ctx.origin = global_position
		ctx.knockback_multiplier = 0.85
		var hurt := player.get_node_or_null("HurtBox") as HurtBox
		if hurt != null:
			hurt.take_damage(ctx)
		elif player.has_method("receive_damage"):
			player.receive_damage(ctx)
		break


func _add_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for v: Vector3 in [a, b, c, a, c, d]:
		st.set_normal(Vector3.UP)
		st.add_vertex(v)
