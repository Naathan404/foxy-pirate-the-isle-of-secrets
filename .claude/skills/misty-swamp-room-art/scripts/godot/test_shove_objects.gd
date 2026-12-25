## Plays the shove objects of a Misty room in the real scene: starts the raid if there is one,
## advances waves until every object has risen, hits each object twice toward the room centre
## and reports how far it moved, what it hit and whether it burst or broke.
## Prints `SHOVE ...` lines and `SHOVE RESULT ok|fail`.
##
## godot --path . --script <this> -- res://world/biomes/misty_swamp/map/room_XX.tscn
extends SceneTree

const RAID_KILL_EVERY_SECONDS := 1.5
const RISE_TIMEOUT_SECONDS := 40.0
const MOVE_WAIT_SECONDS := 1.6
const MIN_MOVE_METERS := 1.0
## Foxy stands still in a live raid; without this she dies and the room reloads mid-test.
const SAFE_HP := 100000.0

var _failures := 0
var _strikes := 0


func _initialize() -> void:
	var scene_path := OS.get_cmdline_user_args()[0]
	node_added.connect(func(node: Node) -> void: _strikes += int(node is StormStrike))
	change_scene_to_file.call_deferred(scene_path)
	for _frame in 10:
		await process_frame
	var objects: Array[MistyShoveObject] = []
	for node: Node in current_scene.find_children("*", "MistyShoveObject", true, false):
		objects.append(node as MistyShoveObject)
	print("SHOVE %s has %d objects" % [scene_path.get_file(), objects.size()])
	if objects.is_empty():
		_fail("no shove objects")
	var health := (get_first_node_in_group(&"player") as Player).hp
	health.set_max_hp_modifier(&"shove_test", SAFE_HP)
	health.set_current_hp(SAFE_HP)
	await _raise_all(objects)
	for object in objects:
		# A firework crate's burst can take a neighbour with it.
		if is_instance_valid(object):
			await _shove_twice(object)
	print("SHOVE RESULT %s" % ("ok" if _failures == 0 else "fail (%d)" % _failures))
	quit()


func _raise_all(objects: Array[MistyShoveObject]) -> void:
	var stages := current_scene.find_children("*", "RaidStage", true, false)
	if stages.is_empty():
		# Monsters shove the objects too, which would spoil the measured distances.
		for node: Node in current_scene.find_children("*", "EnemyBase", true, false):
			node.queue_free()
		return
	for node: Node in stages:
		(node as RaidStage).start_manually()
	var elapsed := 0.0
	var kill_timer := 0.0
	while elapsed < RISE_TIMEOUT_SECONDS and objects.any(_is_hidden):
		await physics_frame
		var delta := root.get_physics_process_delta_time()
		elapsed += delta
		kill_timer += delta
		if kill_timer >= RAID_KILL_EVERY_SECONDS:
			kill_timer = 0.0
			for node: Node in current_scene.find_children("*", "EnemyBase", true, false):
				if not (node as EnemyBase).dead:
					(node as EnemyBase).die()
	var hidden := objects.filter(_is_hidden).size()
	print("SHOVE risen %d/%d after %.0f s" % [objects.size() - hidden, objects.size(), elapsed])
	if hidden > 0:
		_fail("%d objects never rose" % hidden)
	# Let the last risers finish turning solid.
	for _frame in 90:
		await physics_frame


func _shove_twice(object: MistyShoveObject) -> void:
	for attempt in 2:
		if not is_instance_valid(object):
			return
		var start := object.global_position
		var strikes_before := _strikes
		var toward_centre := -start
		toward_centre.y = 0.0
		var damage := DamageContext.new()
		damage.amount_hp = 1.0
		damage.direction = toward_centre.normalized()
		damage.origin = start - damage.direction
		object.receive_damage(damage)
		var waited := 0.0
		while waited < MOVE_WAIT_SECONDS:
			await physics_frame
			waited += root.get_physics_process_delta_time()
		var gone := not is_instance_valid(object)
		var moved := 0.0 if gone else start.distance_to(object.global_position)
		print(
			"SHOVE %s hit %d: moved %.1f m, gone %s, bursts %d"
			% [object.name if not gone else "(freed)", attempt + 1, moved, gone,
				_strikes - strikes_before]
		)
		if not gone and moved < MIN_MOVE_METERS and not _touches_another(object):
			_fail("object barely moved from %s" % start)
		if gone:
			return


## Every object is shoved toward the centre, so the last ones may already lean on another.
func _touches_another(object: MistyShoveObject) -> bool:
	for node: Node in get_nodes_in_group(MistyShoveObject.GROUP):
		var other := node as MistyShoveObject
		if other == null or other == object:
			continue
		var reach := object.footprint_radius_meters + other.footprint_radius_meters + 0.6
		if object.global_position.distance_to(other.global_position) <= reach:
			return true
	return false


func _is_hidden(object: MistyShoveObject) -> bool:
	return is_instance_valid(object) and not object.is_risen()


func _fail(reason: String) -> void:
	_failures += 1
	print("SHOVE FAIL %s" % reason)
