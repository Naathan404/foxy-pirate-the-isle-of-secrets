extends SceneTree
## End-to-end Save/Load through the real main menu, hub room, campfire input and Foxy.
## Writes only under user://test_saves/ and fails if the player's real saves change.

const SANDBOX := preload("res://test/fixtures/save_test_sandbox.gd")
const MAIN_MENU := preload("res://ui/main_menu/main_menu.tscn")
const HUB_SCENE := "res://world/biomes/hub/map/castaway_cove.tscn"
const INTRO_SCENE := "res://world/biomes/tutorial/wake_shore.tscn"
const CORAL_ITEM := "coral"
const CRAB_CLAW_ITEM := "crab_claw"
const TEST_CHARM := &"turtle_shell"
const TEST_WEAPON := &"harpoon"
const TEST_BLUEPRINT := &"bow"
const TEST_FORGE := &"keen_edge"
const TEST_FLAG := &"save_test_flag"
const TEST_TABLE_KEY := &"key_ember"
const TEST_NOTE := &"crab"
const TEST_BOSS := &"save_test_boss"
## Fractions of the maximum, so the test never kills Foxy whatever his tuning.
const DAMAGE_RATIO := 0.4
const SPENT_SP_RATIO := 0.3
const EARNED_GOLD := 250
const SPAWN_TOLERANCE := 0.75
const REPEAT_CYCLES := 3
const DIFFICULTY_ROOM := "res://world/biomes/coral_valley/map/room_00.tscn"
const CRAB := preload("res://gameplay/enemies/crab/crab.tscn")
const ELITE_CRAB := preload("res://gameplay/enemies/crab/elite_crab.tscn")
const BOSS := preload("res://gameplay/bosses/blubberbeard/blubberbeard.tscn")
const DAMAGE_MULTIPLIERS := [0.6, 1.0, 1.5]
const HEALTH_MULTIPLIERS := [0.75, 1.0, 1.6]

var sandbox := SANDBOX.new()
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	sandbox.setup(self, "flow")
	if OS.get_cmdline_user_args().has("--pico-ui"):
		const LOCALIZATION := preload("res://ui/localization/game_localization.gd")
		var tutorial_ui := preload("res://gameplay/npcs/pico/pico_tutorial_ui.gd").new()
		tutorial_ui.starts_with_closed_eyes = false
		root.add_child(tutorial_ui)
		for locale: String in ["vi", "en"]:
			LOCALIZATION.apply_fonts(locale)
			TranslationServer.set_locale(locale)
			tutorial_ui.say(["PICO_REV_P02_007", "FOXY_NEW_B01_001"])
			for speaker: String in ["pico", "foxy"]:
				tutorial_ui._letters = tutorial_ui._body.get_total_character_count()
				tutorial_ui._body.visible_characters = -1
				await create_timer(0.2).timeout
				_check(
					tutorial_ui._continue_hint.size == tutorial_ui.CONTINUE_ICON_SIZE_PIXELS,
					"Pico continue icon fits its bounds"
				)
				await _save_ui_preview("dialogue_" + speaker + "_" + locale)
				var advance := InputEventAction.new()
				advance.action = &"ui_accept"
				advance.pressed = true
				tutorial_ui._input(advance)
			_check(not tutorial_ui.talking, "Pico dialogue finishes: " + locale)
			DisplayServer.window_set_size(Vector2i(960, 540))
			await process_frame
			tutorial_ui.say(["PICO_COVE_GUIDE_026"], false, true)
			tutorial_ui._letters = tutorial_ui._body.get_total_character_count()
			tutorial_ui._body.visible_characters = -1
			await create_timer(0.2).timeout
			await _save_ui_preview("dialogue_small_" + locale)
			DisplayServer.window_set_size(Vector2i(1280, 720))
			await process_frame
		LOCALIZATION.apply_fonts(root.get_node("GameSettings").get_locale())
		tutorial_ui.queue_free()
		await process_frame
		_check(sandbox.teardown(), "Pico preview keeps real saves untouched")
		quit(1 if failures > 0 else 0)
		return
	if OS.get_cmdline_user_args().has("--difficulty-ui"):
		await _capture_difficulty_ui()
		_check(sandbox.teardown(), "UI preview keeps real saves untouched")
		quit(1 if failures > 0 else 0)
		return
	if OS.get_cmdline_user_args().has("--difficulty-only"):
		await _check_difficulty_modes()
		_check(sandbox.teardown(), "difficulty checks keep real saves untouched")
		print("Difficulty failures: ", failures)
		quit(1 if failures > 0 else 0)
		return
	var menu := await _open_main_menu()
	_check(
		_continue_button(menu).disabled != FileAccess.file_exists(MainMenu.PREPARED_SAVE_PATH),
		"no save: Continue only offers the ready-made save"
	)
	await _dirty_previous_run()
	sandbox.new_game_from_menu(menu)
	await sandbox.wait_transition()
	_check(current_scene.scene_file_path == INTRO_SCENE, "New Game enters Pico's shore")
	_check_fresh_run("New Game ignores the previous run")
	# The opening comic plays first; Escape skips it once its stray-press guard has passed.
	await create_timer(1.0, true).timeout
	await sandbox.press_action(&"ui_cancel")
	await create_timer(1.0, true).timeout
	_check(sandbox.manager.has_story_flag(&"opening_cutscene_seen"), "Escape skips the opening")
	# Reach the campfire through the real skip button and its starter kit.
	await sandbox.press_action(&"ui_cancel")
	await sandbox.frames(50)
	var intro_pause := sandbox.manager.player.find_child("PauseMenu", true, false) as PauseMenu
	var skip_button := intro_pause.get_node("%SkipTutorialButton") as Button
	_check(skip_button.visible and not skip_button.disabled, "shore offers tutorial skip")
	if OS.get_cmdline_user_args().has("--intro-review"):
		for locale: String in ["vi", "en"]:
			TranslationServer.set_locale(locale)
			root.warp_mouse(skip_button.get_global_rect().get_center())
			await create_timer(1.0, true).timeout
			await _save_ui_preview("intro_skip_" + locale)
	skip_button.pressed.emit()
	await sandbox.wait_transition()
	_check(current_scene.scene_file_path == HUB_SCENE, "skip reaches the Cove")
	_check(sandbox.manager.has_story_flag(&"pico_cove_completed"), "skip completes Cove lessons")
	_check(sandbox.manager.has_story_flag(&"built.water_pillar"), "skip opens Coral Valley")
	_check(sandbox.manager.inventory.count_item(&"healing_potion") == 1, "skip grants one potion")
	_check(get_first_node_in_group(&"skippable_tutorial") == null, "skip stops the prologue")
	_check(
		sandbox.manager.room_states.rest_location == _hub_rest_point().get_location(),
		"skip sets the real Cove campfire as checkpoint"
	)
	var starter: WeaponController = sandbox.manager.player.weapon_controller
	_check(
		starter.equipped != null and starter.equipped.definition.weapon_id == &"dagger",
		"skip equips the starter dagger"
	)

	await sandbox.frames(30)
	_check(not FileAccess.file_exists(sandbox.slot_path), "entering a safe room never saves")
	var rest_point := _hub_rest_point()
	_make_progress()
	await _interact(rest_point)
	var player: Player = sandbox.manager.player
	_check(rest_point.is_menu_open() and paused, "interact opens the rest menu and pauses")
	_check(sandbox.manager.state == sandbox.manager.State.REST_MENU, "rest menu owns the pause")
	_check(
		_rest_button(rest_point).visible and _rest_and_save_button(rest_point).visible,
		"interact offers REST and REST and SAVE instead of resting at once"
	)
	_check(not FileAccess.file_exists(sandbox.slot_path), "opening the menu writes nothing")
	_check(await _choose(rest_point, _rest_button(rest_point)), "REST fades the screen to black")
	_check(
		(
			player.hp.get_current_hp() == player.hp.get_max_hp()
			and player.stamina.get_current_sp() == player.stamina.get_max_sp()
		),
		"resting restores HP and SP"
	)
	_check(not rest_point.is_menu_open() and not paused, "REST closes the menu and resumes")
	_check(not FileAccess.file_exists(sandbox.slot_path), "REST alone writes nothing")

	await _interact(rest_point)
	_quit_button(rest_point).pressed.emit()
	await sandbox.frames(2)
	_check(not rest_point.is_menu_open() and not paused, "QUIT closes the menu and resumes")

	await _interact(rest_point)
	await sandbox.press_action(&"ui_cancel")
	var pause_menu := sandbox.manager.player.get_node("PauseMenu") as PauseMenu
	_check(
		not rest_point.is_menu_open() and not pause_menu.is_open() and not paused,
		"Escape closes the rest menu without opening the pause menu"
	)

	player.hp.take_damage(player.hp.get_max_hp() * DAMAGE_RATIO)
	await _interact(rest_point)
	await _choose(rest_point, _rest_and_save_button(rest_point))
	var expected: Dictionary = sandbox.fingerprint()
	_check(FileAccess.file_exists(sandbox.slot_path), "REST and SAVE writes the slot")
	_check(rest_point.get_node("RestMenu").get_message() == "Game saved.", "Save reports success")
	var saved: Dictionary = sandbox.read_slot_payload()
	_check(
		is_equal_approx(float(saved.player.hp), player.hp.get_max_hp()),
		"the save holds the HP after resting"
	)
	_check(saved.location.scene == HUB_SCENE, "the save names the hub room")
	_check(
		saved.world.story_flags.has("stone_table.ember"),
		"the save records the key placed on the stone table"
	)
	_quit_button(rest_point).pressed.emit()
	await sandbox.frames(2)

	for cycle: int in REPEAT_CYCLES:
		await _change_progress_after_save()
		await _continue_from_menu(expected, "load %d" % (cycle + 1))
		var loaded_rest_point := _hub_rest_point()
		await _interact(loaded_rest_point)
		await _choose(loaded_rest_point, _rest_and_save_button(loaded_rest_point))
		_check(
			sandbox.fingerprint() == expected,
			(
				"resave %d keeps the same progress: %s"
				% [cycle + 1, SANDBOX.describe_difference(expected, sandbox.fingerprint())]
			)
		)
		_quit_button(loaded_rest_point).pressed.emit()
		await sandbox.frames(2)

	var slot_before := sandbox.read_slot_text()
	_check(sandbox.manager.return_to_main_menu(), "return to the main menu")
	await sandbox.wait_transition()
	sandbox.new_game_from_menu(current_scene)
	await sandbox.wait_transition()
	_check_fresh_run("New Game after a save starts fresh")
	_check(sandbox.read_slot_text() == slot_before, "New Game keeps the save slot unchanged")
	var previous_player: Player = sandbox.manager.player
	previous_player.weapon_controller.set_blueprint_unlocked(TEST_BLUEPRINT, true)
	previous_player.weapon_controller.set_weapon_owned(TEST_WEAPON, true)
	_check(
		sandbox.manager.start_new_game(INTRO_SCENE),
		"New Game accepts a still-active previous Player"
	)
	await sandbox.wait_transition()
	_check_fresh_run("New Game does not carry progress from a live Player")
	_check(sandbox.read_slot_text() == slot_before, "live-player New Game keeps the save unchanged")
	# Skipping halfway through the Cove must keep earned supplies and an upgraded dagger.
	var cove_weapons: WeaponController = sandbox.manager.player.weapon_controller
	cove_weapons.grant_unforged_weapon(&"dagger")
	cove_weapons.equip(cove_weapons.get_owned_weapons()[0])
	cove_weapons.set_weapon_forge(&"dagger", SaveContentCatalog.find_forge(TEST_FORGE))
	sandbox.manager.inventory.add_item(SaveContentCatalog.find_item(&"healing_potion"), 3)
	sandbox.manager.set_story_flag(&"pico_intro_completed")
	_check(sandbox.manager.change_scene(HUB_SCENE), "enter an unfinished Cove lesson")
	await sandbox.wait_transition()
	var cove_guide := get_first_node_in_group(&"skippable_tutorial")
	_check(cove_guide != null, "unfinished Cove offers skip")
	await sandbox.press_action(&"ui_cancel")
	await create_timer(0.8, true).timeout
	var cove_pause := sandbox.manager.player.get_node("PauseMenu") as PauseMenu
	(cove_pause.get_node("%SkipTutorialButton") as Button).pressed.emit()
	_check(not cove_guide.can_skip_tutorial(), "repeated skip is refused during transition")
	await sandbox.wait_transition()
	_check(
		sandbox.manager.inventory.count_item(&"healing_potion") == 3, "skip keeps earned potions"
	)
	var kept_weapon: WeaponInstance = sandbox.manager.player.weapon_controller.equipped
	_check(kept_weapon.forge.forge_id == TEST_FORGE, "skip keeps dagger upgrades")
	_check(sandbox.manager.has_story_flag(&"pico_cove_completed"), "Cove skip completes lessons")
	_check(sandbox.read_slot_text() == slot_before, "Cove skip never overwrites the save")

	await _check_difficulty_modes()
	_check(sandbox.teardown(), "real user saves are untouched")
	print("Save/load flow failures: ", failures)
	quit(1 if failures > 0 else 0)


func _open_main_menu() -> Control:
	var menu := MAIN_MENU.instantiate() as Control
	root.add_child(menu)
	current_scene = menu
	await sandbox.frames(3)
	return menu


func _check_difficulty_modes() -> void:
	var manager := sandbox.manager
	for index in DifficultyCatalog.IDS.size():
		var id := DifficultyCatalog.IDS[index]
		if not current_scene is MainMenu:
			_check(manager.return_to_main_menu(), "open New Game difficulty flow")
			await sandbox.wait_transition()
		var menu := current_scene as MainMenu
		menu.gameplay_scene = DIFFICULTY_ROOM
		sandbox.new_game_from_menu(menu, index, id)
		await sandbox.wait_transition()
		_check(manager.get_difficulty_id() == id, "New Game applies mode after resetting")
		var player: Player = manager.player
		player.set_physics_process(false)
		await _check_combat_multipliers(index, player)
		player.hp.set_current_hp(player.hp.get_max_hp())
		var rest: CampfireRestPoint = sandbox.find_rest_points(current_scene)[0]
		_check(manager.save_game(rest) == OK, "save mode: " + String(id))
		_check(manager.save_slot.read().payload.difficulty == String(id), "slot stores mode")
		await _check_difficulty_back(index)
	for index in DifficultyCatalog.IDS.size():
		var id := DifficultyCatalog.IDS[index]
		var file := manager.save_slots[index] as SaveGameFile
		var before := FileAccess.get_file_as_string(file.path)
		_check(manager.select_save_slot(index), "select Continue slot")
		_check(manager.get_difficulty_id() == DifficultyCatalog.DEFAULT_ID, "viewing slot is inert")
		var verify_before_ready := func(node: Node) -> void:
			if node is Player:
				_check(manager.get_difficulty_id() == id, "mode applied before Player enters tree")
		node_added.connect(verify_before_ready)
		_check(manager.load_saved_game() == OK, "Continue accepts difficulty save")
		var error: Error = await manager.saved_game_loaded
		node_added.disconnect(verify_before_ready)
		_check(error == OK and manager.get_difficulty_id() == id, "Continue restores saved mode")
		_check(FileAccess.get_file_as_string(file.path) == before, "Continue does not rewrite slot")
		await _check_combat_multipliers(index, manager.player)
		var pause := manager.player.get_node("PauseMenu") as PauseMenu
		manager.player.blocked = false
		pause._open()
		_check(pause.get_node("%Difficulty")._id == id, "pause shows active save difficulty")
		pause._finish_close()
		# A different difficulty with an invalid rest target cannot replace the live run.
		var payload: Dictionary = file.read().payload.duplicate(true)
		payload.difficulty = "challenge" if id != &"challenge" else "relaxed"
		payload.location.rest_point = "MissingCampfire"
		var previous_gold: int = manager.gold_wallet.get_balance()
		var old_scene := current_scene
		_check(file.write(payload) == OK, "write isolated invalid target fixture")
		_check(manager.load_saved_game() == OK, "invalid target starts validation")
		error = await manager.saved_game_loaded
		_check(error != OK and current_scene == old_scene, "failed Continue keeps room")
		_check(manager.get_difficulty_id() == id, "failed Continue restores difficulty")
		_check(manager.gold_wallet.get_balance() == previous_gold, "failed Continue keeps wallet")
		var output := FileAccess.open(file.path, FileAccess.WRITE)
		output.store_string(before)
		output.close()
		_check(manager.return_to_main_menu(), "return between difficulty slots")
		await sandbox.wait_transition()
		_check(manager.get_difficulty_id() == DifficultyCatalog.DEFAULT_ID, "menu resets mode")
	_check(not manager.start_new_game(DIFFICULTY_ROOM, &"invalid"), "invalid New Game mode refused")


## Optional rendered review of the real UI, with disposable saves only.
func _capture_difficulty_ui() -> void:
	MainMenuLanding._dismissed_this_run = true
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1280, 720))
	var manager := sandbox.manager
	for index in DifficultyCatalog.IDS.size():
		manager.select_save_slot(index)
		manager.start_new_game(DIFFICULTY_ROOM, DifficultyCatalog.IDS[index])
		await sandbox.wait_transition()
		manager.save_game(sandbox.find_rest_points(current_scene)[0])
	var pause := manager.player.get_node("PauseMenu") as PauseMenu
	for locale: String in ["vi", "en"]:
		TranslationServer.set_locale(locale)
		pause._open()
		await create_timer(0.8, true).timeout
		await _save_ui_preview("pause_" + locale)
		pause._finish_close()
	manager.return_to_main_menu()
	await sandbox.wait_transition()
	var menu := current_scene as MainMenu
	(menu.get_node("%NewGameButton") as Button).pressed.emit()
	var slots := menu.get_node("%SaveSlots") as SaveSlotPanel
	for locale: String in ["vi", "en"]:
		TranslationServer.set_locale(locale)
		slots.refresh(
			[
				manager.save_slots[0].read(),
				manager.save_slots[1].read(),
				manager.save_slots[2].read()
			]
		)
		await create_timer(1.0).timeout
		await _save_ui_preview("slots_" + locale)
	slots.get_card(0).select_button.pressed.emit()
	await _save_ui_preview("overwrite")
	(slots.get_node("%ConfirmButton") as Button).pressed.emit()
	var panel := menu.get_node("DifficultyPanel") as DifficultyPanel
	await sandbox.frames(2)
	await sandbox.press_action(&"ui_up")
	await sandbox.press_action(&"ui_accept")
	_check(panel._selected == &"relaxed", "keyboard chooses difficulty")
	panel._choose(&"adventure")
	for locale: String in ["vi", "en"]:
		TranslationServer.set_locale(locale)
		await create_timer(0.3).timeout
		await _save_ui_preview("selection_" + locale)
	panel.back_requested.emit()
	_check(slots.is_open(), "preview Back restores slot controls")


func _save_ui_preview(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := OS.get_environment("TEMP").path_join("foxy_difficulty_" + name + ".png")
	_check(image.save_png(path) == OK, "captured UI: " + name)


func _check_difficulty_back(index: int) -> void:
	var manager := sandbox.manager
	_check(manager.return_to_main_menu(), "open difficulty menu fixture")
	await sandbox.wait_transition()
	var menu := current_scene as MainMenu
	var file := manager.save_slots[index] as SaveGameFile
	var before := FileAccess.get_file_as_string(file.path)
	(menu.get_node("%NewGameButton") as Button).pressed.emit()
	var slots := menu.get_node("%SaveSlots") as SaveSlotPanel
	slots.get_card(index).select_button.pressed.emit()
	_check(not menu.get_node("DifficultyPanel").visible, "overwrite confirmation comes first")
	(slots.get_node("%ConfirmButton") as Button).pressed.emit()
	var panel := menu.get_node("DifficultyPanel") as DifficultyPanel
	_check(panel.visible and panel._selected == &"adventure", "difficulty defaults to Adventure")
	panel._choose(&"challenge")
	_check(manager.get_difficulty_id() == &"adventure", "preview does not change session")
	panel.back_requested.emit()
	_check(
		FileAccess.get_file_as_string(file.path) == before, "Back leaves save byte-for-byte intact"
	)
	_check(slots.is_open(), "Back returns to save slots")
	for locale: String in ["vi", "en"]:
		TranslationServer.set_locale(locale)
		slots.refresh(
			[
				manager.save_slots[0].read(),
				manager.save_slots[1].read(),
				manager.save_slots[2].read()
			]
		)
		var badge := slots.get_card(index).get_node("%Difficulty") as DifficultyBadge
		_check(
			badge.visible and badge._id == DifficultyCatalog.IDS[index],
			"slot badge uses saved mode"
		)
		_check(not badge.tooltip_text.contains("DIFFICULTY_"), "badge is translated: " + locale)


func _check_combat_multipliers(index: int, player: Player) -> void:
	var damage_multiplier: float = DAMAGE_MULTIPLIERS[index]
	var health_multiplier: float = HEALTH_MULTIPLIERS[index]
	player.blocked = false
	player.hp.set_current_hp(player.hp.get_max_hp())
	player._post_hit_invulnerability_remaining = 0.0
	_check(is_equal_approx(player.take_damage(1.0), damage_multiplier), "trap damage scales once")
	var poison := DamageContext.new()
	poison.tag = &"poison"
	poison.amount_hp = 0.25
	_check(
		is_equal_approx(player.receive_damage(poison), 0.25 * damage_multiplier),
		"poison damage scales once despite post-hit invulnerability"
	)
	player.hp.set_current_hp(player.hp.get_max_hp())
	player.falling_into_void = true
	var before := player.hp.get_current_hp()
	player.finish_void_fall(player.global_position, 1.0)
	_check(is_equal_approx(before - player.hp.get_current_hp(), 1.0), "void cost stays fixed")
	for scene: PackedScene in [CRAB, ELITE_CRAB]:
		var enemy := scene.instantiate() as EnemyBase
		var base_hp := enemy.data.max_hp
		enemy.position = Vector3(100.0, 0.0, 100.0)
		current_scene.add_child(enemy)
		enemy.set_physics_process(false)
		_check(
			is_equal_approx(enemy.hp.get_max_hp(), base_hp * health_multiplier),
			"spawn HP scales once"
		)
		_check(is_equal_approx(enemy.data.max_hp, base_hp), "shared EnemyData stays unchanged")
		await process_frame
		enemy.queue_free()
	var boss := BOSS.instantiate() as BossBase
	boss.activation_enabled = false
	boss.position = Vector3(120.0, 0.0, 120.0)
	current_scene.add_child(boss)
	boss.set_physics_process(false)
	_check(
		is_equal_approx(boss.hp.get_max_hp(), boss.boss_data.max_hp * health_multiplier),
		"boss HP scales once"
	)
	var phase := boss.boss_data.phases[1]
	boss.hp.take_damage(boss.hp.get_max_hp() * (1.0 - phase.hp_threshold) - 0.01)
	_check(boss.phase_index == 0, "boss stays in phase above scaled threshold")
	boss.hp.take_damage(0.02)
	_check(boss.phase_index == 1, "boss changes phase at scaled threshold")
	_check(boss.debug_trigger_phase(2), "debug phase uses scaled maximum")
	var bar := boss.get_node("BossHealthUI/Root/Bar") as ProgressBar
	_check(is_equal_approx(bar.max_value, boss.hp.get_max_hp()), "boss HUD uses actual maximum")
	await process_frame
	boss.queue_free()
	await process_frame


## Progress left in memory and in the merchant/note files by an earlier run.
func _dirty_previous_run() -> void:
	sandbox.manager.gold_wallet.add_gold(EARNED_GOLD)
	sandbox.manager.set_story_flag(&"stale_flag")
	sandbox.notes.set_unlocked(TEST_NOTE, true)
	sandbox.merchant.mark_met_silas()
	await sandbox.frames(1)


func _check_fresh_run(label: String) -> void:
	_check(
		sandbox.manager.gold_wallet.get_balance() == 0, label + ": shipwreck starts without gold"
	)
	_check(sandbox.manager.story_flags.is_empty(), label + ": no story flags")
	_check(not sandbox.manager.has_stone_table_key(TEST_TABLE_KEY), label + ": no placed key")
	_check(sandbox.manager.boss_encounters.is_empty(), label + ": no boss state")
	_check(sandbox.notes.get_save_data().unlocked.is_empty(), label + ": no notes")
	_check(not sandbox.merchant.has_met_silas(), label + ": merchant not met")
	var registry: CharmRegistry = sandbox.manager.player.charm_registry
	_check(not registry.is_owned(TEST_CHARM), label + ": no saved Charm")
	var weapons: WeaponController = sandbox.manager.player.weapon_controller
	_check(not weapons.is_weapon_owned(TEST_WEAPON), label + ": no saved weapon")
	_check(not weapons.is_blueprint_unlocked(TEST_BLUEPRINT), label + ": no saved blueprint")


func _make_progress() -> void:
	var manager := sandbox.manager
	var player: Player = manager.player
	var inventory := player.get_node("Inventory") as Inventory
	inventory.add_item(SaveContentCatalog.find_item(CORAL_ITEM), 5)
	inventory.remove_item(StringName(CRAB_CLAW_ITEM), 1)
	inventory.upgrade_potion_capacity(Potion.Kind.HEALTH, 2)
	manager.gold_wallet.add_gold(EARNED_GOLD)
	manager.set_story_flag(TEST_FLAG)
	_check(manager.set_stone_table_key(TEST_TABLE_KEY, true), "place the table key")
	_check(
		manager.inventory.count_item(TEST_TABLE_KEY) == 0,
		"table progress does not depend on a carried key"
	)
	manager.boss_encounters[TEST_BOSS] = {
		"defeated": true,
		"opened": true,
		"position": Vector3(1, 0, 2),
		"items":
		{
			0:
			{
				"item": SaveContentCatalog.find_item(CORAL_ITEM),
				"quantity": 2,
				"position": Vector3(3, 0, 1)
			}
		},
	}
	sandbox.notes.set_unlocked(TEST_NOTE, true)
	sandbox.merchant.mark_met_silas()
	var weapons := player.weapon_controller
	weapons.set_blueprint_unlocked(TEST_BLUEPRINT, true)
	weapons.grant_weapon(TEST_WEAPON)
	weapons.set_weapon_forge(&"dagger", SaveContentCatalog.find_forge(TEST_FORGE))
	player.charm_registry.set_owned(TEST_CHARM, true)
	_check(
		player.charm_socket_manager.equip_charm(TEST_CHARM, CharmConstants.SocketId.Q),
		"equip a Charm in the safe hub"
	)
	player.hp.take_damage(player.hp.get_max_hp() * DAMAGE_RATIO)
	player.stamina.try_consume(player.stamina.get_max_sp() * SPENT_SP_RATIO)


func _change_progress_after_save() -> void:
	var manager := sandbox.manager
	var player: Player = manager.player
	var inventory := player.get_node("Inventory") as Inventory
	inventory.add_item(SaveContentCatalog.find_item(CORAL_ITEM), 7)
	inventory.remove_item(StringName(CRAB_CLAW_ITEM), 1)
	manager.gold_wallet.try_spend(EARNED_GOLD)
	manager.set_story_flag(&"after_save_flag")
	manager.set_stone_table_key(TEST_TABLE_KEY, false)
	manager.boss_encounters.erase(TEST_BOSS)
	sandbox.notes.set_unlocked(&"barrel", true)
	sandbox.merchant.mark_bow_purchased()
	player.charm_socket_manager.unequip_charm(CharmConstants.SocketId.Q)
	player.charm_registry.set_owned(TEST_CHARM, false)
	player.weapon_controller.set_weapon_owned(TEST_WEAPON, false)
	player.hp.take_damage(player.hp.get_max_hp() * DAMAGE_RATIO)
	player.global_position += Vector3(4, 0, 4)
	await sandbox.frames(2)


func _continue_from_menu(expected: Dictionary, label: String) -> void:
	_check(sandbox.manager.return_to_main_menu(), label + ": back to the main menu")
	await sandbox.wait_transition()
	var menu := current_scene
	_check(not _continue_button(menu).disabled, label + ": Continue is enabled")
	_check(
		String(menu.get_node("%SaveStatus").text).begins_with(
			tr("MENU_SAVE_SUMMARY").get_slice("%d", 0) + "1"
		),
		label + ": menu names the save slot"
	)
	sandbox.continue_from_menu(menu)
	var load_error: Error = await sandbox.manager.saved_game_loaded
	await sandbox.frames(10)
	_check(load_error == OK, label + ": load succeeds")
	_check(current_scene.scene_file_path == HUB_SCENE, label + ": back in the saved room")
	_check(sandbox.manager.has_stone_table_key(TEST_TABLE_KEY), label + ": placed key restored")
	_check(
		current_scene.get_node("Landmarks/StoneTable/EmberRing").visible,
		label + ": placed ring restored in the hub"
	)
	var actual: Dictionary = sandbox.fingerprint()
	_check(
		actual == expected,
		label + ": progress restored: " + SANDBOX.describe_difference(expected, actual)
	)
	var rest_point := _hub_rest_point()
	var player: Player = sandbox.manager.player
	_check(
		player.global_position.distance_to(rest_point.get_spawn_position()) < SPAWN_TOLERANCE,
		label + ": spawned beside the saved campfire"
	)
	_check(not paused and sandbox.manager.state == sandbox.manager.State.PLAYING, label + ": play")


func _interact(rest_point: CampfireRestPoint) -> void:
	var player: Player = sandbox.manager.player
	player.global_position = rest_point.get_spawn_position()
	player.velocity = Vector3.ZERO
	await sandbox.frames(4)
	await sandbox.press_action(SANDBOX.ACTION_INTERACT)
	await sandbox.frames(2)


## Presses a rest choice and returns whether the screen faded to black while resting.
func _choose(rest_point: CampfireRestPoint, button: Button) -> bool:
	# Listen for the black overlay appearing instead of sampling is_fading(): under load one
	# long frame can run the whole fade before the test looks.
	var fade := (rest_point.get_node("RestMenu") as RestMenu).get_node("%Fade") as CanvasItem
	var shown: Array[bool] = [false]
	var on_shown := func() -> void: shown[0] = shown[0] or fade.visible
	fade.visibility_changed.connect(on_shown)
	button.pressed.emit()
	while rest_point.is_resting():
		await process_frame
	fade.visibility_changed.disconnect(on_shown)
	return shown[0]


func _hub_rest_point() -> CampfireRestPoint:
	var rest_points: Array[CampfireRestPoint] = sandbox.find_rest_points(current_scene)
	_check(rest_points.size() == 1, "the hub has one campfire rest point")
	return rest_points[0] if not rest_points.is_empty() else null


func _continue_button(menu: Node) -> Button:
	return menu.get_node("%ContinueButton") as Button


func _rest_button(rest_point: CampfireRestPoint) -> Button:
	return rest_point.get_node("RestMenu").get_node("%RestButton") as Button


func _rest_and_save_button(rest_point: CampfireRestPoint) -> Button:
	return rest_point.get_node("RestMenu").get_node("%RestAndSaveButton") as Button


func _quit_button(rest_point: CampfireRestPoint) -> Button:
	return rest_point.get_node("RestMenu").get_node("%QuitButton") as Button


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS ", label)
		return
	failures += 1
	push_warning("FAIL " + label)
	print("FAIL ", label)
