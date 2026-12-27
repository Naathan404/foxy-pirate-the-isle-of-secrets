class_name MistySpearLane
extends MistyRhythmZone
## A cluster of old spears facing down a lane (Misty room 14). On a steady beat the lane warns,
## then the spears fly down its whole length and hit everyone in it, Foxy or enemy. The cluster
## then needs `rest_seconds` to reload. Lanes take turns (`phase_offset_seconds`), so the player
## can learn the beat and lure enemies across. With `trigger` ON_ENTER a lane waits for a step.
## The lane runs along local -Z -> +Z; the cluster stands at its -Z end.

const SPEAR_LENGTH_METERS := 1.6
const SPEAR_THICKNESS_METERS := 0.12
const SPEAR_HEIGHT_METERS := 0.9
## The spear cluster art (optional child `Cluster`) stands just behind the lane start.
const CLUSTER_BEHIND_METERS := 0.6

@export_range(0.0, 20.0, 0.25) var player_damage_hp: float = 2.0
@export_range(0.0, 50.0, 0.5) var enemy_damage_hp: float = 8.0
@export var spear_color := Color(0.32, 0.27, 0.22, 1.0)
@export_group("Look")
## Side view of one flying spear, point to the right. Without it a plain box flies.
@export var spear_texture: Texture2D
@export_range(0.001, 0.05, 0.0001) var spear_pixel_size: float = 0.0107
## Cluster art while it reloads (no spears left). Same frame as the cluster's own texture.
@export var empty_cluster_texture: Texture2D

var _spear: Node3D
var _full_cluster_texture: Texture2D
var _hit_this_volley: Dictionary[int, bool] = {}


func _ready() -> void:
	# Built before super(): the base sets the first phase in _ready, which hides the spear.
	_build_spear()
	var cluster := get_node_or_null("Cluster") as Sprite3D
	if cluster != null:
		cluster.position.z = -box_size.y * 0.5 - CLUSTER_BEHIND_METERS
		_full_cluster_texture = cluster.texture
		if cluster.texture != null:
			cluster.offset.y = cluster.texture.get_height() * 0.5
	super()


func _build_spear() -> void:
	if spear_texture != null:
		# Flat along the lane, point first: the picture runs along +X, the lane along +Z.
		var sprite := Sprite3D.new()
		sprite.texture = spear_texture
		sprite.pixel_size = spear_pixel_size
		sprite.rotation_degrees = Vector3(-90.0, -90.0, 0.0)
		sprite.scale.y = 2.0
		sprite.shaded = false
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sprite.visible = false
		_spear = sprite
		add_child(_spear)
		return
	var box := MeshInstance3D.new()
	_spear = box
	var mesh := BoxMesh.new()
	mesh.size = Vector3(SPEAR_THICKNESS_METERS, SPEAR_THICKNESS_METERS, SPEAR_LENGTH_METERS)
	var material := StandardMaterial3D.new()
	material.albedo_color = spear_color
	mesh.material = material
	box.mesh = mesh
	_spear.visible = false
	add_child(_spear)


func _on_phase(new_phase: MistyRhythmZone.Phase) -> void:
	_show_cluster_full(new_phase == Phase.WARNING or _phase_left <= 0.0)
	if new_phase != Phase.ACTIVE:
		_spear.visible = false
		return
	_hit_this_volley.clear()
	_spear.visible = true
	_spear.position = Vector3(0.0, SPEAR_HEIGHT_METERS, -box_size.y * 0.5)


func _while_active(_delta: float) -> void:
	var progress := 1.0 - clampf(_phase_left / maxf(active_seconds, 0.01), 0.0, 1.0)
	var previous_z := _spear.position.z
	_spear.position.z = lerpf(-box_size.y * 0.5, box_size.y * 0.5, progress)
	var start := to_global(Vector3(0.0, 0.0, -box_size.y * 0.5))
	for body: Node3D in bodies_inside():
		var z := to_local(body.global_position).z
		var id := body.get_instance_id()
		if z < previous_z or z > _spear.position.z or _hit_this_volley.has(id):
			continue
		_hit_this_volley[id] = true
		if body is Player:
			(body as Player).receive_damage(_make_damage(player_damage_hp, start))
		elif body is EnemyBase:
			(body as EnemyBase).receive_damage(_make_damage(enemy_damage_hp, start))


func _process(_delta: float) -> void:
	# The base gives no call when the reload ends, so watch for it here.
	if phase == Phase.REST and _phase_left <= 0.0:
		_show_cluster_full(true)


func _show_cluster_full(full: bool) -> void:
	var cluster := get_node_or_null("Cluster") as Sprite3D
	if cluster == null or empty_cluster_texture == null:
		return
	cluster.texture = _full_cluster_texture if full else empty_cluster_texture
