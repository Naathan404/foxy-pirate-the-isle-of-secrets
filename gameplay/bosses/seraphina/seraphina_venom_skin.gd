class_name SeraphinaVenomSkin
extends Node3D
## The skin Seraphina leaves behind, with sacs of venom that burst from the head to the tail.
## Only the sacs hurt. The rest of the skin collapses after the last one.

signal cleared(skin: SeraphinaVenomSkin)

const VFX := preload("res://gameplay/bosses/seraphina/seraphina_combat_vfx.gd")
const LOCOMOTION := preload("res://gameplay/bosses/seraphina/seraphina_locomotion.gd")
const FIRST_BURST_SECONDS := 1.25
const NEXT_BURST_SECONDS := 0.38
const FIRST_JOINT := 6
const LAST_JOINT := 112
const JOINT_STEP := 4
# A sac high up on a coil would not touch the ground it warns about.
const MAX_SAC_HEIGHT_METERS := 2.2
const SPREAD_IN_RADII := 1.5
const COVER_HEIGHT_METERS := 0.6
const COVER_RADIUS_METERS := 1.0
const POOL_SECONDS := 4.0
const POOL_CAP := 6
const POOL_RADIUS_SHARE := 0.75

var _boss: SeraphinaBoss
var _husk := SeraphinaShedHusk.new()
var _sacs: Array[SeraphinaVenomSac] = []
var _joints := PackedInt32Array()
var _left := 0
var _radius := 2.2


func setup(
	boss: SeraphinaBoss, body: PackedVector3Array, radii: PackedFloat32Array, count: int,
	radius: float, damage_hp: float
) -> void:
	_boss = boss
	_radius = radius
	_joints = choose_joints(body, count, radius, boss.global_position.y)
	add_child(_husk)
	_husk.wear(body, radii, boss.phase_index)
	for i: int in range(_joints.size()):
		var at := body[_joints[i]]
		var sac := SeraphinaVenomSac.new()
		sac.setup(
			boss, boss.phase_index, radius, damage_hp,
			FIRST_BURST_SECONDS + NEXT_BURST_SECONDS * float(i),
			at.y + radii[_joints[i]] - boss.global_position.y
		)
		sac.position = Vector3(at.x, boss.global_position.y, at.z)
		sac.burst.connect(_on_sac_burst)
		add_child(sac)
		_sacs.append(sac)
	_left = _sacs.size()
	if _left == 0:
		_husk.crumble()


static func choose_joints(
	body: PackedVector3Array, count: int, radius: float, ground_y: float
) -> PackedInt32Array:
	## Joints spread over the skin from head to tail. Their rings lie inside the arena and
	## hardly overlap.
	var usable := PackedInt32Array()
	for joint: int in range(FIRST_JOINT, mini(LAST_JOINT, body.size()), JOINT_STEP):
		var at := body[joint]
		if (at.y - ground_y <= MAX_SAC_HEIGHT_METERS
				and at.distance_to(LOCOMOTION.clamp_to_arena(at)) < 0.01
				and not _is_covered(body, joint)):
			usable.append(joint)
	var chosen := PackedInt32Array()
	for slot: int in range(count):
		var goal := (float(slot) + 0.5) / float(count) * float(LAST_JOINT)
		var best := -1
		for joint: int in usable:
			if best >= 0 and absf(float(joint) - goal) >= absf(float(best) - goal):
				continue
			var free := true
			for other: int in chosen:
				free = free and LOCOMOTION.planar_distance(body[joint], body[other]) >= radius * SPREAD_IN_RADII
			if free:
				best = joint
		if best >= 0:
			chosen.append(best)
	chosen.sort()
	return chosen


static func _is_covered(body: PackedVector3Array, joint: int) -> bool:
	## Another part of the body lies on top of this one.
	for other: Vector3 in body:
		if (other.y > body[joint].y + COVER_HEIGHT_METERS
				and LOCOMOTION.planar_distance(other, body[joint]) < COVER_RADIUS_METERS):
			return true
	return false


func get_sacs() -> Array[SeraphinaVenomSac]:
	return _sacs.filter(func(sac: Variant) -> bool: return is_instance_valid(sac))


func cancel() -> void:
	cleared.emit(self)
	queue_free()


func _physics_process(_delta: float) -> void:
	for i: int in range(_sacs.size()):
		if is_instance_valid(_sacs[i]) and not _sacs[i].is_queued_for_deletion():
			_husk.swell_sac(i, _joints[i], _sacs[i].charge, false)
	if not is_instance_valid(_husk):
		cancel()


func _on_sac_burst(sac: SeraphinaVenomSac, ripe: bool) -> void:
	var index := _sacs.find(sac)
	_husk.swell_sac(index, _joints[index], 1.0, true)
	if ripe and is_instance_valid(_boss):
		VFX.spawn_acid_trail_pool(
			_boss.get_parent(), _boss, sac.global_position, sac.global_position.y,
			_radius * POOL_RADIUS_SHARE, POOL_SECONDS, _boss._active_pools, POOL_CAP
		)
	_left -= 1
	if _left <= 0:
		_husk.crumble()
