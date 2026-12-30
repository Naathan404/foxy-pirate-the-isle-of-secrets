class_name ItemPickup
extends Area3D

const UI_SOUNDS := preload("res://ui/shared/ui_sounds.gd")
const NOTE_ITEM: BaseItem = preload("res://data/items/quest/note.tres")
const BOSS_DIARY_ITEM: BaseItem = preload("res://data/items/quest/boss_diary.tres")
const CHARM_UNLOCK := preload("res://gameplay/charms/progression/charm_unlock.tscn")
const BLUEPRINT_UNLOCK_PATH := "res://gameplay/weapons/blueprints/blueprint_unlock.tscn"
const BLUEPRINT_RECEIVED_FLAG_PREFIX := "blueprint_received."
const SHOWCASE_SOUND_DB := -10.0
const CHARM_HIGHLIGHT := Color("ff4d6d")
const UNIQUE_HIGHLIGHT := Color("ffc23d")
## Ignore faint export pixels that are also discarded by the pickup sprite's alpha cut.
const ICON_BOUNDS_ALPHA_THRESHOLD := 0.5
## The icon is shrunk by this factor before its outline is traced. Tracing a full 1254 px icon
## took 100-200 ms the first time each item dropped; the box it yields is off by at most this
## many pixels, which does not change how the icon is sized in the world.
## Icons are scanned at about this size, whatever their import size.
const ICON_BOUNDS_SCAN_PIXELS := 160
## Foxy has to be this close before a refused pickup explains itself.
const REFUSAL_NOTICE_RADIUS_METERS := 1.6

static var _icon_bounds: Dictionary[Texture2D, Rect2i] = {}
## Kept once loaded. It cannot be preloaded: the presentation names ItemPickup in its public API.
static var _blueprint_unlock: PackedScene

@export var item: BaseItem
## A note pickup unlocks this entry instead of taking an inventory slot.
@export var note: MonsterNote
@export_range(1, 999, 1) var quantity: int = 1
@export_range(0.2, 10.0, 0.1, "suffix:m") var common_loot_radius_meters: float = 10.0

## Longest visible side of every loot icon, independent of resolution and transparent padding.
@export_range(0.5, 3.0, 0.05, "suffix:m") var icon_size_meters: float = 1.2

@export_group("Idle Animation")
@export var idle_animation_enabled: bool = true
@export_range(0.0, 0.3, 0.01) var pulse_amount: float = 0.08
@export_range(0.0, 1.0, 0.01) var float_height: float = 0.2
@export_range(0.0, 1.0, 0.01) var ground_clearance: float = 0.08
@export_range(0.0, 1.0, 0.01) var bob_height: float = 0.35
@export_range(0.2, 5.0, 0.1) var cycle_duration: float = 1.2
@export_range(0.2, 5.0, 0.1) var scale_cycle_duration: float = 0.6

@export_group("Drop Animation")
@export_range(0.1, 3.0, 0.05) var drop_height: float = 0.9
@export_range(0.05, 1.0, 0.01) var rise_duration: float = 0.18
@export_range(0.05, 1.0, 0.01) var fall_duration: float = 0.28

@export_group("Showcase Drop")
## Higher, slower and farther than ordinary loot, so a unique reward lands clear of the coins.
@export_range(0.5, 5.0, 0.05, "suffix:m") var showcase_height: float = 2.3
@export_range(0.2, 2.0, 0.05, "suffix:s") var showcase_flight_seconds: float = 0.95
@export_range(1.0, 6.0, 0.05, "suffix:m") var showcase_distance: float = 3.3
## Stays on show this long after landing before Foxy can pull it in.
@export_range(0.0, 3.0, 0.05, "suffix:s") var showcase_hold_seconds: float = 0.9
@export_range(1.0, 2.0, 0.01) var showcase_scale: float = 1.25
@export_range(0.01, 0.5, 0.01) var showcase_trail_width: float = 0.3

var _idle_tween: Tween
var _drop_tween: Tween
var _rest_scale: Vector3
var _rest_position: Vector3
var _can_be_picked_up: bool = true
var _collecting: bool = false
var _showcasing: bool = false
var _refusal_reported: bool = false
var _highlight: RewardHighlight

@onready var sprite: Sprite3D = $Sprite3D
@onready var _scatter: PickupScatter = $Scatter
@onready var _attraction: PlayerAttraction = $Attraction


## Older saves can allow forging without ever having presented the world reward.
## Receipt flags belong to the saved run, so loading before a receipt replays its reveal.
static func needs_blueprint_presentation(blueprint: WeaponData, player: Player) -> bool:
	if not player.weapon_controller.is_blueprint_unlocked(blueprint.weapon_id):
		return true
	var manager := player.get_node("/root/GameManager")
	return not manager.has_story_flag(_blueprint_received_flag(blueprint.weapon_id))


## Readies an item before it first drops, while the loading screen covers the room: reading its
## icon back from the graphics card or its reveal from disk would drop a frame in play.
static func prepare_drop(loot: BaseItem) -> void:
	if loot.icon != null and not _icon_bounds.has(loot.icon):
		_icon_bounds[loot.icon] = _measure_icon_bounds(loot.icon)
	if loot.weapon_blueprint != null:
		_get_blueprint_unlock()


static func is_drop_prepared(loot: BaseItem) -> bool:
	return (
		(loot.icon == null or _icon_bounds.has(loot.icon))
		and (loot.weapon_blueprint == null or _blueprint_unlock != null)
	)


static func _get_blueprint_unlock() -> PackedScene:
	if _blueprint_unlock == null:
		_blueprint_unlock = load(BLUEPRINT_UNLOCK_PATH)
	return _blueprint_unlock


static func _blueprint_received_flag(weapon_id: StringName) -> StringName:
	return StringName(BLUEPRINT_RECEIVED_FLAG_PREFIX + String(weapon_id))


func _ready() -> void:
	if note != null:
		item = note.pickup_item
		if item == null:
			item = BOSS_DIARY_ITEM if note.layout == MonsterNote.Layout.BOSS else NOTE_ITEM
	if item != null:
		sprite.texture = item.icon
	_rest_scale = sprite.scale
	_rest_position = sprite.position
	_configure_icon_size()
	if sprite.texture != null:
		var height := sprite.region_rect.size.y * sprite.pixel_size * absf(_rest_scale.y)
		var half_height: float = height * 0.5
		_rest_position.y += half_height * maxf(1.15, 1.0 + pulse_amount)
	_rest_position.y += ground_clearance
	if idle_animation_enabled:
		_rest_position.y += float_height
	_scatter.landed.connect(_on_scatter_landed)
	if _uses_common_loot_radius():
		_attraction.set_attraction_radius(common_loot_radius_meters)
	_attraction.configure(_can_attract)
	_attraction.attraction_started.connect(_on_attraction_started)
	_attraction.attraction_cancelled.connect(_on_attraction_cancelled)
	_attraction.arrived.connect(_collect)
	_attraction.completed.connect(queue_free)
	_start_idle_animation()
	_attraction.set_enabled(true)


func _uses_common_loot_radius() -> bool:
	if item == null or note != null or item.opens_note or is_special_reward():
		return false
	return item.type in [GlobalConstants.ItemType.MATERIAL, GlobalConstants.ItemType.CONSUMABLE]


func _configure_icon_size() -> void:
	var texture := sprite.texture
	if texture == null:
		return
	if not _icon_bounds.has(texture):
		_icon_bounds[texture] = _measure_icon_bounds(texture)
	# Crop only this world sprite; inventory and shop keep the original icon resource.
	sprite.region_enabled = true
	sprite.region_rect = Rect2(_icon_bounds[texture])
	var world_scale := sprite.global_basis.get_scale().abs()
	var visible_size := sprite.region_rect.size * Vector2(world_scale.x, world_scale.y)
	var longest_side := maxf(visible_size.x, visible_size.y)
	if longest_side > 0.0:
		sprite.pixel_size = icon_size_meters / longest_side


static func _measure_icon_bounds(texture: Texture2D) -> Rect2i:
	var full_rect := Rect2i(Vector2i.ZERO, Vector2i(texture.get_size()))
	var image := texture.get_image()
	if image == null:
		return full_rect
	if image.is_compressed():
		image.decompress()
	var longest_side := maxi(image.get_width(), image.get_height())
	var downscale := maxi(1, roundi(float(longest_side) / ICON_BOUNDS_SCAN_PIXELS))
	var small_size := Vector2i(
		maxi(1, image.get_width() / downscale), maxi(1, image.get_height() / downscale)
	)
	image.resize(small_size.x, small_size.y, Image.INTERPOLATE_NEAREST)
	var mask := BitMap.new()
	mask.create_from_image_alpha(image, ICON_BOUNDS_ALPHA_THRESHOLD)
	var bounds := Rect2i()
	var found := false
	for polygon in mask.opaque_to_polygons(Rect2i(Vector2i.ZERO, small_size), 0.0):
		for point in polygon:
			if not found:
				bounds.position = Vector2i(point)
				found = true
			else:
				bounds = bounds.expand(Vector2i(point))
	if not bounds.has_area():
		return full_rect
	var scaled := Rect2i(bounds.position * downscale, bounds.size * downscale)
	return scaled.intersection(full_rect)


func _start_idle_animation() -> void:
	sprite.scale = _rest_scale
	sprite.position = _rest_position
	if not idle_animation_enabled:
		return

	# tween floating item & scale
	var half_cycle: float = maxf(0.1, cycle_duration / 2.0)
	var half_scale_cycle: float = maxf(0.1, scale_cycle_duration / 2.0)
	_idle_tween = create_tween().set_loops()
	_idle_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_idle_tween.tween_property(
		sprite, "scale", _rest_scale * (1.0 + pulse_amount), half_scale_cycle
	)
	_idle_tween.parallel().tween_property(
		sprite, "position:y", _rest_position.y + bob_height, half_cycle
	)
	_idle_tween.tween_property(sprite, "scale", _rest_scale, half_scale_cycle)
	_idle_tween.parallel().tween_property(sprite, "position:y", _rest_position.y, half_cycle)


## One-of-a-kind rewards that should never get lost in a pile of loot.
func is_special_reward() -> bool:
	if note != null or item == null:
		return false
	return (
		item.charm != null
		or item.weapon_blueprint != null
		or item.type == GlobalConstants.ItemType.QUEST
	)


## Waits out of sight for `delay_seconds`, then makes its own entrance toward `direction`.
func play_showcase_drop(direction: Vector3, delay_seconds: float) -> void:
	_stop_motion()
	hide()
	_drop_tween = create_tween()
	_drop_tween.tween_interval(maxf(0.01, delay_seconds))
	_drop_tween.tween_callback(_launch_showcase.bind(direction))


## Marks a special reward that is already lying on the ground.
func show_highlight() -> void:
	# Self-lit, so it stays readable in dark rooms.
	sprite.shaded = false
	if _highlight == null:
		var tint := CHARM_HIGHLIGHT if item.charm != null else UNIQUE_HIGHLIGHT
		_highlight = RewardHighlight.attach(self, tint)
	_highlight.burst()


func _launch_showcase(direction: Vector3) -> void:
	show()
	sprite.shaded = false
	if not _showcasing:
		_showcasing = true
		_rest_scale *= showcase_scale
	_scatter.distance_min = showcase_distance
	_scatter.distance_max = showcase_distance
	_scatter.height_variation = 0.0
	_scatter.duration_variation = 0.0
	_scatter.trail_width = showcase_trail_width
	_scatter.trail_color = (CHARM_HIGHLIGHT if item.charm != null else UNIQUE_HIGHLIGHT)
	_stop_motion()
	sprite.position = _rest_position
	sprite.scale = _rest_scale
	_scatter.launch(showcase_height, showcase_flight_seconds, direction)


func _stop_motion() -> void:
	_attraction.reset()
	if _idle_tween != null and _idle_tween.is_valid():
		_idle_tween.kill()
	if _drop_tween != null and _drop_tween.is_valid():
		_drop_tween.kill()
	_can_be_picked_up = false


## Called after placement; the shared scatter component moves both visual and pickup area.
func play_drop_animation(direction: Vector3 = Vector3.ZERO) -> void:
	_stop_motion()
	sprite.position = _rest_position
	sprite.scale = _rest_scale
	_scatter.launch(drop_height, rise_duration + fall_duration, direction)


func _on_scatter_landed() -> void:
	if _drop_tween != null and _drop_tween.is_valid():
		_drop_tween.kill()
	_drop_tween = create_tween()
	# Ép nhẹ khi chạm đất, rồi trả lại hình dáng trước khi lơ lửng.
	_drop_tween.tween_property(sprite, "scale", _rest_scale * Vector3(1.16, 0.78, 1.0), 0.06)
	_drop_tween.tween_property(sprite, "scale", _rest_scale, 0.12)
	if _showcasing:
		show_highlight()
		var audio := get_node_or_null("/root/AudioManager")
		if audio != null:
			audio.play_sfx_3d(UI_SOUNDS.CHARM_REVEAL, global_position, SHOWCASE_SOUND_DB)
		_drop_tween.tween_callback(_start_idle_animation)
		_drop_tween.tween_interval(showcase_hold_seconds)
		_drop_tween.tween_callback(_enable_pickup)
		return
	_drop_tween.tween_callback(_finish_drop_animation)


func _finish_drop_animation() -> void:
	_start_idle_animation()
	_enable_pickup()


func _enable_pickup() -> void:
	_drop_tween = null
	_can_be_picked_up = true
	_attraction.set_enabled(true)


func _on_body_entered(body: Node3D) -> void:
	_attraction.try_attract(body)


func _can_attract(target: Node3D) -> bool:
	if get_tree().paused:
		return false
	if not _can_be_picked_up or _collecting or is_queued_for_deletion():
		return false
	if item == null or quantity <= 0 or not target is Player:
		return false
	var player := target as Player
	if player.dead or player.is_gameplay_input_blocked():
		return false
	var inventory := player.get_node_or_null("Inventory") as Inventory
	if inventory == null:
		return false
	if note != null:
		return not note.note_id.is_empty()
	if item.charm != null:
		var registry := player.charm_registry
		if not is_instance_valid(registry):
			return false
		var definition := registry.get_definition(item.charm.charm_id)
		if registry.is_owned(item.charm.charm_id):
			call_deferred("queue_free")
			return false
		return definition != null and definition.is_playable() and definition.effect_scene != null
	if item.weapon_blueprint != null:
		var weapons := player.weapon_controller
		var weapon_id := item.weapon_blueprint.weapon_id
		return is_instance_valid(weapons) and weapons.has_weapon_definition(weapon_id)
	# A generic note without an entry cannot grant anything and must not enter inventory.
	if (
		item.opens_note
		or item.item_id == NOTE_ITEM.item_id
		or item.item_id == BOSS_DIARY_ITEM.item_id
	):
		return false
	var has_space := inventory.get_available_space(item) > 0
	_report_refusal(inventory, player, has_space)
	return has_space


## Says why once per approach; walking away arms the notice again.
func _report_refusal(inventory: Inventory, player: Player, has_space: bool) -> void:
	var offset := player.global_position - global_position
	if has_space or Vector2(offset.x, offset.z).length() > REFUSAL_NOTICE_RADIUS_METERS:
		_refusal_reported = false
	elif not _refusal_reported:
		_refusal_reported = true
		inventory.notify_pickup_refused(item)


func _on_attraction_started(target: Node3D) -> void:
	if _idle_tween != null and _idle_tween.is_valid():
		_idle_tween.kill()
	if _drop_tween != null and _drop_tween.is_valid():
		_drop_tween.kill()
	sprite.position = _rest_position
	sprite.scale = _rest_scale
	if _highlight != null:
		_highlight.hide()
	if item != null and item.charm != null:
		_attraction.reset()
		_collecting = true
		var presentation := CHARM_UNLOCK.instantiate()
		get_tree().root.add_child(presentation)
		presentation.begin(self, target as Player)
	elif item != null and item.weapon_blueprint != null:
		var player := target as Player
		if not needs_blueprint_presentation(item.weapon_blueprint, player):
			return
		_attraction.reset()
		_collecting = true
		var presentation := _get_blueprint_unlock().instantiate()
		get_tree().root.add_child(presentation)
		presentation.begin(self, player)


## The presentation owns the reward transaction; this only releases the reserved pickup.
## A consumed pickup is removed; otherwise it reappears and can be collected again.
func finish_reward_presentation(consumed: bool) -> void:
	if consumed:
		if item != null and item.weapon_blueprint != null:
			get_node("/root/GameManager").set_story_flag(
				_blueprint_received_flag(item.weapon_blueprint.weapon_id)
			)
		queue_free()
		return
	sprite.show()
	if _highlight != null:
		_highlight.show()
	_collecting = false
	_attraction.set_enabled(true)
	_start_idle_animation()


## Kept for existing callers; Blueprint and Charm reveals share one release path.
func finish_blueprint_presentation(consumed: bool) -> void:
	finish_reward_presentation(consumed)


func _on_attraction_cancelled() -> void:
	_collecting = false
	if _highlight != null:
		_highlight.show()
	_start_idle_animation()


func _collect(target: Node3D) -> void:
	if not _can_attract(target):
		_attraction.retry()
		return
	var inventory := target.get_node_or_null("Inventory") as Inventory
	# Inventory signals may re-enter pickup code; reserve the transaction first.
	_collecting = true
	if note != null:
		get_node("/root/NoteProgress").discover(note)
		quantity = 0
		_notify_pickup(inventory, 1)
		_can_be_picked_up = false
		_attraction.complete()
		return
	if item.charm != null:
		# Charm pickups use the presentation started before attraction moves them.
		_collecting = false
		_attraction.retry()
		return
	if item.weapon_blueprint != null:
		var player := target as Player
		if needs_blueprint_presentation(item.weapon_blueprint, player):
			_collecting = false
			_on_attraction_started(player)
			return
		if not player.weapon_controller.set_blueprint_unlocked(
			item.weapon_blueprint.weapon_id, true
		):
			_collecting = false
			_attraction.retry()
			return
		quantity = 0
		_notify_pickup(inventory, 1)
		_can_be_picked_up = false
		_attraction.complete()
		return
	var requested_quantity := quantity
	quantity = inventory.add_item(item, quantity)
	_notify_pickup(inventory, requested_quantity - quantity)
	if quantity > 0:
		_collecting = false
		_attraction.retry()
		return
	_can_be_picked_up = false
	_attraction.complete()


func _notify_pickup(inventory: Inventory, accepted_quantity: int) -> void:
	if accepted_quantity <= 0:
		return
	get_node("/root/AudioManager").play_item_pickup()
	inventory.notify_item_picked_up(item, accepted_quantity)
