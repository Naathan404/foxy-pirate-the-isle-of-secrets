@tool
class_name Barrel
extends EnemyBase

enum TriggerMode {
	DETECT_PLAYER,  ## Chỉ bắn khi phát hiện người chơi trong khu vực (mặc định)
	AUTO,           ## Tự động bắn tuần tự (không cần nhận diện player)
}

enum DirectionMode {
	SINGLE,  ## 1 hướng bắn (như barrel thường)
	MULTI,   ## Nhiều hướng bắn (như barrel elite - chùm / fan)
}

const BULLET_SCENE := preload("res://gameplay/enemies/barrel/barrel_bullet.tscn")
const MUZZLE_INK_SCENE := preload("res://gameplay/enemies/barrel/barrel_muzzle_ink.tscn")
const SHOT_SOUND := preload("res://assets/audio/enemies/cannon_attack.wav")
const SHOT_VOLUME_DB := -13.0

@export_range(0.1, 100.0, 0.1) var bullet_speed: float = 8.0
## Size of the ink blob artwork only; the hit radius is set by the bullet scene.
@export_range(0.25, 4.0, 0.05) var bullet_visual_scale: float = 1.0
## Push, slow and screen ink on Foxy when a blob hits.
@export var ink_hit: BarrelInkHit

@export_group("Bullet Physics")
## Thời gian đạn tồn tại.
@export_range(0.1, 30.0, 0.1, "suffix:s") var bullet_lifetime: float = 8.0
## Gia tốc rơi; giá trị lớn khiến đạn chạm đất và nảy thường xuyên hơn.
@export_range(0.0, 50.0, 0.1, "suffix:m/s²") var bullet_gravity: float = 22.0
## Phần vận tốc theo phương pháp tuyến được giữ lại khi nảy khỏi mặt đất.
@export_range(0.0, 1.0, 0.01) var bullet_ground_bounce: float = 0.95

@export_group("Shooting Behavior")
@export var trigger_mode: TriggerMode = TriggerMode.DETECT_PLAYER:
	set(value):
		trigger_mode = value
		notify_property_list_changed()

@export var auto_aim_at_player: bool = false:
	set(value):
		auto_aim_at_player = value
		notify_property_list_changed()

@export var direction_mode: DirectionMode = DirectionMode.SINGLE:
	set(value):
		direction_mode = value
		notify_property_list_changed()

@export_group("Target Detection")
@export_range(0.1, 50.0, 0.1, "suffix:m") var player_detection_radius: float = 6.5:
	set(value):
		player_detection_radius = maxf(0.1, value)
		_configure_player_detector()

@export_group("Volley")
@export_range(1, 20, 1) var min_bullets_per_volley: int = 1
@export_range(1, 20, 1) var max_bullets_per_volley: int = 5
@export_range(0.0, 90.0, 1.0, "suffix:deg") var max_bullet_angle_offset_degrees: float = 0.0
@export_range(0.01, 10.0, 0.01, "suffix:s") var shot_interval: float = 0.2

@export_group("Multi Direction")
@export_range(1, 12, 1) var scattershot_bullet_count: int = 5
@export_range(0.0, 180.0, 1.0, "suffix:deg") var scattershot_arc_degrees: float = 50.0

var _attack_cooldown_remaining: float = 0.0
var _projectiles: Array[BarrelBullet] = []
var _aim_direction: Vector3 = Vector3.ZERO

@onready var bullet_spawn: Marker3D = $Direction/BulletSpawn


func _validate_property(property: Dictionary) -> void:
	if property.name == "auto_aim_at_player":
		if trigger_mode != TriggerMode.AUTO:
			property.usage &= ~PROPERTY_USAGE_EDITOR
	elif property.name == "player_detection_radius":
		if trigger_mode == TriggerMode.AUTO and not auto_aim_at_player:
			property.usage &= ~PROPERTY_USAGE_EDITOR
	elif property.name in ["scattershot_bullet_count", "scattershot_arc_degrees"]:
		if direction_mode != DirectionMode.MULTI:
			property.usage &= ~PROPERTY_USAGE_EDITOR
	elif property.name == "max_bullet_angle_offset_degrees":
		if direction_mode != DirectionMode.SINGLE:
			property.usage &= ~PROPERTY_USAGE_EDITOR


func get_bullet_count() -> int:
	var minimum := mini(min_bullets_per_volley, max_bullets_per_volley)
	var maximum := maxi(min_bullets_per_volley, max_bullets_per_volley)
	return randi_range(minimum, maximum)


func can_trigger_attack() -> bool:
	if dead or data == null:
		return false
	if should_aim_at_target():
		return has_target()
	return true


func should_aim_at_target() -> bool:
	if trigger_mode == TriggerMode.DETECT_PLAYER:
		return true
	return auto_aim_at_player


func _ready() -> void:
	_configure_player_detector()
	if Engine.is_editor_hint():
		return
	died.connect(_clear_projectiles)
	super()


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		_configure_player_detector()


func start_attack_cooldown(duration: float) -> void:
	_attack_cooldown_remaining = maxf(0.0, duration)


func update_attack_cooldown(delta: float) -> bool:
	_attack_cooldown_remaining = maxf(0.0, _attack_cooldown_remaining - maxf(0.0, delta))
	return _attack_cooldown_remaining <= 0.0


func fire() -> void:
	if dead or data == null:
		return
	if direction_mode == DirectionMode.MULTI:
		fire_fan_volley(scattershot_bullet_count, scattershot_arc_degrees)
	else:
		fire_single()


func fire_single() -> void:
	if dead or data == null:
		return
	var maximum_offset := deg_to_rad(max_bullet_angle_offset_degrees)
	var offset := randf_range(-maximum_offset, maximum_offset)
	var direction := _get_firing_direction().rotated(Vector3.UP, offset)
	_spit_muzzle_ink(direction)
	_fire_in_direction(direction)


## `offset_degrees` turns the whole fan, so a follow-up volley can fill the gaps of the last.
func fire_fan_volley(count: int, arc_degrees: float, offset_degrees: float = 0.0) -> void:
	if dead or data == null:
		return
	var bullet_count := maxi(1, count)
	var arc_radians := deg_to_rad(maxf(0.0, arc_degrees))
	var angle_step := 0.0 if bullet_count == 1 else arc_radians / float(bullet_count - 1)
	var start_angle := -arc_radians * 0.5 + deg_to_rad(offset_degrees)
	var aim := _get_firing_direction()
	_spit_muzzle_ink(aim)
	for index in range(bullet_count):
		var angle := start_angle + angle_step * index
		_fire_in_direction(aim.rotated(Vector3.UP, angle))


## Whether the shot leaves along one line that a ground strip can show.
func shows_aim_lane() -> bool:
	return direction_mode == DirectionMode.SINGLE


## Where that strip points: at the target while still aiming, else along the locked aim.
func get_aim_lane_direction(locked: bool) -> Vector3:
	if not locked and should_aim_at_target() and has_target():
		var offset := target.global_position - bullet_spawn.global_position
		offset.y = 0.0
		if not offset.is_zero_approx():
			return offset.normalized()
	return _get_firing_direction()


func aim_at_target() -> bool:
	if not has_target():
		return false
	var offset := target.global_position - global_position
	offset.y = 0.0
	if offset.is_zero_approx():
		return true
	# Face the target first so the muzzle marker is in its final position.
	face_direction(offset)
	offset = target.global_position - bullet_spawn.global_position
	offset.y = 0.0
	if not offset.is_zero_approx():
		_aim_direction = offset.normalized()
	return true


func _get_firing_direction() -> Vector3:
	if should_aim_at_target() and not _aim_direction.is_zero_approx():
		return _aim_direction
	return last_facing_direction


func _fire_in_direction(direction: Vector3) -> void:
	_spawn_bullet(direction, bullet_spawn.global_position)


## Ink spat from the mouth for one volley, sized with the barrel. A zero direction sprays
## all around.
func _spit_muzzle_ink(direction: Vector3) -> void:
	var parent := _get_projectile_parent()
	var ink := MUZZLE_INK_SCENE.instantiate() as BarrelMuzzleInk
	parent.add_child(ink)
	ink.global_position = bullet_spawn.global_position
	get_node("/root/AudioManager").play_sfx_3d(
		SHOT_SOUND, ink.global_position, SHOT_VOLUME_DB, randf_range(0.93, 1.08)
	)
	var size := visual.scale.x if is_instance_valid(visual) else 1.0
	ink.play(direction, size)


func _get_projectile_parent() -> Node:
	var parent := get_tree().current_scene
	return parent if is_instance_valid(parent) else get_tree().root


func _get_bullet_damage_hp() -> float:
	return data.attack_damage


func _create_bullet() -> BarrelBullet:
	return BULLET_SCENE.instantiate() as BarrelBullet


func _spawn_bullet(direction: Vector3, spawn_position: Vector3) -> void:
	var bullet := _create_bullet()
	if bullet == null:
		return
	bullet.lifetime = bullet_lifetime
	bullet.gravity = bullet_gravity
	bullet.ground_bounce = bullet_ground_bounce
	bullet.visual_scale = bullet_visual_scale
	bullet.ink_hit = ink_hit
	bullet.launch(self, team, direction, bullet_speed, _get_bullet_damage_hp())
	_get_projectile_parent().add_child(bullet)
	bullet.global_position = spawn_position
	_projectiles.append(bullet)
	bullet.tree_exited.connect(_on_projectile_tree_exited.bind(bullet), CONNECT_ONE_SHOT)


func _clear_projectiles() -> void:
	for projectile: BarrelBullet in _projectiles:
		if is_instance_valid(projectile):
			projectile.finish()
	_projectiles.clear()


func _on_projectile_tree_exited(projectile: BarrelBullet) -> void:
	_projectiles.erase(projectile)


func _configure_player_detector() -> void:
	if not is_inside_tree():
		return
	var collision := get_node_or_null("TargetDetector/CollisionShape3D") as CollisionShape3D
	if collision == null:
		return
	var shape := collision.shape as CylinderShape3D
	if shape != null and not is_equal_approx(shape.radius, player_detection_radius):
		shape.radius = player_detection_radius
