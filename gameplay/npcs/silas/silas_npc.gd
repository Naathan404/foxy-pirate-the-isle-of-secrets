class_name SilasNpc
extends BaseNpc

## A stationary merchant who opens for dialogue and closes after the shop farewell.

enum DialogueIntent { NONE, OPEN_FIRST_SHOP, OPEN_RETURNING_SHOP, CLOSE }
enum PresentationState { CLOSED, OPENING, OPEN, CLOSING }

const SHOP_PANEL_SCENE: PackedScene = preload("res://gameplay/merchant/silas_shop_panel.tscn")
const GREETING_CHANNEL := &"greeting"
const SHIPMENT_CHANNEL := &"shipment"
const FAREWELL_CHANNEL := &"farewell"

@export_group("Silas Merchant")
@export var data: SilasNpcData
@export var catalog: MerchantCatalog
## Optional: use a panel already placed in the scene. Otherwise Silas creates one.
@export var shop_panel_path: NodePath

var _shop_panel: SilasShopPanel
var _dialogue_intent := DialogueIntent.NONE
var _presentation_state := PresentationState.CLOSED
var _active_interactor: Player
var _opening_player_was_blocked := false
var _pending_timeline := ""
var _stock_random := RandomNumberGenerator.new()
var _visit_stock: MerchantCatalog
var _visit_new_shipment := false
@onready var sprite: AnimatedSprite3D = $Visual/AnimatedSprite3D


func _ready() -> void:
	if data == null or catalog == null:
		push_error("SilasNpc: NPC data or merchant catalog is missing")
		set_physics_process(false)
		return
	var catalog_errors := catalog.validate()
	if not catalog_errors.is_empty():
		push_error("SilasNpc: invalid merchant catalog:\n%s" % "\n".join(catalog_errors))
		set_physics_process(false)
		return
	_stock_random.randomize()
	super()
	_shop_panel = _resolve_shop_panel()
	if _shop_panel == null:
		push_error("SilasNpc: could not create shop panel")
		return
	for animation: StringName in [&"idle_close", &"open", &"idle_open", &"close"]:
		if not sprite.sprite_frames.has_animation(animation):
			push_error("SilasNpc: missing sprite animation: %s" % animation)
			return
	sprite.animation_finished.connect(_on_sprite_animation_finished)
	sprite.play(&"idle_close")
	_shop_panel.shop_closed.connect(_on_shop_closed)
	_shop_panel.stock_reroll_requested.connect(reroll_shop_stock)
	dialogue_finished.connect(_on_dialogue_finished)


func _resolve_shop_panel() -> SilasShopPanel:
	if not shop_panel_path.is_empty():
		var placed_panel := get_node_or_null(shop_panel_path) as SilasShopPanel
		if placed_panel != null:
			return placed_panel
	var ancestor := get_parent()
	while ancestor != null and ancestor != get_tree().root:
		var nearby_panel := ancestor.get_node_or_null("SilasShopPanel") as SilasShopPanel
		if nearby_panel != null:
			return nearby_panel
		ancestor = ancestor.get_parent()
	var panel := SHOP_PANEL_SCENE.instantiate() as SilasShopPanel
	if panel == null:
		return null
	panel.name = "SilasShopPanel"
	add_child(panel)
	return panel


func get_npc_data() -> NpcData:
	return data


func _get_dialogue_preload_paths() -> Array[String]:
	var paths: Array[String] = [
		data.dialogue_timeline, data.greeting_timeline, data.farewell_timeline
	]
	paths.append_array(data.returning_timelines)
	paths.append_array(data.shipment_timelines)
	paths.append_array(data.farewell_timelines)
	var unique_paths: Array[String] = []
	for path in paths:
		if not path.is_empty() and not unique_paths.has(path):
			unique_paths.append(path)
	return unique_paths


func _focus_dialogue_camera(interactor: Player) -> void:
	# The greeting already focused the camera. Farewell must not focus it again
	# while the greeting's restore tween may still be running.
	if _dialogue_intent == DialogueIntent.CLOSE:
		return
	super(interactor)


func play_directional_animation(action: StringName, restart: bool = false) -> bool:
	if action != &"idle" and action != &"walk":
		return false
	if not is_instance_valid(visual.animation_player):
		return false
	if visual.animation_player.assigned_animation == action and not restart:
		return true
	visual.animation_player.play(action)
	return true


func _on_interaction_requested(interactor: Player) -> void:
	if (
		_shop_panel == null
		or _shop_panel.visible
		or is_talking
		or _presentation_state != PresentationState.CLOSED
	):
		return
	interaction_requested.emit(interactor)
	_active_interactor = interactor
	var progress := get_node_or_null("/root/SilasProgress") as SilasProgressStore
	var first_meeting := progress == null or not progress.has_met_silas()
	_prepare_visit_stock(interactor, progress)
	_dialogue_intent = (
		DialogueIntent.OPEN_FIRST_SHOP if first_meeting else DialogueIntent.OPEN_RETURNING_SHOP
	)
	_pending_timeline = data.dialogue_timeline if first_meeting else data.greeting_timeline
	if not first_meeting and progress != null:
		_pending_timeline = progress.next_dialogue_path(
			SHIPMENT_CHANNEL if _visit_new_shipment else GREETING_CHANNEL,
			data.shipment_timelines if _visit_new_shipment else data.returning_timelines,
			data.greeting_timeline
		)
	_opening_player_was_blocked = interactor.blocked
	interactor.blocked = true
	_hold_player_idle(interactor)
	interaction_area.set_interaction_enabled(false)
	_presentation_state = PresentationState.OPENING
	sprite.play(&"open")


func _on_sprite_animation_finished() -> void:
	match _presentation_state:
		PresentationState.OPENING:
			_finish_opening()
		PresentationState.CLOSING:
			_finish_closing()


func _finish_opening() -> void:
	_presentation_state = PresentationState.OPEN
	sprite.play(&"idle_open")
	var interactor := _active_interactor
	_restore_opening_player_control()
	if not is_instance_valid(interactor) or interactor.dead:
		_begin_close()
		return
	var timeline := _pending_timeline
	_pending_timeline = ""
	if not _start_dialogue(interactor, timeline):
		_handle_unavailable_dialogue(interactor)


func _restore_opening_player_control() -> void:
	if is_instance_valid(_active_interactor):
		_active_interactor.blocked = _opening_player_was_blocked


func _on_dialogue_finished(interactor: Player) -> void:
	var intent := _dialogue_intent
	_dialogue_intent = DialogueIntent.NONE
	match intent:
		DialogueIntent.OPEN_FIRST_SHOP:
			interaction_area.set_interaction_enabled(false)
			var progress := get_node_or_null("/root/SilasProgress") as SilasProgressStore
			if progress != null:
				progress.mark_met_silas()
			_open_shop.call_deferred(interactor)
		DialogueIntent.OPEN_RETURNING_SHOP:
			interaction_area.set_interaction_enabled(false)
			_open_shop.call_deferred(interactor)
		DialogueIntent.CLOSE:
			_begin_close()


func _handle_unavailable_dialogue(interactor: Player) -> void:
	var intent := _dialogue_intent
	_dialogue_intent = DialogueIntent.NONE
	if intent == DialogueIntent.OPEN_FIRST_SHOP:
		var progress := get_node_or_null("/root/SilasProgress") as SilasProgressStore
		if progress != null:
			progress.mark_met_silas()
		_open_shop(interactor)
	elif intent == DialogueIntent.OPEN_RETURNING_SHOP:
		_open_shop(interactor)
	else:
		_begin_close()


func _prepare_visit_stock(interactor: Player, progress: SilasProgressStore) -> void:
	var excluded := _get_owned_charm_offer_ids(interactor)
	_visit_stock = (
		progress.get_shop_stock(catalog, excluded)
		if progress != null
		else catalog.roll_buy_stock(_stock_random, null, excluded)
	)
	_visit_new_shipment = progress != null and progress.has_new_shipment()


func _open_shop(interactor: Player) -> void:
	if _shop_panel == null or _shop_panel.visible:
		return
	_active_interactor = interactor
	interaction_area.set_interaction_enabled(false)
	var progress := get_node_or_null("/root/SilasProgress") as SilasProgressStore
	if _visit_stock == null:
		_prepare_visit_stock(interactor, progress)
	if not _shop_panel.open_for(interactor, _visit_stock):
		_begin_close()
		return
	_shop_panel.shipment_stamp.present(_visit_new_shipment)
	if progress != null:
		progress.mark_stock_seen()


func reroll_shop_stock() -> void:
	var progress := get_node_or_null("/root/SilasProgress") as SilasProgressStore
	if progress == null:
		return
	var stock := progress.reroll_shop_stock(catalog, _get_owned_charm_offer_ids(_active_interactor))
	if _shop_panel != null and _shop_panel.visible and stock != null:
		_shop_panel.update_stock(stock)
		_shop_panel.shipment_stamp.present(progress.has_new_shipment())
		progress.mark_stock_seen()


func _on_shop_closed() -> void:
	if not is_instance_valid(_active_interactor) or _active_interactor.dead:
		_begin_close()
		return
	interaction_area.set_interaction_enabled(false)
	_dialogue_intent = DialogueIntent.CLOSE
	_hold_player_idle(_active_interactor)
	var progress := get_node_or_null("/root/SilasProgress") as SilasProgressStore
	var farewell := data.farewell_timeline
	if progress != null:
		farewell = progress.next_dialogue_path(FAREWELL_CHANNEL, data.farewell_timelines, farewell)
	if not _start_dialogue(_active_interactor, farewell):
		_handle_unavailable_dialogue(_active_interactor)


func _begin_close() -> void:
	_presentation_state = PresentationState.CLOSING
	interaction_area.set_interaction_enabled(false)
	sprite.play(&"close")


func _finish_closing() -> void:
	_presentation_state = PresentationState.CLOSED
	sprite.play(&"idle_close")
	_active_interactor = null
	_visit_stock = null
	_visit_new_shipment = false
	interaction_area.set_interaction_enabled(true)


func _hold_player_idle(interactor: Player) -> void:
	interactor.hold_for_dialogue()
	interactor.set_horizontal_velocity(Vector3.ZERO)
	if is_instance_valid(interactor.visual):
		interactor.visual.reset_animation_speed()
	interactor.play_directional_animation("idle")


func _exit_tree() -> void:
	# Finish this NPC's timeline requests before Dialogic unloads its custom loader.
	if data != null:
		for path in _get_dialogue_preload_paths():
			var status := ResourceLoader.load_threaded_get_status(path)
			if status in [ResourceLoader.THREAD_LOAD_IN_PROGRESS, ResourceLoader.THREAD_LOAD_LOADED]:
				ResourceLoader.load_threaded_get(path)
	if _presentation_state == PresentationState.OPENING:
		_restore_opening_player_control()
	super()


## Charms are one-time purchases, so ones Foxy already owns must not take a slot in the stock.
func _get_owned_charm_offer_ids(interactor: Player) -> Array[StringName]:
	var owned: Array[StringName] = []
	if not is_instance_valid(interactor) or interactor.charm_registry == null:
		return owned
	for offer: MerchantOffer in catalog.get_buy_offers():
		if offer.item == null or offer.item.charm == null:
			continue
		if interactor.charm_registry.is_owned(offer.item.charm.charm_id):
			owned.append(offer.offer_id)
	return owned
