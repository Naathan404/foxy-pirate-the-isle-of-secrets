class_name SeraphinaCursedVine
extends Node3D
## Breakable violet-emerald cursed vine summoned by Seraphina that spits slow venom orbs.

signal cleared(vine: SeraphinaCursedVine)

const ELITE_ROOTS_SHEET := preload(
	"res://assets/sprites/enemies/venom_vine/venom_vine_elite_roots.png"
)
const ROOT_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_cursed_root.gdshader")
const IMPACT := preload("res://gameplay/bosses/seraphina/seraphina_impact_vfx.gd")
const MIST := preload("res://gameplay/bosses/seraphina/seraphina_mist_vfx.gd")
const PROJECTILE_SCRIPT := preload("res://gameplay/enemies/venom_vine/venom_pool_projectile.gd")
const FEEDBACK := preload("res://gameplay/bosses/seraphina/seraphina_feedback.gd")

const PLAYER_GROUP := &"player"
const HITS_TO_BREAK := 2
const FRAME_SIZE_METERS := 5.4
# The soil line of every frame sits a little above the bottom edge of the picture.
const FRAME_SOIL_HEIGHT_METERS := 0.40
const HURTBOX_RADIUS_METERS := 1.30
const HURTBOX_HEIGHT_METERS := 3.0
const FRAME_CHARGE := 2
const FRAME_MOUND := 4
const FRAME_EMERGE := 5
const FRAME_PEAK := 6
const FRAME_RETRACT := 7
const MOUND_SECONDS := 0.22
const EMERGE_SECONDS := 0.46
const GROW_SECONDS := 0.30
const GROW_OVERSHOOT := 0.22
const RETRACT_SECONDS := 0.34
const RECOIL_SQUASH := 0.26
const RECOIL_DECAY_PER_SEC := 3.4
const RECOIL_BOUNCES_PER_SECOND := 3.2
const CRACK_RADIUS_METERS := 3.4
const CRACK_COLOR := Color(0.28, 0.96, 0.38, 1.0)
const DUST_RADIUS_METERS := 2.6
const IDLE_VENOM := 0.55
const CHARGE_VENOM := 1.8
const VENOM_BLEND_PER_SEC := 6.0
const FIRST_SHOT_DELAY_SECONDS := 1.6
const SHOT_INTERVAL_SECONDS := 3.2
const SHOT_CUE_SECONDS := 0.55
const SHOT_FLIGHT_SECONDS := 0.78
const MOUTH_HEIGHT_METERS := 2.6
const SHOT_ARC_HEIGHT_METERS := 2.4
const MIN_SHOT_RANGE_METERS := 1.2
const FLASH_DECAY_PER_SEC := 6.0
const POOL_CFG := {
	"pool_radius": 1.35,
	"pool_duration_seconds": 3.5,
	"tick_interval_seconds": 0.9,
	"tick_damage_hp": 0.25,
	"snare_slow_ratio": 0.0,
	"allow_dash_cancel": true,
	"allow_visual_upgrade": false,
}

var _owner_node: Node
var _spawn_world_pos: Vector3 = Vector3.ZERO
var _lifetime_seconds: float = 11.0
var _damage_hp: float = 1.5
var _hits_remaining: int = HITS_TO_BREAK
var _elapsed: float = 0.0
var _shot_timer: float = FIRST_SHOT_DELAY_SECONDS
var _cue_active: bool = false
var _closing: bool = false
var _retract_left: float = 0.0
var _flash_amount: float = 0.0
var _recoil := 0.0
var _venom := 0.0
var _root: MeshInstance3D
var _root_material: ShaderMaterial
var _crack_material: ShaderMaterial
var _hurtbox: HurtBox
var _projectiles: Array[VenomPoolProjectile] = []


func setup(
	owner_node: Node,
	world_pos: Vector3,
	lifetime_seconds: float = 11.0,
	damage_hp: float = 1.5,
) -> void:
	_owner_node = owner_node
	_spawn_world_pos = world_pos
	_lifetime_seconds = maxf(2.0, lifetime_seconds)
	_damage_hp = maxf(0.5, damage_hp)
	_hits_remaining = HITS_TO_BREAK
	if is_inside_tree():
		global_position = world_pos


func _ready() -> void:
	global_position = _spawn_world_pos
	add_to_group(TimeDilation.GROUP)
	_build_visual()
	_build_hurtbox()


func _physics_process(delta: float) -> void:
	var step := maxf(delta, 0.0)
	if _closing:
		_retract_left -= step
		_animate_retreat(clampf(_retract_left / RETRACT_SECONDS, 0.0, 1.0), step)
		if _retract_left <= 0.0:
			queue_free()
		return
	_elapsed += step
	_animate_growth(step)
	if _elapsed >= _lifetime_seconds:
		cancel()
		return
	_shot_timer -= step
	if not _cue_active and _shot_timer <= SHOT_CUE_SECONDS:
		_cue_active = true
		FEEDBACK.play_vine_cue(self, global_position)
	if _shot_timer <= 0.0:
		_cue_active = false
		_shot_timer = SHOT_INTERVAL_SECONDS
		_fire_venom_orb()


func receive_damage(damage: DamageContext) -> float:
	if _closing or damage == null or damage.amount_hp <= 0.0:
		return 0.0
	if damage.source_team != CombatTeams.PLAYER:
		return 0.0
	_hits_remaining -= 1
	_flash_amount = 1.0
	_recoil = 1.0
	if _hits_remaining <= 0:
		FEEDBACK.play_vine_death(self, global_position)
		cancel()
	return damage.amount_hp


func get_hits_remaining() -> int:
	return _hits_remaining


func cancel() -> void:
	if _closing:
		return
	_closing = true
	_retract_left = RETRACT_SECONDS
	if is_instance_valid(_hurtbox):
		_hurtbox.enabled = false
		_hurtbox.set_deferred(&"monitorable", false)
	if is_instance_valid(_root_material):
		_root_material.set_shader_parameter(&"frame", FRAME_RETRACT)
	MIST.mist_burst(get_parent(), global_position, DUST_RADIUS_METERS)
	while not _projectiles.is_empty():
		var proj := _projectiles.pop_back() as VenomPoolProjectile
		if is_instance_valid(proj):
			proj.cancel()
	cleared.emit(self)
	if not is_inside_tree():
		queue_free()


func _build_visual() -> void:
	_root_material = ShaderMaterial.new()
	_root_material.shader = ROOT_SHADER
	_root_material.set_shader_parameter(&"sheet", ELITE_ROOTS_SHEET)
	_root_material.set_shader_parameter(&"frame", FRAME_MOUND)
	_root_material.set_shader_parameter(&"sway_phase", randf() * TAU)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * FRAME_SIZE_METERS
	quad.center_offset.y = FRAME_SIZE_METERS * 0.5 - FRAME_SOIL_HEIGHT_METERS
	_root = MeshInstance3D.new()
	_root.name = "CursedRoot"
	_root.mesh = quad
	_root.material_override = _root_material
	_root.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shader sways the root outside of its quad.
	_root.extra_cull_margin = FRAME_SIZE_METERS * 0.25
	add_child(_root)
	var cracks := IMPACT.add_cracks(self, global_position, CRACK_RADIUS_METERS, CRACK_COLOR)
	_crack_material = cracks.material_override as ShaderMaterial
	MIST.mist_burst(get_parent(), global_position, DUST_RADIUS_METERS)


func _build_hurtbox() -> void:
	_hurtbox = HurtBox.new()
	_hurtbox.name = "CursedVineHurtBox"
	_hurtbox.actor = self
	_hurtbox.team = CombatTeams.ENEMY
	_hurtbox.collision_layer = CombatLayers.ENEMY_HURTBOX
	_hurtbox.collision_mask = CombatLayers.PLAYER_ATTACK
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = HURTBOX_RADIUS_METERS
	cyl.height = HURTBOX_HEIGHT_METERS
	shape.shape = cyl
	shape.position = Vector3(0.0, HURTBOX_HEIGHT_METERS * 0.5, 0.0)
	_hurtbox.add_child(shape)
	add_child(_hurtbox)


func _animate_growth(step: float) -> void:
	var frame := FRAME_CHARGE if _cue_active else FRAME_PEAK
	if _elapsed < EMERGE_SECONDS:
		frame = FRAME_MOUND if _elapsed < MOUND_SECONDS else FRAME_EMERGE
	_root_material.set_shader_parameter(&"frame", frame)
	# Shoots up past its full height, then settles.
	var grown := clampf((_elapsed - MOUND_SECONDS) / GROW_SECONDS, 0.0, 1.0)
	var height := lerpf(0.55, 1.0, grown) + sin(grown * PI) * GROW_OVERSHOOT
	_recoil = maxf(0.0, _recoil - step * RECOIL_DECAY_PER_SEC)
	var recoil_age := (1.0 - _recoil) / RECOIL_DECAY_PER_SEC
	var bounce := _recoil * cos(recoil_age * TAU * RECOIL_BOUNCES_PER_SECOND)
	_set_root_height(height - RECOIL_SQUASH * bounce)
	_glow(CHARGE_VENOM if _cue_active else IDLE_VENOM, step)
	_crack_material.set_shader_parameter(&"growth", smoothstep(0.0, EMERGE_SECONDS, _elapsed))


func _animate_retreat(remaining: float, step: float) -> void:
	_set_root_height(maxf(0.05, remaining))
	_glow(0.0, step)
	_crack_material.set_shader_parameter(&"fade", 1.0 - remaining)


func _set_root_height(height: float) -> void:
	# Keep the volume: a squashed root swells sideways.
	_root.scale = Vector3(lerpf(1.0, 1.0 / maxf(0.3, height), 0.45), height, 1.0)


func _glow(goal: float, step: float) -> void:
	_venom = lerpf(_venom, goal, 1.0 - exp(-VENOM_BLEND_PER_SEC * step))
	_flash_amount = maxf(0.0, _flash_amount - step * FLASH_DECAY_PER_SEC)
	_root_material.set_shader_parameter(&"venom_strength", _venom)
	_root_material.set_shader_parameter(&"hit_flash", _flash_amount * 0.8)
	_crack_material.set_shader_parameter(&"glow_strength", 0.35 + _venom * 0.6)


func _fire_venom_orb() -> void:
	var parent := get_parent()
	if not is_instance_valid(parent):
		return
	var root_pos := global_position
	var target_pos := SeraphinaCombatVfx.spread_landing_spot(
		self, root_pos, _find_player_position(), float(POOL_CFG["pool_radius"]),
		MIN_SHOT_RANGE_METERS, INF, _projectiles
	)
	var proj := PROJECTILE_SCRIPT.new() as VenomPoolProjectile
	var origin := global_position + Vector3.UP * MOUTH_HEIGHT_METERS
	var owner_ref: Node = _owner_node if is_instance_valid(_owner_node) else self
	(
		proj
		. setup(
			owner_ref,
			CombatTeams.ENEMY,
			origin,
			target_pos,
			SHOT_FLIGHT_SECONDS,
			SHOT_ARC_HEIGHT_METERS,
			_damage_hp,
			POOL_CFG,
		)
	)
	proj.impacted.connect(
		func(_landing: Vector3, _pool: VenomAcidPool) -> void: _projectiles.erase(proj)
	)
	parent.add_child(proj)
	SeraphinaCombatVfx.mark_landing(
		proj, target_pos, float(POOL_CFG["pool_radius"]), SHOT_FLIGHT_SECONDS
	)
	_projectiles.append(proj)
	_recoil = 1.0
	FEEDBACK.play_vine_spit(self, origin)


func _find_player_position() -> Vector3:
	if is_inside_tree():
		for node: Node in get_tree().get_nodes_in_group(PLAYER_GROUP):
			var player := node as Node3D
			if player != null and is_instance_valid(player):
				return Vector3(player.global_position.x, global_position.y, player.global_position.z)
	return global_position + Vector3.BACK * 3.0
