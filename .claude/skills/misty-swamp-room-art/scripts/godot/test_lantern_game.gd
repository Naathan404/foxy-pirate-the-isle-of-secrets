## Plays the lantern game of Misty room 36 in the real scene: a short round with no hits must
## be lost (no chest); an enemy's hit on a lantern must not count; hitting every lantern must
## win the round, show the chest once and set the won flag; a second win adds no chest.
## Prints `LANTERN ...` and `LANTERN RESULT ok|fail`.
## GAME_SHOT=<png> [GAME_LOCALE=vi]: save the screen during the winning round.
##
## godot --path . --script <this> -- res://world/biomes/misty_swamp/map/room_36.tscn
extends SceneTree

const SETTLE_FRAMES := 60
const SHORT_ROUND_SECONDS := 2.0
const WAIT_LIMIT_SECONDS := 30.0
const SHOT_AFTER_HITS := 3

var _failures := 0


func _initialize() -> void:
	change_scene_to_file.call_deferred(OS.get_cmdline_user_args()[0])
	for _frame in SETTLE_FRAMES:
		await process_frame
	if not OS.get_environment("GAME_LOCALE").is_empty():
		TranslationServer.set_locale(OS.get_environment("GAME_LOCALE"))
	var game: Node3D = current_scene.find_children("*", "MistyShootingGallery", true, false)[0]
	var foxy := get_first_node_in_group(&"player") as Node3D
	foxy.global_position = game.global_position + Vector3(0.0, 0.0, 1.0)
	var area: Node = game.get_node("InteractionArea")
	# A short round with no hits: lost, no chest.
	var full_round: float = game.get("round_seconds")
	game.set("round_seconds", SHORT_ROUND_SECONDS)
	area.emit_signal("interaction_requested", foxy)
	var enemy_blow := _blow(foxy, CombatTeams.ENEMY)
	await process_frame
	var first: Array = game.call("lanterns_up")
	first[0].call("receive_damage", enemy_blow)
	var enemy_counted: bool = int(game.get("hits")) > 0
	await _wait_round(game)
	var lost: bool = not bool(game.get("playing")) and not _has_chest()
	print("LANTERN idle round lost %s, enemy hit counted %s" % [lost, enemy_counted])
	_expect(lost and not enemy_counted, "an idle round won or an enemy hit counted")
	# A full round, hitting every lantern that pops up.
	game.set("round_seconds", full_round)
	area.emit_signal("interaction_requested", foxy)
	var shot := OS.get_environment("GAME_SHOT")
	var waited := 0.0
	while bool(game.get("playing")) and waited < WAIT_LIMIT_SECONDS:
		for lantern: Node in game.call("lanterns_up"):
			lantern.call("receive_damage", _blow(foxy, CombatTeams.PLAYER))
		await create_timer(0.4).timeout
		waited += 0.4
		if not shot.is_empty() and int(game.get("hits")) >= SHOT_AFTER_HITS:
			root.get_texture().get_image().save_png(shot)
			shot = ""
	await process_frame
	await process_frame
	var manager := root.get_node("GameManager")
	var flagged: bool = manager.call("has_story_flag", game.get("won_flag"))
	print("LANTERN full round: hits %s, chest %s, flag %s" % [game.get("hits"), _has_chest(), flagged])
	_expect(_has_chest() and flagged, "winning did not give the chest and flag")
	# A second win: still one chest.
	area.emit_signal("interaction_requested", foxy)
	waited = 0.0
	while bool(game.get("playing")) and waited < WAIT_LIMIT_SECONDS:
		for lantern: Node in game.call("lanterns_up"):
			lantern.call("receive_damage", _blow(foxy, CombatTeams.PLAYER))
		await create_timer(0.4).timeout
		waited += 0.4
	await process_frame
	var chests := current_scene.find_children("GalleryChest*", "", true, false).size()
	print("LANTERN chests after a second win: %d" % chests)
	_expect(chests == 1, "a second win added a chest")
	print("LANTERN RESULT %s" % ("ok" if _failures == 0 else "fail (%d)" % _failures))
	quit()


func _wait_round(game: Node) -> void:
	var waited := 0.0
	while bool(game.get("playing")) and waited < WAIT_LIMIT_SECONDS:
		await physics_frame
		waited += root.get_physics_process_delta_time()


func _has_chest() -> bool:
	return current_scene.has_node(^"GalleryChest")


func _blow(source: Node3D, team: int) -> DamageContext:
	var damage := DamageContext.new()
	damage.source = source
	damage.source_team = team
	damage.amount_hp = 1.0
	damage.base_amount_hp = 1.0
	damage.origin = source.global_position
	return damage


func _expect(condition: bool, failure: String) -> void:
	if not condition:
		_failures += 1
		print("LANTERN FAIL %s" % failure)
