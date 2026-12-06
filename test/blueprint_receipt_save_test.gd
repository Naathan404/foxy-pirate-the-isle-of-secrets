extends SceneTree
## Run with --headless --path . --script res://test/blueprint_receipt_save_test.gd.

const SANDBOX = preload("res://test/fixtures/save_test_sandbox.gd")
const PICKUP = preload("res://gameplay/inventory/item_pickup.tscn")
const CHEST = preload("res://world/objects/treasure_chest.tscn")
const HUB := "res://world/biomes/coral_valley/map/room_00.tscn"
const BLUEPRINTS := ["bow", "harpoon", "meteor_staff", "shotgun"]
const CHARMS := ["tide_grapple", "kraken_march", "momentum_strike"]
const REWARD_SOURCES := [
	"res://world/biomes/coral_valley/map/room_09.tscn",
	"res://world/biomes/coral_valley/map/room_12.tscn",
	"res://world/biomes/coral_valley/objects/raid_chest_tide_grapple.tscn",
	"res://gameplay/bosses/blubberbeard/reward_chest.tscn",
]

var _sandbox = SANDBOX.new()
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error(message)


func _run() -> void:
	_sandbox.setup(self, "blueprint_receipt")
	scene_changed.connect(_freeze_player)
	_sandbox.manager.start_new_game(HUB)
	await _sandbox.wait_transition()
	var rest: CampfireRestPoint = _sandbox.find_rest_points(current_scene)[0]
	_check(_sandbox.manager.save_game(rest) == OK, "Save a fresh baseline")
	var baseline: String = _sandbox.read_slot_text()
	await _receive_all()
	_check(_sandbox.read_slot_text() == baseline, "Rewards do not save automatically")
	_check(_sandbox.manager.load_saved_game() == OK, "Reload before receiving rewards")
	await _sandbox.manager.saved_game_loaded
	await _sandbox.frames(2)
	await _receive_all()
	# A real saved receipt must survive Continue and suppress a duplicate reveal.
	rest = _sandbox.find_rest_points(current_scene)[0]
	_check(_sandbox.manager.save_game(rest) == OK, "Save received rewards")
	_check(_sandbox.manager.load_saved_game() == OK, "Reload received rewards")
	await _sandbox.manager.saved_game_loaded
	await _sandbox.frames(2)
	for weapon_id: String in BLUEPRINTS:
		var item := _blueprint(weapon_id)
		_check(
			not ItemPickup.needs_blueprint_presentation(item.weapon_blueprint, _player()),
			"Saved receipt suppresses duplicate: " + weapon_id
		)
	for charm_id: String in CHARMS:
		_check(_player().charm_registry.is_owned(charm_id), "Saved Charm: " + charm_id)
	# Older saves granted all forge permissions, but have no actual pickup receipts.
	_sandbox.write_slot_text(baseline)
	var legacy: Dictionary = _sandbox.read_slot_payload()
	for entry: Dictionary in legacy.player.weapons.entries:
		entry.blueprint_unlocked = true
	_sandbox.write_slot_payload(legacy)
	_check(_sandbox.manager.load_saved_game() == OK, "Load legacy forge permissions")
	await _sandbox.manager.saved_game_loaded
	await _sandbox.frames(2)
	await _receive_all()
	# Let threaded neighbour resources finish on active frames before engine shutdown.
	while not _sandbox.manager._neighbor_requests.is_empty():
		await process_frame
	_check(_sandbox.teardown(), "Real player saves remain unchanged")
	print("Blueprint receipt save tests: ", "passed" if _failures == 0 else "failed")
	quit(0 if _failures == 0 else 1)


func _freeze_player() -> void:
	var player := _player()
	if player != null:
		player.set_physics_process(false)


func _player() -> Player:
	return _sandbox.manager.player as Player


func _blueprint(weapon_id: String) -> BaseItem:
	return load("res://data/items/blueprints/%s_blueprint.tres" % weapon_id) as BaseItem


func _receive_all() -> void:
	await _check_opened_chests(true)
	for weapon_id: String in BLUEPRINTS:
		var item := _blueprint(weapon_id)
		_check(
			ItemPickup.needs_blueprint_presentation(item.weapon_blueprint, _player()),
			"Unreceived blueprint needs reveal: " + weapon_id
		)
		await _receive(item)
		_check(
			not ItemPickup.needs_blueprint_presentation(item.weapon_blueprint, _player()),
			"Completed receipt recorded: " + weapon_id
		)
	for charm_id: String in CHARMS:
		_check(not _player().charm_registry.is_owned(charm_id), "Unreceived Charm: " + charm_id)
		await _receive(load("res://data/items/charms/%s.tres" % charm_id) as BaseItem)
	await _check_opened_chests(false)


## Read authored room/chest drops rather than duplicating their reward configuration.
func _check_opened_chests(expect_reward: bool) -> void:
	for source_path: String in REWARD_SOURCES:
		var scene := load(source_path) as PackedScene
		var state := scene.get_state()
		var chest := CHEST.instantiate() as TreasureChest
		for node_index: int in state.get_node_count():
			for property_index: int in state.get_node_property_count(node_index):
				if state.get_node_property_name(node_index, property_index) == &"item_drops":
					chest.item_drops.assign(
						state.get_node_property_value(node_index, property_index)
					)
		_check(not chest.item_drops.is_empty(), "Authored unique drops: " + source_path)
		var holder := Node3D.new()
		current_scene.add_child(holder)
		holder.position = _player().global_position + Vector3(30, 0, 0)
		holder.add_child(chest)
		chest.restore_opened()
		await process_frame
		await process_frame
		var count := 0
		for child: Node in holder.get_children():
			if child is ItemPickup:
				count += 1
		_check((count > 0) == expect_reward, "Opened chest reward recovery: " + source_path)
		holder.queue_free()
		await process_frame


func _receive(item: BaseItem) -> void:
	var player := _player()
	var camera := player.camera
	var zoom := camera.fov
	var pickup := PICKUP.instantiate() as ItemPickup
	pickup.item = item
	current_scene.add_child(pickup)
	pickup.global_position = player.global_position
	pickup._attraction.require_line_of_sight = false
	pickup._attraction.try_attract(player)
	var presentation := root.get_child(root.get_child_count() - 1)
	_check(presentation is CanvasLayer and paused, "Reward starts presentation: " + item.item_id)
	if not presentation is CanvasLayer or not paused:
		pickup.queue_free()
		return
	if item.weapon_blueprint != null:
		presentation._elapsed = (
			presentation.focus_seconds + presentation.lift_seconds + presentation.reveal_seconds
		)
		presentation._clock = presentation._elapsed
		presentation._update_phase()
		presentation._update_presentation()
	else:
		presentation._process(presentation.intro_seconds)
	_check(camera.fov < zoom, "Reveal zooms camera: " + item.item_id)
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	root.push_input(key)
	if item.weapon_blueprint != null:
		presentation._elapsed = presentation.absorb_seconds
		presentation._update_phase()
		presentation._elapsed = presentation.impact_seconds + presentation.return_seconds
		presentation._update_phase()
	else:
		presentation._process(presentation.gather_seconds + presentation.flight_seconds)
		presentation._process(presentation.impact_seconds + presentation.release_seconds)
	_check(not paused, "Reward restores pause: " + item.item_id)
	_check(is_equal_approx(camera.fov, zoom), "Reward restores camera: " + item.item_id)
	await process_frame
	await process_frame
