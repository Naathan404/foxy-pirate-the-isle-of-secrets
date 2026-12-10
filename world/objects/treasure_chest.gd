class_name TreasureChest
extends DestructibleProp
## Rương giữ nguyên sau khi mở; dùng chung máu, hurtbox và flash với vật thể phá được.

const ITEM_PICKUP_PATH := "res://gameplay/inventory/item_pickup.tscn"
const CONSTRUCTION_STONE: BaseItem = preload("res://data/items/materials/curse_stone.tres")
const OPEN_SOUND := preload("res://assets/audio/world/chest_open.wav")
const OPEN_VOLUME_DB := -9.0
const LOOT_SPREAD_ANGLE := 2.39996323
## Special rewards leave after the gold has burst out, one beat apart.
const SHOWCASE_DELAY_SECONDS := 0.55
const SHOWCASE_STAGGER_SECONDS := 0.3
## Angle between neighbouring special rewards, fanned out toward the camera.
const SHOWCASE_FAN_RADIANS := 0.95
## One Charm use takes this much HP from a chest, however many times it hits it.
const CHARM_USE_DAMAGE_HP := 1.0

const CAMERA_ZOOM_TWEEN_META := &"treasure_chest_zoom_tween"
const CAMERA_ZOOM_BASE_META := &"treasure_chest_zoom_base"

@export_group("Chest State")
## Ảnh hiển thị sau khi rương hết máu.
@export var depleted_texture: Texture2D = preload("res://assets/sprites/objects/chest_opened.png")

@export_group("Chest Hit Feedback")
## Hitstop khi trúng đòn và khi mở rương, tính bằng giây.
@export_range(0.0, 0.3, 0.005, "suffix:s") var chest_hitstop: float = 0.0
@export_range(0.0, 0.3, 0.005, "suffix:s") var open_hitstop: float = 0.0
## Cường độ rung camera theo pixel và thời gian rung.
@export_range(0.0, 20.0, 0.1) var chest_shake: float = 2.0
@export_range(0.0, 20.0, 0.1) var open_shake: float = 6.0
@export_range(0.0, 1.0, 0.01, "suffix:s") var chest_shake_duration: float = 0.14
@export_range(0.0, 1.0, 0.01, "suffix:s") var open_shake_duration: float = 0.22
## Góc lắc của sprite sau đòn thường và đòn mở rương.
@export_range(0.0, 45.0, 0.5, "degrees") var wobble_degrees: float = 9.0
@export_range(0.0, 60.0, 0.5, "degrees") var open_wobble_degrees: float = 18.0
@export_range(0.01, 1.0, 0.01, "suffix:s") var wobble_step_seconds: float = 0.07
## Tỉ lệ góc khi lắc ngược lại trước khi về vị trí ban đầu.
@export_range(0.0, 1.0, 0.05) var wobble_return_ratio: float = 0.6
## Hệ số scale khi mở rương; feedback đòn thường dùng Hit Scale.
@export_range(1.0, 2.0, 0.01) var open_scale: float = 1.3
## Hệ số thời gian flash khi mở rương.
@export_range(1.0, 4.0, 0.1) var open_flash_duration_multiplier: float = 1.5

@export_group("Camera Punch")
## Hệ số FOV hoặc kích thước camera khi zoom; nhỏ hơn 1 là zoom gần.
@export_range(0.5, 1.0, 0.01) var zoom_factor: float = 0.9
@export_range(0.0, 1.0, 0.01, "suffix:s") var zoom_in_seconds: float = 0.1
@export_range(0.0, 2.0, 0.01, "suffix:s") var zoom_out_seconds: float = 0.3

@export_group("Gold Burst")
## Số xu được chọn ngẫu nhiên trong khoảng này; mỗi xu có giá trị 1 vàng.
@export_range(0, 1000, 1) var gold_min: int = 10
@export_range(0, 1000, 1) var gold_max: int = 20
## Vị trí bắt đầu theo tọa độ cục bộ của rương.
@export var gold_origin_offset: Vector3 = Vector3.ZERO
## Chiều cao và thời gian bay của xu; trail và điểm rơi dùng hệ pickup hiện có.
@export_range(0.0, 10.0, 0.1, "suffix:m") var gold_flight_height: float = 2.0
@export_range(0.05, 3.0, 0.05, "suffix:s") var gold_flight_duration: float = 0.8

@export_group("Item Drops")
@export_range(1, 999, 1) var cursed_stone_count: int = 1
## Each entry rolls once independently. Empty arrays mean no item or note drops.
@export var item_drops: Array[ChestItemDrop] = []
@export var note_drops: Array[ChestNoteDrop] = []
@export var loot_origin_offset: Vector3 = Vector3.ZERO

var _wobble: Tween
var _rest_rotation: Vector3
var _random := RandomNumberGenerator.new()
var _showcase_queue: Array[ItemPickup] = []
## Charm uses that already took their HP from this chest.
var _counted_charm_casts: Dictionary[int, bool] = {}


func _ready() -> void:
	super()
	if is_instance_valid(visual_root):
		_rest_rotation = visual_root.rotation
	_prepare_loot_pools.call_deferred()


func _prepare_loot_pools() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	LootTrailPool.for_scene(self)
	if maxi(gold_min, gold_max) > 0:
		GoldPickupPool.for_scene(self)


func receive_damage(damage: DamageContext) -> float:
	if _destroyed or damage == null or damage.source_team != CombatTeams.PLAYER:
		return 0.0
	var charm_cast := damage.charm_cast_id
	if charm_cast != 0:
		if _counted_charm_casts.has(charm_cast):
			return 0.0
		damage.amount_hp = CHARM_USE_DAMAGE_HP
		damage.is_critical = false
	var applied := _health.take_damage(damage.amount_hp)
	if applied <= 0.0:
		return 0.0
	if charm_cast != 0:
		_counted_charm_casts[charm_cast] = true
	var opening := not _health.is_alive()
	if opening:
		_destroyed = true
		_hurtbox.enabled = false
		_hurtbox.set_deferred("monitorable", false)
		if visual_root is Sprite3D and depleted_texture != null:
			(visual_root as Sprite3D).texture = depleted_texture
	damaged.emit(applied)
	var flash_duration := hit_flash_duration
	if opening:
		hit_flash_duration *= open_flash_duration_multiplier
	_play_hit_feedback()
	hit_flash_duration = flash_duration
	if opening and is_instance_valid(visual_root):
		visual_root.scale = _visual_scale * open_scale
	_play_wobble(open_wobble_degrees if opening else wobble_degrees)
	get_node("/root/HitstopController").request(open_hitstop if opening else chest_hitstop)
	get_node("/root/ScreenShakeController").request(
		open_shake if opening else chest_shake,
		open_shake_duration if opening else chest_shake_duration
	)
	if opening:
		get_node("/root/AudioManager").play_sfx_3d(OPEN_SOUND, global_position, OPEN_VOLUME_DB)
		_punch_camera()
		_drop_gold()
		_drop_items_and_notes()
		destroyed.emit()
	else:
		_play_material_sound(false)
	return applied


func is_opened() -> bool:
	return _destroyed


## Charms hit a chest like any target, so it opens through `receive_damage` and its loot drops.
func can_charm_shatter() -> bool:
	return false


## A chest is not scenery: a heavy charge (an elite crab's dash) does not burst it, because the
## scenery break would skip the chest's own opening and lose its loot.
func break_from_impact() -> void:
	pass


## Restore the opened appearance without replaying rewards or camera effects. Used when a
## room is rebuilt after the chest was opened earlier in the run.
func restore_opened() -> void:
	_destroyed = true
	_health.set_current_hp(0.0)
	_hurtbox.enabled = false
	_hurtbox.set_deferred("monitorable", false)
	if visual_root is Sprite3D and depleted_texture != null:
		(visual_root as Sprite3D).texture = depleted_texture
	_lay_out_unclaimed_rewards.call_deferred()


## Unique loot vanishes on departure. Keep guaranteed unlocks recoverable from opened chests
## until their receipt, including a blueprint whose forge permission came from an older save.
func _lay_out_unclaimed_rewards() -> void:
	var game_manager := get_node("/root/GameManager")
	# Progress carried into a new room is restored only after the room is built.
	if game_manager.state == game_manager.State.TRANSITION:
		await game_manager.scene_transition_finished
	if not is_inside_tree() or get_parent() == null:
		return
	var player := game_manager.player as Player
	if not is_instance_valid(player):
		return
	var index := 0
	var angle := _random.randf_range(0.0, TAU)
	for drop in item_drops:
		if drop == null or drop.item == null or drop.quantity <= 0 or drop.chance < 1.0:
			continue
		if drop.item.charm != null:
			if (
				not is_instance_valid(player.charm_registry)
				or player.charm_registry.is_owned(drop.item.charm.charm_id)
			):
				continue
		elif drop.item.weapon_blueprint != null:
			if (
				not is_instance_valid(player.weapon_controller)
				or not ItemPickup.needs_blueprint_presentation(drop.item.weapon_blueprint, player)
			):
				continue
		else:
			continue
		_spawn_pickup(drop.item, null, 1, angle + index * LOOT_SPREAD_ANGLE)
		index += 1


func _play_wobble(angle_degrees: float) -> void:
	if not is_instance_valid(visual_root):
		return
	if _wobble != null and _wobble.is_valid():
		_wobble.kill()
	var angle := deg_to_rad(angle_degrees)
	_wobble = create_tween().set_ignore_time_scale(true)
	_wobble.tween_property(visual_root, "rotation:z", _rest_rotation.z + angle, wobble_step_seconds)
	_wobble.tween_property(
		visual_root,
		"rotation:z",
		_rest_rotation.z - angle * wobble_return_ratio,
		wobble_step_seconds
	)
	_wobble.tween_property(visual_root, "rotation:z", _rest_rotation.z, wobble_step_seconds)


func _punch_camera() -> void:
	var camera := get_viewport().get_camera_3d()
	if not is_instance_valid(camera):
		return
	var property := "size" if camera.projection == Camera3D.PROJECTION_ORTHOGONAL else "fov"
	var original := float(camera.get(property))
	var previous: Tween
	if camera.has_meta(CAMERA_ZOOM_TWEEN_META):
		previous = camera.get_meta(CAMERA_ZOOM_TWEEN_META) as Tween
	if previous != null and previous.is_valid():
		original = float(camera.get_meta(CAMERA_ZOOM_BASE_META, original))
		previous.kill()
	# Bind to the camera so the reset still completes if the chest leaves the tree.
	var tween := camera.create_tween().set_ignore_time_scale(true)
	camera.set_meta(CAMERA_ZOOM_TWEEN_META, tween)
	camera.set_meta(CAMERA_ZOOM_BASE_META, original)
	(
		tween
		. tween_property(camera, property, original * zoom_factor, zoom_in_seconds)
		. set_trans(Tween.TRANS_SINE)
		. set_ease(Tween.EASE_OUT)
	)
	(
		tween
		. tween_property(camera, property, original, zoom_out_seconds)
		. set_trans(Tween.TRANS_SINE)
		. set_ease(Tween.EASE_IN_OUT)
	)
	tween.tween_callback(
		func():
			if (
				is_instance_valid(camera)
				and camera.has_meta(CAMERA_ZOOM_TWEEN_META)
				and camera.get_meta(CAMERA_ZOOM_TWEEN_META) == tween
			):
				camera.remove_meta(CAMERA_ZOOM_TWEEN_META)
				camera.remove_meta(CAMERA_ZOOM_BASE_META)
	)


func _drop_gold() -> void:
	var pool := GoldPickupPool.for_scene(self)
	if pool == null:
		return
	var count := _random.randi_range(mini(gold_min, gold_max), maxi(gold_min, gold_max))
	var angle := _random.randf_range(0.0, TAU)
	pool.spawn_gold(
		to_global(gold_origin_offset),
		count,
		Vector3(cos(angle), 0.0, sin(angle)),
		gold_flight_height,
		gold_flight_duration
	)


func _drop_items_and_notes() -> void:
	if not is_inside_tree() or get_parent() == null:
		return
	var angle := _random.randf_range(0.0, TAU)
	_spawn_pickup(CONSTRUCTION_STONE, null, cursed_stone_count, angle)
	var index := 1
	for drop in item_drops:
		if drop == null or drop.item == null or drop.quantity <= 0 or not _roll_drop(drop.chance):
			continue
		_spawn_pickup(drop.item, null, drop.quantity, angle + index * LOOT_SPREAD_ANGLE)
		index += 1
	for drop in note_drops:
		if (
			drop == null
			or drop.note == null
			or drop.note.note_id.is_empty()
			or not _roll_drop(drop.chance)
		):
			continue
		_spawn_pickup(null, drop.note, 1, angle + index * LOOT_SPREAD_ANGLE)
		index += 1


func _roll_drop(chance: float) -> bool:
	return chance >= 1.0 or (chance > 0.0 and _random.randf() < chance)


func _spawn_pickup(item: BaseItem, note: MonsterNote, quantity: int, angle: float) -> void:
	# ItemPickup also uses the reward/Player scripts. Resolve its scene after loading has
	# finished, instead of caching an empty PackedScene from a circular preload.
	var pickup := (load(ITEM_PICKUP_PATH) as PackedScene).instantiate() as ItemPickup
	pickup.item = item
	pickup.note = note
	pickup.quantity = quantity
	get_parent().add_child(pickup)
	pickup.global_position = to_global(loot_origin_offset)
	_eject_pickup(pickup, Vector3(cos(angle), 0.0, sin(angle)))


## Ordinary loot scatters at once. Special rewards are gathered first, because they share one
## fan and a subclass may add more of them in the same frame.
func _eject_pickup(pickup: ItemPickup, direction: Vector3) -> void:
	if not pickup.is_special_reward():
		pickup.play_drop_animation(direction)
		return
	if _showcase_queue.is_empty():
		_launch_showcase.call_deferred()
	pickup.hide()
	_showcase_queue.append(pickup)


func _launch_showcase() -> void:
	if not is_inside_tree():
		_showcase_queue.clear()
		return
	var camera := get_viewport().get_camera_3d()
	# In front of the chest on screen, where neither its sprite nor the coins cover them.
	var front := camera.global_basis.z if camera != null else Vector3.BACK
	front = Vector3(front.x, 0.0, front.z).normalized()
	var count := _showcase_queue.size()
	for index in count:
		var pickup := _showcase_queue[index]
		if not is_instance_valid(pickup):
			continue
		var turn := (index - (count - 1) * 0.5) * SHOWCASE_FAN_RADIANS
		pickup.play_showcase_drop(
			front.rotated(Vector3.UP, turn),
			SHOWCASE_DELAY_SECONDS + index * SHOWCASE_STAGGER_SECONDS
		)
	_showcase_queue.clear()
