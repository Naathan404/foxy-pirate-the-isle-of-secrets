class_name EmoteWheel
extends RadialWheel
## Hold the emote key to open the wheel, point at an emote and let go to play it.

const TEXT := preload("res://ui/localization/game_text.gd")
const INPUT_ICONS := preload("res://ui/shared/input_icons.gd")
const SLOT_SCENE: PackedScene = preload("res://gameplay/player/performance/emote_wheel_slot.tscn")
const HINT_ICON_HEIGHT_PIXELS := 30
const CANCEL_KEY_LABEL := "Escape"

@export var emotes: Array[FoxyEmote] = []
@export var emote_action: StringName = &"emote"

var player: Player
var performance: PlayerPerformance
var _opened := false

@onready var _game_manager := get_node("/root/GameManager")


func _ready() -> void:
	super()
	set_process(false)
	player = owner.get_parent() as Player
	performance = player.performance
	performance.emote_choice_cancelled.connect(close)
	for emote in emotes:
		var slot := SLOT_SCENE.instantiate() as Control
		add_child(slot)
		(slot.get_node("Icon") as TextureRect).texture = emote.icon
		_slots.append(slot)
	_layout_slots()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(emote_action) and not event.is_echo():
		if not _opened and _can_open():
			_open()
			get_viewport().set_input_as_handled()
	elif not _opened:
		return
	elif event.is_action_released(emote_action):
		_update_hover()
		var picked := _hovered
		close()
		if picked != NOTHING_HOVERED:
			performance.play_emote(emotes[picked])
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not _can_open():
		close()
		return
	_update_hover()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		close()


func _exit_tree() -> void:
	close()


func close() -> void:
	if not _opened:
		return
	_opened = false
	set_process(false)
	if is_instance_valid(performance):
		performance.choosing_emote = false
	if not is_queued_for_deletion() and not get_tree().paused:
		_audio.play_menu_cue(_audio.MenuCue.WHEEL_CLOSE)
	_hide_wheel()


func _open() -> void:
	player.clear_gameplay_input()
	_opened = true
	performance.choosing_emote = true
	_refresh_hint()
	_show_wheel()
	set_process(true)


func _can_open() -> bool:
	return (
		is_instance_valid(player)
		and not player.potion_selection_active
		and not performance.spawning
		and not get_tree().paused
		and _game_manager.state == _game_manager.State.PLAYING
		and (not is_instance_valid(player.inventory_ui) or not player.inventory_ui.is_open())
		and performance.can_emote()
	)


func _refresh_slots() -> void:
	for index in _slots.size():
		(_slots[index].get_node("Selection") as TextureRect).visible = index == _hovered
	var name_key := "EMOTE_CHOOSE"
	if _hovered != NOTHING_HOVERED:
		name_key = emotes[_hovered].name_key
	_center_name.text = TEXT.text(name_key)
	_center_content.reset_size.call_deferred()
	queue_redraw()


func _refresh_hint() -> void:
	var emote_key := INPUT_ICONS.binding_hint(
		InventoryMenuFormat.action_key(emote_action), HINT_ICON_HEIGHT_PIXELS
	)
	var cancel_key := INPUT_ICONS.binding_hint(CANCEL_KEY_LABEL, HINT_ICON_HEIGHT_PIXELS)
	_hint.text = TEXT.text("EMOTE_HINT") % [emote_key, cancel_key]
