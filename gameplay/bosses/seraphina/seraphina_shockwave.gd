class_name SeraphinaShockwave
extends Node3D
## Clear wave running along the ground from slams, landings and stomps. Damage is optional.

signal finished(wave: SeraphinaShockwave)

const WAVE_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_clear_wave.gdshader")
const PLAYER_GROUP := &"player"
# The wave hurts between its front and this far behind it, which is also what is drawn.
const BAND_METERS := 0.9
const RING_GROUND_Y := 0.06
const RENDER_PRIORITY := 111
const RIPPLE_FADE := 0.7
const MAX_JUMP_CLEARANCE_METERS := 1.1

# Up to here the wave is only a faint ripple. It rises where the warning was painted.
var harmless_radius := 0.0

var _owner_node: Node
var _spawn_world_pos: Vector3
var _start_radius: float = 1.2
var _end_radius: float = 7.5
var _duration_seconds: float = 0.45
var _elapsed_seconds: float = 0.0
var _damage_hp: float = 1.0
var _hit_done: bool = false
var _closing: bool = false

var _ring_material: ShaderMaterial


func setup(
	owner_node: Node,
	origin: Vector3,
	start_radius: float,
	end_radius: float,
	duration_seconds: float,
	damage_hp: float,
) -> void:
	_owner_node = owner_node
	_spawn_world_pos = origin
	if is_inside_tree():
		global_position = origin
	_start_radius = maxf(0.4, start_radius)
	_end_radius = maxf(_start_radius + 0.5, end_radius)
	_duration_seconds = maxf(0.15, duration_seconds)
	_damage_hp = maxf(0.0, damage_hp)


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
	_ring_material.set_shader_parameter(&"front_meters", cur_radius)
	var harmful := cur_radius > harmless_radius
	_ring_material.set_shader_parameter(&"fade", progress * progress if harmful else RIPPLE_FADE)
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
	_ring_material = ShaderMaterial.new()
	_ring_material.shader = WAVE_SHADER
	_ring_material.render_priority = RENDER_PRIORITY
	_ring_material.set_shader_parameter(&"band_meters", BAND_METERS)
	_ring_material.set_shader_parameter(&"front_meters", _start_radius)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * _end_radius * 2.0
	var ring := MeshInstance3D.new()
	ring.name = "ShockwaveRing"
	ring.mesh = plane
	ring.material_override = _ring_material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = Vector3(0.0, RING_GROUND_Y, 0.0)
	add_child(ring)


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
		if (planar_dist > cur_radius or planar_dist < cur_radius - BAND_METERS
				or planar_dist < harmless_radius):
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
