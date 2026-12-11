class_name CroakPanel
extends CanvasLayer
## Madame Croak's counter, laid out like the other shops on the pause Inventory's visual system.
##
## Brew turns materials into one bottle; Boost buys the next level of a permanent brew.
## CroakService owns every payment and grant; this panel only explains costs.

signal panel_closed

enum Tab { BREW, BOOST }

const TEXT := preload("res://ui/localization/game_text.gd")
const UI_ICONS := preload("res://ui/shared/ui_icons.gd")
const DEVELOPMENT_TOOLS = preload("res://core/debug/development_tools.gd")
const COST_SCENE: PackedScene = preload("res://gameplay/forge/tortuga_cost_chip.tscn")
const SLOT_SCENE: PackedScene = preload("res://gameplay/inventory/menu/catalog_slot.tscn")
const RECOLOR: Shader = preload("res://gameplay/croak/croak_recolor.gdshader")
const BREW_SOUND := preload("res://assets/audio/ui/potion_equip.wav")
const BOOST_SOUND := preload("res://assets/audio/ui/charm_awaken.wav")
const BREW_VOLUME_DB := -6.0
const BOOST_VOLUME_DB := -10.0
const MIN_VISIBLE_ROWS := 2
const PREVIOUS_TAB_ACTION := &"ui_page_up"
const NEXT_TAB_ACTION := &"ui_page_down"
const CANCEL_ACTION := &"ui_cancel"
const TOGGLE_ACTION := &"inventory"
const INK_PROGRESS_PARAM := &"progress"
const INK_HIDDEN := 0.0
const INK_SHOWN := 1.0
const CENTER_RATIO := 0.5
const PURSE_TEXT_WIDTH_PIXELS := 164.0
const GOLD_FONT_SIZE := 32
const GOLD_MIN_FONT_SIZE := 16
## Smaller than the shared chip so "Misty Swamp Weed" is not cut off.
const COST_NAME_FONT_SIZE := 17
const SUCCESS_MARK := "✓ "
const REFUSAL_MARK := "✕ "
## Slot frames and cost chips are shared art; these are the parts that take the violet accent.
const RECOLORED_SLOT_PARTS: Array[String] = ["%Frame", "%Selection"]

@export var catalog: CroakCatalog
@export_range(1, 8, 1) var grid_columns: int = 4

@export_group("Feedback Colors")
@export var success_color: Color = Color(0.66, 0.85, 0.58)
@export var refusal_color: Color = Color(0.95, 0.56, 0.5)
@export var hint_color: Color = Color(0.76, 0.66, 0.88)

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
@export_range(0.0, 1.0, 0.01) var brew_flash_alpha: float = 0.28
@export_range(0.05, 1.0, 0.01, "suffix:s") var brew_flash_seconds: float = 0.36

@export_group("Debug Supplies")
@export_range(1, 99, 1) var debug_ingredient_amount: int = 10
@export_range(1, 9999, 1) var debug_gold_amount: int = 500

var _inventory: Inventory
var _wallet: GoldWallet
var _service: CroakService
var _recolor_material: ShaderMaterial
var _tab: Tab = Tab.BREW
var _selected: int = 0
var _slots: Array[InventoryCatalogSlot] = []
var _feedback_text: String = ""
var _previous_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var _is_closing: bool = false
var _transition_tween: Tween
var _page_tween: Tween
var _flash_tween: Tween

@onready var brew_tab: BaseButton = %BrewTab
@onready var boost_tab: BaseButton = %BoostTab
@onready var grid: GridContainer = %Grid
@onready var action: Button = %ActionButton
@onready var _background: TextureRect = %Background
@onready var _frame: Control = %Frame
@onready var _page: Control = %Page
@onready var _bubbles: CPUParticles2D = %Bubbles
@onready var _flash: ColorRect = %BrewFlash
@onready var _quote: Label = %Quote
@onready var _gold_label: Label = %GoldLabel
@onready var _section_title: Label = %SectionTitle
@onready var _counter: Control = %Counter
@onready var _counter_icon: TextureRect = %CounterIcon
@onready var _counter_label: Label = %CounterLabel
@onready var _cost_title: Label = %CostTitle
@onready var _cost_grid: GridContainer = %CostGrid
@onready var _footnote: Label = %Footnote
@onready var _big_icon: TextureRect = %BigIcon
@onready var _entry_name: Label = %EntryName
@onready var _status_line: Label = %StatusLine
@onready var _description: Label = %Description
@onready var _action_hint: Label = %ActionHint
@onready var _back_button: Button = %BackButton
@onready var _debug_supplies: Button = %DebugSupplies
@onready var _audio := get_node("/root/AudioManager")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	grid.columns = grid_columns
	_recolor_material = ShaderMaterial.new()
	_recolor_material.shader = RECOLOR
	for tab: BaseButton in [brew_tab, boost_tab]:
		(tab.get_node("%Banner") as CanvasItem).material = _recolor_material
	brew_tab.pressed.connect(_set_tab.bind(Tab.BREW))
	boost_tab.pressed.connect(_set_tab.bind(Tab.BOOST))
	action.pressed.connect(_on_action)
	action.material = _recolor_material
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
		self, TEXT.text("CROAK_DEBUG_SECTION"), _debug_supplies, func() -> bool: return visible
	)
	InventoryHoverFeedback.attach(action)
	for button: BaseButton in [action, brew_tab, boost_tab, _back_button]:
		_audio.bind_menu_focus(button)
		_audio.bind_blocked_press(button)
	InventoryHoverFeedback.attach(_back_button, null, back_button_lift)
	_frame.resized.connect(_update_frame_pivot)
	_update_frame_pivot()


func _input(event: InputEvent) -> void:
	if not visible or _is_closing:
		return
	if event.is_action_pressed(CANCEL_ACTION) or event.is_action_pressed(TOGGLE_ACTION):
		close_panel()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(PREVIOUS_TAB_ACTION) or event.is_action_pressed(NEXT_TAB_ACTION):
		_set_tab(Tab.BOOST if _tab == Tab.BREW else Tab.BREW)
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
	if bag == null or gold == null:
		manager.exit_inventory()
		return false
	_inventory = bag
	_wallet = gold
	_service = CroakService.new(manager, player, bag, gold)
	_inventory.changed.connect(_refresh)
	_wallet.balance_changed.connect(_on_balance_changed)
	_previous_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_tab = Tab.BREW
	_selected = 0
	_feedback_text = ""
	show()
	_refresh_tabs(false)
	_refresh()
	_play_open_feedback()
	_focus_default()
	return true


## `force` is for teardown: it closes at once, without the transition.
func close_panel(force := false) -> void:
	if not visible:
		return
	if force:
		_finish_close()
		return
	if _is_closing:
		return
	_is_closing = true
	_audio.play_menu_cue(_audio.MenuCue.BACK)
	_kill_tween(_transition_tween)
	_bubbles.emitting = false
	_transition_tween = _make_tween()
	_transition_tween.set_parallel()
	_transition_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_transition_tween.tween_property(_frame, "modulate:a", 0.0, close_duration)
	_transition_tween.tween_property(
		_frame, "scale", Vector2.ONE * closed_frame_scale, close_duration
	)
	_transition_tween.tween_method(_set_ink_progress, INK_SHOWN, INK_HIDDEN, ink_close_seconds)
	_transition_tween.chain().tween_callback(_finish_close)


func _set_tab(next_tab: Tab) -> void:
	if _service == null or next_tab == _tab:
		return
	_tab = next_tab
	_selected = 0
	_feedback_text = ""
	_refresh_tabs(not _is_closing)
	_refresh()
	_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
	_slide_page_in(1 if _tab == Tab.BOOST else -1)


func _refresh_tabs(animate: bool) -> void:
	var brewing := _tab == Tab.BREW
	(brew_tab as InventoryMenuTabButton).set_active(brewing, animate)
	(boost_tab as InventoryMenuTabButton).set_active(not brewing, animate)
	_quote.text = TEXT.text("CROAK_QUOTE_BREW" if brewing else "CROAK_QUOTE_BOOST")
	_section_title.text = TEXT.text("CROAK_SECTION_BREW" if brewing else "CROAK_SECTION_BOOST")
	_footnote.text = TEXT.text("CROAK_FOOTNOTE_BREW" if brewing else "CROAK_FOOTNOTE_BOOST")
	var active_tab := (brew_tab if brewing else boost_tab) as InventoryMenuTabButton
	_counter_icon.texture = active_tab.idle_icon
	_counter.tooltip_text = TEXT.text(
		"CROAK_COUNTER_BREW" if brewing else "CROAK_COUNTER_BOOST"
	)
	if animate:
		InventoryMenuFx.burst(active_tab)


func _refresh() -> void:
	if _service == null:
		return
	_gold_label.text = InventoryMenuFormat.grouped(_wallet.get_balance())
	InventoryMenuFormat.fit_font_size(
		_gold_label, PURSE_TEXT_WIDTH_PIXELS, GOLD_FONT_SIZE, GOLD_MIN_FONT_SIZE
	)
	_gold_label.tooltip_text = (
		TEXT.text("GAME_TEXT_0038") % InventoryMenuFormat.grouped(_wallet.get_balance())
	)
	_refresh_grid()
	_refresh_counter()
	for child in _cost_grid.get_children():
		_cost_grid.remove_child(child)
		child.queue_free()
	if _tab == Tab.BREW:
		_show_recipe(catalog.recipes[_selected])
	else:
		_show_upgrade(catalog.upgrades[_selected])


func _entry_count() -> int:
	return catalog.recipes.size() if _tab == Tab.BREW else catalog.upgrades.size()


func _refresh_grid() -> void:
	var rows := maxi(MIN_VISIBLE_ROWS, ceili(float(_entry_count()) / grid_columns))
	var cell_count := rows * grid_columns
	while _slots.size() < cell_count:
		var slot := SLOT_SCENE.instantiate() as InventoryCatalogSlot
		grid.add_child(slot)
		for part: String in RECOLORED_SLOT_PARTS:
			(slot.get_node(part) as CanvasItem).material = _recolor_material
		slot.pressed.connect(_select_index.bind(_slots.size()))
		_slots.append(slot)
	for index in range(_slots.size()):
		var slot := _slots[index]
		slot.visible = index < cell_count
		if index >= _entry_count():
			slot.present_placeholder()
			continue
		if _tab == Tab.BREW:
			var recipe := catalog.recipes[index]
			slot.present(recipe.potion.icon, true)
			slot.tooltip_text = TEXT.text(recipe.potion.display_name)
		else:
			var upgrade := catalog.upgrades[index]
			var maxed := _service.next_step(upgrade) == null
			slot.present(upgrade.icon, true, false, UI_ICONS.EQUIPPED_BADGE if maxed else null)
			slot.tooltip_text = TEXT.text(upgrade.title)
		slot.set_selected(index == _selected)


## Brew counts what can be made right now; Boost counts the levels already drunk.
func _refresh_counter() -> void:
	var done := 0
	var total := 0
	if _tab == Tab.BREW:
		for recipe: CroakRecipe in catalog.recipes:
			total += 1
			done += int(_service.check_brew(recipe) == CroakService.Result.OK)
	else:
		for upgrade: CroakUpgrade in catalog.upgrades:
			total += upgrade.steps.size()
			done += _service.level(upgrade)
	_counter_label.text = "%d/%d" % [done, total]


func _select_index(index: int) -> void:
	if index >= _entry_count() or _is_closing:
		return
	_selected = index
	_feedback_text = ""
	_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
	_refresh()
	InventoryMenuFx.pop(_big_icon, InventoryMenuFx.ICON_POP_FROM_SCALE)


func _show_recipe(recipe: CroakRecipe) -> void:
	var potion := recipe.potion
	var kind := potion.potion_kind
	_big_icon.texture = potion.icon
	_entry_name.text = TEXT.text(potion.display_name)
	_status_line.text = (
		TEXT.text("CROAK_CARRIED")
		% [_inventory.count_potions(kind), _inventory.get_potion_capacity(kind)]
	)
	_description.text = TEXT.text(potion.description)
	_cost_title.text = TEXT.text("CROAK_COST_BREW")
	_fill_costs(recipe.gold_cost, recipe.materials)
	action.text = TEXT.text("CROAK_ACTION_BREW")
	var result := _service.check_brew(recipe)
	action.disabled = result != CroakService.Result.OK
	_show_hint(_refusal_text(result), TEXT.text("CROAK_HINT_BREW"))


func _show_upgrade(upgrade: CroakUpgrade) -> void:
	var reached := _service.level(upgrade)
	var step := _service.next_step(upgrade)
	_big_icon.texture = upgrade.icon
	_entry_name.text = TEXT.text(upgrade.title)
	_status_line.text = TEXT.text("CROAK_LEVEL") % [reached, upgrade.steps.size()]
	_description.text = (
		TEXT.text(upgrade.effect) % upgrade.amount + "\n" + TEXT.text("CROAK_PERMANENT")
	)
	var result := _service.check_upgrade(upgrade)
	action.disabled = result != CroakService.Result.OK
	if step == null:
		_cost_title.text = TEXT.text("CROAK_COST_DONE")
		action.text = TEXT.text("CROAK_ACTION_MAXED")
		_show_hint("", TEXT.text("CROAK_HINT_MAXED"))
		return
	_cost_title.text = TEXT.text("CROAK_COST_BOOST") % (reached + 1)
	_fill_costs(step.gold_cost, step.materials)
	action.text = TEXT.text("CROAK_ACTION_BOOST")
	_show_hint(_refusal_text(result), TEXT.text("CROAK_HINT_BOOST"))


func _fill_costs(gold_cost: int, materials: Dictionary[BaseItem, int]) -> void:
	if gold_cost > 0:
		_add_cost_chip(
			UI_ICONS.GOLD_COIN,
			TEXT.text("GAME_TEXT_0401"),
			_wallet.get_balance(),
			_service.price(gold_cost)
		)
	for item: BaseItem in materials:
		_add_cost_chip(
			item.icon,
			TEXT.text(item.display_name),
			_inventory.count_item(item.item_id),
			materials[item]
		)


func _add_cost_chip(texture: Texture2D, title: String, current: int, required: int) -> void:
	var chip := COST_SCENE.instantiate() as TortugaCostChip
	_cost_grid.add_child(chip)
	chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_label := chip.get_node("%Name") as Label
	name_label.add_theme_font_size_override("font_size", COST_NAME_FONT_SIZE)
	chip.set_cost(texture, title, current, required)


## Empty when the action is allowed. The cost chips already show what exactly is short.
func _refusal_text(result: CroakService.Result) -> String:
	match result:
		CroakService.Result.CARRY_FULL:
			return TEXT.text("CROAK_CARRY_FULL")
		CroakService.Result.BAG_FULL:
			return TEXT.text("CROAK_BAG_FULL")
		CroakService.Result.NO_MATERIALS:
			return TEXT.text("CROAK_NO_MATERIALS")
		CroakService.Result.NO_GOLD:
			return TEXT.text("CROAK_NO_GOLD")
	return ""


## What blocks the action now beats the last result, which beats the idle hint.
func _show_hint(reason: String, hint: String) -> void:
	var color := hint_color
	if not _feedback_text.is_empty():
		_action_hint.text = _feedback_text
		color = success_color
	elif not reason.is_empty():
		_action_hint.text = REFUSAL_MARK + reason
		color = refusal_color
	else:
		_action_hint.text = hint
	_action_hint.add_theme_color_override("font_color", color)
	_action_hint.tooltip_text = _action_hint.text


func _on_action() -> void:
	if action.disabled or _service == null or _is_closing:
		return
	var brewing := _tab == Tab.BREW
	var result: CroakService.Result
	var message := ""
	if brewing:
		var recipe := catalog.recipes[_selected]
		message = TEXT.text("CROAK_BREWED") % TEXT.text(recipe.potion.display_name)
		result = _service.brew(recipe)
	else:
		var upgrade := catalog.upgrades[_selected]
		message = TEXT.text("CROAK_BOOSTED") % (TEXT.text(upgrade.effect) % upgrade.amount)
		result = _service.cook(upgrade)
	if result != CroakService.Result.OK:
		_audio.play_menu_cue(_audio.MenuCue.ERROR)
		_refresh()
		InventoryMenuFx.shake(action)
		return
	_feedback_text = SUCCESS_MARK + message
	_refresh()
	_audio.play_ui(
		BREW_SOUND if brewing else BOOST_SOUND,
		BREW_VOLUME_DB if brewing else BOOST_VOLUME_DB
	)
	_play_brew_flash()


func _on_balance_changed(_balance: int, _change: int) -> void:
	_refresh()


func _on_debug_supplies() -> void:
	if not DEVELOPMENT_TOOLS.available() or _service == null:
		return
	var items: Dictionary[BaseItem, bool] = {}
	for recipe: CroakRecipe in catalog.recipes:
		for item: BaseItem in recipe.materials:
			items[item] = true
	for item: BaseItem in items:
		_inventory.add_item(item, debug_ingredient_amount)
	_wallet.add_gold(debug_gold_amount)


func _focus_default() -> void:
	if visible and _selected < _slots.size():
		_slots[_selected].grab_focus.call_deferred()


func _play_open_feedback() -> void:
	_kill_tween(_transition_tween)
	_set_ink_progress(INK_HIDDEN)
	_frame.modulate.a = 0.0
	_frame.scale = Vector2.ONE * closed_frame_scale
	_bubbles.emitting = true
	_bubbles.restart()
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
	InventoryMenuFx.stagger_in([brew_tab, boost_tab])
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


func _play_brew_flash() -> void:
	_kill_tween(_flash_tween)
	_flash.modulate.a = brew_flash_alpha
	_flash_tween = _make_tween()
	_flash_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_flash_tween.tween_property(_flash, "modulate:a", 0.0, brew_flash_seconds)
	InventoryMenuFx.burst(_big_icon)
	InventoryMenuFx.pop(_big_icon, InventoryMenuFx.BADGE_POP_FROM_SCALE)


func _finish_close() -> void:
	_is_closing = false
	_kill_tween(_transition_tween)
	_kill_tween(_page_tween)
	_kill_tween(_flash_tween)
	_frame.modulate.a = 1.0
	_frame.scale = Vector2.ONE
	_page.position = Vector2.ZERO
	_page.modulate.a = 1.0
	_flash.modulate.a = 0.0
	_set_ink_progress(INK_SHOWN)
	hide()
	_bubbles.emitting = false
	if is_instance_valid(_inventory) and _inventory.changed.is_connected(_refresh):
		_inventory.changed.disconnect(_refresh)
	if is_instance_valid(_wallet) and _wallet.balance_changed.is_connected(_on_balance_changed):
		_wallet.balance_changed.disconnect(_on_balance_changed)
	_service = null
	_inventory = null
	_wallet = null
	Input.mouse_mode = _previous_mouse_mode
	var manager := get_node_or_null("/root/GameManager")
	if manager != null:
		manager.exit_inventory()
	panel_closed.emit()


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
