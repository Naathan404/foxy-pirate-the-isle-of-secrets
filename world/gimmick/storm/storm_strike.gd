class_name StormStrike
extends Node3D
## One telegraphed strike on the ground. A ring fills for `telegraph_seconds`, then the strike
## lands: everyone inside the ring is hit, Foxy and enemies alike, and cargo crates burst. The
## ring is the whole hitbox, so walking or dashing out of it before it fills is the dodge.
## The scorch mark lingers, then the node frees
## itself. Spawn it with `StormStrike.spawn()`; directors and rods decide where and when.

signal struck(hit_player: bool, hit_enemies: int)

const TELEGRAPH_SHADER := preload("res://world/gimmick/storm/storm_telegraph.gdshader")
const BOLT_SHADER := preload("res://world/gimmick/storm/storm_bolt.gdshader")
const PLAYER_GROUP := &"player"
const ENEMY_GROUP := &"enemy"
const BOSS_GROUP := &"boss"
## Creatures that live off lightning: no bolt or side arc hurts or stuns them.
const LIGHTNING_PROOF_GROUP := &"lightning_proof"
## Objects a lightning strike sets off; they implement `struck_by_lightning(center, radius)`.
const LIGHTNING_TARGET_GROUP := &"lightning_target"
## Same as the tide sweep: interrupts ordinary attacks, below the charm grapple (60).
const ENEMY_STUN_STATE_PRIORITY := 55
## Enemy origins sit at the middle of their body, so their edge reaches a little further.
const ENEMY_REACH_MARGIN_METERS := 0.4
## The ring quad is wider than the hit circle so its glow is not clipped.
const TELEGRAPH_QUAD_SCALE := 2.6
const TELEGRAPH_LIFT_METERS := 0.05
const BOLT_WIDTH_METERS := 3.4
const BOLT_HEIGHT_METERS := 20.0
const EMBER_COLUMN_WIDTH_METERS := 2.6
const EMBER_COLUMN_HEIGHT_METERS := 4.6
const BOLT_SECONDS := 0.34
const EMBER_COLUMN_SECONDS := 0.7
const LIGHT_HEIGHT_METERS := 2.2
const LIGHT_RANGE_PER_RADIUS := 4.5
const SHOCKWAVE_RADIUS_PIXELS := 230.0
## Side arcs leave the rod's orb and land on the enemy's body.
const ARC_SOURCE_HEIGHT_METERS := 3.2
const ARC_TARGET_HEIGHT_METERS := 0.8
const ARC_WIDTH_METERS := 1.6
const ARC_SECONDS := 0.4
const SHAKE_SECONDS := 0.28
const SCREEN_FLASH_SECONDS := 0.16

var profile: StormStrikeProfile
## Time the ring takes to fill; 0 uses the profile's. Patterns give each point its own.
var telegraph_seconds := 0.0

var _elapsed_seconds := 0.0
var _has_struck := false
var _telegraph_material: ShaderMaterial
var _bolt_material: ShaderMaterial
var _bolt: MeshInstance3D
var _light: OmniLight3D
## Replaces the ring and bolt when the profile is a sea geyser.
var _geyser: WaterGeyserVfx


## Places a strike on the ground at `at` (its height is used as the ground height).
static func spawn(
	parent: Node, at: Vector3, strike_profile: StormStrikeProfile, warning_seconds: float = 0.0
) -> StormStrike:
	var strike := StormStrike.new()
	strike.profile = strike_profile
	strike.telegraph_seconds = warning_seconds
	parent.add_child(strike)
	strike.global_position = at
	return strike


## The parts a strike with `strike_profile` shows, built without timing or damage, so the loading
## screen can draw them once and compile their shaders. Strip the scripts before the tree.
static func build_warmup_visuals(strike_profile: StormStrikeProfile) -> Node3D:
	var strike := StormStrike.new()
	strike.profile = strike_profile
	if strike_profile.look == StormStrikeProfile.Look.WATER_GEYSER:
		var geyser := WaterGeyserVfx.new()
		geyser.setup(strike_profile)
		geyser.build_warmup_visuals()
		strike.add_child(geyser)
		return strike
	strike._bolt_material = strike._make_bolt_material()
	strike._build_telegraph()
	strike._build_bolt()
	strike._bolt.visible = true
	return strike


func _ready() -> void:
	if profile == null:
		push_error("StormStrike: spawn it with a StormStrikeProfile.")
		queue_free()
		return
	if telegraph_seconds <= 0.0:
		telegraph_seconds = profile.telegraph_seconds
	_bolt_material = _make_bolt_material()
	if profile.look == StormStrikeProfile.Look.WATER_GEYSER:
		_geyser = WaterGeyserVfx.new()
		_geyser.setup(profile)
		add_child(_geyser)
	else:
		_build_telegraph()
		_build_bolt()
	if not profile.part_of_pattern:
		_build_light()


func _process(delta: float) -> void:
	_elapsed_seconds += delta
	if not _has_struck:
		var progress := clampf(_elapsed_seconds / telegraph_seconds, 0.0, 1.0)
		if _geyser != null:
			_geyser.show_warning(progress)
		else:
			_telegraph_material.set_shader_parameter("progress", progress)
		if _elapsed_seconds >= telegraph_seconds:
			_strike()
		return
	var since_strike := _elapsed_seconds - telegraph_seconds
	var burst_seconds := _burst_seconds()
	var burst := clampf(1.0 - since_strike / burst_seconds, 0.0, 1.0)
	if _light != null:
		_light.light_energy = profile.light_energy * burst * burst
	if _geyser != null:
		_geyser.show_aftermath(since_strike)
		if since_strike >= _geyser.get_aftermath_seconds():
			queue_free()
		return
	_bolt_material.set_shader_parameter("fade", burst)
	_bolt.visible = burst > 0.0
	var scorch := 0.0
	if profile.scorch_seconds > 0.0:
		scorch = clampf(1.0 - since_strike / profile.scorch_seconds, 0.0, 1.0)
	_telegraph_material.set_shader_parameter("scorch", scorch)
	if since_strike >= maxf(burst_seconds, profile.scorch_seconds):
		queue_free()


## Withdraws a strike that has not landed yet; one that already struck finishes its scorch.
func cancel() -> void:
	if not _has_struck:
		queue_free()


func _strike() -> void:
	_has_struck = true
	if _geyser != null:
		_geyser.erupt()
	else:
		_telegraph_material.set_shader_parameter("progress", 1.0)
		_telegraph_material.set_shader_parameter("struck", 1.0)
		_bolt_material.set_shader_parameter("seed", randf() * 100.0)
		_bolt.visible = true
	var hit_player := _hit_player()
	var hit_enemies := _hit_enemies()
	_break_cargo()
	if profile.look == StormStrikeProfile.Look.LIGHTNING:
		get_tree().call_group(
			LIGHTNING_TARGET_GROUP, "struck_by_lightning", global_position, profile.radius_meters
		)
	if not profile.part_of_pattern:
		_play_feedback()
	struck.emit(hit_player, hit_enemies)


func _hit_player() -> bool:
	var player := get_tree().get_first_node_in_group(PLAYER_GROUP) as Player
	if player == null or player.dead:
		return false
	if _horizontal_distance(player.global_position) > profile.radius_meters:
		return false
	if profile.player_damage_hp <= 0.0:
		return false
	# Foxy's own hit reaction recoils her away from `origin` (the ring's centre).
	var damage := _make_damage(profile.player_damage_hp)
	damage.knockback_multiplier = profile.player_knockback_multiplier
	return player.receive_damage(damage) > 0.0


func _hit_enemies() -> int:
	var count := 0
	var reach := profile.radius_meters + ENEMY_REACH_MARGIN_METERS
	var arc_candidates: Array[EnemyBase] = []
	for node: Node in get_tree().get_nodes_in_group(ENEMY_GROUP):
		var enemy := node as EnemyBase
		if enemy == null or enemy.dead or enemy.is_in_group(BOSS_GROUP):
			continue
		if _is_lightning_proof(enemy):
			continue
		var distance := _horizontal_distance(enemy.global_position)
		if distance <= reach:
			_shock(enemy, 1.0)
			count += 1
		elif distance <= profile.arc_radius_meters:
			arc_candidates.append(enemy)
	arc_candidates.sort_custom(
		func(a: EnemyBase, b: EnemyBase) -> bool:
			return _horizontal_distance(a.global_position) < _horizontal_distance(b.global_position)
	)
	for enemy: EnemyBase in arc_candidates.slice(0, profile.arc_max_targets):
		_draw_arc(enemy.global_position + Vector3.UP * ARC_TARGET_HEIGHT_METERS)
		_shock(enemy, profile.arc_damage_ratio)
		count += 1
	return count


func _shock(enemy: EnemyBase, damage_ratio: float) -> void:
	var amount := profile.enemy_damage_hp * damage_ratio
	if enemy.get_node_or_null("EliteFeedback") is EliteFeedback:
		amount *= profile.elite_damage_ratio
	if amount > 0.0:
		enemy.receive_damage(_make_damage(amount))
	if not enemy.dead and profile.enemy_stun_seconds > 0.0:
		_stun(enemy)


# Slag vents and geysers share this class and still hurt them.
func _is_lightning_proof(enemy: EnemyBase) -> bool:
	return (
		profile.look == StormStrikeProfile.Look.LIGHTNING
		and enemy.is_in_group(LIGHTNING_PROOF_GROUP)
	)


## A short-lived crackling bolt from the top of the strike to `target`.
func _draw_arc(target: Vector3) -> void:
	var from := global_position + Vector3.UP * ARC_SOURCE_HEIGHT_METERS
	var span := target - from
	var length := span.length()
	if length < 0.1:
		return
	var quad := QuadMesh.new()
	quad.size = Vector2(ARC_WIDTH_METERS, length)
	quad.center_offset = Vector3(0.0, length * 0.5, 0.0)
	var material := _bolt_material.duplicate() as ShaderMaterial
	material.set_shader_parameter("seed", randf() * 100.0)
	var arc := MeshInstance3D.new()
	arc.mesh = quad
	arc.material_override = material
	arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(arc)
	# The bolt shader billboards around the node's up axis, so point that axis along the arc.
	var up := span / length
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	arc.global_basis = Basis(side, up, side.cross(up))
	arc.global_position = from
	var fade := arc.create_tween()
	fade.tween_method(
		func(amount: float) -> void: material.set_shader_parameter("fade", amount),
		1.0,
		0.0,
		ARC_SECONDS
	)
	fade.tween_callback(arc.queue_free)


## Mirrors the tide sweep, so each enemy's own resistances still apply to the stun.
func _stun(enemy: EnemyBase) -> void:
	enemy.pending_hit_direction = _away_from_centre(enemy.global_position)
	enemy.pending_charm_stun_seconds = maxf(
		enemy.pending_charm_stun_seconds, profile.enemy_stun_seconds
	)
	if not enemy.request_state(&"hit", ENEMY_STUN_STATE_PRIORITY):
		enemy.pending_charm_stun_seconds = 0.0


## Cargo crates are the only scenery a strike breaks; chests and story props stay intact.
func _break_cargo() -> void:
	if not profile.breaks_cargo:
		return
	var shape := SphereShape3D.new()
	shape.radius = profile.radius_meters
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, global_position)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	query.collision_mask = CombatLayers.ENEMY_HURTBOX
	var broken: Dictionary[int, bool] = {}
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(query):
		var hurtbox := hit.get("collider") as HurtBox
		if hurtbox == null:
			continue
		var cargo := hurtbox.actor as CargoProp
		if cargo == null or broken.has(cargo.get_instance_id()):
			continue
		broken[cargo.get_instance_id()] = true
		cargo.break_from_impact()


func _play_feedback() -> void:
	CharmFeel.shake(self, profile.shake_pixels, SHAKE_SECONDS)
	CharmFeel.flash(self, profile.glow_color, profile.screen_flash_opacity, SCREEN_FLASH_SECONDS)
	CharmFeel.shockwave(
		self, global_position + Vector3.UP * 0.5, profile.glow_color, SHOCKWAVE_RADIUS_PIXELS
	)
	if profile.sound != null:
		CharmFeel.sound(
			self, profile.sound, global_position, profile.sound_volume_db, randf_range(0.85, 1.1)
		)


func _make_damage(amount_hp: float) -> DamageContext:
	var damage := DamageContext.new()
	damage.source = self
	damage.source_team = CombatTeams.NONE
	damage.amount_hp = amount_hp
	damage.base_amount_hp = amount_hp
	damage.origin = global_position
	damage.tag = &"storm"
	return damage


func _away_from_centre(point: Vector3) -> Vector3:
	var away := point - global_position
	away.y = 0.0
	if away.is_zero_approx():
		return Vector3.BACK
	return away.normalized()


func _horizontal_distance(point: Vector3) -> float:
	return Vector2(point.x, point.z).distance_to(Vector2(global_position.x, global_position.z))


func _burst_seconds() -> float:
	if profile.look != StormStrikeProfile.Look.LIGHTNING:
		return EMBER_COLUMN_SECONDS
	return BOLT_SECONDS


func _build_telegraph() -> void:
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * profile.radius_meters * TELEGRAPH_QUAD_SCALE
	_telegraph_material = ShaderMaterial.new()
	_telegraph_material.shader = TELEGRAPH_SHADER
	_telegraph_material.set_shader_parameter("ring_color", profile.telegraph_color)
	_telegraph_material.set_shader_parameter("core_color", profile.core_color)
	_telegraph_material.set_shader_parameter("scorch_color", profile.scorch_color)
	_telegraph_material.set_shader_parameter("radius_ratio", 1.0 / TELEGRAPH_QUAD_SCALE * 2.0)
	_telegraph_material.set_shader_parameter("look", int(profile.look))
	_telegraph_material.set_shader_parameter("seed", randf() * 100.0)
	var telegraph := MeshInstance3D.new()
	telegraph.name = "Telegraph"
	telegraph.mesh = quad
	telegraph.material_override = _telegraph_material
	telegraph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	telegraph.position.y = TELEGRAPH_LIFT_METERS
	add_child(telegraph)


func _build_bolt() -> void:
	var ember := profile.look == StormStrikeProfile.Look.EMBER_VENT
	var height := EMBER_COLUMN_HEIGHT_METERS if ember else BOLT_HEIGHT_METERS
	var quad := QuadMesh.new()
	quad.size = Vector2(EMBER_COLUMN_WIDTH_METERS if ember else BOLT_WIDTH_METERS, height)
	quad.center_offset = Vector3(0.0, height * 0.5, 0.0)
	_bolt = MeshInstance3D.new()
	_bolt.name = "Bolt"
	_bolt.mesh = quad
	_bolt.material_override = _bolt_material
	_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bolt.visible = false
	add_child(_bolt)


## Also used by the side arcs, so every look has one.
func _make_bolt_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = BOLT_SHADER
	material.set_shader_parameter("core_color", profile.core_color)
	material.set_shader_parameter("glow_color", profile.glow_color)
	material.set_shader_parameter("look", int(profile.look))
	return material


func _build_light() -> void:
	_light = OmniLight3D.new()
	_light.name = "Flash"
	_light.light_color = profile.glow_color
	_light.light_energy = 0.0
	_light.omni_range = profile.radius_meters * LIGHT_RANGE_PER_RADIUS
	_light.position.y = LIGHT_HEIGHT_METERS
	add_child(_light)
