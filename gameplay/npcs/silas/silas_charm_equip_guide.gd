extends Node
## After Silas's gift, Foxy has to open the Inventory and socket the Charm herself. The tracker
## lists the steps, the highlight points at the next control inside the Inventory, and the room's
## exits stay shut until the Charm sits in a socket. The room is not a safe location, so the guide
## vouches for one only while the lesson runs.

const TUTORIAL_UI := preload("res://gameplay/npcs/pico/pico_tutorial_ui.gd")
const HIGHLIGHT := preload("res://gameplay/npcs/silas/silas_charm_equip_highlight.gd")
const OBJECTIVE_TITLE := "EQUIP YOUR CHARM"
const OBJECTIVE_TEXT := "CHARM_EQUIP_STEPS"
const DONE_TITLE := "CHARM EQUIPPED"
const DONE_TEXT := "Fight, and watch its icon flash when the effect triggers."
const DONE_SECONDS := 4.0

var _player: Player
var _room: BaseRoom
var _charm: CharmData
var _ui: CanvasLayer


## Starts the lesson unless the Charm is already socketed.
func begin(actor: Player, source_room: BaseRoom, gift: CharmData) -> void:
	_player = actor
	_room = source_room
	_charm = gift
	if _is_equipped():
		queue_free()
		return
	add_to_group(JournalUnlockToast.HOLD_GROUP)
	var sockets := _player.charm_socket_manager
	sockets.enter_safe_location(self)
	sockets.loadout_changed.connect(_on_loadout_changed)
	_room.set_exits_locked(true)
	_ui = TUTORIAL_UI.new()
	_ui.starts_with_closed_eyes = false
	_ui.watched_node = _player
	add_child(_ui)
	_ui.set_objective(OBJECTIVE_TITLE, OBJECTIVE_TEXT)
	var highlight := HIGHLIGHT.new()
	add_child(highlight)
	highlight.watch(_player.inventory_ui, sockets, _charm.charm_id)


func _exit_tree() -> void:
	if is_instance_valid(_room):
		_room.set_exits_locked(false)
	if is_instance_valid(_player) and is_instance_valid(_player.charm_socket_manager):
		_player.charm_socket_manager.exit_safe_location(self)


func _on_loadout_changed(_socket_id: int, charm_id: StringName) -> void:
	if charm_id != _charm.charm_id:
		return
	_player.charm_socket_manager.loadout_changed.disconnect(_on_loadout_changed)
	_room.set_exits_locked(false)
	_ui.set_objective(DONE_TITLE, DONE_TEXT)
	await get_tree().create_timer(DONE_SECONDS, false).timeout
	queue_free()


func _is_equipped() -> bool:
	for socket_id: int in CharmConstants.SOCKET_UNLOCK_ORDER:
		if _player.charm_socket_manager.get_equipped_charm(socket_id) == _charm.charm_id:
			return true
	return false
