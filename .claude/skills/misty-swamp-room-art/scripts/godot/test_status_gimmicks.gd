## Plays the status gimmicks of a Misty room in the real scene: spore sacs (27), dye vats (20)
## and scarecrows (19). For each one, stands an enemy in its circle, keeps Foxy away, hits it
## as Foxy would and checks the effect: sleep, dye with extra damage, or lure with lashes.
## Prints `STATUS ...` lines and `STATUS RESULT ok|fail`.
##
## godot --path . --script <this> -- res://world/biomes/misty_swamp/map/room_XX.tscn
extends SceneTree

const SETTLE_FRAMES := 20
const FOXY_AWAY := Vector3(0.0, 0.3, 18.0)

var _failures := 0


func _initialize() -> void:
	change_scene_to_file.call_deferred(OS.get_cmdline_user_args()[0])
	for _frame in SETTLE_FRAMES:
		await process_frame
	var player := get_first_node_in_group(&"player") as Player
	var gimmicks: Array[Node] = []
	for type_name in ["MistySporeSac", "MistyDyeVat", "MistyScarecrow"]:
		gimmicks.append_array(current_scene.find_children("*", type_name, true, false))
	print("STATUS %d gimmicks" % gimmicks.size())
	_expect(not gimmicks.is_empty(), "no status gimmicks")
	for gimmick: Node in gimmicks:
		var enemy := _free_enemy()
		if enemy == null:
			_expect(false, "no live enemy left to test %s" % gimmick.name)
			break
		await _try(player, gimmick as MistyRhythmZone, enemy)
	print("STATUS RESULT %s" % ("ok" if _failures == 0 else "fail (%d)" % _failures))
	quit()


func _try(player: Player, gimmick: MistyRhythmZone, enemy: EnemyBase) -> void:
	player.global_position = FOXY_AWAY
	var spot := gimmick.global_position + Vector3(0.8, 0.0, 0.0)
	enemy.global_position = Vector3(spot.x, enemy.global_position.y, spot.z)
	enemy.hp.heal(1000.0)
	var start_hp := enemy.hp.get_current_hp()
	var hit := DamageContext.new()
	hit.source = player
	hit.source_team = CombatTeams.PLAYER
	hit.amount_hp = 1.0
	gimmick.call("receive_damage", hit)
	await _wait(gimmick.warning_seconds + 0.2, enemy, spot)
	if gimmick is MistySporeSac:
		var asleep := float(enemy.get("_charm_stun_remaining")) > 0.0
		print("STATUS %s: enemy asleep %s" % [gimmick.name, asleep])
		_expect(asleep, "%s did not put the enemy to sleep" % gimmick.name)
	elif gimmick is MistyDyeVat:
		var dyed := MistyGreyVeil.is_dyed(enemy)
		await physics_frame
		print(
			"STATUS %s: enemy dyed %s, damage x%.2f"
			% [gimmick.name, dyed, enemy.damage_taken_multiplier]
		)
		_expect(dyed, "%s did not dye the enemy" % gimmick.name)
		_expect(enemy.damage_taken_multiplier > 1.0, "%s dye adds no damage" % gimmick.name)
	elif gimmick is MistyScarecrow:
		await _wait(1.5, enemy, spot)
		var lured := enemy.target == gimmick
		var lashed := enemy.hp.get_current_hp() < start_hp
		print("STATUS %s: enemy lured %s, lashed %s" % [gimmick.name, lured, lashed])
		_expect(lured, "%s did not lure the enemy" % gimmick.name)
		_expect(lashed, "%s did not lash the enemy" % gimmick.name)
	enemy.global_position = FOXY_AWAY + Vector3(6.0, 0.0, 0.0)


## Waits `seconds`, holding the enemy on its spot so its own movement does not skew the test.
func _wait(seconds: float, enemy: EnemyBase, spot: Vector3) -> void:
	var waited := 0.0
	while waited < seconds:
		enemy.global_position = Vector3(spot.x, enemy.global_position.y, spot.z)
		await physics_frame
		waited += root.get_physics_process_delta_time()


func _free_enemy() -> EnemyBase:
	for node: Node in get_nodes_in_group(&"enemy"):
		var enemy := node as EnemyBase
		if enemy != null and not enemy.dead and not enemy.is_in_group(&"boss"):
			return enemy
	return null


func _expect(condition: bool, failure: String) -> void:
	if not condition:
		_failures += 1
		print("STATUS FAIL %s" % failure)
