extends Node
## Plays every Misty Swamp room through the real game: walks Foxy through every open
## doorway, clears enemies, raids, pillar puzzles, the boss and chests, and saves and
## loads once per lap. Foxy cannot die and every hit is lethal, so this answers "can the
## biome be finished and does anything break", not "is it fair".
##
## Run as the main scene (autoloads must be live), with a window:
##   godot --path . --resolution 1280x720 \
##     res://.claude/skills/misty-swamp-room-art/scripts/godot/misty_bot.tscn \
##     -- <laps> <report.json>
## Prints `BOT ...` lines; the JSON report lists every problem with its room and lap.

const MAP_DIR := "res://world/biomes/misty_swamp/map/"
const START_ROOM := "room_29"
const ROOM_COUNT := 45
const SKIP_FLAGS: Array[StringName] = [
	&"pico_misty_plants_taught",
	&"pico_misty_m02_heard",
	&"pico_misty_m03_heard",
	&"pico_misty_m04_heard",
	&"pico_misty_m05_heard",
	&"pico_misty_m06_heard",
	&"pico_misty_m07_heard",
	&"pico_misty_m08_heard",
	&"pico_misty_m09_heard",
	&"pico_misty_m10_heard",
	&"seraphina_intro_seen",
	&"seraphina_mist_warning_seen",
]
const KILL_DAMAGE := 1000000.0
const SETTLE_SECONDS := 1.2
const TRANSITION_TIMEOUT_SECONDS := 30.0
## A change that takes longer than this is printed, so slow rooms show up in the log.
const SLOW_CHANGE_SECONDS := 4.0
const CLEAR_TIMEOUT_SECONDS := 90.0
const QUIET_SECONDS := 2.5
const BOSS_TIMEOUT_SECONDS := 150.0
const TICK_SECONDS := 0.35
const STUCK_PROBE_SECONDS := 0.6
const STUCK_MIN_METERS := 0.35
const RAY_HEIGHT_METERS := 3.0
const RAY_DEPTH_METERS := 8.0
const WORLD_LAYER := 1
const DIRECTIONS := ["up", "right", "down", "left"]
## The road west of the star lantern stays shut until every shard is found.
const STAR_ROAD := "room_35>room_36"
const STAR_SCENE_SECONDS := 20.0
## MistyGuardianPillar.DefenseState.DEFENDING: the pillar is still holding off its waves.
const GUARDIAN_DEFENDING := 1

var _laps := 10
var _report_path := "user://misty_bot_report.json"
## Types the bot can look up by name, for `_class_of`. Class names are not constants in GDScript.
var _bot_classes := {
	"EnemyBase": EnemyBase,
	"RaidStage": RaidStage,
	"MistyGimmickProp": MistyGimmickProp,
	"MistySustainPillar": MistySustainPillar,
	"MistyBloodVent": MistyBloodVent,
	"MistySyncPillar": MistySyncPillar,
	"MistyGuardianPillar": MistyGuardianPillar,
	"MistyRaisingBridge": MistyRaisingBridge,
	"MistyBurrowHole": MistyBurrowHole,
	"MistyBirdChorus": MistyBirdChorus,
	"MistyCoffin": MistyCoffin,
	"MistyMirror": MistyMirror,
	"MistyWinch": MistyWinch,
	"TreasureChest": TreasureChest,
	"ExitSeal": ExitSeal,
	"BossBase": BossBase,
	"BossEncounter": BossEncounter,
	"CampfireRestPoint": CampfireRestPoint,
	"MistyFireflyGuide": MistyFireflyGuide,
	"StarLantern": StarLantern,
	"StarShardAltar": StarShardAltar,
}
var _manager: Node
var _graph: Dictionary = {}
var _problems: Array[Dictionary] = []
var _lap := 0
var _room := ""
var _visits := 0
var _transitions := 0
var _edge_seen: Dictionary = {}
var _rooms_seen: Dictionary = {}
var _blocked: Dictionary = {}
var _logger: BotLogger


func _ready() -> void:
	# The main scene is freed by the first room change, so the bot runs from a copy
	# hung on the root instead.
	if get_tree().current_scene == self:
		var runner := Node.new()
		runner.name = "MistyBotRunner"
		runner.process_mode = Node.PROCESS_MODE_ALWAYS
		runner.set_script(get_script())
		get_tree().root.add_child.call_deferred(runner)
		return
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_laps = int(args[0])
	if args.size() > 1:
		_report_path = args[1]
	_manager = get_node("/root/GameManager")
	_logger = BotLogger.new()
	_logger.bot = self
	OS.add_logger(_logger)
	_graph = _read_graph()
	_run.call_deferred()


func _process(_delta: float) -> void:
	# A minimised window draws no frames, and a room change waits for drawn frames, so it
	# would hang there (the game itself resumes once the window comes back).
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MINIMIZED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	if _manager == null:
		return
	_close_pause_menu()
	_close_croak_shop()
	# Foxy cannot die: she is topped up every frame instead of ignoring hits, so the
	# hit reactions and poison still run as in play.
	var foxy := _foxy()
	if foxy != null and is_instance_valid(foxy.hp) and foxy.hp.is_alive():
		foxy.hp.set_current_hp(foxy.hp.get_max_hp())
	_skip_dialogue()


func record(kind: String, detail: String) -> void:
	var entry := {"lap": _lap, "room": _room, "kind": kind, "detail": detail}
	_problems.append(entry)
	print("BOT PROBLEM lap %d %s [%s] %s" % [_lap, _room, kind, detail])


func _run() -> void:
	var start := MAP_DIR + START_ROOM + ".tscn"
	if not _manager.start_new_game(start):
		record("start", "start_new_game refused")
		_finish()
		return
	if not await _wait_for_room(start):
		_finish()
		return
	for flag: StringName in SKIP_FLAGS:
		_manager.set_story_flag(flag)
	for lap: int in range(1, _laps + 1):
		_lap = lap
		var started := Time.get_ticks_msec()
		await _play_lap(lap)
		print(
			(
				"BOT LAP %d done in %.0f s, %d room visits, %d problems so far"
				% [lap, (Time.get_ticks_msec() - started) / 1000.0, _visits, _problems.size()]
			)
		)
	_finish()


## Walks every doorway of every room once, in a different order each lap.
func _play_lap(lap: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = lap * 7919
	var used: Dictionary = {}
	var saved_this_lap := false
	var steps := 0
	var step_limit := _doorway_count() * 3
	await _clear_room()
	while steps < step_limit:
		steps += 1
		if not saved_this_lap and _has_campfire():
			saved_this_lap = await _save_and_load()
		var here := _room
		var options: Array = []
		for edge: Dictionary in _graph.get(here, []):
			if not used.has(here + ">" + edge.to) and not _blocked.has(here + ">" + edge.to):
				options.append(edge)
		var target: Dictionary = {}
		if not options.is_empty():
			target = options[rng.randi_range(0, options.size() - 1)]
		else:
			var path := _path_to_unused(here, used)
			if path.is_empty():
				break
			target = path[0]
		if here + ">" + target.to == STAR_ROAD and not _manager.has_story_flag(MistyStar.LIT_FLAG):
			# Not a fault: the bot comes back once it has every shard.
			_blocked[STAR_ROAD] = true
			continue
		used[here + ">" + target.to] = true
		if not await _travel(target):
			# A doorway that will not open: never route through it again this lap.
			_blocked[here + ">" + target.to] = true
			continue
		await _clear_room()
	if steps >= step_limit:
		record("route", "lap stopped after %d steps" % steps)
	_blocked.clear()


## Breadth-first route to the nearest room that still has an unused doorway.
func _path_to_unused(from: String, used: Dictionary) -> Array:
	var queue: Array = [[from, []]]
	var seen := {from: true}
	while not queue.is_empty():
		var item: Array = queue.pop_front()
		var room: String = item[0]
		var path: Array = item[1]
		for edge: Dictionary in _graph.get(room, []):
			if _blocked.has(room + ">" + edge.to):
				continue
			if not used.has(room + ">" + edge.to) and not path.is_empty():
				return path
			if not used.has(room + ">" + edge.to) and path.is_empty():
				return [edge]
			if seen.has(edge.to):
				continue
			seen[edge.to] = true
			var next := path.duplicate()
			next.append(edge)
			queue.append([edge.to, next])
	return []


func _travel(edge: Dictionary) -> bool:
	var scene := current_scene()
	var trigger := _trigger_for(scene, edge.direction)
	if trigger == null:
		record("exit", "no open %s doorway toward %s" % [edge.direction, edge.to])
		return false
	var seal := _seal_for(scene, edge.direction)
	if seal != null and not seal.is_open():
		record("sealed", "%s doorway to %s still sealed after clearing" % [edge.direction, edge.to])
		return false
	var foxy := _foxy()
	var shape := trigger.get_child(0) as Node3D
	foxy.global_position = Vector3(
		shape.global_position.x, foxy.global_position.y, shape.global_position.z
	)
	var expected: String = MAP_DIR + edge.to + ".tscn"
	_transitions += 1
	if not await _wait_for_room(expected):
		record("travel", "%s doorway did not lead to %s" % [edge.direction, edge.to])
		return false
	_edge_seen[edge.from + ">" + edge.to] = true
	return true


func _wait_for_room(path: String) -> bool:
	var waited := 0.0
	while waited < TRANSITION_TIMEOUT_SECONDS:
		await get_tree().create_timer(TICK_SECONDS).timeout
		waited += TICK_SECONDS
		var scene := current_scene()
		if scene != null and scene.scene_file_path == path and _foxy() != null:
			break
	var scene := current_scene()
	if scene == null or scene.scene_file_path != path:
		record(
			"travel",
			"waited for %s, got %s" % [path.get_file(), scene.scene_file_path if scene else "none"]
		)
		return false
	# The room stands behind the loading screen until its effects are prepared; doors and the
	# campfire answer only once the change is over.
	while _manager.state == _manager.State.TRANSITION and waited < TRANSITION_TIMEOUT_SECONDS:
		await get_tree().create_timer(TICK_SECONDS).timeout
		waited += TICK_SECONDS
	if waited > SLOW_CHANGE_SECONDS:
		print("BOT slow change to %s: %.1f s" % [path.get_file(), waited])
	await get_tree().create_timer(SETTLE_SECONDS).timeout
	_room = path.get_file().get_basename()
	_rooms_seen[_room] = true
	_visits += 1
	print("BOT visit %d %s" % [_visits, _room])
	_check_arrival()
	return true


func _check_arrival() -> void:
	var foxy := _foxy()
	if foxy == null:
		record("arrival", "no Foxy in the room")
		return
	if _ground_height(foxy.global_position) == null:
		record("arrival", "Foxy arrived off the ground at %s" % foxy.global_position)


func _clear_room() -> void:
	var scene := current_scene()
	if scene == null:
		return
	await _wait_for_cutscene()
	await _probe_movement()
	_open_covered_holes(scene)
	await _trigger_passive_raids(scene)
	_start_pillars(scene)
	await _fight(scene)
	await _fight_boss(scene)
	_open_chests(scene)
	await get_tree().create_timer(TICK_SECONDS).timeout
	_open_chests(scene)
	await _take_star_shards(scene)
	_check_room_done(scene)


## A room may open with a scene that holds Foxy; it has to hand her back.
func _wait_for_cutscene() -> void:
	# Scenes start a moment after the arrival, once Foxy stands on the ground.
	await get_tree().create_timer(SETTLE_SECONDS).timeout
	var waited := 0.0
	while _foxy() != null and _foxy().is_gameplay_input_blocked():
		await get_tree().create_timer(TICK_SECONDS).timeout
		waited += TICK_SECONDS
		if waited >= STAR_SCENE_SECONDS:
			record("cutscene", "Foxy is still held after %.0f s" % waited)
			return


## Picks up the room's star shard and sets carried ones into the lantern. Trials the bot
## cannot play (rafts, the lantern game) are waved through; their own scripts test them.
func _take_star_shards(scene: Node) -> void:
	await _press_through_rewards()
	for altar: StarShardAltar in _all(scene, "StarShardAltar"):
		_manager.set_story_flag(altar.trial_flag)
		await get_tree().create_timer(altar.rise_seconds + SETTLE_SECONDS).timeout
		if altar.is_pearl_taken():
			continue
		var foxy := _foxy()
		foxy.global_position = altar.global_position + Vector3(0.0, 0.5, 1.2)
		var waited := 0.0
		while not altar.is_pearl_taken() and waited < STAR_SCENE_SECONDS:
			await get_tree().create_timer(TICK_SECONDS).timeout
			waited += TICK_SECONDS
		if not altar.is_pearl_taken():
			record("star", "shard %s cannot be taken: %s" % [altar.pearl_flag, _why_held(foxy)])
		await _press_through_rewards()
	if MistyStar.count_found(_manager) == MistyStar.FOUND_FLAGS.size():
		_blocked.erase(STAR_ROAD)
	for lantern: StarLantern in _all(scene, "StarLantern"):
		if MistyStar.carried(_manager).is_empty():
			continue
		lantern.interaction.interaction_requested.emit(_foxy())
		await get_tree().create_timer(STAR_SCENE_SECONDS).timeout
		if (
			MistyStar.count_found(_manager) == MistyStar.FOUND_FLAGS.size()
			and not lantern.is_open()
		):
			record("star", "the lantern holds every shard but the road is still shut")


func _why_held(foxy: Player) -> String:
	return (
		"paused %s, blocked %s, casting %s, at %s"
		% [
			get_tree().paused,
			foxy.is_gameplay_input_blocked(),
			foxy.is_charm_casting(),
			foxy.global_position,
		]
	)


## Reward screens (a new Charm, a blueprint) hold the game until Space is pressed.
func _press_through_rewards() -> void:
	var waited := 0.0
	while get_tree().paused:
		for pressed in [true, false]:
			var key := InputEventKey.new()
			key.keycode = KEY_SPACE
			key.physical_keycode = KEY_SPACE
			key.pressed = pressed
			Input.parse_input_event(key)
		await get_tree().create_timer(TICK_SECONDS).timeout
		waited += TICK_SECONDS
		if waited >= STAR_SCENE_SECONDS:
			record("reward", "a reward screen still holds the game after %.0f s" % waited)
			return


func _probe_movement() -> void:
	var foxy := _foxy()
	var before := foxy.global_position
	var centre := Vector3.ZERO - before
	centre.y = 0.0
	if centre.length() < 1.0:
		return
	foxy.blocked = true
	foxy.scripted_move_direction = centre.normalized()
	await get_tree().create_timer(STUCK_PROBE_SECONDS).timeout
	foxy.scripted_move_direction = Vector3.ZERO
	foxy.blocked = false
	var moved := Vector2(foxy.global_position.x - before.x, foxy.global_position.z - before.z)
	if moved.length() < STUCK_MIN_METERS:
		record(
			"stuck",
			(
				"Foxy moved only %.2f m from the doorway (dead %s, paused %s, room change %s)"
				% [
					moved.length(),
					foxy.dead,
					get_tree().paused,
					_manager.get("_transition_pending")
				]
			)
		)


func _open_covered_holes(scene: Node) -> void:
	for hole: MistyBurrowHole in _all(scene, "MistyBurrowHole"):
		if hole.cover != null and is_instance_valid(hole.cover) and not hole.is_open():
			hole.cover.break_from_impact()


func _trigger_passive_raids(scene: Node) -> void:
	for stage: RaidStage in _all(scene, "RaidStage"):
		if stage.is_cleared() or stage.manual_activation or stage.activation_area == null:
			continue
		var foxy := _foxy()
		var area := stage.activation_area
		foxy.global_position = Vector3(
			area.global_position.x, foxy.global_position.y, area.global_position.z
		)
		await get_tree().create_timer(SETTLE_SECONDS).timeout


func _start_pillars(scene: Node) -> void:
	_solve_puzzles(scene)
	for prop: MistyGimmickProp in _all(scene, "MistyGimmickProp"):
		if prop is MistySustainPillar:
			continue
		prop.receive_damage(_hit(prop, 1.0))


## Turns every mirror to its answer and raises all rafts.
func _solve_puzzles(scene: Node) -> void:
	for mirror: MistyMirror in _all(scene, "MistyMirror"):
		while mirror.step != mirror.solved_step:
			mirror.receive_damage(_hit(mirror, 1.0))
	var winches: Array = _all(scene, "MistyWinch")
	if winches.is_empty() or (winches[0] as MistyWinch).line.all_floating():
		return
	for winch: MistyWinch in _winches_to_turn(winches):
		winch.line.turn(winch.raft_index)


## Tries every set of winches: turning one twice changes nothing.
func _winches_to_turn(winches: Array) -> Array:
	var floating := (winches[0] as MistyWinch).line.floating
	for mask: int in 1 << winches.size():
		var chosen := winches.filter(
			func(winch: MistyWinch) -> bool: return mask & (1 << winches.find(winch))
		)
		var solved := true
		for raft: int in floating.size():
			var turns := chosen.filter(
				func(winch: MistyWinch) -> bool: return absi(winch.raft_index - raft) <= 1
			)
			solved = solved and floating[raft] == (turns.size() % 2 == 0)
		if solved:
			return chosen
	return []


## Kills everything that shows up until the room stays quiet and every raid is over.
func _fight(scene: Node) -> void:
	var elapsed := 0.0
	var quiet := 0.0
	while elapsed < CLEAR_TIMEOUT_SECONDS:
		_light_sustain_pillars(scene)
		var alive := 0
		for enemy: EnemyBase in _all(scene, "EnemyBase"):
			if enemy.dead:
				continue
			alive += 1
			_kill(enemy)
		var busy := _follow_or_lead(scene) or _answer_birds(scene) or alive > 0
		for coffin: MistyCoffin in _all(scene, "MistyCoffin"):
			if coffin.is_risen():
				coffin.receive_damage(_hit(coffin, KILL_DAMAGE))
		for stage: RaidStage in _all(scene, "RaidStage"):
			if stage.get("_active") == true and not stage.is_cleared():
				busy = true
		for pillar: MistyGuardianPillar in _all(scene, "MistyGuardianPillar"):
			if pillar.get("_state") == GUARDIAN_DEFENDING:
				busy = true
		quiet = 0.0 if busy else quiet + TICK_SECONDS
		if quiet >= QUIET_SECONDS:
			return
		await get_tree().create_timer(TICK_SECONDS).timeout
		elapsed += TICK_SECONDS
	record("fight", "room never went quiet within %.0f s" % CLEAR_TIMEOUT_SECONDS)


## Strikes the stone birds in the order of the tune, once the fountain has played it. Returns
## whether the fountain still waits for the answer.
func _answer_birds(scene: Node) -> bool:
	var waiting := false
	for chorus: MistyBirdChorus in _all(scene, "MistyBirdChorus"):
		if chorus.state == MistyBirdChorus.State.WAITING:
			chorus.play_new_tune()
		elif chorus.state == MistyBirdChorus.State.LISTENING:
			for index: int in chorus.tune:
				chorus.birds[index].receive_damage(_hit(chorus.birds[index], 1.0))
		waiting = waiting or chorus.state != MistyBirdChorus.State.DONE
	return waiting


## Rooms 32 and 39: keeps up with the fireflies. Returns whether something is still on its way.
func _follow_or_lead(scene: Node) -> bool:
	for guide: MistyFireflyGuide in _all(scene, "MistyFireflyGuide"):
		if not _manager.has_story_flag(guide.done_flag):
			var swarm := guide.get_node("Swarm") as Node3D
			_foxy().global_position = swarm.global_position + Vector3(0.0, 0.2, 1.0)
			return true
	return false


func _light_sustain_pillars(scene: Node) -> void:
	# A flooded pillar needs its vent plugged first: carry the rock onto the vent, as a player
	# rolling it there would. The vent notices the resting rock on its next physics frame.
	for vent: MistyBloodVent in _all(scene, "MistyBloodVent"):
		if not vent.is_plugged() and is_instance_valid(vent.rock):
			vent.rock.global_position = vent.global_position
	for pillar: MistySustainPillar in _all(scene, "MistySustainPillar"):
		pillar.receive_damage(_hit(pillar, 1.0))


func _kill(enemy: EnemyBase) -> void:
	enemy.receive_damage(_hit(enemy, KILL_DAMAGE))
	# Burrowed or shielded enemies shrug off hits; a player would wait them out.
	if not enemy.dead and enemy.get_meta(&"bot_tries", 0) > 20:
		enemy.die()
	enemy.set_meta(&"bot_tries", enemy.get_meta(&"bot_tries", 0) + 1)


func _fight_boss(scene: Node) -> void:
	for boss: BossBase in _all(scene, "BossBase"):
		if boss.is_defeated():
			continue
		for encounter: BossEncounter in _all(scene, "BossEncounter"):
			if encounter.activation_area != null:
				var foxy := _foxy()
				var area := encounter.activation_area
				foxy.global_position = Vector3(
					area.global_position.x, foxy.global_position.y, area.global_position.z
				)
		var elapsed := 0.0
		while elapsed < BOSS_TIMEOUT_SECONDS and not boss.is_defeated():
			boss.receive_damage(_hit(boss, KILL_DAMAGE))
			for enemy: EnemyBase in _all(scene, "EnemyBase"):
				if not enemy.dead:
					_kill(enemy)
			await get_tree().create_timer(TICK_SECONDS).timeout
			elapsed += TICK_SECONDS
		if not boss.is_defeated():
			record("boss", "%s still alive after %.0f s" % [boss.name, BOSS_TIMEOUT_SECONDS])
		else:
			print("BOT boss %s defeated in %.0f s" % [boss.name, elapsed])
			await get_tree().create_timer(SETTLE_SECONDS * 3.0).timeout


func _open_chests(scene: Node) -> void:
	for chest: TreasureChest in _all(scene, "TreasureChest"):
		if not chest.is_opened():
			chest.receive_damage(_hit(chest, KILL_DAMAGE))


func _check_room_done(scene: Node) -> void:
	for pillar: MistySyncPillar in _all(scene, "MistySyncPillar"):
		if not pillar.is_completed():
			record("puzzle", "%s not completed" % pillar.name)
	for stage: RaidStage in _all(scene, "RaidStage"):
		if not stage.is_cleared():
			record("raid", "%s not cleared" % stage.name)
	for pillar: MistyGuardianPillar in _all(scene, "MistyGuardianPillar"):
		if not pillar.has_completed_defense():
			record("guardian", "%s defense not completed" % pillar.name)
	for bridge: MistyRaisingBridge in _all(scene, "MistyRaisingBridge"):
		if not bridge.is_open():
			record("bridge", "%s did not rise" % bridge.name)
	for hole: MistyBurrowHole in _all(scene, "MistyBurrowHole"):
		if not hole.is_open():
			record("hole", "%s still closed" % hole.name)
	for chest: TreasureChest in _all(scene, "TreasureChest"):
		if not chest.is_opened():
			record("chest", "%s did not open" % chest.name)
	for seal: ExitSeal in _all(scene, "ExitSeal"):
		# The star lantern waits for shards from other rooms.
		if seal is StarLantern:
			continue
		if not seal.is_open():
			record("seal", "%s still closed after clearing" % seal.name)


func _save_and_load() -> bool:
	var scene := current_scene()
	var fire: CampfireRestPoint = null
	for node: CampfireRestPoint in _all(scene, "CampfireRestPoint"):
		if node.is_save_allowed():
			fire = node
	if fire == null:
		return false
	var flags_before: int = _flag_count()
	var error: Error = _manager.save_game(fire)
	if error != OK:
		record("save", "save_game returned %s" % error_string(error))
		return true
	var expected := scene.scene_file_path
	error = _manager.load_saved_game()
	if error != OK:
		record("load", "load_saved_game returned %s" % error_string(error))
		return true
	await get_tree().create_timer(TICK_SECONDS * 2.0).timeout
	if not await _wait_for_room(expected):
		record("load", "loading the save did not return to %s" % expected.get_file())
		return true
	if _flag_count() < flags_before:
		record("load", "story flags dropped from %d to %d" % [flags_before, _flag_count()])
	print("BOT saved and loaded at %s (%d flags)" % [_room, _flag_count()])
	return true


func _flag_count() -> int:
	return (_manager.get("story_flags") as Dictionary).size()


func _has_campfire() -> bool:
	return not _all(current_scene(), "CampfireRestPoint").is_empty()


## The pause menu opens by itself when the window loses focus (someone using the computer
## while the bot runs); close it, or the lap stalls in a paused tree.
func _close_pause_menu() -> void:
	for menu: Node in get_tree().root.find_children("*", "PauseMenu", true, false):
		if menu.call("is_open"):
			menu.call("_request_close")


## Madame Croak calls Foxy over on the first visit, then opens her cauldron.
func _close_croak_shop() -> void:
	for panel: Node in get_tree().root.find_children("*", "CroakPanel", true, false):
		if panel.visible:
			panel.call("close_panel")


func _skip_dialogue() -> void:
	var dialogic := get_node_or_null("/root/Dialogic")
	if dialogic != null and dialogic.get("current_timeline") != null:
		dialogic.call("end_timeline")


func _finish() -> void:
	var missing: Array[String] = []
	for room: String in _graph.keys():
		if not _rooms_seen.has(room):
			missing.append(room)
	var edges := 0
	for room: String in _graph.keys():
		edges += _graph[room].size()
	var report := {
		"laps": _lap,
		"room_visits": _visits,
		"transitions": _transitions,
		"rooms_reached": _rooms_seen.size(),
		"rooms_missing": missing,
		"doorways_total": edges,
		"doorways_used": _edge_seen.size(),
		"problems": _problems,
		"errors": _logger.errors,
	}
	var file := FileAccess.open(_report_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "\t"))
	file.close()
	print(
		(
			"BOT DONE laps=%d visits=%d rooms=%d/%d doorways=%d/%d problems=%d errors=%d"
			% [
				_lap,
				_visits,
				_rooms_seen.size(),
				_graph.size(),
				_edge_seen.size(),
				edges,
				_problems.size(),
				_logger.errors.size()
			]
		)
	)
	get_tree().quit()


func _doorway_count() -> int:
	var total := 0
	for room: String in _graph.keys():
		total += _graph[room].size()
	return total


func _read_graph() -> Dictionary:
	var graph := {}
	for index: int in ROOM_COUNT:
		var room := "room_%02d" % index
		var state := (load(MAP_DIR + room + ".tscn") as PackedScene).get_state()
		var edges: Array = []
		for property: int in state.get_node_property_count(0):
			var name := state.get_node_property_name(0, property)
			for direction: String in DIRECTIONS:
				if name != direction + "_destination_scene":
					continue
				var target := String(state.get_node_property_value(0, property))
				if target.begins_with(MAP_DIR):
					(
						edges
						. append(
							{
								"from": room,
								"to": target.get_file().get_basename(),
								"direction": direction,
							}
						)
					)
		graph[room] = edges
	return graph


func _trigger_for(scene: Node, direction: String) -> SceneChangeTrigger:
	var path := "Exits/%sPath" % direction.capitalize()
	var holder := scene.get_node_or_null(path)
	var roots: Array[Node] = []
	roots.append(holder if holder != null else scene)
	for root: Node in roots:
		for node: Node in root.find_children("*", "SceneChangeTrigger", true, false):
			var trigger := node as SceneChangeTrigger
			if trigger.enabled and String(trigger.get("destination_scene")).begins_with(MAP_DIR):
				if holder != null or String(trigger.name).to_lower().contains(direction):
					return trigger
	return null


func _seal_for(scene: Node, direction: String) -> ExitSeal:
	for seal: ExitSeal in _all(scene, "ExitSeal"):
		if _exit_name(seal.exit) == direction:
			return seal
	return null


func _exit_name(exit: int) -> String:
	return String(ExitSeal.Exit.keys()[ExitSeal.Exit.values().find(exit)]).to_lower()


func _hit(target: Node, amount: float) -> DamageContext:
	var hit := DamageContext.new()
	var foxy := _foxy()
	hit.source = foxy
	hit.target = target
	hit.source_team = CombatTeams.PLAYER
	hit.base_amount_hp = amount
	hit.amount_hp = amount
	if foxy != null and target is Node3D:
		hit.origin = foxy.global_position
		var away := (target as Node3D).global_position - foxy.global_position
		away.y = 0.0
		if not away.is_zero_approx():
			hit.direction = away.normalized()
	return hit


func _all(root: Node, type_name: String) -> Array:
	var result: Array = []
	if root == null:
		return result
	for node: Node in root.find_children("*", "", true, false):
		if is_instance_of(node, _class_of(type_name)):
			result.append(node)
	return result


func _class_of(type_name: String) -> Variant:
	if _bot_classes.has(type_name):
		return _bot_classes[type_name]
	push_error("misty_bot: unknown type %s" % type_name)
	return Node


func _foxy() -> Player:
	var player: Variant = _manager.get("player")
	return player as Player if is_instance_valid(player) else null


func current_scene() -> Node:
	return get_tree().current_scene


func _ground_height(position: Vector3) -> Variant:
	var scene := current_scene()
	var space := scene.get_viewport().world_3d.direct_space_state
	var query := PhysicsRayQueryParameters3D.create(
		position + Vector3.UP * RAY_HEIGHT_METERS,
		position + Vector3.DOWN * RAY_DEPTH_METERS,
		WORLD_LAYER
	)
	query.exclude = [(_foxy() as CollisionObject3D).get_rid()]
	var hit := space.intersect_ray(query)
	return null if hit.is_empty() else (hit.position as Vector3).y


## Collects engine and script errors, tagged with the room the bot was in.
class BotLogger:
	extends Logger

	var bot: Node
	var errors: Array[Dictionary] = []
	var _mutex := Mutex.new()

	func _log_error(
		function: String,
		file: String,
		line: int,
		code: String,
		rationale: String,
		_editor_notify: bool,
		error_type: int,
		_script_backtraces: Array[ScriptBacktrace]
	) -> void:
		var text := rationale if not rationale.is_empty() else code
		_mutex.lock()
		(
			errors
			. append(
				{
					"lap": bot.get("_lap"),
					"room": bot.get("_room"),
					"type": error_type,
					"text": text,
					"where": "%s:%d %s" % [file, line, function],
				}
			)
		)
		_mutex.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass
