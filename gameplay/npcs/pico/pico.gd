extends Node3D
## Pico plants his feet while perched; only airborne poses flap and hover.

signal landed

const GROUND_SHEET := preload("res://assets/sprites/npcs/pico/pico_ground_sheet.png")
const WING_SHEET := preload("res://assets/sprites/npcs/pico/pico_wing_sheet.png")
const SHEET_FRAMES := 2
## Opaque artwork bounds, measured once from these sheets; ignore faint export pixels.
const GROUND_ART_BOUNDS := Rect2i(183, 18, 558, 854)
const WING_ART_BOUNDS := Rect2i(72, 56, 765, 767)
const FLIGHT_ARC_METERS := 2.8
## Caps the height compensation of the upright art under a very steep camera.
const MIN_UPRIGHT_FACING := 0.5
const GROUND_CLEARANCE_METERS := 0.04
const GROUND_RAY_UP_METERS := 8.0
const GROUND_RAY_DOWN_METERS := 24.0
const BREATH_SPEED := 2.6
const BREATH_SCALE := 0.012
const TALK_BEATS_PER_SECOND := 6.0
const TALK_PHRASE_SECONDS := 0.95
const TALK_PAUSE_SECONDS := 0.18
const TALK_NOD_RADIANS := 0.018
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
var _flight: Tween
var _ground_frames: Array[Texture2D] = []
var _wing_frames: Array[Texture2D] = []
var _ground_rect: Rect2i
var _wing_rect: Rect2i
var _ground_point := Vector3.ZERO
var _has_ground := false
var _can_land := false
var _flight_progress := 0.0

@onready var _sprite: Sprite3D = $Sprite3D
@onready var _shadow: MeshInstance3D = $GroundShadow
@onready var _body: StaticBody3D = $MovementBody
@onready var _body_shape: CollisionShape3D = $MovementBody/CollisionShape3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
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
	_clock += delta
	if _speaking:
		_speech_clock += delta
	_update_art()
	_update_shadow()


func _physics_process(_delta: float) -> void:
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


func fly_to(destination: Vector3, seconds: float = 1.8) -> void:
	if _flight != null and _flight.is_valid():
		_flight.kill()
	var ground := _ground_below(destination)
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
		_get_upright_basis(camera)
		* Basis(Vector3.BACK, angle)
		* Basis.from_scale(Vector3(1.0, vertical_scale, 1.0))
	)
	# Pin the visible toes to the root, not the centre of a padded billboard.
	var foot := Vector3(
		0.0, (frames[frame].get_height() * 0.5 - rect.end.y) * _sprite.pixel_size, 0.0
	)
	_sprite.position = -(_sprite.basis * foot)
	if _airborne:
		var bob_weight := 1.0
		if _flying and _can_land:
			bob_weight -= smoothstep(LANDING_PHASE_START, 1.0, _flight_progress)
		_sprite.position.y += (
			sin(_clock * WING_BEATS_PER_SECOND * TAU) * HOVER_BOB_METERS * bob_weight
		)


## Stands the art on the ground, turned to the camera. A card leaning back with the camera
## would push Pico's head into upright scenery behind him; the stretch keeps the same height
## on screen.
func _get_upright_basis(camera: Camera3D) -> Basis:
	var right := camera.global_basis.x
	right.y = 0.0
	right = right.normalized()
	var facing := right.cross(Vector3.UP)
	var stretch := 1.0 / maxf(camera.global_basis.y.dot(Vector3.UP), MIN_UPRIGHT_FACING)
	return Basis(right, Vector3.UP * stretch, facing)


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
	_refresh_ground(global_position)
	if _has_ground:
		global_position.y = _ground_point.y + GROUND_CLEARANCE_METERS
		_set_airborne(false)
	else:
		_set_airborne(true)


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


func _refresh_ground(point: Vector3) -> void:
	var ground := _ground_below(point)
	_has_ground = not ground.is_empty()
	if _has_ground:
		_ground_point = ground.position


func _update_shadow() -> void:
	_shadow.visible = _has_ground
	if not _has_ground:
		return
	_shadow.global_position = _ground_point + Vector3.UP * SHADOW_LIFT_METERS
	var material := _shadow.material_override as ShaderMaterial
	material.set_shader_parameter(
		"opacity", SHADOW_AIR_OPACITY if _airborne else SHADOW_GROUND_OPACITY
	)
