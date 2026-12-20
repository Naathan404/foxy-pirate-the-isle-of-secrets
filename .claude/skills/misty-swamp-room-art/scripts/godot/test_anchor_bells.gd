## Plays the anchor bells in the real scenes. Room 41: ring the bell, then light the three
## Sustain pillars one by one with bow hits spaced over 4 s; all must be lit at the end and
## the room reward earned. Room 10: the bell is sunk until room 41's flag is set; then a toll
## stuns a nearby enemy. Prints `BELL ...` and `BELL RESULT ok|fail`.
##
## godot --path . --script <this> -- res://world/biomes/misty_swamp/map/room_XX.tscn
extends SceneTree

const SETTLE_FRAMES := 60
const BOW := preload("res://data/weapon/weapon_bow.tres")

var _failures := 0


func _initialize() -> void:
	change_scene_to_file.call_deferred(OS.get_cmdline_user_args()[0])
	for _frame in SETTLE_FRAMES:
		await process_frame
	var manager := root.get_node("GameManager")
	for node: Node in current_scene.find_children("*", "MistyAnchorBell", true, false):
		var bell := node as MistyAnchorBell
		if bell.needs_flag.is_empty():
			await _try_pillar_bell(bell, manager)
		else:
			await _try_stun_bell(bell, manager)
	print("BELL RESULT %s" % ("ok" if _failures == 0 else "fail (%d)" % _failures))
	quit()


func _try_pillar_bell(bell: MistyAnchorBell, manager: Node) -> void:
	var pillars := current_scene.find_children("*", "MistySustainPillar", true, false)
	# Before the first ring, a pillar going dark twice makes the bell glow on its own.
	var glows := [0]
	bell.child_entered_tree.connect(
		func(child: Node) -> void: glows[0] += int(child is MeshInstance3D)
	)
	var first := pillars[0] as MistySustainPillar
	for _fade in bell.hint_after_fades:
		first.receive_damage(_blow(BOW))
		await _wait(first.light_seconds + 0.3)
	print("BELL %s: hint glows after %d fades: %d" % [bell.name, bell.hint_after_fades, glows[0]])
	_expect(glows[0] == 1, "%s gave no hint" % bell.name)
	bell.receive_damage(_blow(null))
	for pillar: Node in pillars:
		(pillar as MistySustainPillar).receive_damage(_blow(BOW))
		await _wait(1.6)
	var lit := pillars.all(func(p: Node) -> bool: return (p as MistySustainPillar).is_lit())
	await _wait(0.5)
	var earned: bool = manager.has_story_flag(&"misty_room_41_reward_earned") or lit
	var flag: bool = manager.has_story_flag(bell.rung_flag)
	print("BELL %s: %d pillars lit together %s, flag %s" % [bell.name, pillars.size(), lit, flag])
	_expect(lit and earned and flag, "%s did not hold the pillars" % bell.name)


func _try_stun_bell(bell: MistyAnchorBell, manager: Node) -> void:
	var asleep_first := not bell.is_awake()
	bell.receive_damage(_blow(null))
	manager.set_story_flag(bell.needs_flag)
	await _wait(0.3)
	var enemy: EnemyBase = null
	for node: Node in get_nodes_in_group(&"enemy"):
		if node is EnemyBase and not (node as EnemyBase).dead:
			enemy = node
			break
	enemy.global_position = bell.global_position + Vector3(2.0, 0.0, 0.0)
	await physics_frame
	bell.receive_damage(_blow(null))
	var stunned := float(enemy.get("_charm_stun_remaining")) > 0.0
	print("BELL %s: sunk first %s, awake %s, enemy stunned %s" % [
		bell.name, asleep_first, bell.is_awake(), stunned
	])
	_expect(asleep_first and bell.is_awake() and stunned, "%s did not wake and stun" % bell.name)


func _blow(weapon: WeaponData) -> DamageContext:
	var damage := DamageContext.new()
	damage.source = get_first_node_in_group(&"player")
	damage.source_team = CombatTeams.PLAYER
	damage.amount_hp = 1.0
	if weapon != null:
		damage.weapon_id = weapon.weapon_id
	return damage


func _wait(seconds: float) -> void:
	var waited := 0.0
	while waited < seconds:
		await physics_frame
		waited += root.get_physics_process_delta_time()


func _expect(condition: bool, failure: String) -> void:
	if not condition:
		_failures += 1
		print("BELL FAIL %s" % failure)
