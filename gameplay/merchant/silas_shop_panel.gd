class_name SilasShopPanel
extends CanvasLayer
## Displays Silas's stock and delegates trades to MerchantTransactionService.

signal shop_closed
signal trade_completed
signal offer_bought(offer_id: StringName)
signal stock_reroll_requested

enum Tab { BUY, SELL, BUYBACK, PARCELS }

const TOUCH_SIZE := preload("res://ui/shared/touch_button_size.gd")
const DEVELOPMENT_TOOLS = preload("res://core/debug/development_tools.gd")
const ITEM_TEXT := preload("res://gameplay/merchant/silas_item_text.gd")
const SLOT_SCENE: PackedScene = preload("res://gameplay/merchant/silas_shop_slot.tscn")
const BUY_SOUND := preload("res://assets/audio/ui/shop_buy.wav")
const SELL_SOUND := preload("res://assets/audio/ui/shop_sell.wav")
const TRADE_VOLUME_DB := -9.0
## Matches the per-trade limit enforced by MerchantTransactionService.
const MAX_TRADE_QUANTITY := 99
const MIN_TRADE_QUANTITY := 1
const PREVIOUS_TAB_ACTION := &"ui_page_up"
const NEXT_TAB_ACTION := &"ui_page_down"
const CANCEL_ACTION := &"ui_cancel"
const INVENTORY_ACTION := &"inventory"
const MSEC_PER_SECOND := 1000.0
const SUCCESS_MARK := "✓ "
const REFUSAL_MARK := "✕ "
const SECTION_TITLES := {
	Tab.BUY: "SILAS_STOCK_HEADING",
	Tab.SELL: "Your goods",
	Tab.BUYBACK: "SILAS_BUYBACK_HEADING",
	Tab.PARCELS: "SILAS_PARCEL_HEADING",
}
const FOOTNOTES := {
	Tab.BUY: "New shores. Fresh salvage. Check back after your travels.",
	Tab.SELL: 'Goods marked "No deal" are not for Silas.',
	Tab.BUYBACK: "SILAS_BUYBACK_FOOTNOTE",
	Tab.PARCELS: "SILAS_PARCEL_FOOTNOTE",
}
const EMPTY_TEXTS := {
	Tab.BUY: "Silas has nothing on offer right now.",
	Tab.SELL: "Your bag is empty. Silas has nothing to haggle over.",
	Tab.BUYBACK: "SILAS_BUYBACK_EMPTY",
	Tab.PARCELS: "",
}
## The Sell grid gives up its top rows to the order notices.
const GRID_TOP_PIXELS := 162.0
const GRID_TOP_WITH_ORDERS_PIXELS := 304.0

@export_range(1, 8, 1) var grid_columns: int = 4
@export_multiline var buy_whisper: String = '"No names, no questions,\nno refunds."'
@export_multiline var sell_whisper: String = '"Let\'s see what fell\noff the boat..."'
@export_multiline var buyback_whisper: String = "SILAS_BUYBACK_WHISPER"
@export_multiline var parcel_whisper: String = "SILAS_PARCEL_WHISPER"

@export_group("Feedback Colors")
@export var success_color: Color = Color(0.66, 0.85, 0.58)
@export var refusal_color: Color = Color(0.95, 0.56, 0.5)
@export var hint_color: Color = Color(0.77, 0.61, 0.53)
@export var unaffordable_total_color: Color = Color(0.95, 0.47, 0.44)
@export var total_color: Color = Color(0.98, 0.93, 0.86)

@export_group("Interaction Feedback")
@export_range(0.05, 0.5, 0.01, "suffix:s") var close_duration: float = 0.2
@export_range(1.0, 1.3, 0.01) var back_button_lift: float = 1.08
## Ignores a second press this soon after a trade so a double click cannot repeat it.
@export_range(0.0, 1.0, 0.01, "suffix:s") var trade_repeat_guard_seconds: float = 0.18

var _catalog: MerchantCatalog
var _service: MerchantTransactionService
var _player: Player
var _inventory: Inventory
var _wallet: GoldWallet
var _current_tab: Tab = Tab.BUY
var _selected_offer_id: StringName = &""
var _selected_item_id: String = ""
var _quantity: int = 0
var _sell_entries: Array[SilasSellEntry] = []
var _orders: SilasPurchaseOrders
var _buyback := SilasBuybackLedger.new()
var _selected_sale: SilasBuybackLedger.Sale
var _slot_uis: Array[SilasShopSlot] = []
var _feedback_text: String = ""
var _feedback_color: Color = Color.WHITE
var _previous_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var _is_closing: bool = false
var _next_trade_msec: int = 0
var _parcels: SilasParcelState

@onready var gold_label: SilasPurseLabel = %GoldLabel
@onready var buy_tab: BaseButton = %BuyTab
@onready var sell_tab: BaseButton = %SellTab
@onready var buyback_tab: BaseButton = %BuybackTab
@onready var order_board: SilasOrderBoard = %OrderBoard
@onready var parcel_tab: BaseButton = %ParcelTab
@onready var parcel_shelf: SilasParcelShelf = %ParcelShelf
@onready var parcel_reveal: SilasParcelReveal = %ParcelReveal
@onready var item_scroll: ScrollContainer = %GridScroll
@onready var grid: GridContainer = %Grid
@onready var action_button: Button = %ActionButton
@onready var reroll_button: Button = %DebugReroll
@onready var toast_queue: TradeToastQueue = %TradeToastQueue
@onready var shipment_stamp: SilasShipmentStamp = %ShipmentStamp
@onready var _order_badge: Control = %OrderBadge
@onready var _motion: SilasShopMotion = %Motion
@onready var _parcel_odds: SilasParcelOdds = %ParcelOdds
@onready var _whisper: Label = %Whisper
@onready var _purse_coin: Control = %PurseCoin
@onready var _section_title: Label = %SectionTitle
@onready var _footnote: Label = %Footnote
@onready var _counter_label: Label = %CounterLabel
@onready var _empty_label: Label = %EmptyLabel
@onready var _big_icon: TextureRect = %BigIcon
@onready var _item_name: Label = %ItemName
@onready var _type_banner: Label = %TypeBanner
@onready var _owned_banner: Label = %OwnedBanner
@onready var _description: Label = %Description
@onready var _description_scroll: ScrollContainer = %DescriptionScroll
@onready var _effect_label: Label = %EffectLabel
@onready var _trade_row: Control = %TradeRow
@onready var _quantity_box: Control = %QuantityBox
@onready var _minus_button: Button = %MinusButton
@onready var _plus_button: Button = %PlusButton
@onready var _quantity_label: Label = %QuantityLabel
@onready var _quantity_presets: TradeQuantityPresets = %QuantityPresets
@onready var _total_label: Label = %TotalLabel
@onready var _unit_label: Label = %UnitLabel
@onready var _feedback: Label = %Feedback
@onready var _back_button: Button = %BackButton
@onready var _audio := get_node("/root/AudioManager")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	grid.columns = grid_columns
	buy_tab.pressed.connect(_set_tab.bind(Tab.BUY))
	sell_tab.pressed.connect(_set_tab.bind(Tab.SELL))
	buyback_tab.pressed.connect(_set_tab.bind(Tab.BUYBACK))
	order_board.order_pressed.connect(_on_order_pressed)
	parcel_tab.pressed.connect(_set_tab.bind(Tab.PARCELS))
	parcel_shelf.crate_selected.connect(_on_selection_changed)
	parcel_reveal.closed.connect(_on_reveal_closed)
	_minus_button.pressed.connect(_change_quantity.bind(-1))
	_plus_button.pressed.connect(_change_quantity.bind(1))
	_quantity_presets.quantity_selected.connect(
		func(value: int) -> void: _change_quantity(value - _quantity)
	)
	action_button.pressed.connect(_on_action_pressed)
	_back_button.pressed.connect(close_shop)
	_back_button.tooltip_text = (tr("Leave (%s)") % InventoryMenuFormat.action_key(CANCEL_ACTION))
	reroll_button.visible = DEVELOPMENT_TOOLS.available()
	reroll_button.pressed.connect(_on_debug_reroll_pressed)
	DEVELOPMENT_TOOLS.mount(self, tr("Silas shop"), reroll_button, func() -> bool: return visible)
	for button: Button in [_minus_button, _plus_button, action_button]:
		InventoryHoverFeedback.attach(button)
		TOUCH_SIZE.attach(button)
		_audio.bind_blocked_press(button)
	var menu_buttons: Array[BaseButton] = [buy_tab, sell_tab, buyback_tab, parcel_tab]
	for button: BaseButton in menu_buttons + [_back_button, action_button]:
		_audio.bind_menu_focus(button)
	InventoryHoverFeedback.attach(_back_button, null, back_button_lift)


func _input(event: InputEvent) -> void:
	if not visible or _is_closing:
		return
	if parcel_reveal.visible:
		# The cards stay on screen until the player has seen them.
		if event.is_action_pressed(CANCEL_ACTION) or event.is_action_pressed(INVENTORY_ACTION):
			parcel_reveal.advance()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(CANCEL_ACTION) or event.is_action_pressed(INVENTORY_ACTION):
		close_shop()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(PREVIOUS_TAB_ACTION) or event.is_action_pressed(NEXT_TAB_ACTION):
		var step := 1 if event.is_action_pressed(NEXT_TAB_ACTION) else -1
		_set_tab(wrapi(_current_tab + step, 0, Tab.size()) as Tab)
		_focus_default()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and visible:
		_refresh_tabs.call_deferred(false)
		_refresh.call_deferred()


func _exit_tree() -> void:
	_disconnect_observers()
	if visible:
		Input.mouse_mode = _previous_mouse_mode
		var manager := get_node_or_null("/root/GameManager")
		if manager != null:
			manager.exit_inventory()


func open_for(player: Player, catalog: MerchantCatalog) -> bool:
	if player == null or catalog == null or not catalog.validate().is_empty() or _is_closing:
		return false
	if visible:
		return false
	var manager := get_node_or_null("/root/GameManager")
	if manager == null or not manager.enter_inventory():
		return false
	var inventory := player.get_node_or_null("Inventory") as Inventory
	var wallet := manager.get("gold_wallet") as GoldWallet
	if inventory == null or wallet == null:
		manager.exit_inventory()
		return false

	_player = player
	_inventory = inventory
	_catalog = _visit_prices(catalog)
	_service = MerchantTransactionService.new(_catalog)
	_wallet = wallet
	_connect_observers()
	_previous_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_selected_offer_id = &""
	_selected_item_id = ""
	_quantity = 0
	_next_trade_msec = 0
	_buyback.clear()
	_selected_sale = null
	_orders = _current_orders()
	var progress := _progress()
	_parcels = progress.parcels if progress != null else SilasParcelState.new()
	parcel_reveal.dismiss()
	shipment_stamp.present(false)
	_set_feedback("")
	toast_queue.clear()
	show()
	gold_label.show_balance(_wallet.get_balance(), false)
	_current_tab = Tab.PARCELS if catalog.crate_price > 0 else Tab.BUY
	_refresh_tabs(false)
	_refresh()
	_play_open_feedback()
	_focus_default()
	return true


func close_shop() -> void:
	if not visible or _is_closing:
		return
	_is_closing = true
	_audio.play_menu_cue(_audio.MenuCue.SHOP_CLOSE)
	parcel_reveal.dismiss()
	_motion.play_close(close_duration, _finish_close)


## Replaces the open Buy stock (debug reroll). The selection survives if the offer remains.
func update_stock(stock: MerchantCatalog) -> void:
	if not visible or stock == null or not stock.validate().is_empty():
		return
	_catalog = _visit_prices(stock)
	_service = MerchantTransactionService.new(_catalog)
	_orders = _current_orders()
	_quantity = 0
	_set_feedback("")
	_set_tab(Tab.BUY)


func _progress() -> SilasProgressStore:
	return get_node_or_null("/root/SilasProgress") as SilasProgressStore


func _current_orders() -> SilasPurchaseOrders:
	var progress := _progress()
	return progress.get_purchase_orders() if progress != null else null


func _visit_prices(stock: MerchantCatalog) -> MerchantCatalog:
	if get_node("/root/GameManager").has_story_flag(BuildingDefinition.MERCHANT_FLAG):
		return stock.with_tent_discount()
	return stock


func _on_debug_reroll_pressed() -> void:
	if DEVELOPMENT_TOOLS.available():
		stock_reroll_requested.emit()


func _set_tab(tab: Tab) -> void:
	if _catalog == null or _inventory == null:
		return
	var changed := tab != _current_tab
	var direction := 1 if tab > _current_tab else -1
	_current_tab = tab
	if tab != Tab.BUY:
		shipment_stamp.present(false)
	_quantity = 0
	_set_feedback("")
	_refresh_tabs(changed and visible and not _is_closing)
	_refresh()
	if changed and visible and not _is_closing:
		_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
		_motion.slide_page_in(direction)
		InventoryMenuFx.stagger_in(_slot_uis)


func _refresh_tabs(animate: bool) -> void:
	var tabs: Array[BaseButton] = [buy_tab, sell_tab, buyback_tab, parcel_tab]
	for tab in tabs.size():
		(tabs[tab] as InventoryMenuTabButton).set_active(_current_tab == tab, animate)
	var whispers: Array[String] = [buy_whisper, sell_whisper, buyback_whisper, parcel_whisper]
	_whisper.text = whispers[_current_tab]
	_section_title.text = tr(SECTION_TITLES[_current_tab])
	_footnote.text = tr(FOOTNOTES[_current_tab])
	order_board.visible = _current_tab == Tab.SELL
	var crates := _current_tab == Tab.PARCELS
	parcel_shelf.visible = crates
	_parcel_odds.visible = crates
	item_scroll.visible = not crates
	_description_scroll.visible = not crates
	# Only the Buy page shares its heading line with the shipment stamp.
	_section_title.offset_right = 540.0 if _current_tab == Tab.BUY else 680.0
	item_scroll.offset_top = (
		GRID_TOP_WITH_ORDERS_PIXELS if _current_tab == Tab.SELL else GRID_TOP_PIXELS
	)
	_empty_label.offset_top = item_scroll.offset_top + 38.0
	_empty_label.offset_bottom = _empty_label.offset_top + 70.0
	if animate:
		InventoryMenuFx.burst(tabs[_current_tab])


func _refresh() -> void:
	if _catalog == null or _inventory == null or _wallet == null:
		return
	# Gold is set on open and animated by balance_changed; refreshing must not cut that short.
	_counter_label.text = "%d/%d" % [_used_bag_slots(), _inventory.slots.size()]
	_rebuild_grid()
	_refresh_details()
	_refresh_orders()


## Notices on the Sell tab, plus a mark on the tab when the bag can fill one.
func _refresh_orders() -> void:
	order_board.present(_orders, _inventory, _selected_item_id)
	var fillable := false
	if _orders != null:
		for order: SilasPurchaseOrders.Order in _orders.orders:
			var carried := _inventory.count_item(StringName(order.item.item_id))
			fillable = fillable or (order.remaining() > 0 and carried > 0)
	_order_badge.visible = fillable


func _on_order_pressed(item_id: StringName) -> void:
	if _inventory.count_item(item_id) > 0:
		_select_sell_item(String(item_id))
		return
	_audio.play_menu_cue(_audio.MenuCue.ERROR)
	var order := _orders.find(item_id)
	_set_feedback(
		REFUSAL_MARK + tr("SILAS_ORDER_NONE") % tr(order.item.display_name), refusal_color
	)
	_refresh_details()


func _rebuild_grid() -> void:
	var focus_owner := get_viewport().gui_get_focus_owner()
	var had_grid_focus := focus_owner != null and grid.is_ancestor_of(focus_owner)
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	_slot_uis.clear()

	if _current_tab == Tab.BUY:
		var offers := _catalog.get_buy_offers()
		if _find_buy_offer(_selected_offer_id) == null:
			_selected_offer_id = offers[0].offer_id if not offers.is_empty() else &""
			_quantity = 0
		for offer: MerchantOffer in offers:
			var slot := _add_slot()
			slot.present(offer.get_icon(), offer.trade_amount, offer.buy_price, _buy_state(offer))
			slot.tooltip_text = SilasTradeText.buy_tooltip(offer, _buy_state(offer))
			slot.pressed.connect(_select_buy_offer.bind(offer.offer_id))
	elif _current_tab == Tab.BUYBACK:
		_add_buyback_slots()
	elif _current_tab == Tab.PARCELS:
		parcel_shelf.present(_parcel_context(), _parcels)
	else:
		_sell_entries = SilasSellEntry.collect(_inventory, _catalog)
		if _find_sell_entry(_selected_item_id) == null:
			_selected_item_id = (
				_sell_entries[0].item.item_id if not _sell_entries.is_empty() else ""
			)
		for entry: SilasSellEntry in _sell_entries:
			var slot := _add_slot()
			var price := entry.offer.sell_price if entry.offer != null else 0
			var state := (
				SilasShopSlot.PriceState.NORMAL
				if entry.offer != null
				else SilasShopSlot.PriceState.REFUSED
			)
			if _premium_units(entry, 1) > 0:
				state = SilasShopSlot.PriceState.WANTED
				price = _orders.find(StringName(entry.item.item_id)).unit_price
			slot.present(entry.item.icon, entry.count, price, state)
			slot.tooltip_text = (
				(tr("%s  ·  %d carried") % [tr(entry.item.display_name), entry.count])
				if entry.offer != null
				else (tr("GAME_TEXT_0025") % tr(entry.item.display_name))
			)
			slot.pressed.connect(_select_sell_item.bind(entry.item.item_id))
	_empty_label.text = tr(EMPTY_TEXTS[_current_tab])
	_empty_label.visible = _slot_uis.is_empty() and _current_tab != Tab.PARCELS
	_update_slot_selection()
	if had_grid_focus:
		_focus_default()


func _add_buyback_slots() -> void:
	if not _buyback.entries.has(_selected_sale):
		_selected_sale = _buyback.entries[0] if not _buyback.entries.is_empty() else null
	for sale: SilasBuybackLedger.Sale in _buyback.entries:
		var slot := _add_slot()
		var state := (
			SilasShopSlot.PriceState.NORMAL
			if _wallet.can_afford(sale.gold)
			else SilasShopSlot.PriceState.UNAFFORDABLE
		)
		slot.present(sale.item.icon, sale.amount, sale.gold, state)
		slot.tooltip_text = "%s x%d" % [tr(sale.item.display_name), sale.amount]
		slot.pressed.connect(_select_sale.bind(sale))


func _select_sale(sale: SilasBuybackLedger.Sale) -> void:
	if sale == _selected_sale:
		return
	_selected_sale = sale
	_on_selection_changed()


func _premium_units(entry: SilasSellEntry, quantity: int) -> int:
	if _orders == null or entry.offer == null:
		return 0
	return _orders.premium_units(StringName(entry.item.item_id), quantity)


func _add_slot() -> SilasShopSlot:
	var slot := SLOT_SCENE.instantiate() as SilasShopSlot
	grid.add_child(slot)
	_slot_uis.append(slot)
	return slot


func _select_buy_offer(offer_id: StringName) -> void:
	if offer_id == _selected_offer_id:
		return
	_selected_offer_id = offer_id
	_on_selection_changed()


func _select_sell_item(item_id: String) -> void:
	if item_id == _selected_item_id:
		return
	_selected_item_id = item_id
	_on_selection_changed()


func _on_selection_changed() -> void:
	_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
	_quantity = 0
	_set_feedback("")
	_update_slot_selection()
	_refresh_details()
	_refresh_orders()
	InventoryMenuFx.pop(_big_icon, InventoryMenuFx.ICON_POP_FROM_SCALE)


func _update_slot_selection() -> void:
	for index in range(_slot_uis.size()):
		var selected := false
		if _current_tab == Tab.BUY:
			var offers := _catalog.get_buy_offers()
			selected = index < offers.size() and offers[index].offer_id == _selected_offer_id
		elif _current_tab == Tab.BUYBACK:
			selected = (
				index < _buyback.entries.size() and _buyback.entries[index] == _selected_sale
			)
		else:
			selected = (
				index < _sell_entries.size()
				and _sell_entries[index].item.item_id == _selected_item_id
			)
		_slot_uis[index].set_selected(selected)


func _refresh_details() -> void:
	if _current_tab == Tab.PARCELS:
		_show_parcel_details()
		return
	if _current_tab == Tab.BUY:
		var offer := _find_buy_offer(_selected_offer_id)
		if offer != null:
			_show_buy_details(offer)
			return
	elif _current_tab == Tab.BUYBACK:
		if _buyback.entries.has(_selected_sale):
			_show_buyback_details(_selected_sale)
			return
	else:
		var entry := _find_sell_entry(_selected_item_id)
		if entry != null:
			_show_sell_details(entry)
			return
	_show_empty_details()


func _show_buy_details(offer: MerchantOffer) -> void:
	var is_weapon := offer.kind == MerchantOffer.Kind.WEAPON
	var unique_purchase := offer.is_unique_purchase()
	_big_icon.texture = offer.get_icon()
	_set_name(offer.get_display_name())
	var weapons := _player.weapon_controller if _player != null else null
	_type_banner.text = SilasTradeText.offer_category(offer, weapons)
	var owned := _owned_amount(offer)
	_owned_banner.text = SilasTradeText.owned_banner(offer, owned)
	if offer.kind == MerchantOffer.Kind.ITEM:
		_set_item_details(offer.item)
	else:
		_set_description(ITEM_TEXT.offer_description(offer, is_weapon))
		_set_effect(SilasTradeText.offer_effect(offer, weapons))

	_quantity = offer.get_default_buy_quantity() if _quantity == 0 else _quantity
	var maximum := MIN_TRADE_QUANTITY if unique_purchase else _max_buy_quantity(offer)
	_quantity = clampi(_quantity, MIN_TRADE_QUANTITY, maxi(MIN_TRADE_QUANTITY, maximum))
	_trade_row.show()
	_quantity_box.visible = not unique_purchase
	_update_quantity_buttons(maximum)
	var total := offer.get_buy_price(_quantity)
	_total_label.text = InventoryMenuFormat.grouped(total)
	_unit_label.text = SilasTradeText.unit_price(offer.get_buy_price(1), offer.get_buy_amount(1))
	_total_label.add_theme_color_override(
		"font_color", unaffordable_total_color if not _wallet.can_afford(total) else total_color
	)
	action_button.show()
	if unique_purchase and owned > 0:
		# Owning it is a state, not a refusal: keep any purchase message visible.
		action_button.text = tr("Owned")
		action_button.disabled = true
		_show_hint("", tr("GAME_TEXT_0120"))
		return
	var reason := SilasTradeText.buy_block_reason(offer, _quantity, _inventory, _wallet)
	action_button.text = tr("Buy")
	action_button.disabled = not reason.is_empty()
	_show_hint(reason, SilasTradeText.receive(offer, _quantity))


func _show_sell_details(entry: SilasSellEntry) -> void:
	_big_icon.texture = entry.item.icon
	_set_name(tr(entry.item.display_name))
	_type_banner.text = _item_category(entry.item)
	_owned_banner.text = tr("Have %d") % entry.count
	_set_item_details(entry.item)
	if entry.offer == null:
		_trade_row.hide()
		action_button.show()
		action_button.text = tr("No deal")
		action_button.disabled = true
		_show_hint(tr("Silas won't touch this."), "")
		return
	var bundles := floori(float(entry.count) / float(entry.offer.trade_amount))
	var maximum := mini(MAX_TRADE_QUANTITY, bundles)
	_quantity = clampi(_quantity, MIN_TRADE_QUANTITY, maxi(MIN_TRADE_QUANTITY, maximum))
	_trade_row.show()
	_quantity_box.show()
	_update_quantity_buttons(maximum)
	var premium := _premium_units(entry, _quantity)
	_total_label.text = "+" + InventoryMenuFormat.grouped(_sale_gold(entry, _quantity))
	_total_label.add_theme_color_override(
		"font_color", success_color if premium > 0 else total_color
	)
	_unit_label.text = SilasTradeText.unit_price(entry.offer.sell_price, entry.offer.trade_amount)
	if premium > 0:
		var order := _orders.find(StringName(entry.item.item_id))
		_unit_label.text = tr("SILAS_ORDER_UNIT") % order.unit_price
	action_button.show()
	action_button.text = tr("Sell")
	var gold := _sale_gold(entry, _quantity)
	var reason := SilasTradeText.sell_block_reason(entry, bundles, gold, _wallet, _inventory)
	action_button.disabled = not reason.is_empty()
	_show_hint(reason, SilasTradeText.sale_hint(entry, _quantity, premium))


func _sale_gold(entry: SilasSellEntry, quantity: int) -> int:
	if _orders != null:
		return _orders.quote(entry.offer, quantity)
	return entry.offer.sell_price * quantity


func _show_buyback_details(sale: SilasBuybackLedger.Sale) -> void:
	_big_icon.texture = sale.item.icon
	_set_name(tr(sale.item.display_name))
	_type_banner.text = _item_category(sale.item)
	_owned_banner.text = tr("Have %d") % _inventory.count_item(StringName(sale.item.item_id))
	_set_item_details(sale.item)
	_trade_row.show()
	_quantity_box.hide()
	_quantity_presets.hide()
	_total_label.text = InventoryMenuFormat.grouped(sale.gold)
	_total_label.add_theme_color_override(
		"font_color", total_color if _wallet.can_afford(sale.gold) else unaffordable_total_color
	)
	_unit_label.text = tr("SILAS_BUYBACK_UNIT") % sale.amount
	var reason := ""
	if not _inventory.can_add_item(sale.item, sale.amount):
		reason = SilasTradeText.no_room_reason(sale.item, _inventory)
	else:
		reason = SilasTradeText.gold_reason(sale.gold, _wallet)
	action_button.show()
	action_button.text = tr("SILAS_BUYBACK_ACTION")
	action_button.disabled = not reason.is_empty()
	_show_hint(reason, tr("SILAS_BUYBACK_HINT"))


func _parcel_context() -> SilasParcels.Context:
	var discounted: bool = get_node("/root/GameManager").has_story_flag(
		BuildingDefinition.MERCHANT_FLAG
	)
	return SilasParcels.make_context(_progress(), _catalog, _player, _inventory, discounted)


func _show_parcel_details() -> void:
	var context := _parcel_context()
	var opened := _parcels.is_opened(parcel_shelf.selected)
	var left := 0
	for index in SilasParcels.CRATES_PER_SHIPMENT:
		left += int(not _parcels.is_opened(index))
	_big_icon.texture = (SilasParcelShelf.CHEST_OPENED if opened else SilasParcelShelf.CHEST_CLOSED)
	_set_name(tr("SILAS_PARCEL_NAME"))
	_type_banner.text = tr("SILAS_PARCEL_CARDS")
	_owned_banner.text = tr("SILAS_PARCEL_LEFT") % [left, SilasParcels.CRATES_PER_SHIPMENT]
	_parcel_odds.present(context, _parcels)
	_trade_row.show()
	_quantity_box.hide()
	_quantity_presets.hide()
	_total_label.text = InventoryMenuFormat.grouped(context.price)
	_total_label.add_theme_color_override(
		"font_color", total_color if _wallet.can_afford(context.price) else unaffordable_total_color
	)
	_unit_label.text = ""
	var reason := "" if opened else SilasTradeText.gold_reason(context.price, _wallet)
	action_button.show()
	action_button.text = tr("SILAS_PARCEL_OPEN")
	action_button.disabled = opened or not reason.is_empty()
	var hint := tr("SILAS_PARCEL_HINT")
	if opened:
		hint = tr("SILAS_PARCEL_ALL_OPENED" if left == 0 else "SILAS_PARCEL_EMPTIED")
	_show_hint(reason, hint)


func _open_parcel() -> void:
	var opening := SilasParcels.open(parcel_shelf.selected, _parcel_context(), _parcels, _wallet)
	if opening.result != MerchantTransactionService.Result.SUCCESS:
		_audio.play_menu_cue(_audio.MenuCue.ERROR)
		_set_feedback(REFUSAL_MARK + _service.get_result_message(opening.result), refusal_color)
		_refresh()
		InventoryMenuFx.shake(action_button)
		return
	var progress := _progress()
	if progress != null:
		progress.save_progress()
	_audio.play_ui(BUY_SOUND, TRADE_VOLUME_DB)
	_set_feedback("")
	_refresh()
	parcel_reveal.present(opening.rewards, _player.weapon_controller)
	trade_completed.emit()


func _on_reveal_closed() -> void:
	_refresh()
	InventoryMenuFx.pop(_purse_coin, InventoryMenuFx.BADGE_POP_FROM_SCALE)
	_focus_default()


func _show_empty_details() -> void:
	_big_icon.texture = null
	_set_name(tr("Nothing selected"))
	_type_banner.text = ""
	_owned_banner.text = ""
	var prompts: Array[String] = [
		"GAME_TEXT_0602", "Pick something to sell.", "SILAS_BUYBACK_EMPTY"
	]
	_set_description(tr(prompts[_current_tab]))
	_set_effect("")
	_trade_row.hide()
	action_button.hide()
	_show_hint("", "")


func _set_name(text: String) -> void:
	_item_name.text = text
	_item_name.tooltip_text = text


## The effect line shares the description's scroll area and takes no room when empty.
func _set_effect(text: String) -> void:
	_effect_label.text = text
	_effect_label.visible = not text.is_empty()


func _set_item_details(item: BaseItem) -> void:
	var multiplier := 1.0 if _player.potion == null else _player.potion.recovery_multiplier
	_set_description(ITEM_TEXT.description(item, multiplier))
	_set_effect(ITEM_TEXT.effect(item, _is_ammunition(item), multiplier))


func _set_description(text: String) -> void:
	var clean := text.strip_edges()
	_description.text = (clean if not clean.is_empty() else tr("No description."))
	_description_scroll.scroll_vertical = 0


## What blocks the action now beats the last trade's result, which beats the idle hint.
func _show_hint(reason: String, hint: String) -> void:
	if not reason.is_empty():
		_feedback.text = REFUSAL_MARK + reason
		_feedback.add_theme_color_override("font_color", refusal_color)
	elif not _feedback_text.is_empty():
		_feedback.text = _feedback_text
		_feedback.add_theme_color_override("font_color", _feedback_color)
	else:
		_feedback.text = hint
		_feedback.add_theme_color_override("font_color", hint_color)
	_feedback.tooltip_text = _feedback.text


func _set_feedback(text: String, color: Color = Color.WHITE) -> void:
	_feedback_text = text
	_feedback_color = color


func _update_quantity_buttons(maximum: int) -> void:
	_quantity_presets.visible = _quantity_box.visible
	_quantity_presets.set_maximum(maximum)
	_quantity_label.text = str(_quantity)
	_minus_button.disabled = _quantity <= MIN_TRADE_QUANTITY
	_plus_button.disabled = _quantity >= maximum
	_plus_button.tooltip_text = (
		tr("GAME_TEXT_0799") if _plus_button.disabled else tr("Trade one more")
	)


func _change_quantity(change: int) -> void:
	if change != 0:
		_audio.play_menu_cue(_audio.MenuCue.FOCUS)
	_quantity = clampi(_quantity + change, MIN_TRADE_QUANTITY, MAX_TRADE_QUANTITY)
	_set_feedback("")
	_refresh_details()


## Largest quantity the wallet and the bag can take, capped by the service limit; at least 1
## so the panel can still explain why one bundle is out of reach.
func _max_buy_quantity(offer: MerchantOffer) -> int:
	if offer.buy_price <= 0 or offer.item == null:
		return MIN_TRADE_QUANTITY
	return offer.get_max_buy_quantity(
		_wallet.get_balance(), _inventory.get_available_space(offer.item), MAX_TRADE_QUANTITY
	)


func _on_action_pressed() -> void:
	if _service == null or _player == null or _inventory == null or _is_closing:
		return
	if Time.get_ticks_msec() < _next_trade_msec:
		return
	_next_trade_msec = Time.get_ticks_msec() + int(trade_repeat_guard_seconds * MSEC_PER_SECOND)
	var quantity := _quantity
	if _current_tab == Tab.PARCELS:
		_open_parcel()
		return
	if _current_tab == Tab.BUYBACK:
		_buy_back()
		return
	if _current_tab == Tab.BUY:
		var offer := _find_buy_offer(_selected_offer_id)
		if offer == null:
			return
		var result := _service.purchase(
			offer.offer_id,
			_inventory,
			_wallet,
			_player.weapon_controller,
			quantity,
			_player.charm_registry
		)
		_finish_trade(result, offer, true, quantity)
		if result == MerchantTransactionService.Result.SUCCESS:
			offer_bought.emit(offer.offer_id)
		return
	var entry := _find_sell_entry(_selected_item_id)
	if entry == null or entry.offer == null:
		return
	var gold := _sale_gold(entry, quantity)
	var premium := _premium_units(entry, quantity)
	var sold := _service.sell(entry.offer.offer_id, _inventory, _wallet, quantity, _orders)
	if sold == MerchantTransactionService.Result.SUCCESS:
		_buyback.record(entry.item, entry.offer.trade_amount * quantity, gold, premium)
	_finish_trade(sold, entry.offer, false, quantity, gold)
	if sold == MerchantTransactionService.Result.SUCCESS and premium > 0:
		order_board.stamp(StringName(entry.item.item_id))


func _buy_back() -> void:
	var sale := _selected_sale
	var result := _buyback.buy_back(sale, _inventory, _wallet, _orders)
	if result != MerchantTransactionService.Result.SUCCESS:
		_audio.play_menu_cue(_audio.MenuCue.ERROR)
		_set_feedback(REFUSAL_MARK + _service.get_result_message(result), refusal_color)
		_refresh()
		InventoryMenuFx.shake(action_button)
		return
	var item_name := tr(sale.item.display_name)
	_audio.play_ui(BUY_SOUND, TRADE_VOLUME_DB)
	_set_feedback(SUCCESS_MARK + tr("SILAS_BUYBACK_DONE") % [sale.amount, item_name], success_color)
	_toast_trade(true, sale.amount, item_name, sale.gold)
	_refresh()
	InventoryMenuFx.burst(_big_icon)
	InventoryMenuFx.pop(_purse_coin, InventoryMenuFx.BADGE_POP_FROM_SCALE)
	trade_completed.emit()


func _finish_trade(
	result: MerchantTransactionService.Result,
	offer: MerchantOffer,
	was_purchase: bool,
	quantity: int,
	sale_gold: int = 0
) -> void:
	_quantity = 0
	if result != MerchantTransactionService.Result.SUCCESS:
		_audio.play_menu_cue(_audio.MenuCue.ERROR)
		_set_feedback(REFUSAL_MARK + _service.get_result_message(result), refusal_color)
		_refresh()
		InventoryMenuFx.shake(action_button)
		return
	_audio.play_ui(BUY_SOUND if was_purchase else SELL_SOUND, TRADE_VOLUME_DB)
	var amount := offer.get_buy_amount(quantity) if was_purchase else offer.trade_amount * quantity
	var gold := offer.get_buy_price(quantity) if was_purchase else sale_gold
	_set_feedback(
		(
			SUCCESS_MARK
			+ (tr("Bought") if was_purchase else tr("Sold"))
			+ " %d %s." % [amount, offer.get_display_name()]
		),
		success_color
	)
	_toast_trade(was_purchase, amount, offer.get_display_name(), gold)
	_refresh()
	InventoryMenuFx.burst(_big_icon)
	InventoryMenuFx.pop(_purse_coin, InventoryMenuFx.BADGE_POP_FROM_SCALE)
	trade_completed.emit()


func _toast_trade(was_purchase: bool, amount: int, item_name: String, gold: int) -> void:
	var verb := tr("Purchased") if was_purchase else tr("Sold")
	var sign_mark := "-" if was_purchase else "+"
	var gold_text := InventoryMenuFormat.grouped(gold)
	toast_queue.enqueue_success(
		"%s x%d %s  %s%s G" % [verb, amount, item_name, sign_mark, gold_text]
	)


func _find_buy_offer(offer_id: StringName) -> MerchantOffer:
	if _catalog == null or offer_id.is_empty():
		return null
	for offer: MerchantOffer in _catalog.get_buy_offers():
		if offer.offer_id == offer_id:
			return offer
	return null


func _find_sell_entry(item_id: String) -> SilasSellEntry:
	for entry: SilasSellEntry in _sell_entries:
		if entry.item.item_id == item_id:
			return entry
	return null


func _buy_state(offer: MerchantOffer) -> SilasShopSlot.PriceState:
	if offer.is_unique_purchase() and _owned_amount(offer) > 0:
		return SilasShopSlot.PriceState.OWNED
	if not _wallet.can_afford(offer.buy_price):
		return SilasShopSlot.PriceState.UNAFFORDABLE
	return SilasShopSlot.PriceState.NORMAL


func _owned_amount(offer: MerchantOffer) -> int:
	if offer.kind == MerchantOffer.Kind.WEAPON:
		var weapons := _player.weapon_controller if _player != null else null
		return 1 if weapons != null and weapons.is_weapon_owned(offer.weapon.weapon_id) else 0
	if offer.item.charm != null:
		return int(_player.charm_registry.is_owned(offer.item.charm.charm_id))
	return _inventory.count_item(StringName(offer.item.item_id))


func _used_bag_slots() -> int:
	var used := 0
	for slot: InventorySlot in _inventory.slots:
		if slot != null and not slot.is_empty():
			used += 1
	return used


func _item_category(item: BaseItem) -> String:
	return ITEM_TEXT.category(item, _player.weapon_controller if _player != null else null)


func _is_ammunition(item: BaseItem) -> bool:
	return ITEM_TEXT.is_ammunition(item, _player.weapon_controller if _player != null else null)


func _connect_observers() -> void:
	if _wallet != null and not _wallet.balance_changed.is_connected(_on_wallet_changed):
		_wallet.balance_changed.connect(_on_wallet_changed)
	if _inventory != null and not _inventory.changed.is_connected(_on_inventory_changed):
		_inventory.changed.connect(_on_inventory_changed)


func _disconnect_observers() -> void:
	if is_instance_valid(_wallet) and _wallet.balance_changed.is_connected(_on_wallet_changed):
		_wallet.balance_changed.disconnect(_on_wallet_changed)
	if is_instance_valid(_inventory) and _inventory.changed.is_connected(_on_inventory_changed):
		_inventory.changed.disconnect(_on_inventory_changed)


func _on_wallet_changed(balance: int, _change: int) -> void:
	if not visible:
		return
	gold_label.show_balance(balance, true)
	# Affordability marks on the grid and the action depend on the balance.
	_rebuild_grid()
	_refresh_details()
	_refresh_orders()


func _on_inventory_changed() -> void:
	if visible:
		_refresh()


func _focus_default() -> void:
	if not visible:
		return
	if _current_tab == Tab.PARCELS:
		parcel_shelf.get_selected_button().grab_focus()
		return
	var index := -1
	for slot_index in range(_slot_uis.size()):
		if _slot_uis[slot_index].is_selected():
			index = slot_index
			break
	var target: Control = _slot_uis[index] if index >= 0 else _back_button
	target.grab_focus()


func _play_open_feedback() -> void:
	_audio.play_menu_cue(_audio.MenuCue.SHOP_OPEN)
	_motion.play_open()
	InventoryMenuFx.stagger_in([buy_tab, sell_tab, buyback_tab, parcel_tab])
	InventoryMenuFx.stagger_in(_slot_uis)
	InventoryMenuFx.pop(_big_icon, InventoryMenuFx.ICON_POP_FROM_SCALE, _motion.frame_open_delay)


func _finish_close() -> void:
	_is_closing = false
	hide()
	toast_queue.clear()
	gold_label.stop()
	_motion.reset()
	Input.mouse_mode = _previous_mouse_mode
	_disconnect_observers()
	var manager := get_node_or_null("/root/GameManager")
	if manager != null:
		manager.exit_inventory()
	_player = null
	_inventory = null
	_catalog = null
	_service = null
	_wallet = null
	_sell_entries.clear()
	_buyback.clear()
	_selected_sale = null
	_orders = null
	_parcels = null
	_selected_offer_id = &""
	_selected_item_id = ""
	_quantity = 0
	_set_feedback("")
	shop_closed.emit()
