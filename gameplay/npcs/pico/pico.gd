extends Node3D
## Pico plants his feet while perched; only airborne poses flap and hover.

signal landed

const GROUND_SHEET := preload("res://assets/sprites/npcs/pico/pico_ground_sheet.png")
const WING_SHEET := preload("res://assets/sprites/npcs/pico/pico_wing_sheet.png")
const ART_SHADER: Shader = preload("res://world/effects/camera_facing_art.gdshader")
const SHEET_FRAMES := 2
## Opaque artwork bounds, measured once from these sheets; ignore faint export pixels.
const GROUND_ART_BOUNDS := Rect2i(183, 18, 558, 854)
const WING_ART_BOUNDS := Rect2i(72, 56, 765, 767)
const FLIGHT_ARC_METERS := 2.8
## The Wreckwake opening flight, relative to Foxy: Pico enters from the first point, perches at
## the second, and leaves towards the third, the opposite way she came.
const ARRIVAL_OFFSET := Vector3(-12.0, 9.0, 5.0)
## In front of Foxy (toward the camera), never behind her where her sprite would cover Pico.
const PERCH_OFFSET := Vector3(-2.5, 0.0, 1.8)
const DEPARTURE_OFFSET := Vector3(12.0, 9.0, -5.0)
const DEPARTURE_FADE_SECONDS := 0.5
const FOLLOW_RESPONSE_PER_SECOND := 6.0
const GROUND_CLEARANCE_METERS := 0.04
const GROUND_RAY_UP_METERS := 8.0
const GROUND_RAY_DOWN_METERS := 24.0
## Radius of the probe that checks a landing spot is clear of props and NPCs.
const CLEARANCE_RADIUS_METERS := 0.6
const CLEARANCE_STEPS := 12
## Keeps the probe sphere off the floor it stands on, which would otherwise count as a hit.
const CLEARANCE_LIFT_METERS := 0.05
## Landing spots stay this far from points that must stay free, such as a campfire.
const KEEP_CLEAR_METERS := 2.6
const KEEP_CLEAR_RING_STEP_METERS := 0.5
const KEEP_CLEAR_SEARCH_METERS := 4.0
const BREATH_SPEED := 2.6
const BREATH_SCALE := 0.012
const TALK_BEATS_PER_SECOND := 6.0
const TALK_PHRASE_SECONDS := 0.95
const TALK_PAUSE_SECONDS := 0.18
const TALK_NOD_RADIANS := 0.018
const FLAP_SOUND := preload("res://assets/audio/foley/pico_flap.wav")
const FLAP_VOLUME_DB := -23.0
const WING_BEATS_PER_SECOND := 4.5
const HOVER_BOB_METERS := 0.08
const FLIGHT_ROLL_RADIANS := 0.035
const LANDING_PHASE_START := 0.8
const SHADOW_LIFT_METERS := 0.025
const SHADOW_GROUND_OPACITY := 0.28
const SHADOW_AIR_OPACITY := 0.12

@export_range(0.5, 3.0, 0.05, "suffix:m") var body_height_meters := 1.6
@export var start_airborne := false

var _clock := 0.0
var _speech_clock := 0.0
var _speaking := false
var _airborne := false
var _flying := false
var _fading := false
var _flight: Tween
var _follow_target: Node3D
var _follow_offset := Vector3.ZERO
var _ground_frames: Array[Texture2D] = []
var _wing_frames: Array[Texture2D] = []
var _ground_rect: Rect2i
var _wing_rect: Rect2i
var _ground_point := Vector3.ZERO
var _has_ground := false
var _can_land := false
var _flight_progress := 0.0
var _art_material: ShaderMaterial

@onready var _sprite: Sprite3D = $Sprite3D
@onready var _shadow: MeshInstance3D = $GroundShadow
@onready var _body: StaticBody3D = $MovementBody
@onready var _body_shape: CollisionShape3D = $MovementBody/CollisionShape3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_art_material = ShaderMaterial.new()
	_art_material.shader = ART_SHADER
	_art_material.set_shader_parameter("unshaded", true)
	_sprite.material_override = _art_material
	_ground_frames = _sheet_frames(GROUND_SHEET)
	_wing_frames = _sheet_frames(WING_SHEET)
	_ground_rect = GROUND_ART_BOUNDS
	_wing_rect = WING_ART_BOUNDS
	_shadow.top_level = true
	_shadow.material_override = _shadow.material_override.duplicate()
	_set_airborne(start_airborne)
	if not start_airborne:
		_settle_on_ground.call_deferred()


func _process(delta: float) -> void:
	var beat := floori(_clock * WING_BEATS_PER_SECOND)
	_clock += delta
	if _airborne and is_visible_in_tree() and floori(_clock * WING_BEATS_PER_SECOND) != beat:
		get_node("/root/AudioManager").play_sfx_3d(
			FLAP_SOUND, global_position, FLAP_VOLUME_DB, randf_range(0.93, 1.07)
		)
	if _speaking:
		_speech_clock += delta
	_update_art()
	_update_shadow()


func _physics_process(delta: float) -> void:
	if is_instance_valid(_follow_target):
		var position_goal := _follow_target.global_position + _follow_offset
		global_position = global_position.lerp(
			position_goal, 1.0 - exp(-FOLLOW_RESPONSE_PER_SECOND * delta)
		)
		face_toward(_follow_target.global_position)
	if _airborne:
		_refresh_ground(global_position)


func set_speaking(active: bool) -> void:
	if active and not _speaking:
		_speech_clock = 0.0
	_speaking = active


## Face a world target along the billboard's screen-horizontal axis.
func face_toward(target: Vector3) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var horizontal := camera.global_basis.x.dot(target - global_position)
	if not is_zero_approx(horizontal):
		_sprite.flip_h = horizontal > 0.0


func follow_in_flight(target: Node3D, offset: Vector3) -> void:
	if _flight != null and _flight.is_valid():
		_flight.kill()
	_follow_target = target
	_follow_offset = offset
	_flying = true
	_set_airborne(true)


## With `allow_landing` false Pico stays in the air at `destination`, for flying out of sight.
func fly_to(destination: Vector3, seconds: float = 1.8, allow_landing: bool = true) -> void:
	_follow_target = null
	if _flight != null and _flight.is_valid():
		_flight.kill()
	var ground := _ground_below(destination) if allow_landing else {}
	_can_land = not ground.is_empty()
	if _can_land:
		destination.y = ground.position.y + GROUND_CLEARANCE_METERS
	_set_airborne(true)
	_flying = true
	_flight_progress = 0.0
	_sprite.flip_h = destination.x > global_position.x
	var origin := global_position
	_flight = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_flight.tween_method(_fly_step.bind(origin, destination), 0.0, 1.0, seconds)
	_flight.tween_callback(_finish_flight)


## Flies in the way Pico does in the Wreckwake opening and lands beside Foxy. Set `start_airborne`
## before adding Pico to the tree, then await `landed`.
func arrive_beside(foxy_position: Vector3, seconds: float, keep_clear: Array[Vector3] = []) -> void:
	global_position = foxy_position + ARRIVAL_OFFSET
	fly_to(find_clear_ground(foxy_position + PERCH_OFFSET, 0.0, 1.0, keep_clear), seconds)


## From wherever she stands now, without starting again from the screen corner.
func fly_beside(foxy_position: Vector3, seconds: float, keep_clear: Array[Vector3] = []) -> void:
	fly_to(find_clear_ground(foxy_position + PERCH_OFFSET, 0.0, 1.0, keep_clear), seconds)


## Flies off the opposite way she came in, out of sight, then fades. Await it, then free Pico.
func depart_from(foxy_position: Vector3, seconds: float) -> void:
	fly_to(foxy_position + DEPARTURE_OFFSET, seconds, false)
	await landed
	fade_out(DEPARTURE_FADE_SECONDS)
	await get_tree().create_timer(DEPARTURE_FADE_SECONDS).timeout


func is_flying() -> bool:
	return _flying


func is_airborne() -> bool:
	return _airborne


func _sheet_frames(sheet: Texture2D) -> Array[Texture2D]:
	var frames: Array[Texture2D] = []
	var frame_width := sheet.get_width() / SHEET_FRAMES
	for frame: int in SHEET_FRAMES:
		var texture := AtlasTexture.new()
		texture.atlas = sheet
		texture.region = Rect2(frame * frame_width, 0, frame_width, sheet.get_height())
		frames.append(texture)
	return frames


func _update_art() -> void:
	var frame := 0
	var rect := _ground_rect
	var frames := _ground_frames
	var angle := 0.0
	var vertical_scale := 1.0 + sin(_clock * BREATH_SPEED) * BREATH_SCALE
	if _airborne:
		frame = int(_clock * WING_BEATS_PER_SECOND * SHEET_FRAMES) % SHEET_FRAMES
		frames = _wing_frames
		rect = _wing_rect
		angle = sin(_clock * WING_BEATS_PER_SECOND * TAU) * FLIGHT_ROLL_RADIANS
	elif _speaking:
		var in_phrase := fmod(_speech_clock, TALK_PHRASE_SECONDS) > TALK_PAUSE_SECONDS
		var beat := sin(_speech_clock * TALK_BEATS_PER_SECOND * TAU)
		frame = 1 if in_phrase and beat > 0.0 else 0
		angle = beat * TALK_NOD_RADIANS
	_sprite.texture = frames[frame]
	_sprite.pixel_size = body_height_meters / float(rect.size.y)
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	_sprite.basis = (
		global_basis.inverse()
		* camera.global_basis.orthonormalized()
		* Basis(Vector3.BACK, angle)
		* Basis.from_scale(Vector3(1.0, vertical_scale, 1.0))
	)
	# Pin the visible toes to the root, not the centre of a padded billboard.
	var foot := Vector3(
		0.0, (frames[frame].get_height() * 0.5 - rect.end.y) * _sprite.pixel_size, 0.0
	)
	_sprite.position = -(_sprite.basis * foot)
	_art_material.set_shader_parameter("foot_local", foot)
	_art_material.set_shader_parameter("sprite_texture", WING_SHEET if _airborne else GROUND_SHEET)
	if _airborne:
		var bob_weight := 1.0
		if _flying and _can_land:
			bob_weight -= smoothstep(LANDING_PHASE_START, 1.0, _flight_progress)
		_sprite.position.y += (
			sin(_clock * WING_BEATS_PER_SECOND * TAU) * HOVER_BOB_METERS * bob_weight
		)


func _fly_step(progress: float, origin: Vector3, destination: Vector3) -> void:
	_flight_progress = progress
	global_position = origin.lerp(destination, progress)
	global_position.y += sin(progress * PI) * FLIGHT_ARC_METERS


func _finish_flight() -> void:
	_flying = false
	if _can_land:
		_settle_on_ground()
	else:
		_set_airborne(true)
	landed.emit()


func _settle_on_ground() -> void:
	# A deferred landing from _ready must not cancel a flight that has already started.
	if _flying:
		return
	_refresh_ground(global_position)
	if _has_ground:
		global_position.y = _ground_point.y + GROUND_CLEARANCE_METERS
		_set_airborne(false)
	else:
		_set_airborne(true)


## Fades the bird and its shadow out, so a departure leaves the screen instead of popping out.
func fade_out(seconds: float) -> void:
	_fading = true
	var tween := create_tween()
	tween.tween_property(_sprite, "modulate:a", 0.0, seconds)


func _set_airborne(active: bool) -> void:
	_airborne = active
	_body_shape.set_deferred("disabled", active)


func _ground_below(point: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(
		point + Vector3.UP * GROUND_RAY_UP_METERS,
		point + Vector3.DOWN * GROUND_RAY_DOWN_METERS,
		CombatLayers.WORLD
	)
	query.exclude = [_body.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query)


## A ground point between `min_meters` and `max_meters` from `center` where Pico can stand without
## sitting on a prop, a wall or an NPC, and farther than `KEEP_CLEAR_METERS` from every point in
## `keep_clear` (a campfire has no collision, so it must be named). Falls back to `center` when no
## spot around it is clear.
func find_clear_ground(
	center: Vector3, min_meters: float, max_meters: float, keep_clear: Array[Vector3] = []
) -> Vector3:
	var space := get_world_3d().direct_space_state
	var shape := SphereShape3D.new()
	shape.radius = CLEARANCE_RADIUS_METERS
	var mid := (min_meters + max_meters) * 0.5
	var rings: Array[float] = [mid, min_meters, max_meters]
	if not keep_clear.is_empty():
		# The first spots can all sit on the point to avoid; look farther out, nearest first.
		var ring := max_meters + KEEP_CLEAR_RING_STEP_METERS
		while ring <= max_meters + KEEP_CLEAR_SEARCH_METERS:
			rings.append(ring)
			ring += KEEP_CLEAR_RING_STEP_METERS
	for ring: float in rings:
		for step: int in CLEARANCE_STEPS:
			var angle := TAU * float(step) / float(CLEARANCE_STEPS)
			var candidate := center + Vector3(cos(angle), 0.0, sin(angle)) * ring
			var ground := _ground_below(candidate)
			if ground.is_empty():
				continue
			if _is_near_any(ground.position, keep_clear):
				continue
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = shape
			query.transform = Transform3D(
				Basis(),
				ground.position + Vector3.UP * (CLEARANCE_RADIUS_METERS + CLEARANCE_LIFT_METERS)
			)
			query.collision_mask = 0xFFFFFFFF
			query.exclude = [_body.get_rid()]
			if space.intersect_shape(query, 1).is_empty():
				return ground.position
	return center


func _is_near_any(point: Vector3, spots: Array[Vector3]) -> bool:
	for spot in spots:
		if Vector2(point.x, point.z).distance_to(Vector2(spot.x, spot.z)) < KEEP_CLEAR_METERS:
			return true
	return false


func _refresh_ground(point: Vector3) -> void:
	var ground := _ground_below(point)
	_has_ground = not ground.is_empty()
	if _has_ground:
		_ground_point = ground.position


func _update_shadow() -> void:
	_shadow.visible = _has_ground and not _fading
	if not _has_ground:
		return
	_shadow.global_position = _ground_point + Vector3.UP * SHADOW_LIFT_METERS
	var material := _shadow.material_override as ShaderMaterial
	material.set_shader_parameter(
		"opacity", SHADOW_AIR_OPACITY if _airborne else SHADOW_GROUND_OPACITY
	)
