class_name EquipmentControl
extends Control
## Hiển thị ô Charm và cooldown thật từ runtime; không quản lý trang bị hay tài nguyên

const TEXT := preload("res://ui/localization/game_text.gd")
const PROC_FEEDBACK_SCENE = preload("res://gameplay/player/hud/charm_proc_feedback.tscn")
const INPUT_ICONS := preload("res://ui/shared/input_icons.gd")
const RECALL_KEY_HEIGHT_PIXELS := 28
const SOCKET_KEY_HEIGHT_PIXELS := 22
const RECALL_OUTLINE_SIZE := Vector2(64.0, 64.0)
## Khung recall bao quanh mặt đá của ô, rộng hơn icon một chút.
const RECALL_SIZE_PER_ICON := 1.25
const POTION_FEEDBACK_SCENE: PackedScene = preload("res://gameplay/player/hud/potion_feedback.tscn")
const POTION_FEEDBACK_POSITION := Vector2(196.0, 72.0)

@export_group("Potion Feedback")
@export_range(1.0, 1.5, 0.01) var potion_use_scale := 1.2
@export_range(0.01, 0.5, 0.01) var potion_use_in_duration := 0.08
@export_range(0.01, 0.5, 0.01) var potion_use_out_duration := 0.16

var _manager: CharmSocketManager
var _charm_registry: CharmRegistry
var _slots: Dictionary[int, TextureRect] = {}
var _icons: Dictionary[int, TextureRect] = {}
var _cooldowns: Dictionary[int, TextureProgressBar] = {}
var _cooldown_labels: Dictionary[int, Label] = {}
var _binding_hints: Dictionary[int, RichTextLabel] = {}
var _potion_tween: Tween
var _potion_rest_scale: Vector2
var _charm_runtimes: Dictionary[int, CharmRuntime] = {}
var _charm_feedback: Dictionary[int, CharmProcFeedback] = {}
var _recall_outline: PackedVector2Array
var _recall_perimeter := 0.0
var _potion_feedback: PotionHudFeedback

@onready var recall_border: Node2D = $RecallBorder
@onready var recall_hint: RichTextLabel = $RecallHint
@onready var q_socket: TextureRect = $Q_socket
@onready var e_socket: TextureRect = $E_socket
@onready var space_socket: TextureRect = $SPACE_socket
@onready var potion_socket: TextureRect = $Potion_socket
@onready var q_icon: TextureRect = $Q_socket/Q_icon
@onready var e_icon: TextureRect = $E_socket/E_icon
@onready var space_icon: TextureRect = $SPACE_socket/SPACE_icon
@onready var potion_icon: TextureRect = $Potion_socket/Potion_icon
@onready var potion_quantity: Label = $Potion_socket/Potion_count
@onready var secondary_potion_icon: TextureRect = $Second_Potion_socket/Potion_icon
@onready var secondary_potion_socket: TextureRect = $Second_Potion_socket
@onready var secondary_potion_quantity: Label = $Second_Potion_socket/Potion_count
@onready var _recall_rim: Line2D = $RecallBorder/Rim
@onready var _recall_glow: Line2D = $RecallBorder/Glow


func _ready() -> void:
	_binding_hints = {
		CharmConstants.SocketId.Q: $Q_socket/KeyIcon,
		CharmConstants.SocketId.E: $E_socket/KeyIcon,
		CharmConstants.SocketId.SPACE: $SPACE_socket/KeyIcon,
	}
	_recall_outline = _recall_rim.points
	for i in range(1, _recall_outline.size()):
		_recall_perimeter += _recall_outline[i - 1].distance_to(_recall_outline[i])
	_slots = {
		CharmConstants.SocketId.Q: q_socket,
		CharmConstants.SocketId.E: e_socket,
		CharmConstants.SocketId.SPACE: space_socket,
	}
	_icons = {
		CharmConstants.SocketId.Q: q_icon,
		CharmConstants.SocketId.E: e_icon,
		CharmConstants.SocketId.SPACE: space_icon,
	}
	for socket_id: int in _slots:
		# Giữ ảnh trong khung icon hiện tại, không để ảnh lớn làm giãn layout.
		_icons[socket_id].expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_icons[socket_id].stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var slot := _slots[socket_id]
		_cooldowns[socket_id] = slot.get_node("Cooldown") as TextureProgressBar
		_cooldown_labels[socket_id] = slot.get_node("CooldownLabel") as Label

		_cooldowns[socket_id].texture_progress = slot.texture
		var feedback := PROC_FEEDBACK_SCENE.instantiate() as CharmProcFeedback
		slot.add_child(feedback)
		# Mũi nhọn của art ô lệch về một phía nên tâm mặt đá (tâm icon) khác tâm ô.
		feedback.position = _icon_center(socket_id) - feedback.size * 0.5
		feedback.bind_icon(_icons[socket_id])
		_charm_feedback[socket_id] = feedback

	_potion_rest_scale = potion_icon.scale
	_potion_feedback = POTION_FEEDBACK_SCENE.instantiate() as PotionHudFeedback
	add_child(_potion_feedback)
	_potion_feedback.position = POTION_FEEDBACK_POSITION

	set_process(false)
	refresh()


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		refresh()


func _exit_tree() -> void:
	_disconnect_registry()
	for socket_id: int in _charm_feedback:
		_charm_feedback[socket_id].bind_runtime(null)


# HUD gọi sau khi các node của Player đã ready để có loadout và registry hợp lệ
func bind_manager(manager: CharmSocketManager) -> void:
	_disconnect_registry()
	_manager = manager
	_charm_registry = _manager.registry if is_instance_valid(_manager) else null
	if is_instance_valid(_charm_registry):
		_charm_registry.charm_equipped.connect(_on_charm_loadout_changed)
		_charm_registry.charm_unequipped.connect(_on_charm_loadout_changed)
	set_process(is_instance_valid(_manager))
	refresh()


func _disconnect_registry() -> void:
	if not is_instance_valid(_charm_registry):
		return
	_charm_registry.charm_equipped.disconnect(_on_charm_loadout_changed)
	_charm_registry.charm_unequipped.disconnect(_on_charm_loadout_changed)


func _on_charm_loadout_changed(_charm_id: StringName, _socket_id: int) -> void:
	refresh()


func refresh() -> void:
	var manager_valid := is_instance_valid(_manager)
	potion_socket.show()
	recall_hint.hide()
	recall_border.hide()
	for socket_id: int in _slots:
		var unlocked := manager_valid and _manager.is_socket_unlocked(socket_id)
		_slots[socket_id].visible = unlocked
		var runtime: CharmRuntime
		if unlocked and is_instance_valid(_manager.registry):
			runtime = _manager.registry.get_equipped(socket_id)
		var active := (
			runtime != null and runtime.definition != null and runtime.definition.is_active()
		)
		_binding_hints[socket_id].visible = active
		if active:
			var key := _binding_text(socket_id)
			var hint_text := (
				"[center]%s[/center]" % INPUT_ICONS.binding_hint(key, SOCKET_KEY_HEIGHT_PIXELS)
			)
			if _binding_hints[socket_id].text != hint_text:
				_binding_hints[socket_id].text = hint_text
		_bind_charm_feedback(socket_id, runtime)
		_update_icon(socket_id, runtime)
		_update_cooldown(socket_id, runtime)
	if not manager_valid:
		set_process(false)


func _bind_charm_feedback(socket_id: int, runtime: CharmRuntime) -> void:
	if _charm_runtimes.get(socket_id) == runtime:
		return
	_charm_runtimes[socket_id] = runtime
	_charm_feedback[socket_id].bind_runtime(runtime)


func _update_icon(socket_id: int, runtime: CharmRuntime) -> void:
	var sprite: Texture2D
	if runtime != null and runtime.definition != null:
		sprite = runtime.definition.sprite
	var icon := _icons[socket_id]
	if icon.texture != sprite:
		icon.texture = sprite
	icon.visible = sprite != null


func _update_cooldown(socket_id: int, runtime: CharmRuntime) -> void:
	var remaining := 0.0
	var duration := 0.0
	if runtime != null and runtime.definition != null:
		remaining = maxf(0.0, runtime.cooldown_remaining)
		duration = maxf(0.0, runtime.definition.cooldown_seconds)
	var cooling_down := remaining > 0.0 and duration > 0.0
	var overlay := _cooldowns[socket_id]
	var label := _cooldown_labels[socket_id]
	var anchor := runtime.effect as DeadMansAnchorEffect if runtime != null else null
	var recall_fraction := anchor.get_recast_fraction() if is_instance_valid(anchor) else 0.0
	if recall_fraction > 0.0:
		_show_recall_border(socket_id, recall_fraction)
		overlay.hide()
		recall_hint.text = (
			TEXT.text("GAME_TEXT_0032")
			% INPUT_ICONS.binding_hint(_binding_text(socket_id), RECALL_KEY_HEIGHT_PIXELS)
		)
		recall_hint.show()
		label.hide()
		return
	overlay.visible = cooling_down
	label.visible = cooling_down
	overlay.value = clampf(remaining / duration, 0.0, 1.0) if cooling_down else 0.0
	label.text = str(ceili(remaining)) if cooling_down else ""


func _show_recall_border(socket_id: int, remaining_fraction: float) -> void:
	var border_size := _icons[socket_id].size * RECALL_SIZE_PER_ICON
	recall_border.position = (
		_slots[socket_id].position + _icon_center(socket_id) - border_size * 0.5
	)
	recall_border.scale = border_size / RECALL_OUTLINE_SIZE
	# The authored outline starts at twelve o'clock and follows the socket clockwise.
	var spent := (1.0 - clampf(remaining_fraction, 0.0, 1.0)) * _recall_perimeter
	for i in range(1, _recall_outline.size()):
		var start := _recall_outline[i - 1]
		var end := _recall_outline[i]
		var length := start.distance_to(end)
		if spent >= length:
			spent -= length
			continue
		var points := _recall_outline.slice(i - 1)
		points[0] = start.lerp(end, spent / length)
		_recall_rim.points = points
		_recall_glow.points = points
		recall_border.show()
		return


## Tâm icon trong tọa độ của ô chứa nó.
func _icon_center(socket_id: int) -> Vector2:
	var icon := _icons[socket_id]
	return icon.position + icon.size * 0.5


func _binding_text(socket_id: int) -> String:
	var action := _manager.get_slot_action(socket_id)
	var bindings := InputMap.action_get_events(action)
	if bindings.is_empty():
		return String(action)
	var event := bindings[0] as InputEventKey
	if event == null:
		return bindings[0].as_text()
	var code := event.keycode
	if code == KEY_NONE:
		code = event.physical_keycode
		if DisplayServer.get_name() != "headless":
			code = DisplayServer.keyboard_get_keycode_from_physical(code)
	return OS.get_keycode_string(code).to_upper()


func set_potion_icon(potion: Potion) -> void:
	if _potion_tween != null and _potion_tween.is_valid():
		_potion_tween.kill()
	potion_icon.scale = _potion_rest_scale
	potion_icon.modulate = Color.WHITE
	potion_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	potion_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

	if potion == null:
		potion_icon.texture = null
		potion_icon.hide()
		potion_quantity.hide()
		return

	potion_icon.texture = potion.icon
	potion_icon.show()


func bind_potions(potions: PotionComponent) -> void:
	_potion_feedback.configure(potions, potion_socket, secondary_potion_socket)


func set_potion_quantity(amount: int) -> void:
	potion_quantity.text = str(amount)
	potion_quantity.add_theme_color_override(
		"font_color", Color.WHITE if amount > 0 else Color("f08076")
	)
	potion_quantity.visible = potion_icon.visible
	potion_icon.modulate = Color.WHITE if amount > 0 else Color.GRAY


func set_secondary_potion_icon(potion: Potion) -> void:
	secondary_potion_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	secondary_potion_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	secondary_potion_icon.texture = potion.icon if potion != null else null
	secondary_potion_icon.visible = potion != null
	secondary_potion_quantity.visible = potion != null


func set_secondary_potion_quantity(amount: int) -> void:
	secondary_potion_quantity.text = str(amount)
	secondary_potion_quantity.add_theme_color_override(
		"font_color", Color.WHITE if amount > 0 else Color("f08076")
	)
	secondary_potion_quantity.visible = secondary_potion_icon.visible
	secondary_potion_icon.modulate = Color.WHITE if amount > 0 else Color.GRAY


func show_pickup_refused(item: BaseItem, at_potion_limit: bool) -> void:
	_potion_feedback.show_pickup_refused(item, at_potion_limit)


func feedback_potion_used() -> void:
	if not is_instance_valid(potion_icon):
		return

	if _potion_tween != null and _potion_tween.is_valid():
		_potion_tween.kill()

	potion_icon.pivot_offset = potion_icon.size * 0.5
	potion_icon.scale = _potion_rest_scale

	_potion_tween = create_tween().set_ignore_time_scale(true)
	_potion_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	(
		_potion_tween
		. tween_property(
			potion_icon, "scale", _potion_rest_scale * potion_use_scale, potion_use_in_duration
		)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)

	(
		_potion_tween
		. tween_property(potion_icon, "scale", _potion_rest_scale, potion_use_out_duration)
		. set_trans(Tween.TRANS_SINE)
		. set_ease(Tween.EASE_OUT)
	)
