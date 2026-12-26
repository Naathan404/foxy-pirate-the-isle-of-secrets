class_name SeraphinaVenomSac
extends Node3D
## A sac of venom on the shed skin. It swells inside a warning ring and bursts: that hurts
## once and leaves a pool. Foxy can pop it early, before the venom is ripe.

signal burst(sac: SeraphinaVenomSac, ripe: bool)

const VFX := preload("res://gameplay/bosses/seraphina/seraphina_combat_vfx.gd")
const MIST := preload("res://gameplay/bosses/seraphina/seraphina_mist_vfx.gd")
const FEEDBACK := preload("res://gameplay/bosses/seraphina/seraphina_feedback.gd")
const SAC_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_venom_sac.gdshader")
const FOG_NOISE := preload("res://world/gimmick/fog/fog_noise.tres")
const PLAYER_GROUP := &"player"
const HURTBOX_RADIUS_METERS := 1.45
const HURTBOX_HEIGHT_METERS := 3.6
# The bulb grows out of the back, where neither the skin nor the living body can hide it.
const BUD_RADIUS_METERS := 0.45
const RIPE_RADIUS_METERS := 1.20
const SUNK_IN_SKIN := 0.35
const DEEP_VENOM_SHADE := 0.70
const KNOCKBACK := 0.8
const SPARK_COUNT := 26
const POPPED_SPARK_COUNT := 12
const SPARK_FORCE := 7.0
const POPPED_MIST_SHARE := 0.45

var charge: float:
	get:
		return clampf(_age / _seconds, 0.0, 1.0)

var _boss: Node3D
var _radius := 2.2
var _damage_hp := 1.0
var _seconds := 1.0
var _phase := 1
var _age := 0.0
var _done := false
var _back_height := 1.0
var _bulb := MeshInstance3D.new()
var _material := ShaderMaterial.new()


func setup(
	boss: Node3D, phase_index: int, radius: float, damage_hp: float, seconds: float,
	back_height: float = 1.0
) -> void:
	_boss = boss
	_phase = phase_index
	_radius = radius
	_damage_hp = damage_hp
	_seconds = seconds
	_back_height = back_height


func _ready() -> void:
	add_to_group(TimeDilation.GROUP)
	var hurtbox := HurtBox.new()
	hurtbox.name = "HurtBox"
	hurtbox.actor = self
	hurtbox.team = CombatTeams.ENEMY
	hurtbox.collision_layer = CombatLayers.ENEMY_HURTBOX
	hurtbox.collision_mask = CombatLayers.PLAYER_ATTACK
	var shape := CylinderShape3D.new()
	shape.radius = HURTBOX_RADIUS_METERS
	shape.height = HURTBOX_HEIGHT_METERS
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3.UP * HURTBOX_HEIGHT_METERS * 0.5
	hurtbox.add_child(collision)
	add_child(hurtbox)
	VFX.mark_ground(self, global_position, _radius, _seconds)
	_material.shader = SAC_SHADER
	_material.set_shader_parameter(&"venom_color", Color(MIST.poison_color(_phase), 1.0))
	_material.set_shader_parameter(
		&"deep_color", Color(MIST.poison_color(_phase).darkened(DEEP_VENOM_SHADE), 1.0)
	)
	_material.set_shader_parameter(&"noise_texture", FOG_NOISE)
	_bulb.mesh = SphereMesh.new()
	_bulb.material_override = _material
	_bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bulb)
	_grow()


func _physics_process(delta: float) -> void:
	_age += maxf(delta, 0.0)
	_grow()
	if not _done and _age >= _seconds:
		_burst(true)


func receive_damage(damage: DamageContext) -> float:
	if (_done or damage == null or damage.amount_hp <= 0.0
			or damage.source_team != CombatTeams.PLAYER):
		return 0.0
	_burst(false)
	return damage.amount_hp


func _grow() -> void:
	# SphereMesh has a radius of half a meter.
	var radius := lerpf(BUD_RADIUS_METERS, RIPE_RADIUS_METERS, 1.0 - pow(1.0 - charge, 2.0))
	_bulb.scale = Vector3.ONE * radius * 2.0
	_bulb.position.y = _back_height + radius * (1.0 - SUNK_IN_SKIN)
	_material.set_shader_parameter(&"charge", charge)


func _burst(ripe: bool) -> void:
	_done = true
	var parent := get_parent()
	var color := MIST.poison_color(_phase)
	var reach := _radius if ripe else _radius * POPPED_MIST_SHARE
	MIST.mist_burst(parent, global_position, reach, color)
	MIST.spark_burst(
		parent, _bulb.global_position, color, SPARK_COUNT if ripe else POPPED_SPARK_COUNT,
		0.5, SPARK_FORCE
	)
	if is_instance_valid(_boss):
		FEEDBACK.play_sac_burst(_boss, global_position, ripe)
	if ripe:
		_hurt_players()
	burst.emit(self, ripe)
	queue_free()


func _hurt_players() -> void:
	for node: Node in get_tree().get_nodes_in_group(PLAYER_GROUP):
		var player := node as Player
		if player == null or player.dead:
			continue
		if SeraphinaLocomotion.planar_distance(player.global_position, global_position) > _radius:
			continue
		var damage := DamageContext.new()
		damage.source = _boss if is_instance_valid(_boss) else self
		damage.source_team = CombatTeams.ENEMY
		damage.base_amount_hp = _damage_hp
		damage.amount_hp = _damage_hp
		damage.tag = &"seraphina_venom_sac"
		damage.origin = global_position
		damage.knockback_multiplier = KNOCKBACK
		var hurt := player.get_node_or_null("HurtBox") as HurtBox
		if hurt != null:
			hurt.take_damage(damage)
		else:
			player.receive_damage(damage)
