class_name MistyShoveObject
extends Node3D
## A heavy object that any hit shoves along the hit's direction: a coffin that slides and crushes,
## or a firework crate that flies and bursts. Foxy's and enemies' attacks both shove it, and what
## it runs into is hurt whichever side it is on, so the player can aim it at enemies.
##
## With `stage`, it stays underground until wave `appear_wave` starts, then rises (Misty raids).
## Builds its own body, hurt box and sprite from the exports, so one scene serves every look.

signal shoved(direction: Vector3)
## Slide mode: came to rest. Launch mode: burst at `position`.
signal stopped(position: Vector3)

enum Mode { SLIDE, LAUNCH }

## Every shove object joins this group so vents and tests can find it.
const PATH_TEXTURE := preload(
	"res://assets/sprites/biomes/misty_swamp/props/district/misty_zone_lane.png"
)
const PATH_WIDTH_METERS := 1.0
const GROUP := &"misty_shove"
const PLAYER_GROUP := &"player"
const ENEMY_GROUP := &"enemy"
const BOSS_GROUP := &"boss"
## Extra reach for enemy bodies, whose origin sits at their feet behind their own radius.
const ENEMY_REACH_MARGIN_METERS := 0.5
## The sweep sphere floats this far above the floor so the ground itself never stops it.
const FLOOR_CLEARANCE_METERS := 0.2
const RISE_DEPTH_METERS := 2.4
const RISE_SECONDS := 0.6
## A rising object turns solid only once nobody stands inside it, so no one gets stuck.
const RISE_SOLID_WAIT_MAX_SECONDS := 3.0
const BREAK_SECONDS := 0.35
## Launch mode: peak height of the crate's flight arc.
const LAUNCH_ARC_METERS := 1.6

@export var mode: Mode = Mode.SLIDE
@export_group("Look")
@export var texture: Texture2D
## Shown after the first shove of an object that breaks (a cracked coffin). Same frame as `texture`.
@export var worn_texture: Texture2D
@export_range(0.001, 0.05, 0.0001) var sprite_pixel_size: float = 0.0107
@export var sprite_modulate := Color.WHITE
@export_group("Movement")
@export_range(0.3, 3.0, 0.05, "suffix:m") var footprint_radius_meters: float = 0.85
@export_range(1.0, 20.0, 0.5, "suffix:m") var travel_meters: float = 6.0
@export_range(2.0, 40.0, 0.5, "suffix:m/s") var speed_mps: float = 13.0
@export_group("Damage")
@export_range(0.0, 50.0, 0.5) var enemy_damage_hp: float = 8.0
@export_range(0.0, 10.0, 0.25) var player_damage_hp: float = 1.0
## Slide mode: shoves it survives; it breaks when it stops after the last one. 0 = never breaks.
@export_range(0, 10) var shoves_before_breaking: int = 2
## Launch mode: the burst where the crate lands; hurts Foxy and enemies alike.
@export var burst_profile: StormStrikeProfile
@export_group("Reset")
## Sinks and rises back at its start after resting this long away from it (puzzle rocks stuck
## in a corner). 0 = never.
@export_range(0.0, 120.0, 1.0, "suffix:s") var return_home_seconds: float = 0.0
@export_group("Raid Entrance")
@export var stage: RaidStage
@export_range(1, 16) var appear_wave: int = 1

var _moving := false
var _direction := Vector3.ZERO
var _remaining_meters := 0.0
var _shoves := 0
var _hit_this_move: Array[Node] = []
var _hidden := false
var _locked := false
var _home := Vector3.ZERO
var _resting_seconds := 0.0
var _body: StaticBody3D
var _body_shape: CollisionShape3D
var _hurt_box: HurtBox
var _visual: Node3D
var _sprite: Sprite3D
var _sweep_shape := SphereShape3D.new()

@onready var _cue := get_node_or_null("Cue") as GimmickCue


func _ready() -> void:
	add_to_group(GROUP)
	_home = global_position
	_build()
	if stage != null:
		_hide_underground()
		stage.wave_started.connect(_on_wave_started)
		if appear_wave <= 1:
			stage.started.connect(_rise)
	if _locked:
		# A vent plugged on an earlier visit pinned this rock before its cue was ready.
		_invite(false)


func _physics_process(delta: float) -> void:
	if not _moving:
		_count_rest(delta)
		return
	var step := minf(speed_mps * delta, _remaining_meters)
	var allowed := _sweep_fraction(_direction * step)
	global_position += _direction * step * allowed
	_remaining_meters -= step
	_hit_along_path()
	if mode == Mode.LAUNCH:
		var progress := 1.0 - _remaining_meters / travel_meters
		_visual.position.y = sin(progress * PI) * LAUNCH_ARC_METERS
	if allowed < 1.0 or _remaining_meters <= 0.0:
		_finish_move()


## Where Foxy's next blow would send it. Zero while she is out of reach.
func aimed_direction() -> Vector3:
	return _cue.aimed_direction if _cue != null else Vector3.ZERO


func is_moving() -> bool:
	return _moving


## Pins it at `point` for good: a rock that plugged a vent.
func lock_at(point: Vector3) -> void:
	_moving = false
	_locked = true
	_invite(false)
	global_position = Vector3(point.x, global_position.y, point.z)


## False while it waits underground for its raid wave.
func is_risen() -> bool:
	return not _hidden


## Called by the hurt box for Foxy's and enemies' hits alike.
func receive_damage(damage: DamageContext) -> float:
	if _moving or _hidden or _locked or damage == null:
		return 0.0
	var direction := damage.direction
	direction.y = 0.0
	if direction.length_squared() < 0.01:
		direction = global_position - damage.origin
		direction.y = 0.0
	if direction.length_squared() < 0.01:
		return 0.0
	_start_move(direction.normalized(), damage.source)
	return 0.0


func _start_move(direction: Vector3, shover: Node) -> void:
	_direction = direction
	_remaining_meters = travel_meters
	_moving = true
	_invite(false)
	if _cue != null:
		_cue.count_use()
	_hit_this_move.clear()
	# Whoever shoved it is standing right behind it, not in its path.
	if shover != null:
		_hit_this_move.append(shover)
	if mode == Mode.LAUNCH and burst_profile != null:
		_show_launch_path(direction)
	shoved.emit(direction)


func _show_launch_path(direction: Vector3) -> void:
	var motion := direction * travel_meters
	var path := motion * _sweep_fraction(motion)
	if path.length() <= 0.1:
		return
	var mark := Sprite3D.new()
	mark.texture = PATH_TEXTURE
	mark.axis = Vector3.AXIS_Y
	mark.shaded = false
	mark.modulate = burst_profile.telegraph_color
	mark.pixel_size = PATH_WIDTH_METERS / PATH_TEXTURE.get_width()
	mark.scale.z = path.length() / (PATH_TEXTURE.get_height() * mark.pixel_size)
	add_child(mark)
	mark.top_level = true
	mark.global_position = global_position + path * 0.5 + Vector3.UP * 0.08
	# The arrows of the art run along +Z.
	mark.rotation.y = atan2(direction.x, direction.z)
	var lifetime := mark.create_tween()
	lifetime.tween_interval(path.length() / speed_mps)
	lifetime.tween_callback(mark.queue_free)


func _finish_move() -> void:
	_moving = false
	stopped.emit(global_position)
	if mode == Mode.LAUNCH:
		_burst()
		return
	_shoves += 1
	if shoves_before_breaking > 0 and _shoves >= shoves_before_breaking:
		_break_apart()
		return
	_invite(true)
	if worn_texture != null and _sprite != null:
		_sprite.texture = worn_texture


## Shows the strike ring only while a hit would move it.
func _invite(usable: bool) -> void:
	if _cue == null:
		return
	if usable and not _locked and not _hidden:
		_cue.reset()
	else:
		_cue.finish()


## Fraction (0..1) of `motion` the footprint can travel before walls or water edges stop it.
func _sweep_fraction(motion: Vector3) -> float:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _sweep_shape
	query.transform = Transform3D(Basis.IDENTITY, _sweep_origin())
	query.motion = motion
	query.collision_mask = CombatLayers.WORLD | CombatLayers.PLAYER_BOUNDARY
	query.exclude = [_body.get_rid()]
	var result := get_world_3d().direct_space_state.cast_motion(query)
	return result[0] if result.size() > 0 else 1.0


func _sweep_origin() -> Vector3:
	var lift := footprint_radius_meters + FLOOR_CLEARANCE_METERS
	return global_position + Vector3.UP * lift


func _hit_along_path() -> void:
	if mode == Mode.LAUNCH:
		# A flying crate hurts only where it lands.
		return
	var player := get_tree().get_first_node_in_group(PLAYER_GROUP) as Player
	if player != null and not player.dead and not _hit_this_move.has(player):
		if _flat_distance(player.global_position) <= footprint_radius_meters:
			_hit_this_move.append(player)
			player.receive_damage(_make_damage(player_damage_hp))
	for node: Node in get_tree().get_nodes_in_group(ENEMY_GROUP):
		var enemy := node as EnemyBase
		if enemy == null or enemy.dead or enemy.is_in_group(BOSS_GROUP):
			continue
		if _hit_this_move.has(enemy):
			continue
		var reach := footprint_radius_meters + ENEMY_REACH_MARGIN_METERS
		if _flat_distance(enemy.global_position) <= reach:
			_hit_this_move.append(enemy)
			enemy.receive_damage(_make_damage(enemy_damage_hp))


func _burst() -> void:
	if burst_profile != null:
		StormStrike.spawn(get_parent(), global_position, burst_profile, burst_profile.telegraph_seconds)
	queue_free()


func _break_apart() -> void:
	_set_solid(false)
	var tween := create_tween()
	tween.tween_property(_visual, "scale", Vector3(1.2, 0.05, 1.2), BREAK_SECONDS)
	tween.tween_callback(queue_free)


func _count_rest(delta: float) -> void:
	if return_home_seconds <= 0.0 or _locked or _hidden:
		return
	if _flat_distance(_home) < footprint_radius_meters:
		_resting_seconds = 0.0
		return
	_resting_seconds += delta
	if _resting_seconds >= return_home_seconds:
		_resting_seconds = 0.0
		_hide_underground()
		global_position = _home
		_rise()


func _on_wave_started(number: int) -> void:
	if number == appear_wave and _hidden:
		_rise()


func _hide_underground() -> void:
	_hidden = true
	_invite(false)
	_visual.position.y = -RISE_DEPTH_METERS
	_visual.visible = false
	_set_solid(false)


func _rise() -> void:
	if not _hidden:
		return
	_visual.visible = true
	var tween := create_tween()
	tween.tween_property(_visual, "position:y", 0.0, RISE_SECONDS)
	await tween.finished
	_hidden = false
	var waited := 0.0
	while _someone_inside() and waited < RISE_SOLID_WAIT_MAX_SECONDS:
		await get_tree().physics_frame
		waited += get_physics_process_delta_time()
	_set_solid(true)
	_invite(true)


func _someone_inside() -> bool:
	var player := get_tree().get_first_node_in_group(PLAYER_GROUP) as Node3D
	if player != null and _flat_distance(player.global_position) < footprint_radius_meters:
		return true
	for node: Node in get_tree().get_nodes_in_group(ENEMY_GROUP):
		var enemy := node as Node3D
		if enemy != null and _flat_distance(enemy.global_position) < footprint_radius_meters:
			return true
	return false


func _set_solid(solid: bool) -> void:
	_body_shape.set_deferred("disabled", not solid)
	_hurt_box.set_deferred("monitorable", solid)


func _make_damage(amount_hp: float) -> DamageContext:
	var damage := DamageContext.new()
	damage.source = self
	damage.source_team = CombatTeams.NONE
	damage.amount_hp = amount_hp
	damage.base_amount_hp = amount_hp
	damage.origin = global_position - _direction
	damage.direction = _direction
	damage.tag = &"shove"
	return damage


func _flat_distance(point: Vector3) -> float:
	return Vector2(point.x - global_position.x, point.z - global_position.z).length()


func _build() -> void:
	_sweep_shape.radius = footprint_radius_meters
	var height := footprint_radius_meters * 2.0

	_body = StaticBody3D.new()
	_body.collision_layer = CombatLayers.WORLD
	_body.collision_mask = 0
	_body_shape = CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = footprint_radius_meters
	cylinder.height = height
	_body_shape.shape = cylinder
	_body_shape.position.y = height * 0.5
	_body.add_child(_body_shape)
	add_child(_body)

	# Hit by Foxy's attacks (which look for enemy hurt boxes) and enemies' (which look for hers).
	_hurt_box = HurtBox.new()
	_hurt_box.actor = self
	_hurt_box.team = CombatTeams.NONE
	_hurt_box.collision_layer = CombatLayers.PLAYER_HURTBOX | CombatLayers.ENEMY_HURTBOX
	_hurt_box.collision_mask = 0
	_hurt_box.monitoring = false
	var hurt_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(footprint_radius_meters * 2.2, height * 1.2, footprint_radius_meters * 2.2)
	hurt_shape.shape = box
	hurt_shape.position.y = height * 0.6
	_hurt_box.add_child(hurt_shape)
	add_child(_hurt_box)

	_visual = Node3D.new()
	add_child(_visual)
	var sprite := Sprite3D.new()
	sprite.texture = texture
	sprite.pixel_size = sprite_pixel_size
	sprite.modulate = sprite_modulate
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.shaded = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	if texture != null:
		sprite.offset.y = texture.get_height() * 0.5
	_visual.add_child(sprite)
	_sprite = sprite
	if mode == Mode.LAUNCH and burst_profile != null:
		_add_fuse_glow()


func _add_fuse_glow() -> void:
	var fuse := MeshInstance3D.new()
	var bead := SphereMesh.new()
	bead.radius = 0.12
	bead.height = 0.24
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1.0, 0.62, 0.2)
	bead.material = material
	fuse.mesh = bead
	fuse.position = Vector3.UP * footprint_radius_meters * 1.9
	_visual.add_child(fuse)
