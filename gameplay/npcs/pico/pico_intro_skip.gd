extends Node
## Completes only the shore/Cove prologue. Later lessons keep their own rewards and flags.

signal failed

const PLAYER_STATE := preload("res://core/autoload/player_scene_state.gd")
const DAGGER: WeaponData = preload("res://data/weapon/weapon_dagger.tres")
const POTION: Potion = preload("res://data/items/consumables/healing_potion.tres")
const DESTINATION := "res://world/biomes/hub/map/castaway_cove.tscn"
const ARRIVAL := &"wreck_path"
const COMPLETED := &"pico_cove_completed"
const FLAGS: Array[StringName] = [
	&"pico_intro_completed",
	&"pico_cove_rested",
	&"pico_cove_gate_shown",
	&"pico_grove_taught",
	COMPLETED,
	&"built.water_pillar",
	&"built.hub_waystone",
]

var _manager: Node
var _player: Player
var _source_scene: Node
var _player_state: RefCounted
var _story_flags: Dictionary[StringName, bool]


func request(player: Player, manager: Node) -> bool:
	var inventory: Inventory = manager.inventory
	if manager.has_story_flag(COMPLETED):
		return false
	if inventory.count_item(POTION.item_id) == 0 and inventory.get_available_space(POTION) < 1:
		return false
	_manager = manager
	_player = player
	_source_scene = manager.get_tree().current_scene
	_player_state = PLAYER_STATE.new()
	_player_state.capture(player)
	_story_flags = manager.story_flags.duplicate()
	if not manager.change_scene(DESTINATION, ARRIVAL):
		return false
	manager.scene_transition_finished.connect(_finish, CONNECT_ONE_SHOT)
	# Ordinary travel captures progress after fade-out, before replacing the old Player.
	var weapons := player.weapon_controller
	if not weapons.is_weapon_owned(DAGGER.weapon_id):
		weapons.grant_unforged_weapon(DAGGER.weapon_id)
	if weapons.equipped == null:
		for weapon: WeaponInstance in weapons.get_owned_weapons():
			if weapon.definition.weapon_id == DAGGER.weapon_id:
				weapons.equip(weapon)
				break
	if inventory.count_item(POTION.item_id) == 0:
		inventory.add_item(POTION, 1)
	if player.potion.equipped_potion == null:
		player.potion.equip_potion(POTION)
	player.hp.set_current_hp(player.hp.get_max_hp())
	player.stamina.set_current_sp(player.stamina.get_max_sp())
	player.clear_gameplay_input()
	for flag: StringName in FLAGS:
		# Stage flags for the destination's _ready without starting a tour in the source.
		manager.story_flags[flag] = true
	return true


func _finish() -> void:
	if is_instance_valid(_source_scene) and _manager.get_tree().current_scene == _source_scene:
		_manager.story_flags = _story_flags
		_player_state.restore(_player)
		failed.emit()
		queue_free()
		return
	# A real campfire supplies its stable checkpoint path; no guessed NodePath or disk write.
	var room: Node = _manager.get_tree().current_scene
	for node: Node in room.find_children("*", "", true, false):
		if node is CampfireRestPoint:
			_manager.room_states.rest_location = node.get_location()
			for flag: StringName in FLAGS:
				if not _story_flags.has(flag):
					_manager.story_flag_set.emit(flag)
			queue_free()
			return
	push_error("Pico intro skip: destination has no campfire checkpoint.")
	queue_free()
