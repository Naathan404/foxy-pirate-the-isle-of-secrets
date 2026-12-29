extends CanvasLayer

const TOGGLE_HUD_KEY := KEY_F1
const HIDDEN_HUD_GROUP := &"player_hud_hidden"
## Parts of the desktop weapon gauge that the touch skill button replaces.
const TOUCH_HIDDEN_GAUGE: Array[NodePath] = [
	^"ChaosControl/ChaosFrame",
	^"ChaosControl/ChaosCapacity",
	^"ChaosControl/ChaosFill",
	^"ChaosControl/ChaosWhiteFill",
	^"ChaosControl/WeaponFrame",
	^"ChaosControl/TextureRect",
	^"ChaosControl/AmmoLabel",
	^"ChaosControl/ReadyPrompt",
]
## Desktop sockets that the touch buttons replace; potion messages stay on screen.
const TOUCH_HIDDEN_SOCKETS: Array[NodePath] = [
	^"EquipmentControl/Q_socket",
	^"EquipmentControl/E_socket",
	^"EquipmentControl/SPACE_socket",
	^"EquipmentControl/Potion_socket",
	^"EquipmentControl/Second_Potion_socket",
	^"EquipmentControl/RecallBorder",
	^"EquipmentControl/RecallHint",
]
## Where shells and storm points sit, measured back from the bottom right safe corner.
const TOUCH_AMMO_CORNER := Vector2(414.0, 120.0)
## Potion messages sit above the bottom edge, centred between the two thumbs.
const TOUCH_MESSAGE_OFFSET := Vector2(-194.0, -150.0)
## Journal toasts, stacked ones included, step left of the Interact button.
const TOUCH_TOAST_SHIFT_PIXELS := -130.0
## Gold and potion buffs step right, beside the menu buttons.
const TOUCH_LEFT_SHIFT_PIXELS := 70.0

@export_group("Stat Components")
@export var health: HealthComponent
@export var stamina: StaminaComponent
@export var chaos: ChaosComponent
@export var charm_socket_manager: CharmSocketManager
@export var potion_component: PotionComponent
@export var weapon_controller: WeaponController
@export var ammo: AmmoComponent

## Fill máu là ảnh tối nên cần tint tăng sáng để thấy rõ trạng thái trúng độc.
@export var poison_arc_tint := Color(0.3, 3.5, 0.8)

var _desktop_offsets: Dictionary[Control, Vector4] = {}
var _desktop_gauge: Array[Control] = []
var _buff_status: PotionBuffStatus
var _displayed_ammo_id: StringName = &""
var _player: Player
var _poison_displayed: bool = false
var _hidden_layers: Dictionary[CanvasLayer, bool] = {}

@onready var health_arc: HudStatArc = $Stats/HealthArc
@onready var stamina_arc: HudStatArc = $Stats/StaminaArc
@onready var chaos_arc: HudStatArc = $Stats/ChaosArc
@onready var portrait: HudPortrait = $StatControl/Portrait
@onready var equipment: EquipmentControl = $EquipmentControl
@onready var weapon_icon: TextureRect = $ChaosControl/WeaponFrame/WeaponIcon
@onready var ammo_label: Label = $ChaosControl/AmmoLabel
@onready var chaos_indicator: ChaosIndicatorFeedback = $ChaosControl/TextureRect
@onready var chaos_ready_prompt: ChaosReadyPrompt = $ChaosControl/ReadyPrompt
@onready var chaos_ready_aura: ChaosReadyAura = $ChaosReadyLayer/ChaosReadyAura
@onready var magazine_display: MagazineDisplay = $ChaosControl/MagazineDisplay
@onready var storm_points_display: StormPointsDisplay = $ChaosControl/StormPointsDisplay
@onready var _chaos_control: Control = $ChaosControl


func _ready() -> void:
	_player = get_parent() as Player
	if is_instance_valid(ammo):
		if is_instance_valid(ammo.inventory):
			# Inventory changes cover every ammo ID, including items not in ammo_items yet.
			ammo.inventory.changed.connect(_refresh_ammo)
		else:
			ammo.ammo_changed.connect(_on_ammo_changed)
	_refresh_ammo.call_deferred()
	if is_instance_valid(weapon_controller):
		weapon_controller.weapon_changed.connect(_on_weapon_changed)
		_sync_weapon.call_deferred()
	if is_instance_valid(health):
		health.hp_changed.connect(_on_hp_changed)
		health.damaged.connect(_on_health_damaged)
		health.died.connect(portrait.show_death)
	if is_instance_valid(stamina):
		stamina.stamina_changed.connect(stamina_arc.set_stat)
	if is_instance_valid(chaos):
		chaos.chaos_changed.connect(chaos_arc.set_stat)
	chaos_indicator.bind_components(chaos, weapon_controller, _player)
	chaos_ready_aura.bind_components(chaos, chaos_ready_prompt, _player)
	chaos_ready_prompt.bind_components(chaos, weapon_controller, _player)
	var shortage_callout := StaminaShortageCallout.new()
	chaos_ready_aura.get_parent().add_child(shortage_callout)
	shortage_callout.bind_components(stamina, _player)
	magazine_display.setup(weapon_controller, ammo, _player)
	storm_points_display.setup(weapon_controller)
	# Player khởi tạo chỉ số sau khi các node con ready, nên sync ở cuối frame.
	_sync_stats.call_deferred()
	equipment.bind_manager.call_deferred(charm_socket_manager)

	if is_instance_valid(potion_component):
		_buff_status = PotionBuffStatus.new()
		_buff_status.buffs = potion_component.buffs
		_buff_status.theme = preload("res://gameplay/inventory/menu/inventory_menu_theme.tres")
		add_child(_buff_status)
		equipment.bind_potions(potion_component)
		potion_component.equipped_potion_changed.connect(_on_equipped_potion_changed)
		potion_component.secondary_potion_changed.connect(_on_secondary_potion_changed)
		potion_component.potion_used.connect(equipment.feedback_potion_used)

		if is_instance_valid(potion_component.inventory):
			potion_component.inventory.changed.connect(_refresh_potion_quantity)
			potion_component.inventory.pickup_refused.connect(equipment.show_pickup_refused)

		_on_equipped_potion_changed(potion_component.equipped_potion)
		_on_secondary_potion_changed(potion_component.secondary_potion)
	else:
		equipment.set_potion_icon(null)
		equipment.set_potion_quantity(0)
		equipment.set_secondary_potion_icon(null)
		equipment.set_secondary_potion_quantity(0)


## Hides what the touch overlay draws itself and moves the rest clear of both thumbs.
func apply_touch_layout(safe_bounds: Rect2, skill_button: Control) -> void:
	_remember_desktop_layout()
	var gold := $GoldDisplay as Control
	gold.offset_left = _desktop_offsets[gold].x + TOUCH_LEFT_SHIFT_PIXELS
	gold.offset_right = _desktop_offsets[gold].z + TOUCH_LEFT_SHIFT_PIXELS
	if _buff_status != null:
		_buff_status.position.x = PotionBuffStatus.ORIGIN_PIXELS.x + TOUCH_LEFT_SHIFT_PIXELS
	for path: NodePath in TOUCH_HIDDEN_GAUGE + TOUCH_HIDDEN_SOCKETS:
		# Culled rather than hidden, so their scripts keep their own visibility rules.
		(get_node(path) as CanvasItem).visibility_layer = 0
	($JournalToastLayer as CanvasLayer).offset.x = TOUCH_TOAST_SHIFT_PIXELS
	_chaos_control.global_position = (safe_bounds.end - TOUCH_AMMO_CORNER) / scale
	var message_anchor := Vector2(safe_bounds.get_center().x, safe_bounds.end.y)
	var message_origin := equipment.POTION_FEEDBACK_POSITION * scale
	equipment.global_position = (message_anchor + TOUCH_MESSAGE_OFFSET - message_origin) / scale
	chaos_ready_aura.gauge_fill = skill_button
	chaos_ready_aura.gauge_frame = null
	chaos_ready_aura.gauge_icon = null


func apply_desktop_layout() -> void:
	# The overlay stops running on the PC controls, so it cannot end a dialogue focus itself.
	set_dialogue_focus(false)
	if _desktop_offsets.is_empty():
		return
	($JournalToastLayer as CanvasLayer).offset.x = 0.0
	if _buff_status != null:
		_buff_status.position = PotionBuffStatus.ORIGIN_PIXELS
	for path: NodePath in TOUCH_HIDDEN_GAUGE + TOUCH_HIDDEN_SOCKETS:
		(get_node(path) as CanvasItem).visibility_layer = 1
	for control: Control in _desktop_offsets:
		var offsets := _desktop_offsets[control]
		control.offset_left = offsets.x
		control.offset_top = offsets.y
		control.offset_right = offsets.z
		control.offset_bottom = offsets.w
	chaos_ready_aura.gauge_fill = _desktop_gauge[0]
	chaos_ready_aura.gauge_frame = _desktop_gauge[1]
	chaos_ready_aura.gauge_icon = _desktop_gauge[2]


## Taken once, before the first touch layout moves anything.
func _remember_desktop_layout() -> void:
	if not _desktop_offsets.is_empty():
		return
	for control: Control in [_chaos_control, equipment, $GoldDisplay]:
		_desktop_offsets[control] = Vector4(
			control.offset_left, control.offset_top, control.offset_right, control.offset_bottom
		)
	_desktop_gauge = [
		chaos_ready_aura.gauge_fill,
		chaos_ready_aura.gauge_frame,
		chaos_ready_aura.gauge_icon,
	]


## During touch dialogue only the health and stamina ring stays.
func set_dialogue_focus(active: bool) -> void:
	var items: Array[Node] = [$GoldDisplay, _chaos_control, equipment]
	if _buff_status != null:
		items.append(_buff_status)
	items.append_array($ChaosReadyLayer.get_children())
	items.append_array($JournalToastLayer.get_children())
	for item: Node in items:
		# Culled rather than hidden, so their scripts keep their own visibility rules.
		(item as CanvasItem).visibility_layer = 0 if active else 1


## F1 hides the presentation only; HUD signals and gameplay keep updating underneath.
func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	if not event.pressed or event.echo or event.keycode != TOGGLE_HUD_KEY:
		return
	if _hidden_layers.is_empty():
		add_to_group(HIDDEN_HUD_GROUP)
		var layers: Array[CanvasLayer] = [self]
		for node: Node in find_children("*", "CanvasLayer", true, false):
			layers.append(node as CanvasLayer)
		# Nested CanvasLayers do not inherit their parent's canvas visibility.
		for layer: CanvasLayer in layers:
			_hidden_layers[layer] = layer.visible
			layer.hide()
	else:
		for layer: CanvasLayer in _hidden_layers:
			if is_instance_valid(layer):
				layer.visible = _hidden_layers[layer]
		_hidden_layers.clear()
		remove_from_group(HIDDEN_HUD_GROUP)
	get_viewport().set_input_as_handled()


func _sync_weapon() -> void:
	_on_weapon_changed(weapon_controller.equipped)


func _on_weapon_changed(weapon: WeaponInstance) -> void:
	var skill: AttackData
	_displayed_ammo_id = &""
	if weapon != null and weapon.definition != null:
		skill = weapon.definition.secondary_attack
		# Primary ammo takes precedence; secondary supports weapons with skill-only ammo.
		for attack: AttackData in [weapon.definition.normal_attack, skill]:
			if attack != null and not attack.ammo_id.is_empty():
				_displayed_ammo_id = attack.ammo_id
				break
	weapon_icon.texture = skill.skill_icon if skill != null else null
	weapon_icon.visible = weapon_icon.texture != null
	_refresh_ammo()


func _on_ammo_changed(item_id: StringName, _amount: int) -> void:
	if item_id == _displayed_ammo_id:
		_refresh_ammo()


func _refresh_ammo() -> void:
	ammo_label.visible = is_instance_valid(ammo) and not _displayed_ammo_id.is_empty()
	ammo_label.text = str(ammo.get_amount(_displayed_ammo_id)) if ammo_label.visible else ""


func _on_equipped_potion_changed(potion: Potion) -> void:
	equipment.set_potion_icon(potion)
	_refresh_potion_quantity()


func _refresh_potion_quantity() -> void:
	var amount: int = 0
	var secondary_amount: int = 0
	if is_instance_valid(potion_component):
		amount = potion_component.get_equipped_quantity()
		secondary_amount = potion_component.get_secondary_quantity()

	equipment.set_potion_quantity(amount)
	equipment.set_secondary_potion_quantity(secondary_amount)


func _on_secondary_potion_changed(potion: Potion) -> void:
	equipment.set_secondary_potion_icon(potion)
	_refresh_potion_quantity()


func _sync_stats() -> void:
	if is_instance_valid(health):
		_on_hp_changed(health.get_current_hp(), health.get_max_hp())
	else:
		health_arc.sync_preview()
	if is_instance_valid(stamina):
		stamina_arc.set_stat(stamina.get_current_sp(), stamina.get_max_sp())
	else:
		stamina_arc.sync_preview()
	if is_instance_valid(chaos):
		chaos_arc.set_stat(chaos.current, chaos.maximum)
	else:
		chaos_arc.sync_preview()
		chaos_indicator.set_stat(chaos_arc.fill.value, chaos_arc.fill.max_value)


func _process(_delta: float) -> void:
	var poisoned := is_instance_valid(_player) and _player.is_poisoned()
	if poisoned != _poison_displayed:
		_poison_displayed = poisoned
		portrait.set_poisoned(poisoned)
		if is_instance_valid(health_arc.fill):
			health_arc.fill.modulate = poison_arc_tint if poisoned else Color.WHITE


func _on_health_damaged(amount: float) -> void:
	if is_instance_valid(_player) and _player.is_suppressing_hit_reaction():
		return
	portrait.play_hit_feedback(amount)


func _on_hp_changed(current: float, maximum: float) -> void:
	health_arc.set_stat(current, maximum)
	portrait.set_health(current, maximum)
