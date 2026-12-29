class_name TortugaForgePopup
extends Control
## Modal shown after a Forge roll has been paid. Eight face-down cards are dealt, the player
## picks two, those two are turned over as the roll's results and one is taken - or the current
## forge is kept for an extra fee. The panel owns the roll and every payment; this popup only
## reports the decision and plays the result once the panel confirms it.
##
## The cards are blind, so the two picked ones reveal the two already rolled results: the spread
## never changes the drop odds.

signal option_chosen(index: int)
signal keep_requested
## The result animation finished; the panel can return to the counter.
signal resolved

enum Phase { CLOSED, DEALING, PICKING, LOCKING, REVEALING, CHOOSING, RESOLVING }

const TOUCH_SIZE := preload("res://ui/shared/touch_button_size.gd")
const TEXT := preload("res://ui/localization/game_text.gd")
const REVEAL_SOUND := preload("res://assets/audio/ui/charm_reveal.wav")
const STAMP_SOUND := preload("res://assets/audio/ui/blueprint_stamp.wav")
const KEEP_SOUND := preload("res://assets/audio/ui/charm_equip.wav")
const DEAL_SOUND := preload("res://assets/audio/ui/menu_focus.wav")
const OPTION_COUNT := 2
const FOCUS_ACTIONS: Array[StringName] = [
	&"ui_left", &"ui_right", &"ui_up", &"ui_down", &"ui_accept"
]
const REVEAL_VOLUME_DB := -12.0
const STAMP_VOLUME_DB := -9.0
const KEEP_VOLUME_DB := -10.0
const DEAL_VOLUME_DB := -16.0
const DEAL_PITCH_STEP := 0.05

const DECK_ROWS := 2
const DECK_COLUMNS := 4
const DECK_ORIGIN := Vector2(235, 118)
const DECK_STEP := Vector2(210, 288)
const DEAL_FROM_SCALE := 0.55
const DEAL_FAN_RADIANS := 0.07
const DEAL_STAGGER_SECONDS := 0.055
const DEAL_SECONDS := 0.38
const DIM_SECONDS := 0.2
## Time to undo the second pick before the other cards leave.
const LOCK_SECONDS := 0.75
const LEAVE_PIXELS := 380.0
const LEAVE_SECONDS := 0.42
const LEAVE_STAGGER_SECONDS := 0.035
const GATHER_DELAY_SECONDS := 0.18
const GATHER_SECONDS := 0.5
const FLIP_HALF_SECONDS := 0.15
const FLIP_STAGGER_SECONDS := 0.22
const FLIP_LIFT_SCALE := 1.05
const FALL_PIXELS := 190.0
const FALL_RADIANS := 0.2
const FALL_SECONDS := 0.45
const STAMP_DELAY_SECONDS := 0.34
const STAMP_FROM_SCALE := 2.1
const STAMP_SECONDS := 0.22
const RESULT_HOLD_SECONDS := 1.15
const FADE_OUT_SECONDS := 0.22
const FLASH_ALPHA := 0.4
const FLASH_SECONDS := 0.35
## Banner centres inside the 1280x720 window: over a taken card, or mid-screen when keeping.
const BANNER_ON_CARD := Vector2(640, 590)
const BANNER_CENTER := Vector2(640, 390)

@export var notice_color: Color = Color(0.95, 0.56, 0.5)
@export var subtitle_color: Color = Color(0.77, 0.61, 0.53)
@export var keep_cost_color: Color = Color(0.96, 0.89, 0.77)

var _phase := Phase.CLOSED
var _weapon: WeaponInstance
var _choices: Array[WeaponForge] = []
var _payment := ""
var _keep_cost := 0
var _gold := 0
var _deck: Array[TortugaForgeDeckCard] = []
var _picked: Array[TortugaForgeDeckCard] = []
var _face_homes: PackedVector2Array = []
var _tweens: Array[Tween] = []
var _lock_tween: Tween

@onready var _dim: ColorRect = %Dim
@onready var _window: Control = %Window
@onready var _header: Control = %Title
@onready var _title: Label = %TitleLabel
@onready var _subtitle: Label = %Subtitle
@onready var _lock_bar: ColorRect = %LockBar
@onready var _deck_root: Control = %Deck
@onready var _faces: Array[TortugaForgeCard] = [%CardA, %CardB]
@onready var _banner: Control = %Banner
@onready var _banner_icon: TextureRect = %BannerIcon
@onready var _banner_title: Label = %BannerTitle
@onready var _banner_detail: Label = %BannerDetail
@onready var _keep: Button = %KeepButton
@onready var _keep_panel: Control = %KeepPanel
@onready var _keep_icon: TextureRect = %KeepIcon
@onready var _keep_name: Label = %KeepName
@onready var _keep_stats: Label = %KeepStats
@onready var _keep_cost_label: Label = %KeepCost
@onready var _keep_note: Label = %KeepNote
@onready var _flash: ColorRect = %Flash
@onready var _audio := get_node("/root/AudioManager")


func _ready() -> void:
	for index in OPTION_COUNT:
		var face := _faces[index]
		_face_homes.append(face.position)
		face.choose_button.pressed.connect(_on_choose.bind(index))
		_audio.bind_menu_focus(face.choose_button)
		InventoryHoverFeedback.attach(face.choose_button)
		TOUCH_SIZE.attach(face.choose_button)
	_keep.pressed.connect(_on_keep)
	_audio.bind_menu_focus(_keep)
	_audio.bind_blocked_press(_keep)
	InventoryHoverFeedback.attach(_keep)
	TOUCH_SIZE.attach(_keep)
	hide()


## Keyboard and gamepad players enter the spread on their first direction or confirm press;
## focusing a card up front would make it look hovered to mouse players.
func _input(event: InputEvent) -> void:
	if _phase != Phase.PICKING or get_viewport().gui_get_focus_owner() is TortugaForgeDeckCard:
		return
	for action: StringName in FOCUS_ACTIONS:
		if event.is_action_pressed(action):
			_deck[0].grab_focus()
			get_viewport().set_input_as_handled()
			return


## `payment` describes what was already paid, so the player knows closing is not free.
## `keep_cost` and `gold` decide whether the current forge can still be kept.
func show_choices(
	weapon: WeaponInstance, choices: Array[WeaponForge], payment: String, keep_cost: int, gold: int
) -> void:
	if weapon == null or weapon.definition == null or choices.size() != OPTION_COUNT:
		return
	close()
	_weapon = weapon
	_choices = choices.duplicate()
	_payment = payment
	_keep_cost = keep_cost
	_gold = gold
	show()
	_dim.modulate.a = 0.0
	_make_tween().tween_property(_dim, "modulate:a", 1.0, DIM_SECONDS)
	_set_heading(TEXT.text("FORGE_PICK_TITLE"))
	_deal()


## True from the confirmed decision until `resolved`, when nothing can be undone any more.
func is_resolving() -> bool:
	return _phase == Phase.RESOLVING


## Explains why the popup cannot be dismissed yet (Esc, Back or tab keys).
func show_leave_notice() -> void:
	if _phase == Phase.RESOLVING:
		return
	var key := "GAME_TEXT_0220" if _phase == Phase.CHOOSING else "FORGE_PICK_BEFORE_LEAVING"
	show_notice(TEXT.text(key))


func show_notice(text: String) -> void:
	_set_subtitle(text, notice_color)
	InventoryMenuFx.shake(_subtitle)


func close() -> void:
	_phase = Phase.CLOSED
	for tween: Tween in _tweens:
		if tween.is_valid():
			tween.kill()
	_tweens.clear()
	_lock_tween = null
	for card: TortugaForgeDeckCard in _deck:
		_deck_root.remove_child(card)
		card.queue_free()
	_deck.clear()
	_picked.clear()
	for index in _faces.size():
		_reset_face(index)
	_window.modulate.a = 1.0
	_header.modulate.a = 1.0
	_subtitle.modulate.a = 1.0
	_lock_bar.hide()
	_banner.hide()
	_keep_panel.hide()
	_keep_panel.modulate.a = 1.0
	_flash.modulate.a = 0.0
	hide()


## Re-enables the decision when the panel could not apply it.
func allow_retry() -> void:
	if _phase != Phase.CHOOSING:
		return
	for face: TortugaForgeCard in _faces:
		face.choose_button.disabled = false
	_keep.disabled = not _can_keep()


## Call after the panel applied result `index`.
func play_chosen(index: int) -> void:
	_begin_resolve()
	var chosen := _faces[index]
	var other := _faces[1 - index]
	var side := 1.0 if index == 0 else -1.0
	var fall := _make_tween().set_parallel()
	fall.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	fall.tween_property(other, "position:y", other.position.y + FALL_PIXELS, FALL_SECONDS)
	fall.tween_property(other, "rotation", FALL_RADIANS * side, FALL_SECONDS)
	fall.tween_property(other, "modulate:a", 0.0, FALL_SECONDS)
	var centred := (_window.size.x - chosen.size.x) * 0.5
	var rise := _make_tween()
	rise.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	rise.tween_property(chosen, "position:x", centred, STAMP_DELAY_SECONDS)
	rise.parallel().tween_property(
		chosen, "scale", Vector2.ONE * FLIP_LIFT_SCALE, STAMP_DELAY_SECONDS
	)
	rise.tween_callback(
		_stamp.bind(
			BANNER_ON_CARD,
			TEXT.text("FORGE_APPLIED_BANNER"),
			TEXT.text(_choices[index].display_name),
			STAMP_SOUND,
			STAMP_VOLUME_DB,
			chosen.icon
		)
	)
	rise.tween_property(chosen, "scale", Vector2.ONE, STAMP_SECONDS)
	_finish_after(STAMP_DELAY_SECONDS + STAMP_SECONDS + RESULT_HOLD_SECONDS)


## Call after the panel charged the fee and left the weapon unchanged.
func play_kept() -> void:
	_begin_resolve()
	for index in _faces.size():
		var face := _faces[index]
		var card := _picked[index]
		face.pivot_offset = face.size * 0.5
		var flip := _make_tween()
		flip.tween_property(face, "scale:x", 0.0, FLIP_HALF_SECONDS)
		flip.tween_callback(face.hide)
		flip.tween_callback(card.show)
		flip.tween_property(card, "scale:x", card.scale.y, FLIP_HALF_SECONDS)
		flip.tween_property(card, "position:y", card.position.y + LEAVE_PIXELS, LEAVE_SECONDS)
		flip.parallel().tween_property(card, "modulate:a", 0.0, LEAVE_SECONDS)
	var stamp := _make_tween()
	stamp.tween_interval(FLIP_HALF_SECONDS * 2.0 + LEAVE_SECONDS * 0.5)
	stamp.tween_callback(
		_stamp.bind(
			BANNER_CENTER,
			TEXT.text("FORGE_KEPT_BANNER"),
			TEXT.text(_weapon.forge.display_name),
			KEEP_SOUND,
			KEEP_VOLUME_DB,
			_banner_icon
		)
	)
	_finish_after(FLIP_HALF_SECONDS * 2.0 + LEAVE_SECONDS + RESULT_HOLD_SECONDS)


func _deal() -> void:
	_phase = Phase.DEALING
	_set_subtitle(_pick_status(), subtitle_color)
	var origin := (_window.size - TortugaForgeDeckCard.CARD_SIZE) * 0.5
	for index in DECK_ROWS * DECK_COLUMNS:
		var cell := Vector2i(index % DECK_COLUMNS, index / DECK_COLUMNS)
		var emblem: TortugaForgeCardBack.Emblem = (cell.x + cell.y) % 2
		var card := TortugaForgeDeckCard.new(index, emblem)
		_deck_root.add_child(card)
		_deck.append(card)
		card.pressed.connect(_on_deck_pressed.bind(card))
		_audio.bind_menu_focus(card)
		card.position = origin
		card.scale = Vector2.ONE * DEAL_FROM_SCALE
		card.rotation = DEAL_FAN_RADIANS * (cell.x - (DECK_COLUMNS - 1) * 0.5)
		card.modulate.a = 0.0
		var delay := index * DEAL_STAGGER_SECONDS
		var target := DECK_ORIGIN + DECK_STEP * Vector2(cell)
		var move := _make_tween().set_parallel()
		move.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		move.tween_property(card, "position", target, DEAL_SECONDS).set_delay(delay)
		move.tween_property(card, "scale", Vector2.ONE, DEAL_SECONDS).set_delay(delay)
		move.tween_property(card, "rotation", 0.0, DEAL_SECONDS).set_delay(delay)
		move.tween_property(card, "modulate:a", 1.0, DEAL_SECONDS * 0.4).set_delay(delay)
		var tick := _make_tween()
		tick.tween_interval(delay)
		tick.tween_callback(
			_audio.play_ui.bind(DEAL_SOUND, DEAL_VOLUME_DB, 1.0 + index * DEAL_PITCH_STEP)
		)
	var ready_tween := _make_tween()
	ready_tween.tween_interval(_deck.size() * DEAL_STAGGER_SECONDS + DEAL_SECONDS)
	ready_tween.tween_callback(_begin_picking)


func _begin_picking() -> void:
	_phase = Phase.PICKING


func _on_deck_pressed(card: TortugaForgeDeckCard) -> void:
	if _phase != Phase.PICKING and _phase != Phase.LOCKING:
		return
	if _picked.has(card):
		_picked.erase(card)
		_audio.play_menu_cue(_audio.MenuCue.BACK)
		card.set_pick(0)
		_cancel_lock()
	elif _picked.size() < OPTION_COUNT:
		_picked.append(card)
		_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
		InventoryMenuFx.burst(card)
	else:
		_audio.play_menu_cue(_audio.MenuCue.ERROR)
		return
	for index in _picked.size():
		_picked[index].set_pick(index + 1)
	if _picked.size() == OPTION_COUNT:
		_start_lock()
	else:
		_set_subtitle(_pick_status(), subtitle_color)


func _pick_status() -> String:
	return TEXT.text("FORGE_PICK_STATUS") % [_payment, _picked.size(), OPTION_COUNT]


func _start_lock() -> void:
	_phase = Phase.LOCKING
	_set_subtitle(TEXT.text("FORGE_PICK_UNDO"), keep_cost_color)
	_lock_bar.show()
	_lock_bar.pivot_offset = _lock_bar.size * 0.5
	_lock_bar.scale.x = 0.0
	_lock_tween = _make_tween()
	_lock_tween.tween_property(_lock_bar, "scale:x", 1.0, LOCK_SECONDS)
	_lock_tween.tween_callback(_reveal)


func _cancel_lock() -> void:
	if _lock_tween != null and _lock_tween.is_valid():
		_lock_tween.kill()
	_lock_bar.hide()
	_phase = Phase.PICKING


func _reveal() -> void:
	_phase = Phase.REVEALING
	_lock_bar.hide()
	_set_subtitle("", subtitle_color)
	for card: TortugaForgeDeckCard in _deck:
		card.disabled = true
		card.focus_mode = Control.FOCUS_NONE
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not _picked.has(card):
			_dismiss(card)
	# The card nearer the left edge takes the left place, so the two never cross.
	_picked.sort_custom(
		func(a: TortugaForgeDeckCard, b: TortugaForgeDeckCard) -> bool:
			return a.position.x < b.position.x
	)
	for index in _picked.size():
		_gather_and_flip(index)
	var done := _make_tween()
	done.tween_interval(
		(
			GATHER_DELAY_SECONDS
			+ GATHER_SECONDS
			+ FLIP_STAGGER_SECONDS * (OPTION_COUNT - 1)
			+ FLIP_HALF_SECONDS * 2.0
		)
	)
	done.tween_callback(_begin_choosing)


## Top-row cards slide off upwards and bottom-row cards downwards, fading out.
func _dismiss(card: TortugaForgeDeckCard) -> void:
	var index := _deck.find(card)
	var direction := -1.0 if index < DECK_COLUMNS else 1.0
	var from_centre := absf(index % DECK_COLUMNS - (DECK_COLUMNS - 1) * 0.5)
	var delay := from_centre * LEAVE_STAGGER_SECONDS
	card.settle(LEAVE_SECONDS * 0.5)
	var leave := _make_tween().set_parallel()
	leave.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	(
		leave
		. tween_property(
			card, "position:y", card.position.y + LEAVE_PIXELS * direction, LEAVE_SECONDS
		)
		. set_delay(delay)
	)
	var fade := leave.tween_property(card, "modulate:a", 0.0, LEAVE_SECONDS)
	fade.set_delay(delay).set_trans(Tween.TRANS_QUAD)


func _gather_and_flip(index: int) -> void:
	var card := _picked[index]
	var face := _faces[index]
	face.present(index, _weapon, _choices[index])
	face.choose_button.disabled = true
	card.settle(GATHER_SECONDS * 0.5)
	card.move_to_front()
	var grow := face.size.x / card.size.x
	var target := _face_homes[index] + (face.size - card.size) * 0.5
	var gather := _make_tween()
	gather.tween_interval(GATHER_DELAY_SECONDS)
	(
		gather
		. tween_property(card, "position", target, GATHER_SECONDS)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_IN_OUT)
	)
	(
		gather
		. parallel()
		. tween_property(card, "scale", Vector2.ONE * grow, GATHER_SECONDS)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_IN_OUT)
	)
	gather.tween_interval(FLIP_STAGGER_SECONDS * index)
	gather.tween_property(card, "scale:x", 0.0, FLIP_HALF_SECONDS).set_ease(Tween.EASE_IN)
	gather.tween_callback(card.hide)
	gather.tween_callback(_turn_up.bind(index))


func _turn_up(index: int) -> void:
	var face := _faces[index]
	face.pivot_offset = face.size * 0.5
	face.scale = Vector2(0.0, FLIP_LIFT_SCALE)
	face.show()
	var flip := _make_tween().set_parallel()
	flip.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	flip.tween_property(face, "scale:x", 1.0, FLIP_HALF_SECONDS)
	flip.tween_property(face, "scale:y", 1.0, FLIP_HALF_SECONDS * 2.0)
	_audio.play_ui(REVEAL_SOUND, REVEAL_VOLUME_DB, 1.0 + index * DEAL_PITCH_STEP)
	InventoryMenuFx.burst(face.icon)


func _begin_choosing() -> void:
	_phase = Phase.CHOOSING
	_set_heading(TEXT.text("Choose your edge"))
	_set_subtitle(
		(
			TEXT.text("GAME_TEXT_0585") % [_payment, TEXT.text(_weapon.forge.display_name)]
			if _weapon.forge != null
			else TEXT.text("GAME_TEXT_0584") % _payment
		),
		subtitle_color
	)
	for face: TortugaForgeCard in _faces:
		face.choose_button.disabled = false
	_show_keep_card()
	_faces[0].choose_button.grab_focus()


## The old effect gets its own small card; a weapon without one has nothing to keep.
func _show_keep_card() -> void:
	if _weapon.forge == null:
		return
	var affordable := _gold >= _keep_cost
	_keep_icon.texture = _weapon.definition.icon
	_keep_name.text = TEXT.text(_weapon.forge.display_name)
	# One stat per line reads faster than the comma-separated description.
	_keep_stats.text = TEXT.text(_weapon.forge.description).replace(", ", "\n")
	_keep_cost_label.text = TEXT.text("FORGE_KEEP_COST") % InventoryMenuFormat.grouped(_keep_cost)
	_keep_cost_label.add_theme_color_override(
		"font_color", keep_cost_color if affordable else notice_color
	)
	_keep_note.visible = not affordable
	_keep.disabled = not affordable
	_keep_panel.show()
	InventoryMenuFx.pop(_keep_panel)


func _can_keep() -> bool:
	return _weapon != null and _weapon.forge != null and _gold >= _keep_cost


func _on_choose(index: int) -> void:
	if _phase != Phase.CHOOSING or _faces[index].choose_button.disabled:
		return
	_lock_decision()
	option_chosen.emit(index)


func _on_keep() -> void:
	if _phase != Phase.CHOOSING or _keep.disabled:
		return
	_lock_decision()
	keep_requested.emit()


## One decision per roll: everything stays locked until the panel answers.
func _lock_decision() -> void:
	for face: TortugaForgeCard in _faces:
		face.choose_button.disabled = true
	_keep.disabled = true


func _begin_resolve() -> void:
	_phase = Phase.RESOLVING
	_lock_decision()
	var fade := _make_tween().set_parallel()
	for control: Control in [_header, _subtitle, _keep_panel]:
		fade.tween_property(control, "modulate:a", 0.0, DIM_SECONDS)
	for face: TortugaForgeCard in _faces:
		face.pivot_offset = face.size * 0.5
		fade.tween_property(face.choose_button, "modulate:a", 0.0, DIM_SECONDS)


## Slams the result banner down with a flash and sparks.
func _stamp(
	centre: Vector2,
	headline: String,
	detail: String,
	sound: AudioStream,
	volume_db: float,
	sparks_on: Control
) -> void:
	_banner_title.text = headline
	_banner_detail.text = detail
	_banner_icon.texture = _weapon.definition.icon
	# A taken card already shows the weapon above the banner.
	_banner_icon.visible = centre == BANNER_CENTER
	_banner.position = centre - _banner.size * 0.5
	_banner.pivot_offset = _banner.size * 0.5
	_banner.scale = Vector2.ONE * STAMP_FROM_SCALE
	_banner.modulate.a = 0.0
	_banner.show()
	var slam := _make_tween().set_parallel()
	slam.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	slam.tween_property(_banner, "scale", Vector2.ONE, STAMP_SECONDS)
	slam.tween_property(_banner, "modulate:a", 1.0, STAMP_SECONDS * 0.5)
	_flash.modulate.a = FLASH_ALPHA
	_make_tween().tween_property(_flash, "modulate:a", 0.0, FLASH_SECONDS)
	_audio.play_ui(sound, volume_db)
	InventoryMenuFx.burst(_banner)
	InventoryMenuFx.burst(sparks_on)


func _finish_after(seconds: float) -> void:
	var finish := _make_tween()
	finish.tween_interval(seconds)
	finish.tween_property(_window, "modulate:a", 0.0, FADE_OUT_SECONDS)
	finish.tween_callback(resolved.emit)


func _reset_face(index: int) -> void:
	var face := _faces[index]
	face.hide()
	face.position = _face_homes[index]
	face.scale = Vector2.ONE
	face.rotation = 0.0
	face.modulate.a = 1.0
	face.choose_button.modulate.a = 1.0
	face.choose_button.disabled = true


func _set_heading(text: String) -> void:
	_title.text = text
	InventoryMenuFx.pop(_header)


func _set_subtitle(text: String, color: Color) -> void:
	_subtitle.text = text
	_subtitle.add_theme_color_override("font_color", color)


## Popup tweens keep running while the tree is paused and ignore hit-stop time scale.
func _make_tween() -> Tween:
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_ignore_time_scale(true)
	_tweens.append(tween)
	return tween
