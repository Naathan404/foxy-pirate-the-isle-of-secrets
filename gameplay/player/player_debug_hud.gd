class_name PlayerDebugHud
extends RefCounted
## Manages debug-only TestHUD grants and the active scene label for Player.

const DEVELOPMENT_TOOLS = preload("res://core/debug/development_tools.gd")

var _player: Player
var _weapon_button: Button


func _init(player: Player) -> void:
	_player = player


func setup() -> void:
	_setup_charm_button()
	_setup_weapon_button()
	_setup_scene_label()


func cleanup() -> void:
	if not is_instance_valid(_player):
		return
	var tree := _player.get_tree()
	if tree != null and tree.scene_changed.is_connected(_update_scene_label):
		tree.scene_changed.disconnect(_update_scene_label)


func captures_player_input() -> bool:
	return DEVELOPMENT_TOOLS.captures_player_input(_player)


func _setup_charm_button() -> void:
	if not is_instance_valid(_player):
		return
	var button := _player.debug_grant_charms_button
	if not is_instance_valid(button):
		return
	button.visible = DEVELOPMENT_TOOLS.available()
	var charms := _player.charm_socket_manager
	button.text = (
		"Clear All Charms"
		if is_instance_valid(charms) and charms.debug_all_charms_owned()
		else "Grant All Charms"
	)
	if (
		DEVELOPMENT_TOOLS.available()
		and not button.pressed.is_connected(_on_grant_all_charms_pressed)
	):
		button.pressed.connect(_on_grant_all_charms_pressed)
	DEVELOPMENT_TOOLS.mount(_player, "Player", button)


func _setup_scene_label() -> void:
	if not is_instance_valid(_player):
		return
	var label := _player.debug_scene_label
	if not is_instance_valid(label):
		return
	label.visible = DEVELOPMENT_TOOLS.available()
	if not DEVELOPMENT_TOOLS.available():
		return
	var tree := _player.get_tree()
	if tree != null and not tree.scene_changed.is_connected(_update_scene_label):
		tree.scene_changed.connect(_update_scene_label)
	# current_scene is assigned after the new room's _ready, so read it on the next idle step.
	DEVELOPMENT_TOOLS.mount(_player, "Player", label)
	_update_scene_label.call_deferred()


func _setup_weapon_button() -> void:
	_weapon_button = _player.get_node_or_null("TestHUD/DebugGrantAllWeapons") as Button
	if not is_instance_valid(_weapon_button):
		return
	_weapon_button.visible = DEVELOPMENT_TOOLS.available()
	if not DEVELOPMENT_TOOLS.available():
		return
	_weapon_button.pressed.connect(_on_grant_all_weapons_pressed)
	_player.weapon_controller.collection_changed.connect(_update_weapon_button)
	_update_weapon_button()
	DEVELOPMENT_TOOLS.mount(_player, "Player", _weapon_button)


func _update_weapon_button() -> void:
	_weapon_button.text = (
		"Clear Debug Weapons"
		if _player.weapon_controller.debug_all_weapons_granted()
		else "Grant All Weapons"
	)


func _on_grant_all_weapons_pressed() -> void:
	var weapons := _player.weapon_controller
	weapons.debug_set_all_weapons(not weapons.debug_all_weapons_granted())


func _update_scene_label() -> void:
	if not is_instance_valid(_player):
		return
	var label := _player.debug_scene_label
	if not is_instance_valid(label):
		return
	var tree := _player.get_tree()
	var scene := tree.current_scene if tree != null else null
	if scene == null:
		scene = _player.owner
	var scene_name := "-"
	if scene != null:
		scene_name = (
			scene.scene_file_path.get_file().get_basename()
			if not scene.scene_file_path.is_empty()
			else String(scene.name)
		)
	label.text = "Debug Scene: %s" % scene_name


func _on_grant_all_charms_pressed() -> void:
	if not is_instance_valid(_player) or not is_instance_valid(_player.charm_socket_manager):
		return
	var game_manager := _player.get_node_or_null("/root/GameManager")
	if game_manager != null and game_manager.has_method("set_debug_all_charms_granted"):
		# Set before the grant: Pico's Charm talks check it as each Charm arrives.
		game_manager.set_debug_all_charms_granted(
			not _player.charm_socket_manager.debug_all_charms_owned()
		)
	var granted := _player.charm_socket_manager.debug_toggle_all_charms()
	if is_instance_valid(_player.debug_grant_charms_button):
		_player.debug_grant_charms_button.text = (
			"Clear All Charms" if granted else "Grant All Charms"
		)
