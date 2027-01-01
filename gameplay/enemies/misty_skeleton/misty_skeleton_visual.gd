class_name MistySkeletonVisual
extends "res://gameplay/enemies/coral_skeleton/coral_skeleton_visual.gd"
## The Coral Skeleton rig in its swamp paint. Adds the flame in the lantern: its soul. To travel,
## the soul flares up, burns the body away from the lantern outwards and flies on alone.

enum Lantern { DARK, LIT, BLAZING }

const LANTERN_BONES: Dictionary[StringName, String] = {
	VIEW_FRONT: "F_gun",
	VIEW_SIDE: "S_gun",
	VIEW_BACK: "U_gun",
}
## Lantern glass from the bone, in Spine units (y points up in the artwork's own data).
const LANTERN_OFFSETS: Dictionary[StringName, Vector2] = {
	VIEW_FRONT: Vector2(228.0, 62.0),
	VIEW_SIDE: Vector2(243.0, 84.0),
	VIEW_BACK: Vector2(-215.0, 62.0),
}
const LANTERN_LEVELS: Dictionary[Lantern, float] = {
	Lantern.DARK: 0.0,
	Lantern.LIT: 0.85,
	Lantern.BLAZING: 1.35,
}
const BURN_SHADER := preload("res://gameplay/enemies/misty_skeleton/misty_burn.gdshader")
## Small enough to sit inside the lantern, so that the lantern stays in sight.
const LANTERN_FLAME_METERS := 0.8
const FLAME_RESPONSE := 7.0
## Towards the camera, so the flame is not half buried in the flat artwork.
const FLAME_LIFT_METERS := 0.12
const HOVER_METERS := 0.45
const MIST_FLAME_HEIGHT_METERS := 1.25
## The flame that is left of it while it drifts.
const MIST_FLAME_METERS := 2.95
## The flame first swells up in the lantern, is biggest while it swallows the body, and settles.
const SWELL_SHARE := 0.8
const SWELL_OVERSHOOT_METERS := 0.45
## The flame leaves the lantern for the middle of the body between these shares.
const MIST_LEAVE_SHARE := 0.3
const MIST_ARRIVE_SHARE := 0.9
## The fire spreads over the body between these shares, slowly at first, and is then this far from
## the lantern.
const BURN_START_SHARE := 0.1
const BURN_END_SHARE := 0.95
const BURN_METERS := 2.9
const BURN_EASE := 1.5
## A burning body is drawn up a little by the heat.
const BURN_STRETCH := Vector2(0.94, 1.07)
## The tail only shows once the flame is on its own.
const TAIL_START_SHARE := 0.8
const PALE_GLOW_SHARE := 0.45
const TAIL_COUNT := 4
const TAIL_RESPONSE := 15.0
const TAIL_SHRINK := 0.8
const GLOW_LIFT_METERS := 0.07
const LANTERN_GLOW_METERS := 3.2
const MIST_GLOW_METERS := 5.0
const LANTERN_GLOW_STRENGTH := 0.5
const MIST_GLOW_STRENGTH := 1.0
const MIST_BOB_METERS := 0.16
const MIST_BOB_HZ := 1.6
const COIL_SIZE := Vector2(1.16, 0.82)
const COIL_LEAN_RADIANS := 0.16
## The soul swells in the lantern while a strike charges, and trembles towards its end.
const CHARGE_SWELL := 0.5
const CHARGE_TREMBLE := 0.07
## It rises off the ground while it calls its bones.
const FLOAT_HEIGHT_METERS := 0.6
const FLOAT_SIZE := Vector2(0.95, 1.06)
const FLOAT_BOB_METERS := 0.05
const FLOAT_BOB_HZ := 1.6
const SNAP_SIZE := Vector2(0.84, 1.22)
const STRIKE_RECOVER_SECONDS := 0.42
const SLUMP_SIZE := Vector2(1.08, 0.84)
const SLUMP_SWAY_RADIANS := 0.13
const SLUMP_SWAY_HZ := 0.9
const STAR := preload("res://assets/sprites/effects/glint_star.png")
const STAR_COLOR := Color(1.0, 0.86, 0.4)
const STAR_COUNT := 3
const STAR_SIZE_METERS := 0.7
const STAR_ORBIT_METERS := 0.55
const STAR_TURNS_PER_SECOND := 0.9
const MIST_SHOWN_LIMIT := 0.98

## How long the next attack winds up; the wind-up pose is stretched to fit.
var wind_up_seconds := SHOT_CLIP_SECONDS
var _lantern_level := 0.0
var _lantern_target := 0.0
var _charge := 0.0
var _paleness := 0.0
var _mist_share := 0.0
var _flame: MeshInstance3D
var _glow: MeshInstance3D
## Smaller flames that lag behind each other, the comet tail of a drift.
var _tail: Array[MeshInstance3D] = []
var _slumped := false
var _strike_tween: Tween
var _stars: Array[Sprite3D] = []
## On the body only while it burns: its own material keeps casting shadows the rest of the time.
var _burn: ShaderMaterial
var _is_burning := false


func _ready() -> void:
	super()
	_flame = MistyFlame.make(Vector2.ONE)
	_flame.top_level = true
	_flame.set_instance_shader_parameter(&"face", 1.0)
	_glow = MistyFlame.make_ground_glow()
	_glow.top_level = true
	add_child(_glow)
	for _index in TAIL_COUNT:
		# Always behind the face, also when it flies up the screen and the tail is nearer.
		var ember := MistyFlame.make(Vector2.ONE, MistyFlame.RENDER_PRIORITY - 1)
		ember.top_level = true
		ember.visible = false
		add_child(ember)
		_tail.append(ember)
	add_child(_flame)


func _process(delta: float) -> void:
	super(delta)
	if is_instance_valid(_spine):
		_spine.visible = _mist_share < MIST_SHOWN_LIMIT
	if _slumped:
		set_pose(SLUMP_SIZE, sin(elapsed * TAU * SLUMP_SWAY_HZ) * SLUMP_SWAY_RADIANS)
	_update_stars()
	_update_flame(delta)
	_update_burn()


func set_lantern(level: Lantern) -> void:
	_lantern_target = LANTERN_LEVELS[level]


## Crouches as `share` goes from 0 to 1, or floats up with its lantern raised.
func wind_up(share: float, floats: bool) -> void:
	_kill_strike()
	_charge = clampf(share, 0.0, 1.0)
	var rise := 1.0 - pow(1.0 - clampf(share * 1.6, 0.0, 1.0), 3.0)
	if floats:
		lift_meters = FLOAT_HEIGHT_METERS * rise
		lift_meters += sin(elapsed * TAU * FLOAT_BOB_HZ) * FLOAT_BOB_METERS * rise
		set_pose(Vector2.ONE.lerp(FLOAT_SIZE, rise), -COIL_LEAN_RADIANS * 0.5 * rise)
	else:
		lift_meters = 0.0
		set_pose(Vector2.ONE.lerp(COIL_SIZE, rise), COIL_LEAN_RADIANS * rise)


## The blow itself: it snaps upright and sinks back to the ground.
func strike() -> void:
	_kill_strike()
	_charge = 0.0
	var lift := lift_meters
	_strike_tween = create_tween()
	(
		_strike_tween
		. tween_method(
			func(share: float) -> void:
				lift_meters = lift * maxf(0.0, 1.0 - share)
				set_pose(SNAP_SIZE.lerp(Vector2.ONE, share), -COIL_LEAN_RADIANS * (1.0 - share)),
			0.0,
			1.0,
			STRIKE_RECOVER_SECONDS
		)
		. set_trans(Tween.TRANS_ELASTIC)
		. set_ease(Tween.EASE_OUT)
	)


## Drops any attack pose at once.
func rest() -> void:
	_kill_strike()
	_charge = 0.0
	lift_meters = 0.0
	set_pose(Vector2.ONE, 0.0)


## Dazed: it sags and sways under circling stars.
func set_slumped(value: bool) -> void:
	_slumped = value
	rest()
	if value and _stars.is_empty():
		for _index in STAR_COUNT:
			_stars.append(_make_star())


## 0 is solid, 1 is nothing but the flame. In between, the ghost fire has eaten part of the body.
func set_mist(share: float) -> void:
	_mist_share = clampf(share, 0.0, 1.0)
	var heat := sin(_mist_share * PI)
	_squash = Vector3(lerpf(1.0, BURN_STRETCH.x, heat), lerpf(1.0, BURN_STRETCH.y, heat), 1.0)


## Puts the burning material on for as long as the body is half gone.
func _update_burn() -> void:
	if not is_instance_valid(_spine):
		return
	var burns := _mist_share > 0.0 and _mist_share < MIST_SHOWN_LIMIT
	if burns == _is_burning:
		return
	_is_burning = burns
	if not burns:
		_spine.set("normal_material", null)
		return
	# Spine copies the parameters when it takes the material, so they have to be set first.
	_burn = ShaderMaterial.new()
	_burn.shader = BURN_SHADER
	_burn.set_shader_parameter(&"soul_position", _spine.to_local(get_lantern_position()))
	_burn.set_shader_parameter(&"burn_meters", BURN_METERS)
	_burn.set_shader_parameter(&"body_scale", global_basis.x.length())
	_spine.set("normal_material", _burn)


## While it burns, the dark colour carries the hit flash and how far the fire has come.
func _apply_flash(sprite_node: Node) -> void:
	if not _is_burning:
		super(sprite_node)
		return
	var spread := clampf(inverse_lerp(BURN_START_SHARE, BURN_END_SHARE, _mist_share), 0.0, 1.0)
	var state := Color(_flash_strength, pow(spread, BURN_EASE), 0.0)
	# The usual colour has to be painted again once the fire is out.
	_slot_dark_color = UNSET_COLOR
	for slot in _spine.get_skeleton().get_slots():
		var pose = slot.get_applied_pose()
		pose.set_has_dark_color(true)
		pose.set_dark_color(state)


## Also draws a burning copy, so that the first transformation does not stutter.
func build_warmup_spine() -> Node3D:
	var spine := super()
	if spine == null:
		return null
	var burning := _make_spine()
	var material := ShaderMaterial.new()
	material.shader = BURN_SHADER
	burning.set("normal_material", material)
	spine.add_child(burning)
	return spine


## 1 is the washed-out flame of a mirage.
func set_paleness(paleness: float) -> void:
	_paleness = paleness
	_flame.set_instance_shader_parameter(&"paleness", paleness)
	for ember: MeshInstance3D in _tail:
		ember.set_instance_shader_parameter(&"paleness", paleness)


func play_death_feedback() -> bool:
	_lantern_target = 0.0
	set_slumped(false)
	return super()


func _get_wind_up_seconds() -> float:
	return wind_up_seconds


func _update_flame(delta: float) -> void:
	var response := 1.0 - exp(-FLAME_RESPONSE * delta)
	_lantern_level = lerpf(_lantern_level, _lantern_target, response)
	_flame.visible = _lantern_level > 0.02
	_glow.visible = _flame.visible
	if not _flame.visible:
		for ember: MeshInstance3D in _tail:
			ember.visible = false
		return
	var bob := sin(elapsed * TAU * MIST_BOB_HZ) * MIST_BOB_METERS
	var drifting := (
		global_position + Vector3.UP * (MIST_FLAME_HEIGHT_METERS + bob) * global_basis.y.length()
	)
	var swell := smoothstep(0.0, SWELL_SHARE, _mist_share)
	var size := lerpf(LANTERN_FLAME_METERS, MIST_FLAME_METERS, swell)
	size += SWELL_OVERSHOOT_METERS * sin(_mist_share * PI)
	size *= 1.0 + _charge * (CHARGE_SWELL + CHARGE_TREMBLE * sin(elapsed * 40.0) * _charge)
	size *= global_basis.x.length()
	var away := smoothstep(MIST_LEAVE_SHARE, MIST_ARRIVE_SHARE, _mist_share)
	# While it waits in the mist the flame wanders about instead of hanging still.
	drifting += (
		Vector3(sin(elapsed * 2.1), 0.5 * sin(elapsed * 3.7), cos(elapsed * 1.7)) * HOVER_METERS
	)
	_flame.global_transform = Transform3D(
		Basis.from_scale(Vector3.ONE * size), get_lantern_position().lerp(drifting, away)
	)
	_flame.set_instance_shader_parameter(&"strength", _lantern_level)
	_update_glow()
	_update_tail(size, delta)


func _update_glow() -> void:
	var width := lerpf(LANTERN_GLOW_METERS, MIST_GLOW_METERS, _mist_share) * global_basis.x.length()
	_glow.global_transform = Transform3D(
		Basis.from_scale(Vector3(width, 1.0, width)),
		Vector3(
			_flame.global_position.x, global_position.y + GLOW_LIFT_METERS, _flame.global_position.z
		)
	)
	var light := lerpf(LANTERN_GLOW_STRENGTH, MIST_GLOW_STRENGTH, _mist_share)
	light *= lerpf(1.0, PALE_GLOW_SHARE, _paleness)
	_glow.set_instance_shader_parameter(&"strength", light * _lantern_level)


func _update_tail(size: float, delta: float) -> void:
	var ahead := _flame.global_position
	var follow := 1.0 - exp(-TAIL_RESPONSE * delta)
	for index in _tail.size():
		var ember := _tail[index]
		size *= TAIL_SHRINK
		if not ember.visible:
			ember.global_position = ahead
		ember.visible = _mist_share > TAIL_START_SHARE
		ember.global_position = ember.global_position.lerp(ahead, follow)
		ember.scale = Vector3.ONE * size
		var fade := 1.0 - float(index + 1) / (_tail.size() + 1)
		ember.set_instance_shader_parameter(&"strength", _lantern_level * _mist_share * fade)
		ahead = ember.global_position


func _update_stars() -> void:
	if _stars.is_empty():
		return
	var top := get_top_position()
	for index in _stars.size():
		var star := _stars[index]
		star.visible = _slumped and top.is_finite()
		if not star.visible:
			continue
		var angle := (elapsed * STAR_TURNS_PER_SECOND + float(index) / STAR_COUNT) * TAU
		var size := global_basis.x.length()
		star.global_position = (
			top + Vector3(cos(angle), 0.35, sin(angle)) * STAR_ORBIT_METERS * size
		)
		star.scale = Vector3.ONE * size


func _make_star() -> Sprite3D:
	var star := Sprite3D.new()
	star.texture = STAR
	star.modulate = STAR_COLOR
	star.pixel_size = STAR_SIZE_METERS / STAR.get_width()
	star.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	star.top_level = true
	star.visible = false
	add_child(star)
	return star


func _kill_strike() -> void:
	if _strike_tween != null:
		_strike_tween.kill()
		_strike_tween = null


func get_lantern_position() -> Vector3:
	var fallback := global_position + Vector3.UP * MIST_FLAME_HEIGHT_METERS
	if not is_instance_valid(_spine):
		return fallback
	var bone = _spine.get_skeleton().find_bone(LANTERN_BONES[_view])
	if bone == null:
		return fallback
	var pose = bone.get_applied_pose()
	var offset: Vector2 = LANTERN_OFFSETS[_view]
	# The bone's own axes, with Spine's y pointing down at runtime.
	var point := Vector2(
		pose.get_a() * offset.x + pose.get_b() * offset.y + pose.get_world_x(),
		pose.get_c() * offset.x + pose.get_d() * offset.y + pose.get_world_y()
	)
	var world: Vector3 = _spine.to_global(Vector3(point.x, -point.y, 0.0) * spine_pixel_size)
	var camera := get_viewport().get_camera_3d()
	if is_instance_valid(camera):
		world += camera.global_basis.z * FLAME_LIFT_METERS
	return world
