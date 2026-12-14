@tool
class_name VolatileBarrel
extends Barrel
## A Barrel packed with powder. It spits red shot, and the last one of each volley is a bomb
## lobbed onto where Foxy stands. On death it leaves a warning ring that blows up. Blasts pick
## no side, so killing it among other enemies pays off.

const FUSE_SPARK := preload("res://assets/spine/enemies/Enemy_Barrel/powder/fuse_spark.png")
const SHOT_SCENE := preload("res://gameplay/enemies/barrel/volatile/volatile_barrel_bullet.tscn")
const SPARK_PIXEL_SIZE := 0.006
const SPARK_RENDER_PRIORITY := 4
## Pulls the spark in front of the artwork without moving it on screen noticeably.
const SPARK_DEPTH_METERS := 0.12
const SPARK_FLICKER_HZ := 9.0
const SPARK_FLICKER_AMOUNT := 0.18

@export var blast_profile: StormStrikeProfile
## Small blast of the lobbed shot. Its warning time is also the shot's flight time.
@export var shot_blast_profile: StormStrikeProfile
## Artwork size of the lobbed shot, over the other shots of the volley.
@export_range(1.0, 3.0, 0.05) var bomb_visual_scale: float = 1.6
## Height of the fuse end above the barrel's feet, on screen.
@export_range(0.0, 4.0, 0.01, "suffix:m") var fuse_height_meters: float = 1.5

var _spark: Sprite3D
var _spark_seconds: float = 0.0
var _shots_left_in_volley: int = 0


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	_spark = Sprite3D.new()
	_spark.name = "FuseSpark"
	_spark.texture = FUSE_SPARK
	_spark.pixel_size = SPARK_PIXEL_SIZE
	_spark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_spark.shaded = false
	# Drawn after the Spine artwork, which is transparent too.
	_spark.render_priority = SPARK_RENDER_PRIORITY
	add_child(_spark)
	died.connect(_on_volatile_died)


func _process(delta: float) -> void:
	super(delta)
	if Engine.is_editor_hint() or not is_instance_valid(_spark) or dead:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	_spark_seconds += delta
	var view := camera.global_basis.orthonormalized()
	var size := visual.global_basis.get_scale().y if is_instance_valid(visual) else 1.0
	_spark.global_position = (
		global_position + view.y * fuse_height_meters * size + view.z * SPARK_DEPTH_METERS
	)
	var wave := sin(_spark_seconds * TAU * SPARK_FLICKER_HZ)
	_spark.scale = Vector3.ONE * size * (1.0 + wave * SPARK_FLICKER_AMOUNT)


## The lobbed bomb marks its own landing spot.
func shows_aim_lane() -> bool:
	return false


func get_bullet_count() -> int:
	_shots_left_in_volley = super()
	return _shots_left_in_volley


## Another powder barrel's blast sets this one off, however much HP it has left.
func receive_damage(damage: DamageContext) -> float:
	var strike := damage.source as StormStrike if damage != null else null
	if strike != null and strike.profile == blast_profile and is_instance_valid(hp):
		damage.amount_hp = maxf(damage.amount_hp, hp.current_hp)
	return super(damage)


func _create_bullet() -> BarrelBullet:
	return SHOT_SCENE.instantiate() as BarrelBullet


func _spawn_bullet(direction: Vector3, spawn_position: Vector3) -> void:
	_shots_left_in_volley -= 1
	super(direction, spawn_position)
	if _shots_left_in_volley != 0 or shot_blast_profile == null or not has_target():
		return
	var shot := _projectiles.back() as VolatileBarrelBullet
	var landing := Vector3(target.global_position.x, global_position.y, target.global_position.z)
	var warning := StormStrike.spawn(_get_projectile_parent(), landing, shot_blast_profile)
	shot.visual_scale *= bomb_visual_scale
	shot.lob(landing, shot_blast_profile.telegraph_seconds, warning)


## A dying barrel takes its shots with it, so a bomb still in the air never goes off.
func _clear_projectiles() -> void:
	for projectile: BarrelBullet in _projectiles:
		if is_instance_valid(projectile):
			(projectile as VolatileBarrelBullet).defuse()
	super()


func _on_volatile_died() -> void:
	if is_instance_valid(_spark):
		_spark.queue_free()
	if blast_profile == null:
		push_error("VolatileBarrel: assign a blast profile.")
		return
	# Deferred: a death can happen inside a physics callback or another blast's hit loop.
	_spawn_blast.call_deferred(_get_projectile_parent(), global_position)


func _spawn_blast(parent: Node, at: Vector3) -> void:
	if is_instance_valid(parent) and parent.is_inside_tree():
		StormStrike.spawn(parent, at, blast_profile)
