## Plays a spore sac of Misty room 27 in the real scene: a mushroom put next to the sac must
## fall asleep when the sac bursts, take double damage from its first hit, and normal damage
## from the next one. Prints `SPORE ...` and `SPORE RESULT ok|fail`.
##
## godot --path . --script <this> -- res://world/biomes/misty_swamp/map/room_27.tscn
extends SceneTree

const SETTLE_FRAMES := 60
const MUSHROOM := preload("res://gameplay/enemies/mushroom/mushroom.tscn")
const BURST_WAIT_SECONDS := 1.2
const NEXT_HIT_WAIT_SECONDS := 0.6
## Neighbouring sacs burst in a chain and may put the mushroom to sleep again.
const WAKE_WAIT_SECONDS := 7.0

var _failures := 0


func _initialize() -> void:
	change_scene_to_file.call_deferred(OS.get_cmdline_user_args()[0])
	for _frame in SETTLE_FRAMES:
		await process_frame
	var sac: Node3D = current_scene.find_children("*", "MistySporeSac", true, false)[0]
	var foxy := get_first_node_in_group(&"player") as Node3D
	foxy.global_position = sac.global_position + Vector3(8.0, 0.0, 0.0)
	var enemy := MUSHROOM.instantiate() as Node3D
	current_scene.add_child(enemy)
	enemy.global_position = sac.global_position + Vector3(1.0, 0.0, 0.0)
	await create_timer(0.3).timeout
	sac.call("receive_damage", _blow(foxy))
	await create_timer(BURST_WAIT_SECONDS).timeout
	var health: Node = enemy.get("hp")
	var before: float = health.call("get_current_hp")
	enemy.call("receive_damage", _blow(foxy))
	var first: float = before - float(health.call("get_current_hp"))
	await create_timer(NEXT_HIT_WAIT_SECONDS).timeout
	before = health.call("get_current_hp")
	enemy.call("receive_damage", _blow(foxy))
	var second: float = before - float(health.call("get_current_hp"))
	print("SPORE first hit while asleep took %s HP, the next %s HP" % [first, second])
	_expect(is_equal_approx(first, 2.0) and is_equal_approx(second, 1.0), "sleep damage wrong")
	await create_timer(WAKE_WAIT_SECONDS).timeout
	var multiplier: float = enemy.get("damage_taken_multiplier")
	print("SPORE multiplier after waking: %s" % multiplier)
	_expect(is_equal_approx(multiplier, 1.0), "multiplier not restored")
	print("SPORE RESULT %s" % ("ok" if _failures == 0 else "fail (%d)" % _failures))
	quit()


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
		print("SPORE FAIL %s" % failure)
