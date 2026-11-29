class_name TimeDilation
extends Node
## Slows the enemy side while everything else, Foxy included, keeps full speed.
##
## A slowed node only gets some of the physics ticks (about one in eight at 0.12), so its
## movement, animations, bound tweens, particles and countdowns all slow by the same share
## without any of them knowing. Its collision objects stay in the world meanwhile, so it can
## still be hit. Enemies and everything in `GROUP` are affected, including ones that appear
## later. Freeing this node, or `release()`, restores them all.

## Projectiles, hazards and other enemy-side objects that are not enemies join this group.
const GROUP := &"time_slowable"
const ENEMY_GROUP := &"enemy"
## Runs before any node it holds, so a tick is granted or withheld before they would use it.
const PHYSICS_PRIORITY := -1000

## Share of normal speed: 1 is normal, 0 stops them.
var speed: float = 1.0

var _credit: float = 0.0
## Instance id -> {node, original, applied}: the mode the game wants and the one set here.
var _held: Dictionary[int, Dictionary] = {}
## Collision object id -> {node, disable_mode}.
var _bodies: Dictionary[int, Dictionary] = {}


func _init() -> void:
	process_physics_priority = PHYSICS_PRIORITY


func _physics_process(_delta: float) -> void:
	if speed >= 1.0:
		_restore()
		return
	_gather()
	_credit += maxf(0.0, speed)
	var step := _credit >= 1.0
	if step:
		_credit -= 1.0
	for id: int in _held.keys():
		_apply(id, step)


func release() -> void:
	speed = 1.0
	_restore()
	set_physics_process(false)


func _exit_tree() -> void:
	_restore()


func _gather() -> void:
	for group: StringName in [ENEMY_GROUP, GROUP]:
		for node: Node in get_tree().get_nodes_in_group(group):
			var id := node.get_instance_id()
			# A node the game itself has frozen (rising from the ground) is left alone.
			if _held.has(id) or node.process_mode == Node.PROCESS_MODE_DISABLED:
				continue
			if _has_slowed_parent(node):
				continue
			_held[id] = {
				"node": weakref(node),
				"original": node.process_mode,
				"applied": node.process_mode,
			}


func _has_slowed_parent(node: Node) -> bool:
	var parent := node.get_parent()
	while parent != null:
		if parent.is_in_group(ENEMY_GROUP) or parent.is_in_group(GROUP):
			return true
		parent = parent.get_parent()
	return false


func _apply(id: int, step: bool) -> void:
	var entry := _held[id]
	var node := (entry["node"] as WeakRef).get_ref() as Node
	if not is_instance_valid(node):
		_held.erase(id)
		return
	# The game changed the mode while it was held: that is what to give back later.
	if node.process_mode != entry["applied"]:
		entry["original"] = node.process_mode
	if not step:
		_keep_bodies(node)
	var mode: ProcessMode = entry["original"] if step else Node.PROCESS_MODE_DISABLED
	node.process_mode = mode
	entry["applied"] = mode


## A disabled collision object leaves the physics world by default; keep them all in it.
func _keep_bodies(node: Node) -> void:
	var found: Array[Node] = node.find_children("*", "CollisionObject3D", true, false)
	if node is CollisionObject3D:
		found.append(node)
	for child: Node in found:
		var body := child as CollisionObject3D
		var id := body.get_instance_id()
		if _bodies.has(id):
			continue
		_bodies[id] = {"node": weakref(body), "disable_mode": body.disable_mode}
		body.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE


func _restore() -> void:
	for entry: Dictionary in _held.values():
		var node := (entry["node"] as WeakRef).get_ref() as Node
		if is_instance_valid(node) and node.process_mode == entry["applied"]:
			node.process_mode = entry["original"]
	_held.clear()
	# Only once everything runs again is it safe to give the disable modes back.
	for entry: Dictionary in _bodies.values():
		var body := (entry["node"] as WeakRef).get_ref() as CollisionObject3D
		if is_instance_valid(body):
			body.disable_mode = entry["disable_mode"]
	_bodies.clear()
	_credit = 0.0
