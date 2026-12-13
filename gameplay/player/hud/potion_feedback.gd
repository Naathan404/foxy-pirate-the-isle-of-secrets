class_name PotionHudFeedback
extends PanelContainer
## Reports committed potion actions and refused pickups; it never changes equipment, stock or
## restored stats.

const TEXT := preload("res://ui/localization/game_text.gd")
const INVENTORY_ACTION := &"inventory"
const READY_COLOR := Color(0.72, 0.86, 0.65)
const SELECT_COLOR := Color(0.98, 0.93, 0.86)
const ERROR_COLOR := Color(0.85, 0.27, 0.29)
const HOLD_SECONDS := 1.8
const FADE_SECONDS := 0.22
const REPEAT_GUARD_MILLISECONDS := 350
const SOCKET_PULSE_SECONDS := 0.12
const SOCKET_RETURN_SECONDS := 0.2
const SOCKET_SELECTED_SCALE := 1.12
const MILLISECONDS_PER_SECOND := 1000.0

var _potions: PotionComponent
var _main: TextureRect
var _backup: TextureRect
var _main_tint: Color
var _backup_tint: Color
var _shown_at: int = 0
var _socket_tweens: Dictionary[Control, Tween] = {}
var _last_kind: int = -1
var _last_potion: Potion
var _last_at: int = 0

@onready var _icon: TextureRect = $Content/Icon
@onready var _title: Label = $Content/Copy/Title
@onready var _detail: Label = $Content/Copy/Detail


func _ready() -> void:
	hide()
	set_process(false)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Hidden wrapped labels initially measure without their allocated text width.
	# Shrink again when container sorting replaces that temporary tall minimum.
	minimum_size_changed.connect(reset_size.call_deferred)


func _process(_delta: float) -> void:
	# Use wall time so combat hitstop and changing slow-motion sources cannot prolong a toast.
	var elapsed := (Time.get_ticks_msec() - _shown_at) / MILLISECONDS_PER_SECOND
	modulate.a = 1.0 - clampf((elapsed - HOLD_SECONDS) / FADE_SECONDS, 0.0, 1.0)
	if elapsed >= HOLD_SECONDS + FADE_SECONDS:
		hide()
		set_process(false)


func configure(potions: PotionComponent, main: TextureRect, backup: TextureRect) -> void:
	if is_instance_valid(_potions):
		_potions.feedback_requested.disconnect(_on_feedback)
	_potions = potions
	_main = main
	_backup = backup
	_main_tint = main.self_modulate
	_backup_tint = backup.self_modulate
	if is_instance_valid(_potions):
		_potions.feedback_requested.connect(_on_feedback)


func _on_feedback(kind: PotionComponent.Feedback, potion: Potion, restored: Vector2) -> void:
	var now := Time.get_ticks_msec()
	var rejected := (
		kind
		in [
			PotionComponent.Feedback.EMPTY,
			PotionComponent.Feedback.NO_SELECTION,
			PotionComponent.Feedback.FULL,
			PotionComponent.Feedback.UNAVAILABLE,
		]
	)
	if (
		rejected
		and kind == _last_kind
		and potion == _last_potion
		and now - _last_at < REPEAT_GUARD_MILLISECONDS
	):
		return
	_last_kind = kind
	_last_potion = potion
	_last_at = now
	var amount := _potions.inventory.count_item(potion.item_id) if potion != null else 0
	var name_text := (
		TEXT.text(potion.display_name) if potion != null else TEXT.text("GAME_TEXT_0329")
	)
	var choose_hint := TEXT.text("GAME_TEXT_0430") % _action_key(&"swap_potion")
	var color := SELECT_COLOR
	_title.text = TEXT.text("GAME_TEXT_0481")
	_detail.text = TEXT.text("GAME_TEXT_0048") % [name_text, amount]
	match kind:
		PotionComponent.Feedback.BACKUP_SELECTED:
			_title.text = TEXT.text("GAME_TEXT_0146")
		PotionComponent.Feedback.SWAPPED:
			_title.text = TEXT.text("GAME_TEXT_0617")
			if potion == null:
				_detail.text = TEXT.text("GAME_TEXT_0482") % choose_hint
			elif amount == 0:
				_detail.text = (TEXT.text("GAME_TEXT_0040") % [name_text, choose_hint])
		PotionComponent.Feedback.USED:
			color = READY_COLOR if amount > 0 else SELECT_COLOR
			_title.text = (
				TEXT.text("GAME_TEXT_0616") if amount > 0 else TEXT.text("GAME_TEXT_0461")
			)
			var gains: PackedStringArray = []
			if restored.x > 0.0:
				gains.append(TEXT.text("GAME_TEXT_0031") % InventoryMenuFormat.signed(restored.x))
			if restored.y > 0.0:
				gains.append(TEXT.text("GAME_TEXT_0033") % InventoryMenuFormat.signed(restored.y))
			_detail.text = (TEXT.text("GAME_TEXT_0048") % [" / ".join(gains), amount])
			if amount == 0:
				var promoted := _potions.is_secondary_equipped(potion)
				var hint := TEXT.text("POTION_PROMOTED") if promoted else choose_hint
				_detail.text += "\n%s" % hint
		PotionComponent.Feedback.EMPTY:
			color = ERROR_COLOR
			_title.text = TEXT.text("GAME_TEXT_0578")
			_detail.text = TEXT.text("GAME_TEXT_0040") % [name_text, choose_hint]
		PotionComponent.Feedback.NO_SELECTION:
			color = ERROR_COLOR
			_title.text = TEXT.text("GAME_TEXT_0542")
			_detail.text = choose_hint
		PotionComponent.Feedback.FULL:
			color = ERROR_COLOR
			_title.text = TEXT.text("GAME_TEXT_0407")
			if potion is HealingPotion:
				_title.text = TEXT.text("GAME_TEXT_0408")
			elif potion is StaminaPotion:
				_title.text = TEXT.text("GAME_TEXT_0691")
			_detail.text = TEXT.text("GAME_TEXT_0529")
		PotionComponent.Feedback.UNAVAILABLE:
			color = ERROR_COLOR
			_title.text = TEXT.text("GAME_TEXT_0615")
			_detail.text = (
				TEXT.text("GAME_TEXT_0049") % name_text
				if amount == 0
				else TEXT.text("GAME_TEXT_0192")
			)
		PotionComponent.Feedback.BUFF_USED:
			color = READY_COLOR
			_title.text = TEXT.text("BUFF_USED") % name_text
			_detail.text = PotionText.buff_effect(potion as BuffPotion)
		PotionComponent.Feedback.BUFF_WEAKER:
			color = ERROR_COLOR
			_title.text = TEXT.text("BUFF_WEAKER")
			_detail.text = TEXT.text("BUFF_KEEP_BOTTLE")
	_icon.texture = potion.icon if potion != null else null
	_icon.visible = potion != null
	_title.add_theme_color_override("font_color", color)
	if kind in [PotionComponent.Feedback.BUFF_USED, PotionComponent.Feedback.BUFF_WEAKER]:
		_show_popup()
		return
	if kind == PotionComponent.Feedback.BACKUP_SELECTED:
		_pulse_socket(_backup, _backup_tint, color)
	else:
		_pulse_socket(_main, _main_tint, color)
	if kind == PotionComponent.Feedback.SWAPPED:
		_pulse_socket(_backup, _backup_tint, color)
	_show_popup()


func show_pickup_refused(item: BaseItem, at_potion_limit: bool) -> void:
	if at_potion_limit:
		_title.text = TEXT.text("PICKUP_LIMIT_TITLE")
		_detail.text = TEXT.text("PICKUP_LIMIT_DETAIL")
	else:
		_title.text = TEXT.text("BAG_FULL_TITLE")
		_detail.text = TEXT.text("BAG_FULL_DETAIL") % _action_key(INVENTORY_ACTION)
	_icon.texture = item.icon
	_icon.visible = item.icon != null
	_title.add_theme_color_override("font_color", ERROR_COLOR)
	_show_popup()


func _show_popup() -> void:
	_shown_at = Time.get_ticks_msec()
	modulate.a = 1.0
	show()
	set_process(true)
	# Wrapped labels can retain a tall minimum from the previous message until layout sorts.
	reset_size.call_deferred()


func _pulse_socket(slot: Control, tint: Color, color: Color) -> void:
	var previous := _socket_tweens.get(slot) as Tween
	if previous != null and previous.is_valid():
		previous.kill()
	slot.pivot_offset = slot.size * 0.5
	slot.scale = Vector2.ONE
	slot.self_modulate = color
	var tween := create_tween().set_ignore_time_scale(true)
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(slot, "scale", Vector2.ONE * SOCKET_SELECTED_SCALE, SOCKET_PULSE_SECONDS)
	tween.tween_property(slot, "scale", Vector2.ONE, SOCKET_RETURN_SECONDS)
	tween.parallel().tween_property(slot, "self_modulate", tint, SOCKET_RETURN_SECONDS)
	_socket_tweens[slot] = tween


func _action_key(action: StringName) -> String:
	return InventoryMenuFormat.action_key(action)
