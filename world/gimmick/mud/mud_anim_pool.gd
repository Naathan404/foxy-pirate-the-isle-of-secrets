class_name MudAnimPool
extends Node3D
## Manages pooled frame-animated mud bubbles, water-mud splash eruptions, and ground spread stains.

const BUBBLE_SHEET := preload("res://assets/sprites/gimmick/mud/Mud_Bubble_Sheet.png")
const SPLASH_SHEET := preload("res://assets/sprites/gimmick/mud/Mud_Splash_Sheet.png")
const SPREAD_SHEET := preload("res://assets/sprites/gimmick/mud/Mud_Spread_Sheet.png")

const BUBBLE_FRAME_COUNT: int = 8
const BUBBLE_DURATION_SECONDS: float = 0.92
const BUBBLE_SPAWN_MIN_INTERVAL: float = 0.16
const BUBBLE_SPAWN_MAX_INTERVAL: float = 0.38
const GROUND_SPREAD_OFFSET_Y: float = 0.044
const SPLASH_DURATION_SECONDS: float = 0.48
const SPREAD_BASE_ALPHA: float = 0.45
const SPREAD_DURATION_SECONDS: float = 0.46
const SURFACE_SPRITE_OFFSET_Y: float = 0.055

var _zone_size := Vector2(10.0, 6.5)
var _use_ellipse: bool = true
var _ellipse_ratio: float = 0.92
var _local_circles := PackedVector3Array()
var _bubble_slots: Array[Dictionary] = []
var _splash_slots: Array[Dictionary] = []
var _spread_slots: Array[Dictionary] = []
var _bubble_timer: float = 0.15
var _ambient_splash_timer: float = 1.4
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func configure(
	zone_size: Vector2,
	use_ellipse: bool,
	ellipse_ratio: float,
	bubble_pool_size: int,
	splash_pool_size: int,
	spread_pool_size: int,
	local_circles: PackedVector3Array = PackedVector3Array(),
) -> void:
	_zone_size = zone_size
	_use_ellipse = use_ellipse
	_ellipse_ratio = ellipse_ratio
	_local_circles = local_circles
	if _bubble_slots.is_empty():
		_init_pool(
			_bubble_slots,
			"MudBubble",
			bubble_pool_size,
			BUBBLE_SHEET,
			0.0052,
			Vector2(0.0, 28.0),
			true,
			0,
		)
	if _splash_slots.is_empty():
		_init_pool(
			_splash_slots,
			"MudSplash",
			splash_pool_size,
			SPLASH_SHEET,
			0.0062,
			Vector2(0.0, 108.0),
			true,
			3,
		)
	if _spread_slots.is_empty():
		_init_pool(
			_spread_slots,
			"MudSpread",
			spread_pool_size,
			SPREAD_SHEET,
			0.0048,
			Vector2.ZERO,
			false,
			-1,
		)


func step(delta: float, active_emissions: bool) -> void:
	var dt := maxf(delta, 0.0)
	_advance_slots(_bubble_slots, dt)
	_advance_slots(_splash_slots, dt)
	_advance_slots(_spread_slots, dt)
	if not active_emissions:
		return

	_bubble_timer -= dt
	if _bubble_timer <= 0.0:
		_bubble_timer = _rng.randf_range(BUBBLE_SPAWN_MIN_INTERVAL, BUBBLE_SPAWN_MAX_INTERVAL)
		spawn_bubble_at(_pick_random_local_point(), _rng.randf_range(0.75, 1.25))

	_ambient_splash_timer -= dt
	if _ambient_splash_timer <= 0.0:
		_ambient_splash_timer = _rng.randf_range(1.6, 3.4)
		var pt := _pick_random_local_point()
		spawn_splash_at(pt, _rng.randf_range(0.55, 0.82))
		spawn_spread_at(pt, _rng.randf_range(0.65, 0.95))


func spawn_bubble_at(local_point: Vector3, sprite_scale: float = 1.0) -> void:
	_trigger_slot(
		_bubble_slots,
		Vector3(local_point.x, SURFACE_SPRITE_OFFSET_Y, local_point.z),
		BUBBLE_DURATION_SECONDS * _rng.randf_range(0.85, 1.15),
		sprite_scale,
		false,
		0.94,
	)


func spawn_splash_at(local_point: Vector3, sprite_scale: float = 1.0) -> void:
	_trigger_slot(
		_splash_slots,
		Vector3(local_point.x, SURFACE_SPRITE_OFFSET_Y, local_point.z),
		SPLASH_DURATION_SECONDS,
		sprite_scale,
		false,
		0.94,
	)


func spawn_spread_at(local_point: Vector3, sprite_scale: float = 1.0) -> void:
	_trigger_slot(
		_spread_slots,
		Vector3(local_point.x, GROUND_SPREAD_OFFSET_Y, local_point.z),
		SPREAD_DURATION_SECONDS,
		sprite_scale,
		true,
		SPREAD_BASE_ALPHA,
	)


func clear_all() -> void:
	for pool in [_bubble_slots, _splash_slots, _spread_slots]:
		for slot: Dictionary in pool:
			slot["active"] = false
			var sprite := slot["sprite"] as Sprite3D
			if is_instance_valid(sprite):
				sprite.visible = false


func get_active_bubble_count() -> int:
	return _count_active(_bubble_slots)


func get_active_splash_count() -> int:
	return _count_active(_splash_slots)


func get_active_spread_count() -> int:
	return _count_active(_spread_slots)


func _init_pool(
	target_pool: Array[Dictionary],
	prefix: String,
	count: int,
	sheet_tex: Texture2D,
	pixel_size: float,
	sprite_offset: Vector2,
	use_billboard: bool,
	priority: int,
) -> void:
	for i in maxi(count, 0):
		var sprite := Sprite3D.new()
		sprite.name = "%s%02d" % [prefix, i]
		sprite.texture = sheet_tex
		sprite.hframes = 4
		sprite.vframes = 2
		sprite.frame = 0
		sprite.pixel_size = pixel_size
		sprite.offset = sprite_offset
		sprite.shaded = false
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sprite.render_priority = priority
		if use_billboard:
			sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		else:
			sprite.rotation.x = -PI * 0.5
		sprite.visible = false
		add_child(sprite)
		(
			target_pool
			. append(
				{
					"sprite": sprite,
					"active": false,
					"elapsed": 0.0,
					"duration": 1.0,
					"base_scale": 1.0,
				}
			)
		)


func _trigger_slot(
	pool: Array[Dictionary],
	local_pos: Vector3,
	duration_seconds: float,
	sprite_scale: float,
	random_yaw: bool,
	base_alpha: float = 0.94,
) -> void:
	if pool.is_empty():
		return
	var chosen: Dictionary = pool[0]
	var best_elapsed: float = -1.0
	for slot: Dictionary in pool:
		if not bool(slot["active"]):
			chosen = slot
			break
		if float(slot["elapsed"]) > best_elapsed:
			best_elapsed = float(slot["elapsed"])
			chosen = slot

	chosen["active"] = true
	chosen["elapsed"] = 0.0
	chosen["duration"] = maxf(duration_seconds, 0.15)
	chosen["base_scale"] = sprite_scale
	chosen["base_alpha"] = base_alpha
	var sprite := chosen["sprite"] as Sprite3D
	if is_instance_valid(sprite):
		sprite.position = local_pos
		sprite.frame = 0
		sprite.scale = Vector3.ONE * sprite_scale
		if random_yaw:
			sprite.rotation.y = _rng.randf_range(0.0, TAU)
		sprite.modulate.a = base_alpha
		sprite.visible = true


func _advance_slots(pool: Array[Dictionary], delta: float) -> void:
	for slot: Dictionary in pool:
		if not bool(slot["active"]):
			continue
		var elapsed := float(slot["elapsed"]) + delta
		var duration := float(slot["duration"])
		slot["elapsed"] = elapsed
		var sprite := slot["sprite"] as Sprite3D
		if not is_instance_valid(sprite):
			slot["active"] = false
			continue
		if elapsed >= duration:
			slot["active"] = false
			sprite.visible = false
			continue
		var progress := clampf(elapsed / duration, 0.0, 0.999)
		sprite.frame = clampi(int(progress * float(BUBBLE_FRAME_COUNT)), 0, BUBBLE_FRAME_COUNT - 1)
		var base_alpha := float(slot.get("base_alpha", 0.94))
		sprite.modulate.a = base_alpha * (1.0 - smoothstep(0.55, 1.0, progress))


func _pick_random_local_point() -> Vector3:
	if not _local_circles.is_empty():
		var circle := _local_circles[_rng.randi_range(0, _local_circles.size() - 1)]
		var angle := _rng.randf_range(0.0, TAU)
		var dist := sqrt(_rng.randf()) * maxf(circle.z * 0.78, 0.15)
		return Vector3(circle.x + cos(angle) * dist, 0.0, circle.y + sin(angle) * dist)
	var half_x := _zone_size.x * 0.40
	var half_z := _zone_size.y * 0.40
	for _attempt in range(8):
		var lx := _rng.randf_range(-half_x, half_x)
		var lz := _rng.randf_range(-half_z, half_z)
		if not _use_ellipse:
			return Vector3(lx, 0.0, lz)
		var nx := lx / maxf(_zone_size.x * 0.5, 0.1)
		var nz := lz / maxf(_zone_size.y * 0.5, 0.1)
		if nx * nx + nz * nz <= _ellipse_ratio * 0.78:
			return Vector3(lx, 0.0, lz)
	return Vector3.ZERO


func _count_active(pool: Array[Dictionary]) -> int:
	var active_count := 0
	for slot: Dictionary in pool:
		if bool(slot["active"]):
			active_count += 1
	return active_count
