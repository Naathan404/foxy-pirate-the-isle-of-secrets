## Plays the rhythm zones of a Misty room (rising blood, spear lanes, root rows) in the real
## scene: stands Foxy in each zone through a full cycle and reports the phases seen and the
## health she lost, and for root rows whether she was shoved out and whether a hit holds them.
## Prints `RHYTHM ...` lines and `RHYTHM RESULT ok|fail`.
##
## godot --path . --script <this> -- res://world/biomes/misty_swamp/map/room_XX.tscn
extends SceneTree

const SPARE_SECONDS := 1.0

var _failures := 0


func _initialize() -> void:
	change_scene_to_file.call_deferred(OS.get_cmdline_user_args()[0])
	for _frame in 20:
		await process_frame
	var player := get_first_node_in_group(&"player") as Player
	var zones: Array[MistyRhythmZone] = []
	for node: Node in current_scene.find_children("*", "MistyRhythmZone", true, false):
		zones.append(node as MistyRhythmZone)
	print("RHYTHM %d zones, Foxy max %.0f HP" % [zones.size(), player.hp.get_max_hp()])
	_expect(not zones.is_empty(), "no rhythm zones")
	# Enemies must not join in: only the zones may hurt Foxy here.
	for node: Node in get_nodes_in_group(&"enemy"):
		node.process_mode = Node.PROCESS_MODE_DISABLED
	for zone: MistyRhythmZone in zones:
		await _stand_through_cycle(player, zone)
		if zone is MistyRootWall:
			await _check_hold(zone as MistyRootWall)
	print("RHYTHM RESULT %s" % ("ok" if _failures == 0 else "fail (%d)" % _failures))
	quit()


func _stand_through_cycle(player: Player, zone: MistyRhythmZone) -> void:
	var seen := {}
	zone.phase_changed.connect(func(phase: int) -> void: seen[phase] = true)
	player.hp.heal(1000.0)
	var start_hp := player.hp.get_current_hp()
	var cycle := zone.warning_seconds + zone.active_seconds + zone.rest_seconds
	var waited := 0.0
	var was_inside_when_up := false
	while waited < cycle + SPARE_SECONDS:
		# Keep Foxy planted at the zone centre, as a player standing still would be.
		if not (zone is MistyRootWall and zone.phase == MistyRhythmZone.Phase.ACTIVE):
			player.global_position = zone.global_position
		elif zone.contains(player.global_position):
			was_inside_when_up = true
		await physics_frame
		waited += root.get_physics_process_delta_time()
	var lost := start_hp - player.hp.get_current_hp()
	print(
		"RHYTHM %s: phases %s, Foxy lost %.1f HP"
		% [zone.name, seen.keys(), lost]
	)
	_expect(seen.has(MistyRhythmZone.Phase.ACTIVE), "%s never acted" % zone.name)
	if zone is MistyBloodTide or zone is MistySpearLane:
		_expect(lost > 0.0, "%s never hurt Foxy" % zone.name)
	if zone is MistyRootWall:
		_expect(lost == 0.0, "%s hurt Foxy" % zone.name)
		_expect(not was_inside_when_up, "%s left Foxy inside the raised roots" % zone.name)
	player.global_position = Vector3(0.0, player.global_position.y, 18.0)


func _check_hold(wall: MistyRootWall) -> void:
	while wall.phase == MistyRhythmZone.Phase.ACTIVE:
		await physics_frame
	var blow := DamageContext.new()
	blow.source_team = CombatTeams.PLAYER
	wall.receive_damage(blow)
	var waited := 0.0
	var rose := false
	while waited < wall.hold_seconds - SPARE_SECONDS:
		rose = rose or wall.phase == MistyRhythmZone.Phase.ACTIVE
		await physics_frame
		waited += root.get_physics_process_delta_time()
	print("RHYTHM %s held down after a hit: %s" % [wall.name, not rose])
	_expect(not rose, "%s rose while held" % wall.name)


func _expect(condition: bool, failure: String) -> void:
	if not condition:
		_failures += 1
		print("RHYTHM FAIL %s" % failure)
