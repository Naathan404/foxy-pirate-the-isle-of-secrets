class_name TideSealPillar
extends Node3D
## The pillar that rises in a won arena and holds its Ancient Key until Foxy takes it.
##
## Whether the key was taken is read from the bag and the stone table, so the pillar saves
## nothing of its own: a key left behind is still here on the next visit. The room decides
## when the pillar exists through `set_present`.

## Emitted once, when the key handed out here lands in the bag.
signal key_taken(player: Player)
## Foxy asked for the captain again from the rematch menu.
signal rematch_requested(player: Player)

const TEXT := preload("res://ui/localization/game_text.gd")
# Loaded on use: the pickup scene reaches back into player and reward scripts.
const ITEM_PICKUP_PATH := "res://gameplay/inventory/item_pickup.tscn"
const TAKE_PROMPT := "Take the key"
const SUMMON_PROMPT := "Summon his spirit"
# Loaded on use, with the pickup: neither is needed until Foxy interacts.
const MENU_PATH := "res://gameplay/bosses/rematch_menu.tscn"
const KEY_DROP_DELAY_SECONDS := 0.2
const KEY_BOB_METERS := 0.18
const KEY_BOB_SECONDS := 1.4
## Foxy has to be this far out before the stone turns solid, so it never rises around her.
const SOLID_CLEARANCE_METERS := 1.8
## Deep enough to hide the whole stone and its key below the ground.
const SUNK_DEPTH_METERS := 4.0
const RISE_SHAKE_PIXELS := 5.0
const WARMUP_KEY := "tide_seal_pillar"

@export var key_item: BaseItem
@export_range(0.5, 4.0, 0.1, "suffix:m") var key_size_meters: float = 1.4
## Materials a rematch asks for; empty leaves the emptied pillar with nothing to offer.
@export var rematch_cost: Dictionary[BaseItem, int] = {}

## Set by the room: answers whether the last chest still has something for Foxy.
var rewards_pending := Callable()

var _pickup: ItemPickup
var _present := false
var _rising := false
var _sinking := false
var _handing_over := false
var _summoning := false
var _menu: RematchMenu
var _previous_mouse_mode: Input.MouseMode

@onready var _session := get_node("/root/GameManager")
@onready var _stone: Node3D = $Stone
@onready var _key: Sprite3D = $Stone/Key
@onready var _splash: CPUParticles3D = $Splash
@onready var _body_shape: CollisionShape3D = $Body/CollisionShape3D
@onready var _reach: NpcInteractionArea = $InteractionArea
@onready var _arrival: SceneChangeTrigger = $Arrival


func _ready() -> void:
	if key_item == null:
		push_error("TideSealPillar: assign the key it holds.")
		return
	_key.texture = key_item.icon
	_key.pixel_size = key_size_meters / maxf(1.0, _key.texture.get_size().y)
	var rest_height := _key.position.y
	var bob := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	bob.tween_property(_key, "position:y", rest_height + KEY_BOB_METERS, KEY_BOB_SECONDS)
	bob.tween_property(_key, "position:y", rest_height, KEY_BOB_SECONDS)
	_refresh_prompt()
	_reach.interaction_requested.connect(_on_interaction)


func get_warmup_key() -> String:
	return WARMUP_KEY


## The stone, its key and the splash stay hidden until the captain falls, so the loading screen
## draws a copy of each first.
func get_warmup_visuals() -> Array[Node]:
	var visuals: Array[Node] = []
	for source: Node in find_children("*", "GeometryInstance3D", true, false):
		var copy := source.duplicate(0) as Node3D
		copy.position = Vector3.ZERO
		visuals.append(copy)
	return visuals


## Where a rematch places Foxy, away from the captain who stands where the pillar was.
func get_arrival_id() -> StringName:
	return _arrival.trigger_id


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_prompt()


func _physics_process(_delta: float) -> void:
	if not _present:
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	if _body_shape.disabled and not _sinking and _is_clear_of(player):
		_body_shape.disabled = false
	var taken := _is_key_taken(player)
	if taken and _handing_over:
		_handing_over = false
		key_taken.emit(player)
	if _summoning != taken:
		_summoning = taken
		_refresh_prompt()
	var waiting := not taken and not is_instance_valid(_pickup)
	_key.visible = waiting
	var offers := waiting or (taken and not rematch_cost.is_empty())
	_reach.set_interaction_enabled(offers and not _rising and not _sinking and _menu == null)


## Shows or removes the whole pillar; a removed one blocks and offers nothing.
func set_present(present: bool) -> void:
	_present = present
	_sinking = false
	visible = present
	# Disabled nodes leave the physics space.
	process_mode = Node.PROCESS_MODE_INHERIT if present else Node.PROCESS_MODE_DISABLED
	_body_shape.set_deferred("disabled", true)


## Brings the pillar up out of the ground; it offers nothing until it has finished.
func rise(seconds: float) -> void:
	set_present(true)
	_rising = true
	_stone.position.y = -SUNK_DEPTH_METERS
	_splash.emitting = true
	get_node("/root/ScreenShakeController").request(RISE_SHAKE_PIXELS, seconds)
	var climb := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	climb.tween_property(_stone, "position:y", 0.0, seconds)
	climb.tween_callback(_finish_rising)


## Takes the pillar back into the ground, for the time of a rematch.
func sink(seconds: float) -> void:
	_sinking = true
	_reach.set_interaction_enabled(false)
	_body_shape.set_deferred("disabled", true)
	_splash.emitting = true
	get_node("/root/ScreenShakeController").request(RISE_SHAKE_PIXELS, seconds)
	var fall := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	fall.tween_property(_stone, "position:y", -SUNK_DEPTH_METERS, seconds)
	fall.tween_callback(set_present.bind(false))


func _finish_rising() -> void:
	_rising = false
	_splash.emitting = false


func _is_clear_of(player: Player) -> bool:
	if player == null:
		return true
	var offset := player.global_position - global_position
	return Vector2(offset.x, offset.z).length() >= SOLID_CLEARANCE_METERS


func _is_key_taken(player: Player) -> bool:
	var key_id := StringName(key_item.item_id)
	if _session.has_stone_table_key(key_id):
		return true
	if player == null:
		return false
	var inventory := player.get_node_or_null("Inventory") as Inventory
	return inventory != null and inventory.has_item(key_id)


func _on_interaction(player: Player) -> void:
	if player.dead or player.is_gameplay_input_blocked() or player.is_charm_casting():
		return
	if _is_key_taken(player):
		_open_menu(player)
	elif not is_instance_valid(_pickup):
		_hand_over_key()


func _hand_over_key() -> void:
	_pickup = (load(ITEM_PICKUP_PATH) as PackedScene).instantiate() as ItemPickup
	_pickup.item = key_item
	_handing_over = true
	get_parent().add_child(_pickup)
	_pickup.global_position = global_position
	_pickup.play_showcase_drop(_toward_camera(), KEY_DROP_DELAY_SECONDS)


func _open_menu(player: Player) -> void:
	if rematch_cost.is_empty() or _menu != null or not _session.enter_facility_menu():
		return
	_previous_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_reach.hide_prompt_immediately()
	_menu = (load(MENU_PATH) as PackedScene).instantiate() as RematchMenu
	add_child(_menu)
	_menu.close_requested.connect(_close_menu)
	_menu.fight_requested.connect(
		func() -> void:
			_close_menu()
			rematch_requested.emit(player)
	)
	_menu.present(
		rematch_cost,
		player.get_node("Inventory") as Inventory,
		rewards_pending.is_valid() and bool(rewards_pending.call())
	)


func _close_menu() -> void:
	if _menu == null:
		return
	_menu.queue_free()
	_menu = null
	Input.mouse_mode = _previous_mouse_mode
	_session.exit_facility_menu()


func _refresh_prompt() -> void:
	_reach.set_prompt_text(TEXT.text(SUMMON_PROMPT if _summoning else TAKE_PROMPT))


# Leaving the room with the menu open must still release the pause.
func _exit_tree() -> void:
	_close_menu()


func _toward_camera() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	var front := camera.global_basis.z if camera != null else Vector3.BACK
	return Vector3(front.x, 0.0, front.z).normalized()
