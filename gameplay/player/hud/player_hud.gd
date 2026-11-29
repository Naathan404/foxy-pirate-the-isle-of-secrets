extends CanvasLayer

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

var _displayed_ammo_id: StringName = &""
var _displayed_mist_seconds: int = -1
var _displayed_speed_seconds: int = -1
var _displayed_spore_seconds: int = -1
var _mist_vision_badge: PanelContainer
var _mist_vision_label: Label
var _speed_boost_badge: PanelContainer
var _speed_boost_label: Label
var _spore_debuff_badge: PanelContainer
var _spore_debuff_label: Label
var _mire_badge: PanelContainer
var _mire_label: Label
var _mire_pulse_tween: Tween
var _player: Player
var _poison_displayed: bool = false

@onready var health_arc: HudStatArc = $Stats/HealthArc
@onready var stamina_arc: HudStatArc = $Stats/StaminaArc
@onready var chaos_arc: HudStatArc = $Stats/ChaosArc
@onready var portrait: HudPortrait = $StatControl/Portrait
@onready var equipment: EquipmentControl = $EquipmentControl
@onready var weapon_icon: TextureRect = $ChaosControl/WeaponFrame/WeaponIcon
@onready var ammo_label: Label = $ChaosControl/AmmoLabel
@onready var chaos_indicator: ChaosIndicatorFeedback = $ChaosControl/TextureRect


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
	_create_status_badges()
	_update_status_badges()
	if (
		is_instance_valid(_player)
		and not _player.action_rejected.is_connected(_on_player_action_rejected)
	):
		_player.action_rejected.connect(_on_player_action_rejected)
	# Player khởi tạo chỉ số sau khi các node con ready, nên sync ở cuối frame.
	_sync_stats.call_deferred()
	equipment.bind_manager.call_deferred(charm_socket_manager)

	if is_instance_valid(potion_component):
		potion_component.equipped_potion_changed.connect(_on_equipped_potion_changed)
		potion_component.secondary_potion_changed.connect(_on_secondary_potion_changed)
		potion_component.potion_used.connect(equipment.feedback_potion_used)

		if is_instance_valid(potion_component.inventory):
			potion_component.inventory.changed.connect(_refresh_potion_quantity)

		_on_equipped_potion_changed(potion_component.equipped_potion)
		_on_secondary_potion_changed(potion_component.secondary_potion)
	else:
		equipment.set_potion_icon(null)
		equipment.set_potion_quantity(0)
		equipment.set_secondary_potion_icon(null)
		equipment.set_secondary_potion_quantity(0)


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
	_update_status_badges()


func _create_status_badges() -> void:
	var row := HBoxContainer.new()
	row.name = "StatusBadges"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.anchor_left = 0.41
	row.anchor_right = 0.41
	row.anchor_top = 0.0
	row.anchor_bottom = 0.0
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.offset_top = 8.0
	row.add_theme_constant_override(&"separation", 6)

	var mist := _make_status_badge(
		"MistVisionBadge", Color(0.55, 0.88, 0.82, 0.95), Color(0.84, 0.98, 0.94, 1.0)
	)
	_mist_vision_badge = mist["panel"] as PanelContainer
	_mist_vision_label = mist["label"] as Label
	row.add_child(_mist_vision_badge)

	var boost := _make_status_badge(
		"SpeedBoostBadge", Color(0.45, 0.92, 0.62, 0.95), Color(0.84, 1.0, 0.88, 1.0)
	)
	_speed_boost_badge = boost["panel"] as PanelContainer
	_speed_boost_label = boost["label"] as Label
	row.add_child(_speed_boost_badge)

	var spore := _make_status_badge(
		"SporeDebuffBadge", Color(0.86, 0.36, 0.94, 0.95), Color(0.98, 0.84, 1.0, 1.0)
	)
	_spore_debuff_badge = spore["panel"] as PanelContainer
	_spore_debuff_label = spore["label"] as Label
	row.add_child(_spore_debuff_badge)

	var mire := _make_status_badge(
		"MireBadge", Color(0.76, 0.56, 0.34, 0.95), Color(0.96, 0.88, 0.74, 1.0)
	)
	_mire_badge = mire["panel"] as PanelContainer
	_mire_label = mire["label"] as Label
	_mire_label.text = "Mired · -50% · No Dash"
	row.add_child(_mire_badge)
	add_child(row)


func _make_status_badge(node_name: String, border_color: Color, text_color: Color) -> Dictionary:
	var badge := PanelContainer.new()
	badge.name = node_name
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.visible = false
	badge.custom_minimum_size = Vector2(128.0, 28.0)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.095, 0.1, 0.88)
	style.border_color = border_color
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 3.0
	style.content_margin_bottom = 3.0
	badge.add_theme_stylebox_override(&"panel", style)

	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override(&"font_color", text_color)
	label.add_theme_font_size_override(&"font_size", 13)
	badge.add_child(label)
	return {"panel": badge, "label": label}


func _update_status_badges() -> void:
	var mist_active := is_instance_valid(_player) and _player.has_mist_vision()
	var mist_rem := _player.mist_vision_remaining if mist_active else 0.0
	_displayed_mist_seconds = _sync_status_badge(
		_mist_vision_badge,
		_mist_vision_label,
		mist_active,
		mist_rem,
		"Mist Sight · Clears Fog",
		_displayed_mist_seconds
	)
	var boost_active := is_instance_valid(_player) and _player.has_speed_boost()
	var boost_rem := _player.speed_boost_remaining if boost_active else 0.0
	_displayed_speed_seconds = _sync_status_badge(
		_speed_boost_badge,
		_speed_boost_label,
		boost_active,
		boost_rem,
		"Wind Surge · +Speed",
		_displayed_speed_seconds
	)
	var spore_active := (
		is_instance_valid(_player)
		and (_player.is_poisoned() or _player.is_dizzy() or _player.is_snared())
	)
	var spore_rem := (
		maxf(
			_player.poison_remaining,
			maxf(_player.dizzy_remaining, _player.snare_remaining),
		)
		if spore_active
		else 0.0
	)
	_displayed_spore_seconds = _sync_status_badge(
		_spore_debuff_badge,
		_spore_debuff_label,
		spore_active,
		spore_rem,
		"Spore Trap · Dizzy & Slow",
		_displayed_spore_seconds
	)
	var mired := is_instance_valid(_player) and _player.is_dash_blocked()
	if is_instance_valid(_mire_badge) and _mire_badge.visible != mired:
		_mire_badge.visible = mired


func _on_player_action_rejected(action: StringName) -> void:
	if action != &"dash" or not is_instance_valid(_player) or not _player.is_dash_blocked():
		return
	if not is_instance_valid(_mire_badge):
		return
	if _mire_pulse_tween != null and _mire_pulse_tween.is_valid():
		_mire_pulse_tween.kill()
	_mire_badge.pivot_offset = _mire_badge.size * 0.5
	_mire_badge.scale = Vector2(1.14, 1.14)
	_mire_pulse_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_mire_pulse_tween.tween_property(_mire_badge, "scale", Vector2.ONE, 0.16)


func _sync_status_badge(
	badge: PanelContainer,
	label: Label,
	active: bool,
	remaining_seconds: float,
	prefix: String,
	cached_seconds: int,
) -> int:
	if not is_instance_valid(badge) or not is_instance_valid(label):
		return -1
	if badge.visible != active:
		badge.visible = active
	if not active:
		return -1
	var secs := maxi(1, ceili(remaining_seconds))
	if secs != cached_seconds:
		label.text = "%s  %ds" % [prefix, secs]
	return secs


func _on_health_damaged(amount: float) -> void:
	if is_instance_valid(_player) and _player.is_suppressing_hit_reaction():
		return
	portrait.play_hit_feedback(amount)


func _on_hp_changed(current: float, maximum: float) -> void:
	health_arc.set_stat(current, maximum)
	portrait.set_health(current, maximum)
