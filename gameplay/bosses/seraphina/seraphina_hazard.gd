class_name SeraphinaHazard
extends Node3D
## Locked warning followed by one hit or a short poison pool.

const WARNING_COLOR := Color(1.0, 0.35, 0.12, 0.42)
const POISON_COLOR := Color(0.35, 0.9, 0.15, 0.55)
const WARNING_HEIGHT_METERS := 0.08
const VENOM_ARC_METERS := 1.8
const TRAVEL_MOTE_RADIUS_METERS := 0.16
const HUNT_TRAIL_MOTES := 3

var source: BossBase
var radius_meters: float = 1.0
var warning_seconds: float = 0.8
var active_seconds: float = 0.12
var damage_hp: float = 1.0
var poison: bool = false
var kind: StringName = &"tail"
var travel_origin: Vector3 = Vector3.ZERO

var _elapsed_seconds: float = 0.0
var _tick_remaining_seconds: float = 0.0
var _started: bool = false
var _hit: bool = false
var _disk: MeshInstance3D
var _material: StandardMaterial3D
var _travel_motes: Array[MeshInstance3D] = []
var _root_bite: MeshInstance3D


func _ready() -> void:
	_disk = MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius_meters
	mesh.bottom_radius = radius_meters
	mesh.height = 0.03
	mesh.radial_segments = 48
	_disk.mesh = mesh
	_disk.position.y = WARNING_HEIGHT_METERS
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.no_depth_test = true
	_material.albedo_color = (POISON_COLOR if kind == &"fang_hair" else WARNING_COLOR)
	_material.emission_enabled = true
	_material.emission = _material.albedo_color
	_disk.material_override = _material
	add_child(_disk)
	if poison or kind == &"hunt":
		_create_travel_motes()
	if kind == &"hunt":
		_create_root_bite()


func _process(delta: float) -> void:
	if not is_instance_valid(source) or source.dead:
		queue_free()
		return
	_elapsed_seconds += delta
	if not _started:
		var progress := clampf(_elapsed_seconds / warning_seconds, 0.0, 1.0)
		_material.albedo_color.a = 0.2 + 0.3 * (0.5 + 0.5 * sin(progress * TAU * 4.0))
		_update_travel_motes(progress)
		if _elapsed_seconds >= warning_seconds:
			_started = true
			_elapsed_seconds = 0.0
			_material.albedo_color = POISON_COLOR if poison else Color(1.0, 0.15, 0.08, 0.65)
			for mote in _travel_motes:
				mote.visible = false
			if is_instance_valid(_root_bite):
				_root_bite.visible = true
			_damage_player()
			_tick_remaining_seconds = 0.7
		return
	if poison:
		_tick_remaining_seconds -= delta
		if _tick_remaining_seconds <= 0.0:
			_tick_remaining_seconds = 0.7
			_damage_player()
	if _elapsed_seconds >= active_seconds:
		queue_free()


func _create_travel_motes() -> void:
	var mote_count := HUNT_TRAIL_MOTES if kind == &"hunt" else 1
	var mote_color := Color(0.48, 1.0, 0.16)
	var mote_material := StandardMaterial3D.new()
	mote_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote_material.albedo_color = mote_color
	mote_material.emission_enabled = true
	mote_material.emission = mote_color
	var sphere := SphereMesh.new()
	sphere.radius = TRAVEL_MOTE_RADIUS_METERS
	sphere.height = TRAVEL_MOTE_RADIUS_METERS * 2.0
	for index in mote_count:
		var mote := MeshInstance3D.new()
		mote.mesh = sphere
		mote.material_override = mote_material
		add_child(mote)
		_travel_motes.append(mote)


func _update_travel_motes(progress: float) -> void:
	for index in _travel_motes.size():
		var mote := _travel_motes[index]
		var fraction := maxf(0.0, progress - float(index) * 0.15)
		mote.global_position = travel_origin.lerp(global_position, fraction)
		if poison:
			mote.global_position.y += sin(fraction * PI) * VENOM_ARC_METERS
		else:
			mote.global_position.y = global_position.y + 0.16
		mote.scale = Vector3.ONE * (1.0 - float(index) * 0.17)


func _create_root_bite() -> void:
	_root_bite = MeshInstance3D.new()
	var root_mesh := CylinderMesh.new()
	root_mesh.top_radius = 0.04
	root_mesh.bottom_radius = 0.28
	root_mesh.height = 1.35
	root_mesh.radial_segments = 7
	_root_bite.mesh = root_mesh
	_root_bite.position.y = 0.68
	var root_material := StandardMaterial3D.new()
	root_material.albedo_color = Color(0.31, 0.58, 0.16)
	root_material.emission_enabled = true
	root_material.emission = Color(0.22, 0.7, 0.1)
	_root_bite.material_override = root_material
	_root_bite.visible = false
	add_child(_root_bite)


func _damage_player() -> void:
	if _hit and not poison:
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	if not is_instance_valid(player) or player.dead:
		return
	var distance := (
		Vector2(
			player.global_position.x - global_position.x,
			player.global_position.z - global_position.z
		)
		. length()
	)
	if distance > radius_meters:
		return
	var context := DamageContext.new()
	context.source = source
	context.source_team = CombatTeams.ENEMY
	context.base_amount_hp = damage_hp
	context.amount_hp = damage_hp
	context.origin = global_position
	context.tag = &"poison" if poison else &"seraphina_strike"
	player.receive_damage(context)
	_hit = true
