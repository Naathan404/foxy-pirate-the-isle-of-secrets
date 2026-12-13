extends WeaponAttack

const SPRITE_FEEDBACK: Script = preload("res://gameplay/weapons/dagger_sprite_feedback.gd")

const IMPACT_VFX: Script = preload("res://gameplay/weapons/dagger_impact_vfx.gd")
const THROW_SOUND := preload("res://assets/audio/combat/dagger_skill.wav")
const CATCH_SOUND := preload("res://assets/audio/combat/dagger_catch.wav")
const TARGET_HIT_SOUND := preload("res://assets/audio/combat/dagger_throw_hit.wav")
const SPATIAL_IMPACT_SOUND := preload("res://assets/audio/combat/dagger_finisher_hit.wav")
const CATCH_VOLUME_DB := -14.0
const SPATIAL_IMPACT_VOLUME_DB := -5.0
const HIT_SOUND_INTERVAL_MSEC := 75
const RETURN_SPIN_PITCH := 1.16
const HIT_HOLD_SECONDS := 0.07
const CATCH_SHAKE_PIXELS := 3.5
const CATCH_SHAKE_SECONDS := 0.1

# Dao boomerang: bay thẳng khi ném, hết tầm hoặc gặp tường thì quay về người ném

# Tốc độ bay đi và bay về
@export var speed: float = 12.0
@export var return_speed: float = 16.0
# Tự hủy sau thời gian này nếu chưa về tới người ném
@export var lifetime: float = 6.0
# Khoảng cách đủ gần để coi như người ném đã bắt được dao
@export var catch_distance: float = 0.5
@export var height_offset: float = 0.9

@export_group("Blade Visual")
@export_range(0.0, 12.0, 0.1) var spin_turns_per_second: float = 3.6

@export_group("Game Feel")
@export_range(0.0, 0.3, 0.01) var launch_recoil: float = 0.14
@export_range(0.0, 0.3, 0.01) var enemy_recoil: float = 0.18
@export_range(0.0, 0.05, 0.001) var launch_hitstop: float = 0.022
@export_range(0.0, 6.0, 0.1) var launch_shake: float = 1.8
@export_range(-40.0, 0.0, 1.0) var throw_volume_db: float = -8.0
@export_range(-40.0, 0.0, 1.0) var hit_volume_db: float = -8.0

@export_group("Fire Trail")
## Lửa cam khi dao bay đi, đổi sang lửa xanh khi dao quay về (cùng màu với ThrowVFX).
## Để trống để tắt từng lượt.
@export var outbound_trail_scene: PackedScene = preload(
	"res://assets/vfx/fire_trails/Fire_Trail.tscn"
)
@export var return_trail_scene: PackedScene = preload(
	"res://assets/vfx/fire_trails/Blue_Fire_Trail.tscn"
)
## Trail gốc làm cho hiệu ứng lớn và chậm; hai hệ số này thu nhỏ về cỡ con dao.
@export_range(0.05, 1.0, 0.01) var trail_width_scale: float = 0.6
@export_range(0.05, 1.0, 0.01) var trail_time_scale: float = 0.2

var max_distance: float = 10.0
var flight_direction: Vector3
# tính quãng đường lượt đi
var distance_travelled: float = 0.0
var returning: bool = false
var thrower: Node3D
# Thời gian đã bay
var age: float = 0.0
var _fire_trail: ProjectileFireTrail
var _spin_angle: float = 0.0
var _next_hit_sound_msec: int = 0

@onready var hit_area: HitBox = $HitBox
@onready var _vfx: Node3D = $ThrowVFX
@onready var _blade: Sprite3D = $Blade
@onready var _spin_audio: AudioStreamPlayer3D = $SpinAudio
@onready var _audio := get_node("/root/AudioManager")


# windup
func _ready() -> void:
	set_physics_process(false)
	hit_area.hit_confirmed.connect(_on_hit_confirmed)
	hit_area.damage_prepared.connect(_on_damage_prepared)
	hit_area.body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	_spin_angle = fposmod(_spin_angle + TAU * spin_turns_per_second * delta, TAU)
	var blade_scale := _blade.global_basis.get_scale()
	_blade.global_basis = (
		camera.global_basis.orthonormalized()
		* Basis(Vector3.BACK, _spin_angle)
		* Basis.from_scale(blade_scale)
	)


func validate() -> bool:
	return (
		get_node_or_null("HitBox") is HitBox
		and speed > 0.0
		and return_speed > 0.0
		and lifetime > 0.0
		and catch_distance > 0.0
	)


# gọi khi kết thúc windup
func activate() -> void:
	if context == null or not is_instance_valid(context.actor):
		return
	super.activate()
	speed *= context.projectile_speed_multiplier
	return_speed *= context.projectile_speed_multiplier
	max_distance = context.range_units
	global_position = context.actor.global_position + Vector3.UP * height_offset
	# A teleport, not motion: do not draw the blade sliding in from where it waited.
	reset_physics_interpolation()
	launch(context.direction, context.actor)

	# setup hitbox
	hit_area.actor = context.actor
	hit_area.team = context.team
	hit_area.collision_layer = CombatLayers.PLAYER_ATTACK
	hit_area.collision_mask = CombatLayers.WORLD | CombatLayers.ENEMY_HURTBOX
	hit_area.scale = Vector3.ONE * context.hitbox_multiplier

	_begin_damage_pass()
	_vfx.start(_blade)
	_switch_fire_trail(outbound_trail_scene)
	_play_launch_feedback()
	_spin_audio.play()
	set_physics_process(true)


# phongs dao trên mặt phẳng xz
func launch(direction: Vector3, player: Node3D) -> void:
	flight_direction = Vector3(direction.x, 0.0, direction.z).normalized()
	thrower = player
	# Giữ độ cao tương đối này khi dao đuổi theo người ném ở lượt về
	height_offset = global_position.y - player.global_position.y
	distance_travelled = 0.0
	returning = false
	age = 0.0


func _physics_process(delta: float) -> void:
	age += delta
	# Dọn dao nếu foxy dead hoặc dao tồn tại quá lâu
	if not is_instance_valid(thrower) or age >= lifetime:
		_spin_audio.stop()
		_vfx.finish()
		_switch_fire_trail(null)
		queue_free()
		return

	if returning:
		var target = thrower.global_position + Vector3.UP * height_offset
		var heading: Vector3 = target - global_position
		global_position = global_position.move_toward(target, return_speed * delta)
		if global_position.distance_to(target) <= catch_distance:
			_spin_audio.stop()
			_audio.play_sfx(CATCH_SOUND, CATCH_VOLUME_DB)
			_vfx.finish(true)
			get_node("/root/ScreenShakeController").request(
				CATCH_SHAKE_PIXELS, CATCH_SHAKE_SECONDS, heading
			)
			_switch_fire_trail(null)
			queue_free()
			return
	else:
		# Giới hạn bước di chuyển để dao không bay quá tầm
		var distance: float = minf(speed * delta, max_distance - distance_travelled)
		var destination: Vector3 = global_position + flight_direction * distance
		# Quét đoạn đường sắp bay để tránh xuyên tường mỏng khi frame chậm.
		# Ray kiểm tra môi trường
		var query := PhysicsRayQueryParameters3D.create(
			global_position, destination, CombatLayers.WORLD
		)
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			global_position = hit.position
			_vfx.impact(global_position)
			_play_spatial_impact(global_position)
			_begin_return()
			return
		global_position = destination
		distance_travelled += distance
		if distance_travelled >= max_distance:
			_begin_return()
	if _fire_trail != null:
		_fire_trail.follow(_blade.global_position)


func _exit_tree() -> void:
	_switch_fire_trail(null)


func _begin_return() -> void:
	# Va chạm và kiểm tra tầm có thể cùng yêu cầu quay về; chỉ chuyển một lần.
	if returning:
		return
	returning = true
	_spin_audio.pitch_scale = RETURN_SPIN_PITCH
	_vfx.turn()
	_switch_fire_trail(return_trail_scene)
	_begin_damage_pass()


func _begin_damage_pass() -> void:
	hit_area.begin_attack_with_context(context.create_damage_context())


func _on_damage_prepared(damage: DamageContext, target: Node) -> void:
	context.damage_prepared.emit(damage, target)


# Chuyển hit đã gây sát thương về context để controller xử lý chaos và hiệu ứng vũ khí
func _on_hit_confirmed(damage: DamageContext, target: Node, applied_hp: float) -> void:
	context.damage_applied.emit(damage, target, applied_hp)
	if applied_hp > 0:
		var impact_scale := damage.get_impact_scale()
		var direction := flight_direction
		if returning and is_instance_valid(thrower):
			direction = (thrower.global_position - global_position).normalized()
		var at := _blade.global_position
		if (
			is_instance_valid(target)
			and target is EnemyBase
			and is_instance_valid(target.visual)
		):
			var center: Vector3 = target.visual.get_center_position()
			at = center + (at - center).limit_length(0.25)
			_sprite_feedback(target.visual.get_art_node()).kick(
				direction, enemy_recoil * impact_scale, true, impact_scale, HIT_HOLD_SECONDS
			)
		_vfx.impact(at, direction, impact_scale)
		_spawn_impact(at, direction, target, impact_scale)
		if (
			is_instance_valid(target)
			and (not target is DestructibleProp or target.is_in_group(&"training_dummy"))
		):
			_play_target_hit(impact_scale)
		else:
			_play_spatial_impact(at, impact_scale)


func _play_target_hit(impact_scale: float) -> void:
	var now := Time.get_ticks_msec()
	if now < _next_hit_sound_msec:
		return
	# Nearby enemies can all be hit in one pass. Play one cue for the cluster.
	_next_hit_sound_msec = now + HIT_SOUND_INTERVAL_MSEC
	# Keep the player's hit confirmation clear at the far end of the throw.
	var level := hit_volume_db + linear_to_db(impact_scale)
	_audio.play_sfx(TARGET_HIT_SOUND, level, randf_range(0.96, 1.035))


func _play_spatial_impact(at: Vector3, impact_scale: float = 1.0) -> void:
	var level := SPATIAL_IMPACT_VOLUME_DB + linear_to_db(impact_scale)
	_audio.play_sfx_3d(SPATIAL_IMPACT_SOUND, at, level, randf_range(0.96, 1.035))


func _spawn_impact(at: Vector3, direction: Vector3, target: Node, impact_scale: float) -> void:
	var killed := is_instance_valid(target) and target is EnemyBase and (target as EnemyBase).dead
	var color: Color = _vfx.return_color if returning else _vfx.outbound_color
	var impact: Node3D = IMPACT_VFX.new()
	impact.setup(
		at, direction, color, false, killed, impact_scale, global_position.y - height_offset
	)
	get_parent().add_child(impact)


func _play_launch_feedback() -> void:
	_audio.play_sfx(THROW_SOUND, throw_volume_db)
	if context.actor is Player and is_instance_valid(context.actor.visual.sprite):
		_sprite_feedback(context.actor.visual.sprite).kick(-flight_direction, launch_recoil)
	get_node("/root/HitstopController").request(launch_hitstop)
	get_node("/root/ScreenShakeController").request(launch_shake, 0.1)


func _sprite_feedback(sprite: Node3D) -> Node:
	var feedback := sprite.get_node_or_null("DaggerFeedback")
	if feedback == null:
		feedback = SPRITE_FEEDBACK.new()
		feedback.name = "DaggerFeedback"
		sprite.add_child(feedback)
	return feedback


# HitBox chạm môi trường thì yêu cầu quay về
func _on_body_entered(body: Node3D) -> void:
	if launched and body is PhysicsBody3D and (body.collision_layer & CombatLayers.WORLD) != 0:
		_begin_return()


## Leaves the current flame to fade where the blade is and starts `scene` there; null only
## stops the flame.
func _switch_fire_trail(scene: PackedScene) -> void:
	if _fire_trail != null:
		_fire_trail.release(_blade.global_position)
		_fire_trail = null
	if scene != null and is_inside_tree():
		_fire_trail = ProjectileFireTrail.new(
			scene, get_parent(), _blade.global_position, trail_width_scale, trail_time_scale
		)
