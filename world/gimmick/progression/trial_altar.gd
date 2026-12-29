class_name TrialAltar
extends Node3D
## The shrine at the end of a Coral Valley trial. It holds one Tide Pearl, taken by walking
## into the altar, and optionally a Charm laid in front of it.
##
## Bound to a raid, the altar stays underground until the raid is cleared and then rises.
## Otherwise reaching it is the trial (the far islet of a grapple chain, the pearl islet of a
## puzzle). The pearl is remembered through `pearl_flag` for the run. The Charm is not a
## one-off drop: until Foxy owns it, it is laid out again on every visit, so leaving the room
## never loses it.

const ITEM_PICKUP: PackedScene = preload("res://gameplay/inventory/item_pickup.tscn")
const RISE_DEPTH_METERS := 2.5
const RISE_SHAKE_PIXELS := 5.0
const RISE_SOUND := preload("res://assets/audio/world/boulder_gate.wav")
const RISE_VOLUME_DB := -12.0
## Where the Charm lies, in front of the altar towards the camera.
const CHARM_OFFSET := Vector3(0.0, 0.0, 1.6)

## Story flag set when the pearl is taken, e.g. `coral_valley_pearl_courage`.
@export var pearl_flag: StringName = &""
@export var pearl_item: BaseItem
## Optional Charm reward, e.g. the Tide Grapple.
@export var charm_item: BaseItem
## Optional: the altar rises only once this raid is cleared.
@export var raid: RaidLockdown
## Shot played when the pearl is taken.
@export var receive_scene: PackedScene = preload(
	"res://world/gimmick/progression/tide_pearl_receive.tscn"
)
@export_range(0.1, 3.0, 0.05, "suffix:s") var rise_seconds: float = 1.2
@export_range(0.1, 2.0, 0.05, "suffix:s") var take_seconds: float = 0.5
@export_range(0.0, 1.0, 0.01) var spent_light_ratio: float = 0.25
@export_group("Pearl Reveal Camera")
## Field of view multiplier at the pearl; lower zooms in closer.
@export_range(0.4, 1.0, 0.01) var reveal_zoom_ratio: float = 0.68
@export_range(0.1, 2.0, 0.05, "suffix:s") var reveal_pan_seconds: float = 0.7
@export_range(0.1, 3.0, 0.05, "suffix:s") var reveal_hold_seconds: float = 1.0
@export_range(0.1, 2.0, 0.05, "suffix:s") var reveal_return_seconds: float = 0.65

var _charm_pickup: ItemPickup
var _reveal_camera: BoundedFollowCamera3D
var _reveal_tween: Tween
var _reveal_restore_fov: float
var _reveal_shot_playing := false

@onready var _visual: Node3D = $Visual
@onready var _pearl: Node3D = $Visual/Pearl
@onready var _light: OmniLight3D = $Visual/Light
@onready var _take_area: Area3D = $TakeArea
@onready var _light_energy: float = _light.light_energy


func _ready() -> void:
	if pearl_flag.is_empty() or pearl_item == null:
		push_error("TrialAltar: assign a pearl flag and the pearl item.")
		return
	_take_area.body_entered.connect(_on_body_entered)
	set_physics_process(false)
	var standing := _is_trial_passed()
	_set_active(standing)
	if not standing:
		_await_trial()


## Runs only while Foxy stands at the altar without having been able to take the pearl yet.
func _physics_process(_delta: float) -> void:
	for body: Node3D in _take_area.get_overlapping_bodies():
		if body is Player:
			set_physics_process(not _try_take(body as Player))
			return
	set_physics_process(false)


func _exit_tree() -> void:
	_finish_reveal_camera()


func is_pearl_taken() -> bool:
	return get_node("/root/GameManager").has_story_flag(pearl_flag)


## Whether the altar already stands when Foxy walks in. Subclasses tie it to other trials.
func _is_trial_passed() -> bool:
	return raid == null or raid.is_cleared()


## Called while the altar is still buried: arrange for `_rise` once the trial is passed.
func _await_trial() -> void:
	raid.raid_cleared.connect(_rise, CONNECT_ONE_SHOT)


## The tally on the receipt.
func _count_received(player: Player) -> int:
	return player.get_node("Inventory").count_item(StringName(pearl_item.item_id)) as int


## The small pickup note over Foxy's head.
func _announce_pickup(inventory: Inventory) -> void:
	inventory.notify_item_picked_up(pearl_item, 1)


## Hook for altars whose piece looks different from its icon in the bag.
func _dress_presentation(_presentation: Node) -> void:
	pass


func _set_active(active: bool) -> void:
	visible = active
	# A disabled body leaves the physics space, so a sunken altar blocks nothing.
	_visual.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	_take_area.set_deferred("monitoring", active)
	if not active:
		return
	_pearl.visible = not is_pearl_taken()
	_light.light_energy = _light_energy * (spent_light_ratio if is_pearl_taken() else 1.0)
	_lay_out_charm.call_deferred()


func _rise() -> void:
	_set_active(true)
	_visual.position.y = -RISE_DEPTH_METERS
	var rise := create_tween().tween_property(_visual, "position:y", 0.0, rise_seconds)
	rise.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	get_node("/root/AudioManager").play_sfx_3d(RISE_SOUND, global_position, RISE_VOLUME_DB, 0.82)
	get_node("/root/ScreenShakeController").request(RISE_SHAKE_PIXELS, rise_seconds)
	_reveal_pearl()


func _reveal_pearl() -> void:
	var player := get_node("/root/GameManager").player as Player
	if not is_instance_valid(player) or player.dead or is_pearl_taken():
		return
	_reveal_camera = player.camera as BoundedFollowCamera3D
	if not is_instance_valid(_reveal_camera):
		return
	# The shot starts only once the altar has finished rising, so the pearl is fully shown.
	_reveal_tween = create_tween()
	_reveal_tween.tween_interval(rise_seconds)
	_reveal_tween.tween_callback(_play_reveal_shot)
	_reveal_tween.tween_interval(reveal_pan_seconds + reveal_hold_seconds + reveal_return_seconds)
	_reveal_tween.tween_callback(_finish_reveal_camera)


func _play_reveal_shot() -> void:
	if not is_instance_valid(_reveal_camera):
		return
	_reveal_restore_fov = _reveal_camera.fov
	_reveal_shot_playing = true
	_reveal_camera.play_focus_cinematic(
		_pearl.global_position,
		_reveal_restore_fov * reveal_zoom_ratio,
		_reveal_restore_fov,
		reveal_pan_seconds,
		reveal_hold_seconds,
		reveal_return_seconds
	)


func _finish_reveal_camera() -> void:
	if _reveal_tween != null and _reveal_tween.is_valid():
		_reveal_tween.kill()
	_reveal_tween = null
	# An interrupted shot snaps back; a finished one has already restored itself.
	if _reveal_shot_playing and is_instance_valid(_reveal_camera):
		_reveal_camera.restore_cinematic(_reveal_restore_fov, 0.0)
	_reveal_shot_playing = false
	_reveal_camera = null


func _lay_out_charm() -> void:
	if charm_item == null or charm_item.charm == null or is_instance_valid(_charm_pickup):
		return
	var player := get_node("/root/GameManager").player as Player
	if (
		is_instance_valid(player)
		and is_instance_valid(player.charm_registry)
		and player.charm_registry.is_owned(charm_item.charm.charm_id)
	):
		return
	_charm_pickup = ITEM_PICKUP.instantiate() as ItemPickup
	_charm_pickup.item = charm_item
	get_parent().add_child(_charm_pickup)
	_charm_pickup.global_position = to_global(CHARM_OFFSET)
	_charm_pickup.play_drop_animation(Vector3.BACK)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		set_physics_process(not _try_take(body as Player))


## Puts the pearl in the bag. False when it has to wait for a free slot.
func _store_pearl(inventory: Inventory) -> bool:
	return inventory.add_item(pearl_item, 1) == 0


## Returns whether nothing is left to do here. Foxy may arrive in the middle of a Charm or a
## victory banner; the altar then hands over the pearl as soon as she is free.
func _try_take(player: Player) -> bool:
	if is_pearl_taken():
		return true
	if player.dead or player.is_gameplay_input_blocked() or player.is_charm_casting():
		return false
	var inventory := player.get_node_or_null("Inventory") as Inventory
	if inventory == null or not _store_pearl(inventory):
		return false
	get_node("/root/GameManager").set_story_flag(pearl_flag)
	_finish_reveal_camera()
	_announce_pickup(inventory)
	_pearl.hide()
	_light.light_energy = _light_energy * spent_light_ratio
	_present_pearl.call_deferred(player.get_instance_id(), _pearl.global_position)
	return true


func _present_pearl(player_id: int, start_world: Vector3) -> void:
	var player := instance_from_id(player_id) as Player
	if not is_instance_valid(player) or player.dead or get_tree().paused:
		return
	var presentation := receive_scene.instantiate()
	presentation.absorb_seconds = take_seconds
	add_child(presentation)
	presentation.begin(player, start_world, pearl_item, _count_received(player))
	_dress_presentation(presentation)
