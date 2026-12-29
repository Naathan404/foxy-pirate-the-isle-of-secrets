class_name TortugaPanel
extends CanvasLayer
## Master Tortuga's forge counter, built on the pause Inventory's visual system.
##
## Craft lists unlocked blueprints and Forge lists owned weapons. TortugaService owns every
## payment, grant and roll; this panel reads Inventory, GoldWallet and WeaponController only to
## explain costs. A paid Forge roll opens a modal choice that a normal close cannot dismiss.

signal panel_closed
## A new weapon left the anvil during this visit.
signal weapon_crafted(weapon_id: StringName)

enum Tab { CRAFT, FORGE }

const TOUCH_SIZE := preload("res://ui/shared/touch_button_size.gd")
const TEXT := preload("res://ui/localization/game_text.gd")
const UI_ICONS := preload("res://ui/shared/ui_icons.gd")
const DEVELOPMENT_TOOLS = preload("res://core/debug/development_tools.gd")
const WEAPON_REVEAL := preload("res://gameplay/forge/tortuga_weapon_reveal.gd")
const FORGE_PROGRESS := preload("res://gameplay/forge/tortuga_forge_progress.gd")

const COST_SCENE: PackedScene = preload("res://gameplay/forge/tortuga_cost_chip.tscn")
const SLOT_SCENE: PackedScene = preload("res://gameplay/inventory/menu/catalog_slot.tscn")
const HAMMER_SOUND := preload("res://assets/audio/ui/forge_hammer.wav")
const HAMMER_VOLUME_DB := -8.0
const STRIKE_VOLUME_DB := -14.0
## The weapon on the bench glows this hot at the end of the work.
const HEATED_TINT := Color(1.55, 0.95, 0.6)
const FORGE_APPLIED_SOUND := preload("res://assets/audio/ui/forge_applied.wav")
const FORGE_APPLIED_VOLUME_DB := -10.0
const FORGE_OPTION_COUNT := 2
const MIN_VISIBLE_ROWS := 2
const PREVIOUS_TAB_ACTION := &"ui_page_up"
const NEXT_TAB_ACTION := &"ui_page_down"
const CANCEL_ACTION := &"ui_cancel"
const TOGGLE_ACTION := &"inventory"
const INK_PROGRESS_PARAM := &"progress"
const INK_HIDDEN := 0.0
const INK_SHOWN := 1.0
const CENTER_RATIO := 0.5
const NO_COST_TEXT := "No cost. This one is on the house."
## The purse row fits the coin plus about seven digits at full size; larger balances shrink.
const PURSE_TEXT_WIDTH_PIXELS := 164.0
const GOLD_FONT_SIZE := 32
const GOLD_MIN_FONT_SIZE := 16
const SUCCESS_MARK := "✓ "
const REFUSAL_MARK := "✕ "
const SECTION_TITLES := {Tab.CRAFT: "Blueprints", Tab.FORGE: "Your arsenal"}
const COST_TITLES := {Tab.CRAFT: "Craft cost", Tab.FORGE: "Forge cost per roll"}
const COUNTER_TOOLTIPS := {
	Tab.CRAFT: "Unlocked blueprints / recipes at this forge",
	Tab.FORGE: "Weapons you own",
}
const FOOTNOTES := {
	Tab.CRAFT: "Crafted weapons go to your arsenal unequipped.",
	Tab.FORGE: "One forge per weapon. A new one replaces the old.",
}
const EMPTY_TEXTS := {
	Tab.CRAFT: "No blueprints yet. Find them out in the world.",
	Tab.FORGE: "You own no weapons to forge.",
}

@export var catalog: TortugaCatalog
@export_range(1, 8, 1) var grid_columns: int = 4
@export_multiline var craft_quote: String = '"Bring plans and materials.\nI\'ll do the forging."'
@export_multiline var forge_quote: String = '"Never quite perfect.\nPay, then choose."'

@export_group("Feedback Colors")
@export var success_color: Color = Color(0.66, 0.85, 0.58)
@export var refusal_color: Color = Color(0.95, 0.56, 0.5)
@export var hint_color: Color = Color(0.77, 0.61, 0.53)

@export_group("Panel Animation")
@export_range(0.05, 0.6, 0.01, "suffix:s") var open_duration: float = 0.3
@export_range(0.05, 0.5, 0.01, "suffix:s") var close_duration: float = 0.2
@export_range(0.5, 1.0, 0.01) var closed_frame_scale: float = 0.94
@export_range(0.1, 1.5, 0.01, "suffix:s") var ink_open_seconds: float = 0.6
@export_range(0.05, 1.0, 0.01, "suffix:s") var ink_close_seconds: float = 0.3
@export_range(0.0, 0.4, 0.01, "suffix:s") var frame_open_delay: float = 0.12
@export_range(0.0, 120.0, 1.0, "suffix:px") var page_slide_pixels: float = 36.0
@export_range(0.05, 0.6, 0.01, "suffix:s") var page_switch_seconds: float = 0.22
@export_range(1.0, 1.3, 0.01) var back_button_lift: float = 1.08

@export_group("Forge Fire")
## The coal glow behind Tortuga breathes slowly; a hammer strike flashes the screen.
@export_range(0.0, 1.0, 0.01) var heat_min_alpha: float = 0.45
@export_range(0.0, 1.0, 0.01) var heat_max_alpha: float = 0.85
@export_range(0.05, 3.0, 0.05, "suffix:Hz") var heat_breath_hz: float = 0.45
@export_range(0.0, 1.0, 0.01) var strike_flash_alpha: float = 0.35
@export_range(0.05, 1.0, 0.01, "suffix:s") var strike_flash_seconds: float = 0.32

@export_group("Debug Supplies")
@export_range(1, 99, 1) var debug_ingredient_amount: int = 10
@export_range(1, 9999, 1) var debug_gold_amount: int = 500

## Set before opening: the next crafted weapon costs materials only.
var waive_craft_fee := false
var completed_work_this_visit := false
var _player: Player
var _inventory: Inventory
var _wallet: GoldWallet
var _weapons: WeaponController
## The visit prices that apply once the waived craft has been used.
var _catalog_after_waiver: TortugaCatalog
var _service: TortugaService
var _visit_catalog: TortugaCatalog
var _tab: Tab = Tab.CRAFT
var _selected_id: StringName = &""
var _entries: Array[WeaponData] = []
var _slots: Array[InventoryCatalogSlot] = []
var _pending_options: Array[WeaponForge] = []
var _feedback_text: String = ""
var _feedback_color: Color = Color.WHITE
var _previous_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var _is_closing: bool = false
var _work_in_progress := false
var _work_weapon_id: StringName = &""
var _heat_time: float = 0.0
var _transition_tween: Tween
var _page_tween: Tween
var _flash_tween: Tween

## Public tab references stay plain buttons; the Inventory tab look is an implementation detail.
@onready var craft_tab: BaseButton = %CraftTab
@onready var forge_tab: BaseButton = %ForgeTab
@onready var grid: GridContainer = %Grid
@onready var action: Button = %ActionButton
@onready var forge_popup: TortugaForgePopup = %ForgePopup
@onready var _portrait: TortugaPortrait = %Portrait
@onready var _background: TextureRect = %Background
@onready var _frame: Control = %Frame
@onready var _page: Control = %Page
@onready var _embers: CPUParticles2D = %Embers
@onready var _forge_heat: CanvasItem = %ForgeHeat
@onready var _strike_flash: ColorRect = %StrikeFlash
@onready var _quote: Label = %Quote
@onready var _gold_label: Label = %GoldLabel
@onready var _section_title: Label = %SectionTitle
@onready var _counter: Control = %Counter
@onready var _counter_icon: TextureRect = %CounterIcon
@onready var _counter_label: Label = %CounterLabel
@onready var _empty_label: Label = %EmptyLabel
@onready var _cost_title: Label = %CostTitle
@onready var _cost_grid: GridContainer = %CostGrid
@onready var _cost_scroll: ScrollContainer = %CostScroll
@onready var _crafted_summary: VBoxContainer = %CraftedSummary
@onready var _crafted_status: Label = %CraftedStatus
@onready var _crafted_guidance: Label = %CraftedGuidance
@onready var _footnote: Label = %Footnote
@onready var _big_icon: TextureRect = %BigIcon
@onready var _weapon_name: Label = %WeaponName
@onready var _status_line: Label = %StatusLine
@onready var _details: TortugaWeaponDetails = %WeaponDetails
@onready var _action_hint: Label = %ActionHint
@onready var _weapon_reveal: WEAPON_REVEAL = %WeaponReveal
@onready var _forge_progress: FORGE_PROGRESS = %ForgeProgress
@onready var _forge_progress_label: Label = %ForgeProgressLabel
@onready var _back_button: Button = %BackButton
@onready var _debug_supplies: Button = %DebugSupplies
@onready var _audio := get_node("/root/AudioManager")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	set_process(false)
	grid.columns = grid_columns
	craft_tab.pressed.connect(_set_tab.bind(Tab.CRAFT))
	forge_tab.pressed.connect(_set_tab.bind(Tab.FORGE))
	action.pressed.connect(_on_action)
	_portrait.forge_finished.connect(_complete_action)
	_portrait.hammer_struck.connect(_on_hammer_struck)
	forge_popup.option_chosen.connect(_choose_option)
	forge_popup.keep_requested.connect(_keep_current_forge)
	forge_popup.resolved.connect(_leave_forge_popup)
	_weapon_reveal.covered.connect(_frame.hide)
	_weapon_reveal.uncovering.connect(_frame.show)
	_weapon_reveal.finished.connect(_on_weapon_revealed)
	_back_button.pressed.connect(close_panel)
	_back_button.tooltip_text = (
		TEXT.text("GAME_TEXT_0463")
		% [
			InventoryMenuFormat.action_key(TOGGLE_ACTION),
			InventoryMenuFormat.action_key(CANCEL_ACTION),
		]
	)
	_debug_supplies.visible = DEVELOPMENT_TOOLS.available()
	_debug_supplies.pressed.connect(_on_debug_supplies)
	DEVELOPMENT_TOOLS.mount(
		self, TEXT.text("GAME_TEXT_0842"), _debug_supplies, func() -> bool: return visible
	)
	InventoryHoverFeedback.attach(action)
	TOUCH_SIZE.attach(action)
	for button: BaseButton in [action, craft_tab, forge_tab, _back_button]:
		_audio.bind_menu_focus(button)
		_audio.bind_blocked_press(button)
	InventoryHoverFeedback.attach(_back_button, null, back_button_lift)
	_frame.resized.connect(_update_frame_pivot)
	_update_frame_pivot()


func _process(delta: float) -> void:
	_heat_time += delta
	var breath := 0.5 + 0.5 * sin(_heat_time * heat_breath_hz * TAU)
	_forge_heat.modulate.a = lerpf(heat_min_alpha, heat_max_alpha, breath)
	if _work_in_progress:
		var done := _portrait.get_forge_progress()
		_forge_progress.set_progress(done)
		_big_icon.self_modulate = Color.WHITE.lerp(HEATED_TINT, done)


func _input(event: InputEvent) -> void:
	if not visible or _is_closing:
		return
	if event.is_action_pressed(CANCEL_ACTION) or event.is_action_pressed(TOGGLE_ACTION):
		close_panel()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(PREVIOUS_TAB_ACTION) or event.is_action_pressed(NEXT_TAB_ACTION):
		if forge_popup.visible:
			forge_popup.show_leave_notice()
		else:
			_set_tab(Tab.FORGE if _tab == Tab.CRAFT else Tab.CRAFT)
			_focus_default()
		get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	# The owning NPC force-closes on teardown; this covers a panel freed on its own.
	if visible:
		close_panel(true)
	_kill_tween(_transition_tween)
	_kill_tween(_page_tween)
	_kill_tween(_flash_tween)


func open_for(player: Player) -> bool:
	if player == null or catalog == null or not catalog.is_valid() or visible or _is_closing:
		return false
	var manager := get_node_or_null("/root/GameManager")
	if manager == null or not manager.enter_inventory():
		return false
	var bag := player.get_node_or_null("Inventory") as Inventory
	var gold := manager.get("gold_wallet") as GoldWallet
	if bag == null or gold == null or player.weapon_controller == null:
		manager.exit_inventory()
		return false
	_player = player
	completed_work_this_visit = false
	_inventory = bag
	_wallet = gold
	_weapons = player.weapon_controller
	_visit_catalog = catalog
	if manager.has_story_flag(BuildingDefinition.FORGE_FLAG):
		_visit_catalog = catalog.with_forge_discount()
	var priced_catalog := _visit_catalog
	if waive_craft_fee:
		_visit_catalog = _visit_catalog.without_craft_fee()
	_catalog_after_waiver = priced_catalog
	_service = TortugaService.new(_visit_catalog, bag, gold, _weapons)
	_inventory.changed.connect(_refresh)
	_wallet.balance_changed.connect(_on_balance_changed)
	_weapons.collection_changed.connect(_refresh)
	_previous_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_selected_id = &""
	_pending_options.clear()
	_set_feedback("")
	forge_popup.close()
	_frame.show()
	show()
	set_process(true)
	_tab = Tab.CRAFT
	_refresh_tabs(false)
	_refresh()
	_audio.play_menu_cue(_audio.MenuCue.SHOP_OPEN)
	_play_open_feedback()
	_focus_default()
	return true


## A normal close waits for a pending Forge choice. `force` is for teardown: it closes at once
## and returns that roll's payment, since the player can no longer pick a result.
func close_panel(force := false) -> void:
	if not visible:
		return
	if _work_in_progress and not force:
		_audio.play_menu_cue(_audio.MenuCue.ERROR)
		_set_feedback(TEXT.text("GAME_TEXT_0843"), hint_color)
		_show_hint("", "")
		InventoryMenuFx.shake(_action_hint)
		return
	if force:
		_portrait.cancel_forge()
		_set_work_in_progress(false)
	if not force and forge_popup.is_resolving():
		return
	if not _pending_options.is_empty():
		if not force:
			_audio.play_menu_cue(_audio.MenuCue.ERROR)
			forge_popup.show_leave_notice()
			return
		if _service != null:
			_service.refund_forge_roll()
		_pending_options.clear()
	if force:
		_finish_close()
		return
	if _is_closing:
		return
	_is_closing = true
	_set_room_drawn(true)
	_audio.play_menu_cue(_audio.MenuCue.SHOP_CLOSE)
	_kill_tween(_transition_tween)
	_embers.emitting = false
	_transition_tween = _make_tween()
	_transition_tween.set_parallel()
	_transition_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_transition_tween.tween_property(_frame, "modulate:a", 0.0, close_duration)
	_transition_tween.tween_property(
		_frame, "scale", Vector2.ONE * closed_frame_scale, close_duration
	)
	_transition_tween.tween_method(
		_set_ink_progress, _ink_progress(), INK_HIDDEN, ink_close_seconds
	)
	_transition_tween.chain().tween_callback(_finish_close)


func _set_tab(next_tab: Tab) -> void:
	if _work_in_progress or forge_popup.visible or _weapons == null:
		return
	var changed := next_tab != _tab
	_tab = next_tab
	_selected_id = &""
	_set_feedback("")
	_refresh_tabs(changed and visible and not _is_closing)
	_refresh()
	if changed and visible and not _is_closing:
		_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
		_slide_page_in(1 if _tab == Tab.FORGE else -1)


func _refresh_tabs(animate: bool) -> void:
	(craft_tab as InventoryMenuTabButton).set_active(_tab == Tab.CRAFT, animate)
	(forge_tab as InventoryMenuTabButton).set_active(_tab == Tab.FORGE, animate)
	_quote.text = craft_quote if _tab == Tab.CRAFT else forge_quote
	_section_title.text = TEXT.text(SECTION_TITLES[_tab])
	_cost_title.text = TEXT.text(COST_TITLES[_tab])
	_footnote.text = TEXT.text(FOOTNOTES[_tab])
	var active_tab := (craft_tab if _tab == Tab.CRAFT else forge_tab) as InventoryMenuTabButton
	_counter_icon.texture = active_tab.idle_icon
	_counter.tooltip_text = TEXT.text(COUNTER_TOOLTIPS[_tab])
	if animate:
		InventoryMenuFx.burst(craft_tab if _tab == Tab.CRAFT else forge_tab)


func _refresh() -> void:
	if _weapons == null or _inventory == null or _wallet == null:
		return
	_gold_label.text = InventoryMenuFormat.grouped(_wallet.get_balance())
	InventoryMenuFormat.fit_font_size(
		_gold_label, PURSE_TEXT_WIDTH_PIXELS, GOLD_FONT_SIZE, GOLD_MIN_FONT_SIZE
	)
	_gold_label.tooltip_text = (
		TEXT.text("GAME_TEXT_0038") % InventoryMenuFormat.grouped(_wallet.get_balance())
	)
	if _work_in_progress:
		return
	_collect_entries()
	_refresh_grid()
	_refresh_details()


func _collect_entries() -> void:
	_entries.clear()
	if _tab == Tab.CRAFT:
		for recipe: TortugaRecipe in _visit_catalog.recipes:
			if (
				recipe != null
				and recipe.weapon != null
				and _weapons.is_blueprint_unlocked(recipe.weapon.weapon_id)
			):
				_entries.append(recipe.weapon)
		_counter_label.text = "%d/%d" % [_entries.size(), _visit_catalog.recipes.size()]
	else:
		for weapon: WeaponInstance in _weapons.get_owned_weapons():
			if weapon != null and weapon.definition != null:
				_entries.append(weapon.definition)
		_counter_label.text = str(_entries.size())
	var still_listed := false
	for data: WeaponData in _entries:
		still_listed = still_listed or data.weapon_id == _selected_id
	if not still_listed:
		_selected_id = _entries[0].weapon_id if not _entries.is_empty() else &""


func _refresh_grid() -> void:
	var rows := maxi(MIN_VISIBLE_ROWS, ceili(float(_entries.size()) / grid_columns))
	var cell_count := rows * grid_columns
	while _slots.size() < cell_count:
		var slot := SLOT_SCENE.instantiate() as InventoryCatalogSlot
		grid.add_child(slot)
		slot.pressed.connect(_select_index.bind(_slots.size()))
		_slots.append(slot)
	for index in range(_slots.size()):
		var slot := _slots[index]
		slot.visible = index < cell_count
		if index >= _entries.size():
			slot.present_placeholder()
			continue
		var data := _entries[index]
		var owned := _weapons.is_weapon_owned(data.weapon_id)
		var equipped := _is_equipped(data.weapon_id)
		var badge: Texture2D = null
		if equipped:
			badge = UI_ICONS.EQUIPPED_BADGE
		elif _tab == Tab.CRAFT and owned:
			badge = UI_ICONS.CRAFTED_BADGE
		slot.present(data.icon, true, false, badge)
		slot.set_selected(data.weapon_id == _selected_id)
		slot.tooltip_text = (TEXT.text(data.display_name) + _state_suffix(data.weapon_id))
	_empty_label.text = TEXT.text(EMPTY_TEXTS[_tab])
	_empty_label.visible = _entries.is_empty()


func _state_suffix(weapon_id: StringName) -> String:
	if _is_equipped(weapon_id):
		return TEXT.text("GAME_TEXT_0007")
	if _tab == Tab.CRAFT:
		return (
			TEXT.text("GAME_TEXT_0006")
			if _weapons.is_weapon_owned(weapon_id)
			else TEXT.text("GAME_TEXT_0004")
		)
	var owned := _owned_instance(weapon_id)
	return (
		"  ·  "
		+ (
			TEXT.text(owned.forge.display_name)
			if owned.forge != null
			else TEXT.text("GAME_TEXT_0951")
		)
	)


func _select_index(index: int) -> void:
	if _work_in_progress or index >= _entries.size() or not _pending_options.is_empty():
		return
	var weapon_id := _entries[index].weapon_id
	if weapon_id == _selected_id:
		return
	_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
	_selected_id = weapon_id
	_set_feedback("")
	for slot_index in range(_slots.size()):
		_slots[slot_index].set_selected(
			slot_index < _entries.size() and _entries[slot_index].weapon_id == _selected_id
		)
	_refresh_details()
	InventoryMenuFx.pop(_big_icon, InventoryMenuFx.ICON_POP_FROM_SCALE)


func _refresh_details() -> void:
	if _work_in_progress:
		action.disabled = true
		return
	_clear_cost_grid()
	_cost_scroll.show()
	_crafted_summary.hide()
	_cost_title.text = TEXT.text(COST_TITLES[_tab])
	_footnote.text = TEXT.text(FOOTNOTES[_tab])
	var data := _selected_data()
	if data == null:
		_big_icon.texture = null
		_weapon_name.text = TEXT.text("GAME_TEXT_0563")
		_status_line.text = ""
		_details.set_weapon(null, null)
		action.text = (
			TEXT.text("GAME_TEXT_0253") if _tab == Tab.CRAFT else TEXT.text("GAME_TEXT_0380")
		)
		action.disabled = true
		_show_hint("", TEXT.text(EMPTY_TEXTS[_tab]))
		return
	var owned := _owned_instance(data.weapon_id)
	_big_icon.texture = data.icon
	_weapon_name.text = TEXT.text(data.display_name)
	_weapon_name.tooltip_text = TEXT.text(data.display_name)
	_status_line.text = _status_text(data, owned)
	_details.set_weapon(data, owned)
	if _tab == Tab.CRAFT:
		if owned != null:
			_cost_scroll.hide()
			_crafted_summary.show()
			_cost_title.text = TEXT.text("GAME_TEXT_0117")
			var equipped := _is_equipped(data.weapon_id)
			_crafted_status.text = (
				TEXT.text("GAME_TEXT_0280") if equipped else TEXT.text("GAME_TEXT_0643")
			)
			_crafted_guidance.text = (
				(TEXT.text("GAME_TEXT_0830") if equipped else TEXT.text("GAME_TEXT_0340"))
				+ TEXT.text("GAME_TEXT_0001")
			)
			_footnote.text = TEXT.text("GAME_TEXT_0259")
			action.text = TEXT.text("GAME_TEXT_0256")
			action.disabled = true
			_show_hint("", TEXT.text("GAME_TEXT_0119"))
			return
		var recipe := _visit_catalog.get_recipe(data.weapon_id)
		_fill_cost_grid(recipe.gold_cost, recipe.ingredients)
		action.text = TEXT.text("GAME_TEXT_0253")
		var missing := _missing_text(recipe.gold_cost, recipe.ingredients)
		action.disabled = not missing.is_empty()
		var promise := TEXT.text("GAME_TEXT_0586")
		if waive_craft_fee:
			promise = TEXT.text("GAME_TEXT_0845")
		_show_hint(missing, promise)
		return
	_fill_cost_grid(_visit_catalog.forge_gold_cost, _forge_ingredients())
	action.text = TEXT.text("GAME_TEXT_0380")
	var shortfall := _missing_text(_visit_catalog.forge_gold_cost, _forge_ingredients())
	action.disabled = not shortfall.is_empty()
	_show_hint(shortfall, TEXT.text("GAME_TEXT_0593"))


func _forge_ingredients() -> Array[TortugaIngredient]:
	return _service.get_forge_ingredients(_selected_id)


func _status_text(data: WeaponData, owned: WeaponInstance) -> String:
	var parts: PackedStringArray = []
	# The Forge tab leaves out the class so the effect name fits on one line.
	if _tab == Tab.CRAFT:
		parts.append(
			TEXT.text("WEAPON_CATEGORY_%s" % WeaponData.WeaponCategory.keys()[data.category])
		)
		parts.append(TEXT.text("GAME_TEXT_0256") if owned != null else TEXT.text("GAME_TEXT_0161"))
	elif owned != null:
		parts.append(
			(
				TEXT.text("GAME_TEXT_0386")
				+ (
					TEXT.text(owned.forge.display_name)
					if owned.forge != null
					else TEXT.text("None")
				)
			)
		)
	if _is_equipped(data.weapon_id):
		parts.append(TEXT.text("GAME_TEXT_0343"))
	return "  ·  ".join(parts)


## Lists what is still missing, e.g. "Missing 25 gold, 3 Crab Claw"; empty when affordable.
func _missing_text(gold_cost: int, ingredients: Array[TortugaIngredient]) -> String:
	var parts: PackedStringArray = []
	var gold_short := gold_cost - _wallet.get_balance()
	if gold_short > 0:
		parts.append(TEXT.text("GAME_TEXT_0038") % InventoryMenuFormat.grouped(gold_short))
	for ingredient: TortugaIngredient in ingredients:
		var have := _inventory.count_item(StringName(ingredient.item.item_id))
		if have < ingredient.amount:
			parts.append(
				"%d %s" % [ingredient.amount - have, TEXT.text(ingredient.item.display_name)]
			)
	return "" if parts.is_empty() else TEXT.text("GAME_TEXT_0504").join(parts)


func _fill_cost_grid(gold_cost: int, ingredients: Array[TortugaIngredient]) -> void:
	if gold_cost <= 0 and ingredients.is_empty():
		var free := Label.new()
		free.text = NO_COST_TEXT
		free.theme_type_variation = &"BodyLabel"
		_cost_grid.add_child(free)
		return
	if gold_cost > 0:
		_add_cost_chip(
			UI_ICONS.GOLD_COIN, TEXT.text("GAME_TEXT_0401"), _wallet.get_balance(), gold_cost
		)
	for ingredient: TortugaIngredient in ingredients:
		_add_cost_chip(
			ingredient.item.icon,
			TEXT.text(ingredient.item.display_name),
			_inventory.count_item(StringName(ingredient.item.item_id)),
			ingredient.amount
		)


func _add_cost_chip(texture: Texture2D, title: String, current: int, required: int) -> void:
	var chip := COST_SCENE.instantiate() as TortugaCostChip
	_cost_grid.add_child(chip)
	chip.set_cost(texture, title, current, required)


func _clear_cost_grid() -> void:
	for child in _cost_grid.get_children():
		_cost_grid.remove_child(child)
		child.queue_free()


func _on_action() -> void:
	if _work_in_progress or action.disabled or _selected_id.is_empty() or _service == null:
		return
	if _is_closing or forge_popup.visible:
		return
	var gold_cost := _visit_catalog.forge_gold_cost
	var ingredients := _forge_ingredients()
	if _tab == Tab.CRAFT:
		var recipe := _visit_catalog.get_recipe(_selected_id)
		if recipe == null:
			return
		gold_cost = recipe.gold_cost
		ingredients = recipe.ingredients
	if not _service.can_pay(gold_cost, ingredients):
		_audio.play_menu_cue(_audio.MenuCue.ERROR)
		_set_feedback(REFUSAL_MARK + TEXT.text("GAME_TEXT_0558"), refusal_color)
		_refresh_details()
		return
	_work_weapon_id = _selected_id
	_set_work_in_progress(true)
	_set_feedback(TEXT.text("FORGE_WORK_PREPARE"), hint_color)
	_show_hint("", "")
	if not _portrait.play_forge():
		_audio.play_menu_cue(_audio.MenuCue.ERROR)
		_set_work_in_progress(false)
		_set_feedback(TEXT.text("GAME_TEXT_0848"), refusal_color)
		_refresh()
	elif _tab == Tab.CRAFT:
		_weapon_reveal.warm_up(_selected_data())


func _end_fee_waiver() -> void:
	if not waive_craft_fee:
		return
	waive_craft_fee = false
	_visit_catalog = _catalog_after_waiver
	_service.catalog = _visit_catalog


func _set_work_in_progress(value: bool) -> void:
	_work_in_progress = value
	craft_tab.disabled = value
	forge_tab.disabled = value
	_back_button.disabled = value
	_debug_supplies.disabled = value
	if value:
		action.disabled = true
		_forge_progress_label.text = TEXT.text("GAME_TEXT_0844")
		_forge_progress.start()
		for slot in _slots:
			slot.disabled = true
	else:
		_forge_progress.stop()
		_big_icon.self_modulate = Color.WHITE


func _on_hammer_struck() -> void:
	if not _work_in_progress or not visible:
		return
	_set_feedback(TEXT.text("FORGE_WORK_HAMMER"), hint_color)
	_show_hint("", "")
	_audio.play_ui(HAMMER_SOUND, STRIKE_VOLUME_DB)
	_forge_progress.flare()
	InventoryMenuFx.burst(_big_icon)


func _complete_action() -> void:
	if not _work_in_progress or not visible or _service == null:
		return
	_set_work_in_progress(false)
	if _selected_id.is_empty() or _service == null or _is_closing:
		return
	if not _pending_options.is_empty():
		return
	if _tab == Tab.CRAFT:
		var crafted := _selected_data()
		var crafted_name := TEXT.text(crafted.display_name)
		var error := _service.craft(_work_weapon_id)
		if error.is_empty():
			completed_work_this_visit = true
			_set_feedback(SUCCESS_MARK + TEXT.text("GAME_TEXT_0035") % crafted_name, success_color)
			_end_fee_waiver()
			_refresh()
			# The reveal's weapon lands on this icon, so it stays empty until then.
			_big_icon.hide()
			_weapon_reveal.play(crafted, _big_icon)
			weapon_crafted.emit(_work_weapon_id)
		else:
			_audio.play_menu_cue(_audio.MenuCue.ERROR)
			_set_feedback(REFUSAL_MARK + error, refusal_color)
			_refresh()
			InventoryMenuFx.shake(action)
		return
	var weapon := _owned_instance(_work_weapon_id)
	var payment := _payment_text()
	_pending_options = _service.roll_forges(_work_weapon_id)
	if _pending_options.size() == FORGE_OPTION_COUNT and weapon != null:
		_frame.hide()
		forge_popup.show_choices(
			weapon, _pending_options, payment, _service.get_keep_cost(), _wallet.get_balance()
		)
		_audio.play_ui(HAMMER_SOUND, HAMMER_VOLUME_DB)
		_play_strike()
		return
	_pending_options.clear()
	# A roll that was paid but cannot be shown must not leave the service holding the payment.
	_service.refund_forge_roll()
	_audio.play_menu_cue(_audio.MenuCue.ERROR)
	_set_feedback(REFUSAL_MARK + TEXT.text("GAME_TEXT_0558"), refusal_color)
	_refresh()
	InventoryMenuFx.shake(action)


func _on_weapon_revealed() -> void:
	_big_icon.show()
	_play_strike(_big_icon)
	_focus_default()


func _choose_option(index: int) -> void:
	if index < 0 or index >= _pending_options.size() or _service == null:
		return
	var chosen := _pending_options[index]
	if not _service.apply_forge(_selected_id, chosen):
		_audio.play_menu_cue(_audio.MenuCue.ERROR)
		forge_popup.show_notice(TEXT.text("GAME_TEXT_0248"))
		forge_popup.allow_retry()
		return
	completed_work_this_visit = true
	_pending_options.clear()
	_set_forge_feedback("FORGE_APPLIED_FEEDBACK", chosen)
	_audio.play_ui(FORGE_APPLIED_SOUND, FORGE_APPLIED_VOLUME_DB)
	forge_popup.play_chosen(index)


func _keep_current_forge() -> void:
	if _pending_options.is_empty() or _service == null:
		return
	var weapon := _owned_instance(_selected_id)
	if weapon == null or not _service.keep_current_forge():
		_audio.play_menu_cue(_audio.MenuCue.ERROR)
		forge_popup.show_notice(TEXT.text("FORGE_KEEP_SHORT"))
		forge_popup.allow_retry()
		return
	completed_work_this_visit = true
	_pending_options.clear()
	_set_forge_feedback("FORGE_KEPT_FEEDBACK", weapon.forge)
	forge_popup.play_kept()


func _set_forge_feedback(key: String, forge: WeaponForge) -> void:
	var names := [TEXT.text(_selected_data().display_name), TEXT.text(forge.display_name)]
	_set_feedback(SUCCESS_MARK + TEXT.text(key) % names, success_color)


## Back to the counter once the popup has shown the result.
func _leave_forge_popup() -> void:
	forge_popup.close()
	_frame.show()
	_frame.modulate.a = 0.0
	_kill_tween(_transition_tween)
	_transition_tween = _make_tween()
	_transition_tween.tween_property(_frame, "modulate:a", 1.0, open_duration)
	_refresh()
	_play_strike(_big_icon)
	_focus_default()


func _payment_text() -> String:
	var parts: PackedStringArray = [
		TEXT.text("GAME_TEXT_0038") % InventoryMenuFormat.grouped(_visit_catalog.forge_gold_cost)
	]
	for ingredient: TortugaIngredient in _forge_ingredients():
		parts.append("%d %s" % [ingredient.amount, TEXT.text(ingredient.item.display_name)])
	return ", ".join(parts)


func _on_balance_changed(_balance: int, _change: int) -> void:
	_refresh()


func _on_debug_supplies() -> void:
	if _work_in_progress:
		return
	if not DEVELOPMENT_TOOLS.available() or _inventory == null or _wallet == null:
		return
	var items: Dictionary[String, BaseItem] = {}
	for recipe: TortugaRecipe in _visit_catalog.recipes:
		for ingredient: TortugaIngredient in recipe.forge_material_options:
			items[ingredient.item.item_id] = ingredient.item
		for ingredient: TortugaIngredient in recipe.ingredients:
			items[ingredient.item.item_id] = ingredient.item
	for ingredient: TortugaIngredient in _visit_catalog.forge_ingredients:
		items[ingredient.item.item_id] = ingredient.item
	for item: BaseItem in items.values():
		_inventory.add_item(item, debug_ingredient_amount)
	_wallet.add_gold(debug_gold_amount)
	_set_feedback(TEXT.text("GAME_TEXT_0299"), hint_color)
	_refresh()


## What blocks the action now beats the last trade's result, which beats the idle hint.
func _show_hint(reason: String, hint: String) -> void:
	if not reason.is_empty():
		_action_hint.text = REFUSAL_MARK + reason
		_action_hint.add_theme_color_override("font_color", refusal_color)
	elif not _feedback_text.is_empty():
		_action_hint.text = _feedback_text
		_action_hint.add_theme_color_override("font_color", _feedback_color)
	else:
		_action_hint.text = hint
		_action_hint.add_theme_color_override("font_color", hint_color)
	_action_hint.tooltip_text = _action_hint.text


func _set_feedback(text: String, color: Color = Color.WHITE) -> void:
	_feedback_text = text
	_feedback_color = color


func _selected_data() -> WeaponData:
	for data: WeaponData in _entries:
		if data.weapon_id == _selected_id:
			return data
	return null


func _owned_instance(weapon_id: StringName) -> WeaponInstance:
	for weapon: WeaponInstance in _weapons.get_owned_weapons():
		if (
			weapon != null
			and weapon.definition != null
			and weapon.definition.weapon_id == weapon_id
		):
			return weapon
	return null


func _is_equipped(weapon_id: StringName) -> bool:
	var equipped := _weapons.equipped if _weapons != null else null
	return (
		equipped != null
		and equipped.definition != null
		and equipped.definition.weapon_id == weapon_id
	)


func _focus_default() -> void:
	if not visible:
		return
	var index := -1
	for entry_index in range(_entries.size()):
		if _entries[entry_index].weapon_id == _selected_id:
			index = entry_index
			break
	var target: Control = _slots[index] if index >= 0 and index < _slots.size() else _back_button
	target.grab_focus.call_deferred()


func _play_open_feedback() -> void:
	_kill_tween(_transition_tween)
	_set_ink_progress(INK_HIDDEN)
	_frame.modulate.a = 0.0
	_frame.scale = Vector2.ONE * closed_frame_scale
	_embers.emitting = true
	_embers.restart()
	_transition_tween = _make_tween()
	_transition_tween.set_parallel()
	var ink := _transition_tween.tween_method(
		_set_ink_progress, INK_HIDDEN, INK_SHOWN, ink_open_seconds
	)
	ink.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var fade := _transition_tween.tween_property(_frame, "modulate:a", 1.0, open_duration)
	fade.set_delay(frame_open_delay)
	var grow := _transition_tween.tween_property(_frame, "scale", Vector2.ONE, open_duration)
	grow.set_delay(frame_open_delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_transition_tween.chain().tween_callback(_set_room_drawn.bind(false))
	InventoryMenuFx.stagger_in([craft_tab, forge_tab])
	InventoryMenuFx.stagger_in(_slots)
	InventoryMenuFx.pop(_big_icon, InventoryMenuFx.ICON_POP_FROM_SCALE, frame_open_delay)


func _slide_page_in(direction: int) -> void:
	_kill_tween(_page_tween)
	_page.position.x = page_slide_pixels * direction
	_page.modulate.a = 0.0
	_page_tween = _make_tween()
	_page_tween.set_parallel()
	_page_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_page_tween.tween_property(_page, "position:x", 0.0, page_switch_seconds)
	_page_tween.tween_property(_page, "modulate:a", 1.0, page_switch_seconds)
	InventoryMenuFx.stagger_in(_slots)


## Hammer strike: a short orange flash, plus sparks on `sparks_on` when it is on screen.
func _play_strike(sparks_on: Control = null) -> void:
	_kill_tween(_flash_tween)
	_strike_flash.modulate.a = strike_flash_alpha
	_flash_tween = _make_tween()
	_flash_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_flash_tween.tween_property(_strike_flash, "modulate:a", 0.0, strike_flash_seconds)
	if sparks_on != null and sparks_on.is_visible_in_tree():
		InventoryMenuFx.burst(sparks_on)
		InventoryMenuFx.pop(sparks_on, InventoryMenuFx.BADGE_POP_FROM_SCALE)


func _finish_close() -> void:
	_portrait.cancel_forge()
	_set_work_in_progress(false)
	_is_closing = false
	_set_room_drawn(true)
	_kill_tween(_transition_tween)
	_kill_tween(_page_tween)
	_kill_tween(_flash_tween)
	forge_popup.close()
	_weapon_reveal.close()
	_big_icon.show()
	_frame.show()
	_frame.modulate.a = 1.0
	_frame.scale = Vector2.ONE
	_page.position = Vector2.ZERO
	_page.modulate.a = 1.0
	_strike_flash.modulate.a = 0.0
	_set_ink_progress(INK_SHOWN)
	hide()
	set_process(false)
	_embers.emitting = false
	if is_instance_valid(_inventory) and _inventory.changed.is_connected(_refresh):
		_inventory.changed.disconnect(_refresh)
	if is_instance_valid(_wallet) and _wallet.balance_changed.is_connected(_on_balance_changed):
		_wallet.balance_changed.disconnect(_on_balance_changed)
	if is_instance_valid(_weapons) and _weapons.collection_changed.is_connected(_refresh):
		_weapons.collection_changed.disconnect(_refresh)
	_pending_options.clear()
	_entries.clear()
	_service = null
	_player = null
	_inventory = null
	_wallet = null
	_weapons = null
	_set_feedback("")
	Input.mouse_mode = _previous_mouse_mode
	var manager := get_node_or_null("/root/GameManager")
	if manager != null:
		manager.exit_inventory()
	panel_closed.emit()


## The open panel hides the whole room, which would still cost most of every frame to draw.
func _set_room_drawn(drawn: bool) -> void:
	get_viewport().disable_3d = not drawn


## Panel tweens keep running while the tree is paused and ignore hit-stop time scale.
func _make_tween() -> Tween:
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_ignore_time_scale(true)
	return tween


func _kill_tween(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()


func _update_frame_pivot() -> void:
	_frame.pivot_offset = _frame.size * CENTER_RATIO


func _set_ink_progress(progress: float) -> void:
	(_background.material as ShaderMaterial).set_shader_parameter(INK_PROGRESS_PARAM, progress)


func _ink_progress() -> float:
	var material := _background.material as ShaderMaterial
	return float(material.get_shader_parameter(INK_PROGRESS_PARAM))
