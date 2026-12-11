class_name SilasOrderBoard
extends Control
## The wanted notices pinned above the Sell grid, one per purchase order.

signal order_pressed(item_id: StringName)

const CARD_SCENE: PackedScene = preload("res://gameplay/merchant/silas_order_card.tscn")
const CARD_STEP_PIXELS := 162.0
## Each notice hangs a little crooked, as if pinned by hand.
const TILTS_RADIANS: Array[float] = [-0.03, 0.018, -0.014]

var _cards: Array[SilasOrderCard] = []


func present(orders: SilasPurchaseOrders, inventory: Inventory, selected_item_id: String) -> void:
	var list: Array[SilasPurchaseOrders.Order] = []
	if orders != null:
		list = orders.orders
	while _cards.size() < list.size():
		var card := CARD_SCENE.instantiate() as SilasOrderCard
		add_child(card)
		card.position.x = CARD_STEP_PIXELS * _cards.size()
		card.rotation = TILTS_RADIANS[_cards.size() % TILTS_RADIANS.size()]
		card.pressed.connect(func() -> void: order_pressed.emit(card.item_id))
		_cards.append(card)
	for index in _cards.size():
		var card := _cards[index]
		card.visible = index < list.size()
		if not card.visible:
			continue
		var order := list[index]
		var carried := inventory.count_item(StringName(order.item.item_id))
		card.present(order, carried, order.item.item_id == selected_item_id)


func stamp(item_id: StringName) -> void:
	for card: SilasOrderCard in _cards:
		if card.visible and card.item_id == item_id:
			InventoryMenuFx.burst(card)
			InventoryMenuFx.pop(card, InventoryMenuFx.STAGGER_FROM_SCALE)
