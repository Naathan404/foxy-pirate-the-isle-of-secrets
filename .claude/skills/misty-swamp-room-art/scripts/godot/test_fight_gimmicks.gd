## Plays the fight-room tools of a Misty room in the real scene: regrowing hedges (33) and
## felling trees (39). Hedge: cut it as Foxy, stand an enemy in the gap, check it is held when
## the hedge grows back. Tree: stand an enemy east of it, fell it with eastward blows, check
## the enemy is crushed and the trunk lies down. Prints `FIGHT ...` and `FIGHT RESULT ok|fail`.
##
## godot --path . --script <this> -- res://world/biomes/misty_swamp/map/room_XX.tscn
extends SceneTree

const SETTLE_FRAMES := 60
const FOXY_AWAY := Vector3(0.0, 0.3, 18.0)

var _failures := 0


func _initialize() -> void:
	change_scene_to_file.call_deferred(OS.get_cmdline_user_args()[0])
	for _frame in SETTLE_FRAMES:
		await process_frame
	var player := get_first_node_in_group(&"player") as Player
	player.global_position = FOXY_AWAY
	for node: Node in current_scene.find_children("*", "MistyRegrowHedge", true, false):
		await _try_hedge(player, node as MistyRegrowHedge)
	for node: Node in current_scene.find_children("*", "MistyFallingTree", true, false):
		await _try_tree(player, node as MistyFallingTree)
	print("FIGHT RESULT %s" % ("ok" if _failures == 0 else "fail (%d)" % _failures))
	quit()


func _try_hedge(player: Player, hedge: MistyRegrowHedge) -> void:
	for _hit in hedge.hits_to_cut:
		hedge.receive_damage(_blow(player, Vector3.RIGHT))
	var cut := hedge.is_cut()
	var enemy := _free_enemy()
	var spot := hedge.global_position
	var waited := 0.0
	while waited < hedge.regrow_seconds + 0.3:
		enemy.global_position = Vector3(spot.x, enemy.global_position.y, spot.z)
		await physics_frame
		waited += root.get_physics_process_delta_time()
	var held := float(enemy.get("_charm_stun_remaining")) > 0.0
	var grown := not hedge.is_cut()
	print("FIGHT %s: cut %s, grew back %s, enemy held %s" % [hedge.name, cut, grown, held])
	_expect(cut and not hedge.is_cut() and held, "%s did not cut, regrow and hold" % hedge.name)
	enemy.global_position = FOXY_AWAY + Vector3(6.0, 0.0, 0.0)


func _try_tree(player: Player, tree: MistyFallingTree) -> void:
	var enemy := _free_enemy()
	enemy.hp.heal(1000.0)
	var spot := tree.global_position + Vector3(3.0, 0.0, 0.0)
	enemy.global_position = Vector3(spot.x, enemy.global_position.y, spot.z)
	var start_hp := enemy.hp.get_current_hp()
	for _hit in tree.hits_to_fall:
		tree.receive_damage(_blow(player, Vector3.RIGHT))
	var waited := 0.0
	while waited < tree.warning_seconds + 0.3:
		enemy.global_position = Vector3(spot.x, enemy.global_position.y, spot.z)
		await physics_frame
		waited += root.get_physics_process_delta_time()
	var lost := start_hp - enemy.hp.get_current_hp()
	print("FIGHT %s: fallen %s, enemy lost %.1f HP" % [tree.name, tree.is_fallen(), lost])
	_expect(tree.is_fallen() and lost >= tree.enemy_damage_hp - 0.01, "%s did not crush" % tree.name)
	enemy.global_position = FOXY_AWAY + Vector3(-6.0, 0.0, 0.0)


func _blow(player: Player, direction: Vector3) -> DamageContext:
	var damage := DamageContext.new()
	damage.source = player
	damage.source_team = CombatTeams.PLAYER
	damage.amount_hp = 1.0
	damage.direction = direction
	return damage


func _free_enemy() -> EnemyBase:
	for node: Node in get_nodes_in_group(&"enemy"):
		var enemy := node as EnemyBase
		if enemy != null and not enemy.dead and not enemy.is_in_group(&"boss"):
			return enemy
	return null


func _expect(condition: bool, failure: String) -> void:
	if not condition:
		_failures += 1
		print("FIGHT FAIL %s" % failure)
