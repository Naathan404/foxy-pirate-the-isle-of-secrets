## Plays the hiding haystacks of Misty room 31 in the real scene: an enemy that has spotted
## Foxy must lose her 1 s after she steps into a haystack and not find her while she stays;
## once she steps out, its next hit taken must do double damage, and only that one.
## Prints `HAY ...` and `HAY RESULT ok|fail`.
##
## godot --path . --script <this> -- res://world/biomes/misty_swamp/map/room_31.tscn
extends SceneTree

const SETTLE_FRAMES := 60
const SPOT_WAIT_SECONDS := 1.5
const HIDE_WAIT_SECONDS := 2.5

var _failures := 0


func _initialize() -> void:
	change_scene_to_file.call_deferred(OS.get_cmdline_user_args()[0])
	for _frame in SETTLE_FRAMES:
		await process_frame
	var stack: Node3D = current_scene.find_children("*", "MistyHideHaystack", true, false)[0]
	var enemy: Node3D = _nearest_enemy(stack.global_position)
	var foxy := get_first_node_in_group(&"player") as Node3D
	# Let the enemy spot her, then make sure it is hunting her.
	foxy.global_position = enemy.global_position + Vector3(2.0, 0.0, 0.0)
	await create_timer(SPOT_WAIT_SECONDS).timeout
	enemy.call("set_target", foxy)
	var spot := stack.global_position
	foxy.global_position = Vector3(spot.x, foxy.global_position.y, spot.z)
	await create_timer(HIDE_WAIT_SECONDS).timeout
	var lost: bool = enemy.get("target") == null
	print("HAY enemy lost Foxy in the haystack: %s" % lost)
	_expect(lost, "the enemy kept hunting a hidden Foxy")
	foxy.global_position = stack.global_position + Vector3(2.5, 0.0, 0.0)
	await create_timer(0.2).timeout
	var health: Node = enemy.get("hp")
	var before: float = health.call("get_current_hp")
	enemy.call("receive_damage", _blow(foxy))
	var first: float = before - float(health.call("get_current_hp"))
	await create_timer(0.6).timeout
	before = health.call("get_current_hp")
	enemy.call("receive_damage", _blow(foxy))
	var second: float = before - float(health.call("get_current_hp"))
	print("HAY first hit after hiding took %s HP, the next %s HP" % [first, second])
	_expect(is_equal_approx(first, 2.0) and is_equal_approx(second, 1.0), "ambush damage wrong")
	print("HAY RESULT %s" % ("ok" if _failures == 0 else "fail (%d)" % _failures))
	quit()


func _nearest_enemy(point: Vector3) -> Node3D:
	var best: Node3D = null
	for enemy: Node3D in current_scene.find_children("*", "EnemyBase", true, false):
		var closer := best == null or (
			enemy.global_position.distance_to(point) < best.global_position.distance_to(point)
		)
		if closer:
			best = enemy
	return best


func _blow(foxy: Node3D) -> DamageContext:
	var damage := DamageContext.new()
	damage.source = foxy
	damage.source_team = CombatTeams.PLAYER
	damage.amount_hp = 1.0
	damage.base_amount_hp = 1.0
	damage.origin = foxy.global_position
	return damage


func _expect(condition: bool, failure: String) -> void:
	if not condition:
		_failures += 1
		print("HAY FAIL %s" % failure)
