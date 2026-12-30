class_name SilasNpc
extends BaseNpc

## A stationary merchant who opens for dialogue and closes after the shop farewell.

enum DialogueIntent {
	NONE,
	OPEN_FIRST_SHOP,
	OPEN_RETURNING_SHOP,
	OFFER_WELCOME_CHARM,
	EXPLAIN_WELCOME_CHARM,
	CLOSE,
}
enum PresentationState { CLOSED, OPENING, OPEN, CLOSING }

const SHOP_PANEL_SCENE: PackedScene = preload("res://gameplay/merchant/silas_shop_panel.tscn")
const CHARM_GIFT_CHOICE := preload("res://gameplay/charms/progression/charm_gift_choice.gd")
const CHARM_GIFT_PRESENTATION := preload(
	"res://gameplay/charms/progression/charm_gift_presentation.tscn"
)
const EQUIP_GUIDE := preload("res://gameplay/npcs/silas/silas_charm_equip_guide.gd")
## Where the gift starts its flight, above Silas's counter.
const GIFT_ORIGIN_OFFSET := Vector3(0.0, 1.2, 0.0)
const GREETING_CHANNEL := &"greeting"
const SHIPMENT_CHANNEL := &"shipment"
const FAREWELL_CHANNEL := &"farewell"
const RUMOR_TELLER := preload("res://gameplay/quests/story/rumor_teller.gd")
const RUMOR_DIRECTORY := "res://dialog/npcs/silas/rumors"
## Said after the one free rumor: from then on Silas sells them.
const RUMOR_PRICE_TIMELINE := "res://dialog/npcs/silas/rumors/rumor_price.dtl"
const BOW_OFFER_ID := &"bow"
const TIMELINES := "res://dialog/npcs/silas/timelines/"
const AFTER_BOSS_FLAG := &"silas_after_blubberbeard_heard"
const AFTER_BOSS_TIMELINE := TIMELINES + "after_blubberbeard.dtl"
## Foxy asks what the gold is for once she has come back a few times.
const GOLD_QUESTION_FLAG := &"silas_gold_question_heard"
const GOLD_QUESTION_TIMELINE := TIMELINES + "gold_question.dtl"
const GOLD_QUESTION_RETURN_VISITS := 3
## Told first when Foxy has been to Misty Swamp, then kept among his ordinary greetings.
const UNPAID_RESCUE_FLAG := &"silas_unpaid_rescue_heard"
const UNPAID_RESCUE_TIMELINE := TIMELINES + "unpaid_rescue.dtl"
const MISTY_AREA := &"misty_swamp"

@export_group("Silas Merchant")
@export var data: SilasNpcData
@export var catalog: MerchantCatalog
## Optional: use a panel already placed in the scene. Otherwise Silas creates one.
@export var shop_panel_path: NodePath
## Stalls near a hunt sell rumors about it: the pearls in Coral Valley, the star shards in Misty.
@export var sells_rumors := false
@export var rumor_topic := RUMOR_TELLER.Topic.PEARLS
@export var rumor_offer: MerchantOffer
## Warehouse price of a sealed crate here; the shop then opens on the crates. Zero: usual price.
@export_range(0, 1000, 1) var crate_price := 0
## Said once, the first time Foxy talks to him at this stall, then remembered by the story flag.
@export_file("*.dtl") var arrival_timeline := ""
@export var arrival_flag: StringName = &""

var _shop_panel: SilasShopPanel
var _dialogue_intent := DialogueIntent.NONE
var _presentation_state := PresentationState.CLOSED
var _active_interactor: Player
var _opening_player_was_blocked := false
var _pending_timeline := ""
## The story flag of a greeting said only once, set when it has been heard; empty for others.
var _pending_once_flag: StringName = &""
## The shop was opened for the very first time this visit, so the goodbye sends Foxy exploring.
var _first_visit := false
var _traded_this_visit := false
var _stock_random := RandomNumberGenerator.new()
var _visit_stock: MerchantCatalog
var _visit_new_shipment := false
## The rumor being told as this visit's goodbye; empty for an ordinary farewell.
var _telling_rumor := ""
## Foxy has not heard any rumor yet, so this one is free and Silas names his price after it.
var _rumor_free := false
var _rumor_bought := false
## The Charm Foxy picked as a gift this visit, until the equip lesson has started.
var _welcome_charm: CharmData
## The equip lesson started after the gift, and whether Pico's trade comment waits for it.
var _equip_guide: Node
var _trade_cue_waiting := false
var _gift_given_this_visit := false
@onready var spine_visual: SilasSpineVisual = $Visual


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
	spine_visual.clip_finished.connect(_on_spine_clip_finished)
	_shop_panel.shop_closed.connect(_on_shop_closed)
	_shop_panel.trade_completed.connect(_on_trade_completed)
	_shop_panel.offer_bought.connect(_on_offer_bought)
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
		data.dialogue_timeline,
		data.greeting_timeline,
		data.farewell_timeline,
		data.first_farewell_timeline,
		data.welcome_charm_timeline,
		data.welcome_charm_equip_timeline,
		GOLD_QUESTION_TIMELINE,
		UNPAID_RESCUE_TIMELINE,
	]
	if not arrival_timeline.is_empty():
		paths.append(arrival_timeline)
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
	if _dialogue_intent in [DialogueIntent.CLOSE, DialogueIntent.EXPLAIN_WELCOME_CHARM]:
		return
	super(interactor)


## The gift scene is one long shot: the card screen pauses the game and a restore tween would
## freeze half-way, so the camera is only released once the goodbye is over.
func _restore_dialogue_camera(immediate := false) -> void:
	var gift_unfinished := (
		_dialogue_intent
		in [DialogueIntent.OFFER_WELCOME_CHARM, DialogueIntent.EXPLAIN_WELCOME_CHARM]
	)
	if gift_unfinished and not immediate:
		return
	super(immediate)


func play_directional_animation(action: StringName, _restart: bool = false) -> bool:
	# Sleep/wake presentation owns its clips independently of the Idle/Talk FSM.
	return action == &"idle" or action == &"walk"


## Wakes Silas for a scripted scene that talks without opening the shop.
func wake_for_cutscene() -> void:
	if _presentation_state != PresentationState.CLOSED:
		return
	_presentation_state = PresentationState.OPEN
	interaction_area.set_interaction_enabled(false)
	spine_visual.play_transition(SilasSpineVisual.OPEN_CLIP, SilasSpineVisual.TALK_CLIP)


## Puts Silas back to sleep once a scripted scene is over.
func sleep_after_cutscene() -> void:
	if _presentation_state == PresentationState.OPEN and _active_interactor == null:
		_begin_close()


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
	_pending_once_flag = &""
	_prepare_visit_stock(progress)
	_dialogue_intent = (
		DialogueIntent.OPEN_FIRST_SHOP if first_meeting else DialogueIntent.OPEN_RETURNING_SHOP
	)
	_pending_timeline = data.dialogue_timeline if first_meeting else _returning_timeline(progress)
	_opening_player_was_blocked = interactor.blocked
	interactor.blocked = true
	_hold_player_idle(interactor)
	interaction_area.set_interaction_enabled(false)
	_presentation_state = PresentationState.OPENING
	spine_visual.play_transition(SilasSpineVisual.OPEN_CLIP, SilasSpineVisual.TALK_CLIP)
	# Greet immediately while waking up, as Tortuga does when putting his tools down.
	_finish_opening()


## The greeting of a later visit: a story line Foxy has not heard yet, otherwise the next one
## from his shuffled greetings.
func _returning_timeline(progress: SilasProgressStore) -> String:
	progress.return_visits += 1
	progress.save_progress()
	var visited_misty := progress.get_visited_areas().has(MISTY_AREA)
	var session := get_node("/root/GameManager")
	var encounter: Dictionary = session.boss_encounters.get(&"captain_blubberbeard", {})
	if not arrival_timeline.is_empty() and not session.has_story_flag(arrival_flag):
		return _greet_once(arrival_flag, arrival_timeline)
	if encounter.get("defeated", false) and not session.has_story_flag(AFTER_BOSS_FLAG):
		return _greet_once(AFTER_BOSS_FLAG, AFTER_BOSS_TIMELINE)
	if (
		progress.return_visits >= GOLD_QUESTION_RETURN_VISITS
		and not session.has_story_flag(GOLD_QUESTION_FLAG)
	):
		return _greet_once(GOLD_QUESTION_FLAG, GOLD_QUESTION_TIMELINE)
	if visited_misty and not session.has_story_flag(UNPAID_RESCUE_FLAG):
		return _greet_once(UNPAID_RESCUE_FLAG, UNPAID_RESCUE_TIMELINE)
	if _visit_new_shipment:
		return progress.next_dialogue_path(
			SHIPMENT_CHANNEL, data.shipment_timelines, data.greeting_timeline
		)
	var greetings := data.returning_timelines.duplicate()
	if visited_misty:
		greetings.append(UNPAID_RESCUE_TIMELINE)
	return progress.next_dialogue_path(GREETING_CHANNEL, greetings, data.greeting_timeline)


func _greet_once(flag: StringName, timeline: String) -> String:
	_pending_once_flag = flag
	return timeline


func _on_spine_clip_finished(clip: StringName) -> void:
	if clip == SilasSpineVisual.CLOSE_CLIP and _presentation_state == PresentationState.CLOSING:
		_finish_closing()


func _finish_opening() -> void:
	_presentation_state = PresentationState.OPEN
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
			_first_visit = true
			interaction_area.set_interaction_enabled(false)
			var progress := get_node_or_null("/root/SilasProgress") as SilasProgressStore
			if progress != null:
				progress.mark_met_silas()
			_open_after_pico_greeting.call_deferred(interactor)
		DialogueIntent.OPEN_RETURNING_SHOP:
			if not _pending_once_flag.is_empty():
				get_node("/root/GameManager").set_story_flag(_pending_once_flag)
				_pending_once_flag = &""
			interaction_area.set_interaction_enabled(false)
			_open_shop.call_deferred(interactor)
		DialogueIntent.OFFER_WELCOME_CHARM:
			_present_welcome_charms(interactor)
		DialogueIntent.EXPLAIN_WELCOME_CHARM:
			_finish_gift_visit(interactor)
		DialogueIntent.CLOSE:
			if _rumor_free:
				_rumor_free = false
				_tell_rumor_price.call_deferred(interactor)
				return
			if not _telling_rumor.is_empty():
				RUMOR_TELLER.mark_heard(get_node("/root/GameManager"), _telling_rumor)
				_telling_rumor = ""
			_begin_close()


func _handle_unavailable_dialogue(interactor: Player) -> void:
	var intent := _dialogue_intent
	_dialogue_intent = DialogueIntent.NONE
	if intent == DialogueIntent.OPEN_FIRST_SHOP:
		_first_visit = true
		var progress := get_node_or_null("/root/SilasProgress") as SilasProgressStore
		if progress != null:
			progress.mark_met_silas()
		_open_shop(interactor)
	elif intent == DialogueIntent.OPEN_RETURNING_SHOP:
		_open_shop(interactor)
	else:
		_begin_close()


## Charms Foxy already owns can still be drawn: the shop shows them as owned and will not sell
## them again, so not every shipment has a new Charm on the shelf.
func _prepare_visit_stock(progress: SilasProgressStore) -> void:
	var stock := (
		progress.get_shop_stock(catalog)
		if progress != null
		else catalog.roll_buy_stock(_stock_random)
	)
	_visit_stock = _for_this_stall(stock)
	_visit_new_shipment = progress != null and progress.has_new_shipment()


func _open_after_pico_greeting(interactor: Player) -> void:
	var encounters: Node = get_node("/root/GameManager").pico_coral_encounter
	if not encounters.queue_silas_meeting(_resume_first_shop.bind(interactor)):
		_open_shop(interactor)


func _resume_first_shop(interactor: Player) -> void:
	if not is_instance_valid(interactor) or interactor.dead:
		_begin_close()
		return
	# Silas calls Foxy back: the shop opens even if she wandered off during Pico's greeting.
	_open_shop(interactor)


func _open_shop(interactor: Player) -> void:
	if _shop_panel == null or _shop_panel.visible:
		return
	_active_interactor = interactor
	interaction_area.set_interaction_enabled(false)
	var progress := get_node_or_null("/root/SilasProgress") as SilasProgressStore
	if _visit_stock == null:
		_prepare_visit_stock(progress)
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
	var stock := progress.reroll_shop_stock(catalog)
	if _shop_panel != null and _shop_panel.visible and stock != null:
		_shop_panel.update_stock(_for_this_stall(stock))
		_shop_panel.shipment_stamp.present(progress.has_new_shipment())
		progress.mark_stock_seen()


func _on_shop_closed() -> void:
	if not is_instance_valid(_active_interactor) or _active_interactor.dead:
		_begin_close()
		return
	interaction_area.set_interaction_enabled(false)
	_hold_player_idle(_active_interactor)
	if _should_offer_welcome_charm():
		_dialogue_intent = DialogueIntent.OFFER_WELCOME_CHARM
		if not _start_dialogue(_active_interactor, data.welcome_charm_timeline):
			_present_welcome_charms(_active_interactor)
		return
	_say_farewell(_active_interactor)


func _on_trade_completed() -> void:
	_traded_this_visit = true


## A bought rumor is told at once: the shop closes and the goodbye becomes the rumor.
func _on_offer_bought(offer_id: StringName) -> void:
	if offer_id == BOW_OFFER_ID:
		var progress := get_node_or_null("/root/SilasProgress") as SilasProgressStore
		if progress != null:
			progress.mark_bow_purchased()
	elif rumor_offer != null and offer_id == rumor_offer.offer_id:
		_rumor_bought = true
		_shop_panel.close_shop()


## The stock as this stall sells it. The shared stock itself is never changed.
func _for_this_stall(stock: MerchantCatalog) -> MerchantCatalog:
	var listed := _with_rumor_offer(stock)
	if listed == null or crate_price <= 0:
		return listed
	if listed == stock:
		listed = stock.duplicate() as MerchantCatalog
	listed.crate_price = crate_price
	return listed


## Puts a rumor at the front of the shelf while Silas still knows a place Foxy has not found
## on her own.
func _with_rumor_offer(stock: MerchantCatalog) -> MerchantCatalog:
	if stock == null or not sells_rumors or rumor_offer == null:
		return stock
	var rumors := RUMOR_TELLER.for_sale(get_node("/root/GameManager"), rumor_topic)
	if rumors.is_empty() or not _can_tell(rumors[0]):
		return stock
	var offer := rumor_offer.duplicate() as MerchantOffer
	offer.rumors_left = rumors.size()
	var listed := MerchantCatalog.new()
	listed.offers.append(offer)
	listed.offers.append_array(stock.offers)
	return listed


func _can_tell(rumor: String) -> bool:
	return (
		not rumor.is_empty()
		and ResourceLoader.exists(RUMOR_TELLER.timeline(RUMOR_DIRECTORY, rumor))
	)


## The first-meeting gift is offered once, on the very first shop visit, whether or not Foxy bought
## anything. Pico's comment comes only after the gift and its equip lesson are over.
func _should_offer_welcome_charm() -> bool:
	var progress := get_node_or_null("/root/SilasProgress") as SilasProgressStore
	return (
		_first_visit
		and not data.welcome_charms.is_empty()
		and progress != null
		and not progress.has_claimed_welcome_charm()
	)


func _present_welcome_charms(interactor: Player) -> void:
	_dialogue_intent = DialogueIntent.NONE
	if not is_instance_valid(interactor) or interactor.dead:
		_restore_dialogue_camera()
		_begin_close()
		return
	var choice := CHARM_GIFT_CHOICE.new(data.welcome_charms)
	get_tree().root.add_child(choice)
	choice.charm_chosen.connect(_on_welcome_charm_chosen.bind(interactor), CONNECT_ONE_SHOT)


func _on_welcome_charm_chosen(charm: CharmData, interactor: Player) -> void:
	if not is_instance_valid(interactor) or interactor.dead:
		_dialogue_intent = DialogueIntent.NONE
		_restore_dialogue_camera()
		_begin_close()
		return
	if not interactor.charm_registry.set_owned(charm.charm_id, true):
		push_error("SilasNpc: could not give the welcome Charm %s" % charm.charm_id)
		_say_farewell(interactor)
		return
	var progress := get_node_or_null("/root/SilasProgress") as SilasProgressStore
	progress.mark_welcome_charm_claimed()
	_welcome_charm = charm
	_gift_given_this_visit = true
	var reveal := CHARM_GIFT_PRESENTATION.instantiate()
	get_tree().root.add_child(reveal)
	reveal.finished.connect(_explain_welcome_charm.bind(interactor), CONNECT_ONE_SHOT)
	reveal.begin_gift(charm, interactor, global_position + GIFT_ORIGIN_OFFSET)


func _explain_welcome_charm(interactor: Player) -> void:
	# The reveal also ends when the room is torn down under it.
	if not is_inside_tree() or not is_instance_valid(interactor) or interactor.dead:
		return
	_dialogue_intent = DialogueIntent.EXPLAIN_WELCOME_CHARM
	_hold_player_idle(interactor)
	if not _start_dialogue(interactor, data.welcome_charm_equip_timeline):
		_finish_gift_visit(interactor)


## Silas's last line already says goodbye, so the equip lesson follows it straight away.
func _finish_gift_visit(interactor: Player) -> void:
	_dialogue_intent = DialogueIntent.NONE
	_restore_dialogue_camera()
	_start_equip_lesson(interactor)
	_begin_close()


## Once Silas is done talking, Foxy socketing the gift herself is the next step.
func _start_equip_lesson(interactor: Player) -> void:
	var gift := _welcome_charm
	_welcome_charm = null
	var room := BaseRoom.find_room(self)
	if gift == null or room == null or not is_instance_valid(interactor) or interactor.dead:
		return
	var guide := EQUIP_GUIDE.new()
	_equip_guide = guide
	guide.charm_equipped.connect(_on_equip_lesson_ended)
	guide.tree_exiting.connect(_on_equip_lesson_ended)
	room.add_child(guide)
	guide.begin(interactor, gift)


## Pico's trade comment waits until the Charm is equipped (or the lesson is gone), so Foxy is
## never told about the Charm while still putting it on.
func _on_equip_lesson_ended() -> void:
	_equip_guide = null
	if _trade_cue_waiting:
		_trade_cue_waiting = false
		_queue_trade_cue()


func _queue_trade_cue() -> void:
	var encounters: Node = get_node("/root/GameManager").pico_coral_encounter
	encounters.queue_silas_trade()


func _say_farewell(interactor: Player) -> void:
	_dialogue_intent = DialogueIntent.CLOSE
	var progress := get_node_or_null("/root/SilasProgress") as SilasProgressStore
	var farewell := data.farewell_timeline
	if _first_visit and not data.first_farewell_timeline.is_empty():
		farewell = data.first_farewell_timeline
	else:
		if progress != null:
			farewell = progress.next_dialogue_path(
				FAREWELL_CHANNEL, data.farewell_timelines, farewell
			)
		farewell = _with_rumor(farewell)
	if not _start_dialogue(interactor, farewell):
		_handle_unavailable_dialogue(interactor)


## Swaps the goodbye for a rumor Foxy has not heard: the first one is free, the rest are sold.
func _with_rumor(farewell: String) -> String:
	var session := get_node("/root/GameManager")
	var rumor := ""
	var free := false
	if _rumor_bought:
		_rumor_bought = false
		var rumors := RUMOR_TELLER.for_sale(session, rumor_topic)
		rumor = rumors[0] if not rumors.is_empty() else ""
	elif not RUMOR_TELLER.any_heard(session):
		free = true
		rumor = RUMOR_TELLER.next_untold(session)
	if not _can_tell(rumor):
		return farewell
	_telling_rumor = rumor
	_rumor_free = free
	return RUMOR_TELLER.timeline(RUMOR_DIRECTORY, _telling_rumor)


## Follows the free rumor. The rumor counts as heard only after this, so its quest card does
## not hold the line back.
func _tell_rumor_price(interactor: Player) -> void:
	_dialogue_intent = DialogueIntent.CLOSE
	if is_instance_valid(interactor) and _start_dialogue(interactor, RUMOR_PRICE_TIMELINE):
		return
	_dialogue_intent = DialogueIntent.NONE
	if not _telling_rumor.is_empty():
		RUMOR_TELLER.mark_heard(get_node("/root/GameManager"), _telling_rumor)
		_telling_rumor = ""
	_begin_close()


func _begin_close() -> void:
	_presentation_state = PresentationState.CLOSING
	interaction_area.set_interaction_enabled(false)
	if not spine_visual.play_transition(SilasSpineVisual.CLOSE_CLIP, SilasSpineVisual.SLEEP_CLIP):
		_finish_closing()


func _finish_closing() -> void:
	# Pico's trade comment only follows the first-visit gift, never the bare greeting.
	var player_present := is_instance_valid(_active_interactor) and not _active_interactor.dead
	if _first_visit and _gift_given_this_visit and player_present:
		if _equip_guide != null and is_instance_valid(_equip_guide):
			_trade_cue_waiting = true
		else:
			_queue_trade_cue()
	elif _first_visit:
		# No trade comment is coming, so Pico must not keep waiting or the room locked.
		var encounters: Node = get_node("/root/GameManager").pico_coral_encounter
		encounters.release_silas_hold()
	elif player_present:
		get_node("/root/GameManager").pico_coral_encounter.queue_silas_customers()
	_gift_given_this_visit = false
	_traded_this_visit = false
	_rumor_bought = false
	_rumor_free = false
	_presentation_state = PresentationState.CLOSED
	_active_interactor = null
	_visit_stock = null
	_visit_new_shipment = false
	_first_visit = false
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
			if (
				status
				in [ResourceLoader.THREAD_LOAD_IN_PROGRESS, ResourceLoader.THREAD_LOAD_LOADED]
			):
				ResourceLoader.load_threaded_get(path)
	if _presentation_state == PresentationState.OPENING:
		_restore_opening_player_control()
	super()
