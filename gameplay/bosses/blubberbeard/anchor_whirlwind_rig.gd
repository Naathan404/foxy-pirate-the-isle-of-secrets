class_name BlubberbeardWhirlwindRig
extends Node3D
## Dựng và điều khiển mỏ neo, dây xích nối từ tay boss, vệt chém và hitbox quét vòng.

signal whirlwind_hit(target: Node)

const PROPS_SHEET := preload("res://assets/sprites/bosses/blubberbeard/blubberbeard_props.png")
const ANCHOR_TEXTURE := preload("res://assets/sprites/bosses/blubberbeard/whirlwind_anchor.png")
const CHAIN_TEXTURE := preload("res://assets/sprites/bosses/blubberbeard/whirlwind_chain.png")
const SEAL_FRAME := 0
const CLEAVE_FRAME := 1
const SEAL_PIXELS := 380.0
const SEAL_LIFT_METERS := 0.07
const SEAL_COLOR := Color(1.0, 0.72, 0.55, 0.45)
const SEAL_FULL_ALPHA := 0.95
const SEAL_TURN_RADIANS := 1.6
const WARNING_LIFT_METERS := 0.04
const ANCHOR_LENGTH_METERS := 2.95
## The chain meets the ring, this far inside the middle of the anchor.
const ANCHOR_RING_METERS := 1.1
## Radius of the crescent in the sheet; it is drawn along the anchor's own path.
const CLEAVE_RADIUS_PIXELS := 170.0
const CLEAVE_LAG_RAD := -0.5
const CLEAVE_DROP_METERS := -0.35
const CHAIN_WIDTH_METERS := 0.6
const ARM_HEIGHT_METERS := 1.05
const ANCHOR_OUTWARD_ROLL_RAD := PI * 0.5
const ANCHOR_SWAY_AMPLITUDE_RAD := 0.14

var hitbox: HitBox

var _boss: BossBase
var _arm_pivot: Node3D
var _anchor_sprite: Sprite3D
var _cleave_sprite: Sprite3D
var _chain: MeshInstance3D
var _chain_material: StandardMaterial3D
var _warning_seal: Sprite3D
var _warning: BlubberbeardAttackWarning
var _capsule_shape: CapsuleShape3D
var _hitbox_collider: CollisionShape3D

var _spinning: bool = false
var _angle_rad: float = 0.0
var _angular_speed: float = 7.2
var _traveled_rad: float = 0.0
var _target_rad: float = TAU
var _reach_radius: float = 6.0
var _damage_amount: float = 5.0
var _current_lap: int = 1


## One-metre chain quad; the arena also draws one while loading, to build its shader early.
static func create_chain() -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = CHAIN_TEXTURE
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var chain := MeshInstance3D.new()
	chain.mesh = QuadMesh.new()
	chain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chain.material_override = material
	return chain


func setup(owner_boss: BossBase) -> void:
	_boss = owner_boss
	_build_warning_telegraph()
	_build_rotating_arm()
	_build_hitbox()
	hide_all()


func begin_windup(reach_radius: float, start_angle_rad: float) -> void:
	_spinning = false
	_reach_radius = maxf(2.0, reach_radius)
	_angle_rad = start_angle_rad
	_layout_arm(_reach_radius)
	_arm_pivot.visible = false
	_warning.radius = _reach_radius
	_warning_seal.pixel_size = _reach_radius * 2.0 / SEAL_PIXELS
	_warning_seal.modulate = SEAL_COLOR
	_warning_seal.visible = true
	_warning.visible = true
	update_windup(0.0)


func update_windup(progress: float) -> void:
	var t := clampf(progress, 0.0, 1.0)
	_warning.progress = t
	_warning_seal.rotation.y = t * SEAL_TURN_RADIANS
	_warning_seal.modulate.a = lerpf(SEAL_COLOR.a, SEAL_FULL_ALPHA, t)


func begin_spin(
	reach_radius: float,
	start_angle_rad: float,
	angular_speed_rad: float,
	rotations: int,
	damage_amount: float
) -> void:
	_reach_radius = maxf(2.0, reach_radius)
	_angle_rad = start_angle_rad
	_angular_speed = maxf(1.0, angular_speed_rad)
	_traveled_rad = 0.0
	_target_rad = TAU * float(maxi(1, rotations))
	_damage_amount = maxf(0.1, damage_amount)
	_current_lap = 1
	_layout_arm(_reach_radius)
	_arm_pivot.visible = true
	_arm_pivot.rotation.y = _angle_rad
	if is_instance_valid(_anchor_sprite):
		_anchor_sprite.rotation.z = ANCHOR_OUTWARD_ROLL_RAD
	_cleave_sprite.modulate.a = 0.88
	_warning_seal.visible = true
	_warning.visible = true
	_warning.progress = 1.0
	_begin_lap_hitbox()


func tick_spin(delta: float) -> bool:
	if not _spinning:
		return false
	# A dash slips under the chain; still inside the sweep afterwards, Foxy is hit.
	_hitbox_collider.disabled = _is_target_dashing()
	var step := maxf(0.0, delta)
	var delta_angle := _angular_speed * step
	_angle_rad += delta_angle
	_traveled_rad += delta_angle
	_arm_pivot.rotation.y = _angle_rad
	if is_instance_valid(_anchor_sprite):
		_anchor_sprite.rotation.z = (
			ANCHOR_OUTWARD_ROLL_RAD + sin(_traveled_rad * 2.0) * ANCHOR_SWAY_AMPLITUDE_RAD
		)
	if is_instance_valid(_cleave_sprite):
		_cleave_sprite.modulate.a = 0.7 + sin(_traveled_rad * 4.0) * 0.22
	var lap_now := int(floor(_traveled_rad / TAU)) + 1
	if lap_now > _current_lap and _traveled_rad < _target_rad:
		_current_lap = lap_now
		_begin_lap_hitbox()
	if _traveled_rad >= _target_rad:
		_spinning = false
		if is_instance_valid(hitbox):
			hitbox.end_attack()
		return false
	return true


func hide_all() -> void:
	_spinning = false
	if is_instance_valid(_arm_pivot):
		_arm_pivot.visible = false
	if is_instance_valid(_warning_seal):
		_warning_seal.visible = false
	if is_instance_valid(_warning):
		_warning.visible = false
	if is_instance_valid(hitbox):
		hitbox.end_attack()


## Stretches the chain from the boss's hand to the anchor ring, its flat side towards the camera.
func attach_chain(hand_position: Vector3) -> void:
	var camera := get_viewport().get_camera_3d()
	var ring := _arm_pivot.to_global(_anchor_sprite.position + Vector3.LEFT * ANCHOR_RING_METERS)
	var span := ring - hand_position
	if camera == null or span.is_zero_approx():
		return
	var along := span.normalized()
	var across := camera.global_basis.z.cross(along).normalized()
	if across.is_zero_approx():
		return
	_chain.global_transform = Transform3D(
		Basis(along * span.length(), across * CHAIN_WIDTH_METERS, along.cross(across)),
		hand_position + span * 0.5
	)
	var tile_aspect := float(CHAIN_TEXTURE.get_width()) / float(CHAIN_TEXTURE.get_height())
	_chain_material.uv1_scale.x = span.length() / (CHAIN_WIDTH_METERS * tile_aspect)


func get_current_angle() -> float:
	return _angle_rad


func _is_target_dashing() -> bool:
	var player := _boss.target as Player
	return player != null and player.fsm.current_state == player.fsm.states.get("dash")


func _build_warning_telegraph() -> void:
	_warning = BlubberbeardAttackWarning.new(_reach_radius)
	_warning.name = "WhirlwindWarning"
	_warning.position.y = WARNING_LIFT_METERS
	add_child(_warning)

	_warning_seal = _create_flat_sprite("WhirlwindCompassSeal", PROPS_SHEET)
	_warning_seal.hframes = 2
	_warning_seal.vframes = 2
	_warning_seal.frame = SEAL_FRAME
	_warning_seal.position.y = SEAL_LIFT_METERS
	add_child(_warning_seal)


func _build_rotating_arm() -> void:
	_arm_pivot = Node3D.new()
	_arm_pivot.name = "WhirlwindArmPivot"
	_arm_pivot.position = Vector3(0.0, ARM_HEIGHT_METERS, 0.0)
	add_child(_arm_pivot)

	_chain = create_chain()
	_chain.name = "AnchorChain"
	_chain.top_level = true
	_chain_material = _chain.material_override
	_arm_pivot.add_child(_chain)

	# Flat on the swing plane, crown pointing outwards.
	_anchor_sprite = _create_flat_sprite("SpinningAnchorHead", ANCHOR_TEXTURE)
	_anchor_sprite.pixel_size = ANCHOR_LENGTH_METERS / float(ANCHOR_TEXTURE.get_height())
	_anchor_sprite.rotation.z = ANCHOR_OUTWARD_ROLL_RAD
	_anchor_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_arm_pivot.add_child(_anchor_sprite)

	_cleave_sprite = _create_flat_sprite("WhirlwindCleaveArc", PROPS_SHEET)
	_cleave_sprite.hframes = 2
	_cleave_sprite.vframes = 2
	_cleave_sprite.frame = CLEAVE_FRAME
	_cleave_sprite.rotation.y = CLEAVE_LAG_RAD
	_cleave_sprite.position.y = CLEAVE_DROP_METERS
	_arm_pivot.add_child(_cleave_sprite)


func _create_flat_sprite(sprite_name: String, texture: Texture2D) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.name = sprite_name
	sprite.texture = texture
	sprite.rotation.x = -PI * 0.5
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return sprite


func _build_hitbox() -> void:
	hitbox = HitBox.new()
	hitbox.name = "WhirlwindHitBox"
	hitbox.actor = _boss
	hitbox.team = CombatTeams.ENEMY
	hitbox.collision_layer = CombatLayers.ENEMY_ATTACK
	hitbox.collision_mask = CombatLayers.PLAYER_HURTBOX
	hitbox.damage_prepared.connect(_on_damage_prepared)
	hitbox.damage_applied.connect(_on_damage_applied)

	_hitbox_collider = CollisionShape3D.new()
	_capsule_shape = CapsuleShape3D.new()
	_capsule_shape.radius = 0.78
	_capsule_shape.height = _reach_radius
	_hitbox_collider.shape = _capsule_shape
	_hitbox_collider.rotation.z = PI * 0.5
	_arm_pivot.add_child(hitbox)
	hitbox.add_child(_hitbox_collider)


func _layout_arm(reach_radius: float) -> void:
	if is_instance_valid(_anchor_sprite):
		_anchor_sprite.position = Vector3(reach_radius - 0.45, 0.02, 0.0)
	if is_instance_valid(_cleave_sprite):
		_cleave_sprite.pixel_size = reach_radius / CLEAVE_RADIUS_PIXELS
	if is_instance_valid(_capsule_shape) and is_instance_valid(_hitbox_collider):
		_capsule_shape.height = reach_radius
		_hitbox_collider.position = Vector3(reach_radius * 0.5, 0.0, 0.0)


func _begin_lap_hitbox() -> void:
	if not is_instance_valid(hitbox) or not is_instance_valid(_boss):
		return
	var context := DamageContext.new()
	context.source = _boss
	context.source_team = CombatTeams.ENEMY
	context.base_amount_hp = _damage_amount
	context.amount_hp = _damage_amount
	context.attack_id = _current_lap
	context.tag = &"boss_whirlwind"
	context.knockback_multiplier = 1.55
	_spinning = hitbox.begin_attack_with_context(context, HitBox.RehitPolicy.ONCE_PER_ATTACK)


func _on_damage_prepared(damage: DamageContext, hit_target: Node) -> void:
	if damage == null or not is_instance_valid(_boss):
		return
	damage.origin = _boss.global_position
	var radial := Vector3.RIGHT
	if hit_target is Node3D:
		radial = (hit_target as Node3D).global_position - _boss.global_position
	elif is_instance_valid(_arm_pivot):
		radial = _arm_pivot.global_basis.x
	radial.y = 0.0
	if radial.is_zero_approx():
		radial = Vector3.RIGHT
	radial = radial.normalized()
	damage.direction = Vector3.UP.cross(radial).normalized()
	damage.tag = &"boss_whirlwind"
	damage.knockback_multiplier = 1.55


func _on_damage_applied(_damage: DamageContext, hit_target: Node, _applied: float) -> void:
	whirlwind_hit.emit(hit_target)
