extends SceneTree

const ROOM_PATH := "res://world/coral_valley/scenes/stages/blubberbeard_room.tscn"
const STAGE_PATH := "res://world/coral_valley/scenes/stages/stage5.tscn"
const EXIT_CATALOG := preload("res://world/components/scene_exit_catalog.gd")
## Hat to soles of the idle poses in the Spine project, measured on the artwork.
const FIRST_FORM_SPINE_UNITS := 1178.0
const SECOND_FORM_SPINE_UNITS := 1751.0

var room_scene: PackedScene
var stage_scene: PackedScene
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if not ResourceLoader.exists(ROOM_PATH) or not ResourceLoader.exists(STAGE_PATH):
		print("Boss encounter test skipped: Coral Valley stages have been removed")
		quit()
		return
	room_scene = load(ROOM_PATH)
	stage_scene = load(STAGE_PATH)
	var manager := root.get_node("GameManager")
	manager.boss_encounters.clear()
	var stage := stage_scene.instantiate() as Node3D
	root.add_child(stage)
	var gate := stage.get_node("BossGate") as SceneChangeTrigger
	_check(stage.has_node("Foxy"), "Stage 5 has no player for the boss route")
	_check(
		(
			(
				gate.destination_scene
				== "res://world/coral_valley/scenes/stages/blubberbeard_room.tscn"
			)
			and EXIT_CATALOG.get_exit_ids(gate.destination_scene).has(
				String(gate.destination_trigger_id)
			)
		),
		"Boss gate points to a missing entrance"
	)
	stage.queue_free()
	await process_frame
	var room := _new_room()
	await process_frame
	var boss := room.get_node("CaptainBlubberbeard") as BossBase
	var player := room.get_node("Foxy") as Player
	player.set_physics_process(false)
	_check_size(boss, player)
	_check(
		(
			(
				room.get("left_destination_scene")
				== "res://world/coral_valley/scenes/stages/stage5.tscn"
			)
			and EXIT_CATALOG.get_exit_ids(room.get("left_destination_scene")).has("stage5_boss")
		),
		"The boss room return gate is invalid"
	)
	boss.take_damage(500.0)
	(boss as BlubberbeardBoss).sound.stop()
	room.queue_free()
	await process_frame
	room = _new_room()
	await process_frame
	await process_frame
	_check(
		not is_instance_valid(room.get_node_or_null("CaptainBlubberbeard")),
		"Defeated boss respawned"
	)
	var chest := room.get_node_or_null("BossRewardChest") as BossRewardChest
	_check(chest != null, "Unopened boss chest was not restored")
	if chest != null:
		var damage := DamageContext.new()
		damage.source_team = CombatTeams.PLAYER
		damage.amount_hp = 100.0
		chest.receive_damage(damage)
		var key := _find_pickup(room, "ancient_key_of_tides")
		_check(key != null, "Chest did not drop Ancient Key of Tides")
		if key != null:
			key._finish_drop_animation()
			key._collect(room.get_node("Foxy") as Player)
			var inventory := room.get_node("Foxy/Inventory") as Inventory
			_check(inventory.count_item(&"ancient_key_of_tides") == 1, "Key was not collected")
	room.queue_free()
	await process_frame
	room = _new_room()
	await process_frame
	await process_frame
	chest = room.get_node_or_null("BossRewardChest") as BossRewardChest
	_check(chest != null and chest._destroyed, "Opened chest was not restored opened")
	_check(_find_pickup(room, "ancient_key_of_tides") == null, "Collected key respawned")
	_check(_find_pickup(room, "coral") != null, "Uncollected coral was lost")
	_check(_find_pickup(room, "gunpowder_bag") != null, "Uncollected gunpowder was lost")
	room.queue_free()
	await process_frame
	if failures.is_empty():
		print("Boss room, scale and reward persistence tests passed")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)


func _new_room() -> Node3D:
	var room := room_scene.instantiate() as Node3D
	root.add_child(room)
	current_scene = room
	return room


func _find_pickup(room: Node3D, id: String) -> ItemPickup:
	for child in room.get_children():
		if child is ItemPickup and child.item != null and child.item.item_id == id:
			return child
	return null


func _check_size(boss: BossBase, player: Player) -> void:
	var preview := player.get_node("Visual/SpineIdlePreview") as Node3D
	var player_height := float(preview.get("_reference_height"))
	player_height *= preview.scale.y * player.scale.y * float(preview.get("size_multiplier"))
	var visual := boss.get_node("Visual") as BlubberbeardVisual
	var heights := [
		FIRST_FORM_SPINE_UNITS * visual.first_form_pixel_size,
		SECOND_FORM_SPINE_UNITS * visual.second_form_pixel_size * visual.ENRAGED_SCALE,
	]
	for height: float in heights:
		var ratio := height / player_height
		_check(ratio >= 3.0 and ratio <= 4.0, "Boss is %.2f times Foxy, outside 3–4" % ratio)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
