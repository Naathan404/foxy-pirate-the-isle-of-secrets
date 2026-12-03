class_name PlayerDebugHud
extends RefCounted
## Manages debug-only TestHUD controls (charm grant toggle and active scene label) for Player.

var _player: Player


func _init(player: Player) -> void:
	_player = player


func setup() -> void:
	_setup_charm_button()
	_setup_scene_label()


func cleanup() -> void:
	if not is_instance_valid(_player):
		return
	var tree := _player.get_tree()
	if tree != null and tree.scene_changed.is_connected(_update_scene_label):
		tree.scene_changed.disconnect(_update_scene_label)


func _setup_charm_button() -> void:
	if not is_instance_valid(_player):
		return
	var button := _player.debug_grant_charms_button
	if not is_instance_valid(button):
		return
	button.visible = OS.is_debug_build()
	var charms := _player.charm_socket_manager
	button.text = (
		"Clear All Charms"
		if is_instance_valid(charms) and charms.debug_all_charms_owned()
		else "Grant All Charms"
	)
	if OS.is_debug_build() and not button.pressed.is_connected(_on_grant_all_charms_pressed):
		button.pressed.connect(_on_grant_all_charms_pressed)


func _setup_scene_label() -> void:
	if not is_instance_valid(_player):
		return
	var label := _player.debug_scene_label
	if not is_instance_valid(label):
		return
	label.visible = OS.is_debug_build()
	if not OS.is_debug_build():
		return
	var tree := _player.get_tree()
	if tree != null and not tree.scene_changed.is_connected(_update_scene_label):
		tree.scene_changed.connect(_update_scene_label)
	# current_scene is assigned after the new room's _ready, so read it on the next idle step.
	_update_scene_label.call_deferred()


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
	var granted := _player.charm_socket_manager.debug_toggle_all_charms()
	var game_manager := _player.get_node_or_null("/root/GameManager")
	if game_manager != null and game_manager.has_method("set_debug_all_charms_granted"):
		game_manager.set_debug_all_charms_granted(granted)
	if is_instance_valid(_player.debug_grant_charms_button):
		_player.debug_grant_charms_button.text = (
			"Clear All Charms" if granted else "Grant All Charms"
		)
