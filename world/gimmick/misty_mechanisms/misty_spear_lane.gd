class_name MistySpearLane
extends MistyRhythmZone
## A cluster of old spears facing down a lane (Misty room 14). Anyone stepping into the lane,
## Foxy or an enemy, makes the lane warn, then the spears fly down its whole length and hit
## everyone in it. The cluster then needs `rest_seconds` to reload. Lure enemies across a lane.
## The lane runs along local -Z -> +Z; the cluster stands at its -Z end.

const SPEAR_LENGTH_METERS := 1.6
const SPEAR_THICKNESS_METERS := 0.12
const SPEAR_HEIGHT_METERS := 0.9
## The spear cluster art (optional child `Cluster`) stands just behind the lane start.
const CLUSTER_BEHIND_METERS := 0.6

@export_range(0.0, 20.0, 0.25) var player_damage_hp: float = 2.0
@export_range(0.0, 50.0, 0.5) var enemy_damage_hp: float = 8.0
@export var spear_color := Color(0.32, 0.27, 0.22, 1.0)

var _spear: MeshInstance3D


func _ready() -> void:
	trigger = Trigger.ON_ENTER
	# Built before super(): the base sets the first phase in _ready, which hides the spear.
	_build_spear()
	super()
	var cluster := get_node_or_null("Cluster") as Sprite3D
	if cluster != null:
		cluster.position.z = -box_size.y * 0.5 - CLUSTER_BEHIND_METERS
		if cluster.texture != null:
			cluster.offset.y = cluster.texture.get_height() * 0.5


func _build_spear() -> void:
	_spear = MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(SPEAR_THICKNESS_METERS, SPEAR_THICKNESS_METERS, SPEAR_LENGTH_METERS)
	var material := StandardMaterial3D.new()
	material.albedo_color = spear_color
	mesh.material = material
	_spear.mesh = mesh
	_spear.visible = false
	add_child(_spear)


func _on_phase(new_phase: MistyRhythmZone.Phase) -> void:
	if new_phase != Phase.ACTIVE:
		_spear.visible = false
		return
	var start := to_global(Vector3(0.0, 0.0, -box_size.y * 0.5))
	for body: Node3D in bodies_inside():
		if body is Player:
			(body as Player).receive_damage(_make_damage(player_damage_hp, start))
		elif body is EnemyBase:
			(body as EnemyBase).receive_damage(_make_damage(enemy_damage_hp, start))
	_spear.visible = true
	_spear.position = Vector3(0.0, SPEAR_HEIGHT_METERS, -box_size.y * 0.5)


func _while_active(_delta: float) -> void:
	var progress := 1.0 - clampf(_phase_left / maxf(active_seconds, 0.01), 0.0, 1.0)
	_spear.position.z = lerpf(-box_size.y * 0.5, box_size.y * 0.5, progress)
