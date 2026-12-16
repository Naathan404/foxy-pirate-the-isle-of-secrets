extends SceneTree
## Blubberbeard after the win: pillar, camp and key, then a lost and a won rematch.
## Takes a few minutes because it plays the real room.
##
##     godot --headless --path . -s res://test/blubberbeard_post_boss_test.gd

const Sandbox := preload("res://test/fixtures/save_test_sandbox.gd")
const ROOM := "res://world/biomes/coral_valley/map/room_08.tscn"
const BOSS := &"captain_blubberbeard"

var failures: Array[String] = []
var manager: Node


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	manager = root.get_node("GameManager")
	var sandbox := Sandbox.new()
	sandbox.setup(self, "blubberbeard_post_boss")
	sandbox.notes.apply_save_data({})
	await _check_first_win()
	await _check_rematches()
	_check(sandbox.teardown(), "a real save file changed")
	if failures.is_empty():
		print("Blubberbeard post-boss test passed")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)


func _check_first_win() -> void:
	manager.boss_encounters.clear()
	manager.story_flags.clear()

	# Alive boss: no pillar.
	var room := await _new_room()
	var pillar := room.get_node("TideSealPillar") as Node3D
	_check(not pillar.visible, "pillar visible while boss lives")
	var boss := room.get_node("CaptainBlubberbeard") as BossBase
	var spawned: Array[Node3D] = []
	boss.reward_spawned.connect(func(chest: Node3D) -> void: spawned.append(chest))
	boss.release_from_cutscene()
	boss.start_fight(room.get_node("Foxy") as Node3D)
	boss.hp.take_damage(100000.0)
	await _wait(1.0)
	_check(not pillar.visible, "pillar shown before the reveal")
	await _wait(14.0)
	await _wait(10.0)
	_check(pillar.visible, "pillar not shown after the reveal")
	_check(room.get_node("VictoryCamp").visible, "campfire not lit")
	_check(not (room.get_node("Foxy") as Player).blocked, "Foxy still held after the reveal")
	_check(spawned.size() == 1, "no reward chest")
	if spawned.size() == 1:
		var chest := spawned[0] as BossRewardChest
		var gap := chest.position - pillar.position
		_check(Vector2(gap.x, gap.z).length() >= 4.0, "chest off its spot: %s" % gap)
		_check(chest.rewards.is_empty(), "chest still holds the key")
	await _close(room)

	# Unopened chest stays.
	room = await _new_room()
	var chest := room.get_node_or_null("BossRewardChest") as BossRewardChest
	_check(chest != null and chest.visible, "unopened chest missing")
	_check(room.get_node("TideSealPillar").visible, "pillar missing on revisit")
	var damage := DamageContext.new()
	damage.source_team = CombatTeams.PLAYER
	damage.amount_hp = 1000.0
	chest.receive_damage(damage)
	await _wait(0.3)
	_check(_pickup(room, "key_tide") == null, "chest dropped the key")
	await _close(room)

	# Opened chest is gone; uncollected charm and journal remain.
	room = await _new_room()
	await _wait(0.5)
	_check(room.get_node_or_null("BossRewardChest") == null, "opened chest came back")
	_check(_pickup(room, "charm_kraken_march") != null, "uncollected charm lost")
	_check(_pickup(room, "diary_tide") != null, "uncollected journal lost")
	_check(_count(room, "diary_tide") == 1, "journal duplicated")

	for id: String in ["charm_kraken_march", "diary_tide"]:
		_pickup(room, id).free()

	# Take the key at the pillar.
	pillar = room.get_node("TideSealPillar") as Node3D
	var player := room.get_node("Foxy") as Player
	var inventory := player.get_node("Inventory") as Inventory
	var reach := pillar.get_node("InteractionArea") as NpcInteractionArea
	player.global_position = pillar.global_position + Vector3(0.0, 0.0, 2.2)
	await _wait(0.3)
	_check(pillar.get_node("Stone/Key").visible, "no key on the pillar")
	reach.interaction_requested.emit(player)
	reach.interaction_requested.emit(player)
	await _wait(0.1)
	_check(_count(room, "key_tide") == 1, "expected exactly one key pickup")
	var key := _pickup(room, "key_tide")
	if key != null:
		await _wait(4.0)
		if is_instance_valid(key):
			player.global_position = key.global_position
		await _wait(5.0)
		print(
			"key at ",
			key.global_position if is_instance_valid(key) else "collected",
			" blocked=",
			player.is_gameplay_input_blocked(),
			" paused=",
			paused
		)
	_check(inventory.count_item(&"key_tide") == 1, "key not collected")
	_check(not pillar.get_node("Stone/Key").visible, "pillar still shows the key")
	_check(
		(
			not pillar.get_node("Body/CollisionShape3D").disabled
			or player.global_position.distance_to(pillar.global_position) < 1.8
		),
		"pillar never turned solid"
	)
	reach.interaction_requested.emit(player)
	await _wait(0.2)
	_check(_count(room, "key_tide") == 0, "second key handed out")
	await _wait(1.0)
	var dialogic := root.get_node("Dialogic")
	_check(dialogic.current_timeline != null, "key thought did not play")
	if dialogic.current_timeline != null:
		dialogic.end_timeline()
	await _wait(1.5)
	_check(manager.has_story_flag(&"blubberbeard_key_thought_seen"), "thought flag missing")
	_check(not player.blocked, "Foxy still held after the thought")
	await _close(room)

	# Key already on the stone table: pillar is empty.
	manager.set_stone_table_key(&"key_tide", true)
	room = await _new_room()
	await _wait(0.3)
	_check(not room.get_node("TideSealPillar/Stone/Key").visible, "placed key offered again")
	await _close(room)
	manager.set_stone_table_key(&"key_tide", false)


func _check_rematches() -> void:
	manager.story_flags.clear()
	manager.set_story_flag(&"blubberbeard_intro_seen")
	manager.set_story_flag(&"pico_charm_kraken_heard")
	manager.set_story_flag(&"pico_p10_heard")
	manager.set_story_flag(&"pico_coral_journal_heard")
	manager.set_story_flag(&"blubberbeard_key_thought_seen")
	manager.set_stone_table_key(&"key_tide", true)
	manager.boss_encounters[BOSS] = {
		"defeated": true, "opened": true, "position": Vector3(0, 0.252, 6.5), "items": {}
	}
	await _load()

	root.get_node("NoteProgress").discover(load("res://data/notes/diary_tide.tres"))
	(manager.player as Player).charm_registry.set_owned(&"kraken_march", true)
	for node: Node in current_scene.find_children("*", "ItemPickup", true, false):
		node.queue_free()
	await _frames(10)
	# A lost rematch first.
	var room := current_scene
	_check(room.safe_room, "won arena should be safe")
	await _start_rematch()
	room = current_scene
	var player := manager.player as Player
	_check(encounter_of(room).is_rematch, "not a rematch")
	_check(not room.safe_room, "rematch arena is safe")
	_check(not (room.get_node("TideSealPillar") as Node3D).visible, "pillar shown in fight")
	_check(not (room.get_node("VictoryCamp") as Node3D).visible, "camp shown in fight")
	_check(not (room.get_node("VictoryWaystone") as Node3D).visible, "waystone shown in fight")
	_check(player.global_position.x < -4.0, "Foxy at %s" % player.global_position)
	var rest: Dictionary = manager.room_states.rest_location
	_check(
		rest.get("scene") == ROOM and "Campfire" in String(rest.get("rest_point")), "rest %s" % rest
	)
	var boss := room.get_node("CaptainBlubberbeard") as BossBase
	_check(await _until(func() -> bool: return boss.fighting, 20.0), "fight never started")
	var room_id := room.get_instance_id()
	player.take_damage(100000.0)
	_check(await _until(_left_scene(room_id), 30.0), "no respawn")
	await _until(func() -> bool: return manager.state == manager.State.PLAYING, 30.0)
	await _frames(30)
	room = current_scene
	player = manager.player as Player
	_check(room.scene_file_path == ROOM and room.safe_room, "respawn room not safe")
	_check((room.get_node("VictoryCamp") as Node3D).visible, "camp gone after death")
	_check(not bool(manager.boss_encounters[BOSS].get("rematch", false)), "lost rematch counted")

	# Then a won one.
	await _start_rematch()
	room = current_scene
	player = manager.player as Player
	boss = room.get_node("CaptainBlubberbeard") as BossBase
	_check(await _until(func() -> bool: return boss.fighting, 20.0), "second fight never started")
	var gold_before: int = manager.gold_wallet.get_balance()
	for blow in 40:
		if boss.dead:
			break
		boss.take_damage(100000.0)
		await _frames(30)
	_check(boss.dead, "boss would not die")
	var chest: BossRewardChest
	for frame in 600:
		for node: Node in room.get_children():
			if node is BossRewardChest:
				chest = node
		if chest != null:
			break
		await _frames(1)
	_check(chest != null and chest.gold_min == 30 and chest.rewards.is_empty(), "wrong chest")
	_check(bool(manager.boss_encounters[BOSS].rematch), "rematch not recorded")
	_check_save_round_trip(manager.boss_encounters[BOSS])
	await _frames(600)
	_check((room.get_node("TideSealPillar") as Node3D).visible, "pillar did not return")
	_check(encounter_of(room).has_unclaimed_rewards(), "shut chest should block a rematch")
	for blow in 20:
		if not is_instance_valid(chest):
			break
		chest.receive_damage(_blow())
		await _frames(20)
	player.global_position = Vector3(0.0, player.global_position.y, 6.5)
	# Coins fly to Foxy on real time, and headless frames run faster than that.
	await _until(func() -> bool: return manager.gold_wallet.get_balance() - gold_before >= 30, 20.0)
	await _wait(1.0)
	var gained: int = manager.gold_wallet.get_balance() - gold_before
	_check(gained == 30, "gold gained %d" % gained)
	_check(not encounter_of(room).has_unclaimed_rewards(), "emptied chest still blocks")

	await _load()
	room = current_scene
	await _frames(60)
	var left := room.get_children().filter(func(n: Node) -> bool: return n is BossRewardChest)
	_check(left.is_empty(), "opened chest still there")
	_check(not encounter_of(room).has_unclaimed_rewards(), "revisit blocks rematch")


func _check_save_round_trip(state: Dictionary) -> void:
	var written := GameSaveSnapshot._write_boss_encounter(state)
	var text := JSON.stringify(written)
	var read := GameSaveSnapshot._read_boss_encounter(JSON.parse_string(text))
	_check(bool(read.rematch), "rematch lost in the save")
	written.erase("rematch")
	_check(
		not bool(GameSaveSnapshot._read_boss_encounter(written).rematch),
		"a save without the field must read as a first win"
	)


func _new_room() -> Node3D:
	var room := (load(ROOM) as PackedScene).instantiate() as Node3D
	root.add_child(room)
	current_scene = room
	await _wait(0.3)
	return room


func _close(room: Node3D) -> void:
	room.queue_free()
	await _wait(0.2)


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout


func _pickup(room: Node3D, id: String) -> ItemPickup:
	for child in room.get_children():
		if child is ItemPickup and child.item != null and child.item.item_id == id:
			return child
	return null


func _count(room: Node3D, id: String) -> int:
	var total := 0
	for child in room.get_children():
		if child is ItemPickup and child.item != null and child.item.item_id == id:
			total += 1
	return total


func encounter_of(room: Node) -> BossEncounter:
	return room.get_node("BossEncounter") as BossEncounter


func _blow() -> DamageContext:
	var damage := DamageContext.new()
	damage.amount_hp = 100000.0
	damage.source_team = CombatTeams.PLAYER
	return damage


func _load() -> void:
	var old_id := current_scene.get_instance_id() if current_scene != null else 0
	manager.state = manager.State.PLAYING
	manager.change_scene(ROOM)
	_check(await _until(_left_scene(old_id), 60.0), "load")
	await _until(func() -> bool: return manager.state == manager.State.PLAYING, 60.0)
	await _frames(60)


func _start_rematch() -> void:
	var room := current_scene
	var room_id := room.get_instance_id()
	var player := manager.player as Player
	var inventory := player.get_node("Inventory") as Inventory
	var pillar := room.get_node("TideSealPillar") as TideSealPillar
	inventory.clear()
	for item: BaseItem in pillar.rematch_cost:
		inventory.add_item(item, pillar.rematch_cost[item])
	player.global_position = pillar.global_position + Vector3(0.0, 0.0, 2.2)
	await _frames(60)
	manager.state = manager.State.PLAYING
	paused = false
	(pillar.get_node("InteractionArea") as NpcInteractionArea).interaction_requested.emit(player)
	var menu: RematchMenu
	for child in pillar.get_children():
		if child is RematchMenu:
			menu = child
	_check(menu != null and not (menu.get_node("%Fight") as Button).disabled, "no Fight")
	if menu == null:
		return
	(menu.get_node("%Fight") as Button).pressed.emit()
	await _frames(100)
	_check(await _until(_left_scene(room_id), 30.0), "no reload")
	await _until(func() -> bool: return manager.state == manager.State.PLAYING, 30.0)
	await _frames(30)
	var bag := (manager.player as Player).get_node("Inventory") as Inventory
	var spare := 0
	for item: BaseItem in (current_scene.get_node("TideSealPillar") as TideSealPillar).rematch_cost:
		spare += bag.count_item(item.item_id)
	_check(spare == 0, "materials left %d" % spare)


# A freed room cannot be captured by a lambda, so rooms are compared by id.
func _left_scene(id: int) -> Callable:
	return func() -> bool: return current_scene != null and current_scene.get_instance_id() != id


func _until(done: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		if done.call():
			return true
		await _frames(1)
	return false


func _frames(count: int) -> void:
	for frame in count:
		await process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
