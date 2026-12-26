class_name MistyEnemyLandGuard
extends Node
## Keeps grounded enemies of a Misty room on land Foxy can stand on.
##
## Misty rooms carve deep water into the island (lakes, channels) and Foxy stops at its shore,
## but the ground collision under the water is still there. A Firefly landing after a flight
## or a Venom Vine resurfacing can pick a spot in that water, where Foxy cannot hit it. This
## node reads the room's land mask (the alpha of the ground's footprint texture, the same mask
## that draws the shore) and moves an enemy that stays off land for `grace_seconds` back to the
## nearest land, `inland_meters` from the shore. Airborne enemies and bosses are left alone.

const CHECK_SECONDS := 0.2
const ALPHA_LAND := 0.5
const SEARCH_STEP_METERS := 0.5
const SEARCH_RINGS := 24

@export_range(0.0, 3.0, 0.05, "suffix:s") var grace_seconds: float = 0.6
@export_range(0.0, 3.0, 0.05, "suffix:m") var inland_meters: float = 1.0

var _mask: Image
var _sprite: Sprite3D
var _size_meters := Vector2.ZERO
var _off_land := {}
var _check_left := 0.0


func _ready() -> void:
	_sprite = get_parent().get_node_or_null("Environment/BaseGround/Sprite3D") as Sprite3D
	if _sprite == null or _sprite.texture == null:
		set_physics_process(false)
		return
	var material := _sprite.material_override as ShaderMaterial
	var footprint: Texture2D = null
	if material != null:
		footprint = material.get_shader_parameter(&"footprint_texture") as Texture2D
	if footprint == null:
		footprint = _sprite.texture
	_mask = footprint.get_image()
	if _mask == null:
		set_physics_process(false)
		return
	if _mask.is_compressed():
		_mask.decompress()
	_size_meters = Vector2(_sprite.texture.get_size()) * _sprite.pixel_size


func _physics_process(delta: float) -> void:
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_SECONDS
	for node: Node in get_tree().get_nodes_in_group(&"enemy"):
		var enemy := node as EnemyBase
		if enemy == null or enemy.dead or enemy.is_in_group(&"boss"):
			continue
		if enemy.has_method("is_airborne") and enemy.call("is_airborne"):
			_off_land.erase(enemy.get_instance_id())
			continue
		var id := enemy.get_instance_id()
		if is_land(enemy.global_position):
			_off_land.erase(id)
			continue
		_off_land[id] = float(_off_land.get(id, 0.0)) + CHECK_SECONDS
		if _off_land[id] < grace_seconds:
			continue
		var shore := nearest_land(enemy.global_position)
		if shore.is_finite():
			enemy.global_position = Vector3(shore.x, enemy.global_position.y, shore.z)
			enemy.velocity = Vector3.ZERO
		_off_land.erase(id)


## Whether `point` is on the island, outside carved water.
func is_land(point: Vector3) -> bool:
	var uv := _uv_of(point)
	if uv.x < 0.0 or uv.y < 0.0 or uv.x >= 1.0 or uv.y >= 1.0:
		return false
	var px := Vector2i(int(uv.x * _mask.get_width()), int(uv.y * _mask.get_height()))
	return _mask.get_pixelv(px).a >= ALPHA_LAND


## The nearest point to `point` that is land with `inland_meters` of land around it, or INF.
func nearest_land(point: Vector3) -> Vector3:
	for ring in range(1, SEARCH_RINGS + 1):
		var radius := ring * SEARCH_STEP_METERS
		var steps := maxi(8, ring * 8)
		for i in steps:
			var angle := TAU * i / steps
			var candidate := point + Vector3(cos(angle), 0.0, sin(angle)) * radius
			if _is_inland(candidate):
				return candidate
	return Vector3.INF


func _is_inland(point: Vector3) -> bool:
	if not is_land(point):
		return false
	for offset: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		if not is_land(point + offset * inland_meters):
			return false
	return true


func _uv_of(point: Vector3) -> Vector2:
	# The ground sprite lies flat: its local X runs east and local Y north on the image.
	var local := _sprite.global_transform.affine_inverse() * point
	return Vector2(local.x, -local.y) / _size_meters + Vector2(0.5, 0.5)
