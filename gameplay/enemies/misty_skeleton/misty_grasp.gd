class_name MistyGrasp
extends MistyStrike
## A giant bone hand under the ground. Its fingertips break the surface around the marked
## circle, the fingers shoot up, then snap shut over the middle. Only the snap hurts: whoever
## is inside is held for a moment, otherwise the fingers close on nothing and crumble.

enum Phase { POKE, HOLD, SINK }

const TEXTURE := preload("res://assets/sprites/enemies/misty_skeleton/bone_finger.png")
const RATTLE_SOUND := preload("res://assets/audio/enemies/bone_rattle.wav")
const SNAP_SOUND := preload("res://assets/audio/enemies/crab_slam.wav")
const RATTLE_VOLUME_DB := -10.0
const SNAP_VOLUME_DB := -7.0
const FINGER_REGION := Rect2(0, 0, 128, 256)
const MOUND_REGION := Rect2(128, 184, 112, 72)
## Around the circle, from the right and counter-clockwise: four fingers and a thumb in front.
const FINGER_ANGLES_DEGREES: Array[float] = [-8.0, 48.0, 132.0, 188.0, 285.0]
const FINGER_SIZES: Array[float] = [0.95, 1.1, 1.1, 0.95, 0.72]
## The fingers and their mounds stay inside the warning.
const RIM_SHARE := 0.76
## Finger height over the radius of the circle.
const HEIGHT_PER_RADIUS := 1.95
const POKE_SHARE := 0.36
const ERUPT_SECONDS := 0.4
const SNAP_SECONDS := 0.14
## As long as the fingers are closing.
const HURT_SECONDS := SNAP_SECONDS
const MISS_HOLD_SECONDS := 0.65
const SINK_SECONDS := 0.4
const OPEN_LEAN_RADIANS := 0.42
const SHUT_LEAN_RADIANS := -0.5
## How far towards the middle the fingers reach when they shut.
const SHUT_PULL := 0.3
const HIT_SHAKE := Vector2(11.0, 0.26)
## It jerks its victim upwards but keeps hold of them.
const PUSH := 0.1
const HOP_RATIO := 10.0
const MISS_SHAKE := Vector2(5.0, 0.16)

var snare_seconds := 0.9
var snare_speed_multiplier := 0.1
var _radius := 1.3
var _delay := 0.45
var _age := 0.0
var _phase := Phase.POKE
var _caught := false
var _erupted := false
## Interrupted: it sinks back open from `_sink_height`, as it never shut.
var _cancelled := false
var _sink_height := 1.0
var _hold_seconds := MISS_HOLD_SECONDS
var _fingers: Array[Sprite3D] = []
var _mounds: Array[Sprite3D] = []
var _cracks: MeshInstance3D


## The fingers shut `delay` seconds from now.
func setup(source: MistySkeleton, radius: float, delay: float) -> void:
	_setup_source(source)
	_tag = &"bone_grasp"
	_push = PUSH
	_hop_ratio = HOP_RATIO
	_radius = radius
	_delay = maxf(ERUPT_SECONDS, delay)


func _ready() -> void:
	super()
	for index in FINGER_ANGLES_DEGREES.size():
		_mounds.append(_make_part(MOUND_REGION))
		_fingers.append(_make_part(FINGER_REGION))
		_mounds[index].scale = Vector3.ONE * 0.01
	# Placed by the caller right after entering the tree.
	_start.call_deferred()


func _start() -> void:
	_cracks = MistyImpact.add_cracks(get_parent(), global_position, _radius)
	get_node("/root/AudioManager").play_sfx_3d(
		RATTLE_SOUND, global_position, RATTLE_VOLUME_DB, randf_range(0.7, 0.8)
	)


func _exit_tree() -> void:
	if is_instance_valid(_cracks) and not _cracks.is_queued_for_deletion():
		_cracks.queue_free()


## The skeleton was interrupted: the fingers slip back without shutting.
func cancel() -> void:
	if _phase == Phase.POKE:
		_cancelled = true
		_sink_height = _get_poke_height()
		_sink()


func _physics_process(delta: float) -> void:
	_age += delta
	match _phase:
		Phase.POKE:
			if is_instance_valid(_cracks):
				MistyImpact.open_cracks(_cracks, 0.25 + 0.75 * _age / _delay)
			if not _erupted and _age >= _delay - ERUPT_SECONDS:
				_erupted = true
				MistyImpact.burst(get_parent(), global_position, &"mud", _radius)
			if _age >= _delay:
				_phase = Phase.HOLD
				_age = 0.0
				_snap()
		Phase.HOLD:
			if _age <= HURT_SECONDS and not _caught:
				_grab()
			if _age >= _hold_seconds:
				_sink()
		Phase.SINK:
			if _age >= SINK_SECONDS:
				queue_free()


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not is_instance_valid(camera):
		return
	var facing := camera.global_basis.orthonormalized()
	for index in _fingers.size():
		_pose_finger(index, facing)


func _snap() -> void:
	var at := global_position
	MistyImpact.ring(get_parent(), at, _radius, true)
	MistyImpact.burst(get_parent(), at, &"mud", _radius)
	get_node("/root/AudioManager").play_sfx_3d(
		SNAP_SOUND, at, SNAP_VOLUME_DB, randf_range(0.85, 0.95)
	)
	_grab()
	if not _caught:
		MistyImpact.shake(self, MISS_SHAKE.x, MISS_SHAKE.y)


func _grab() -> void:
	var hurt := _hit_around(global_position, _radius, Vector3.UP)
	if hurt.is_empty():
		return
	_caught = true
	_hold_seconds = snare_seconds
	MistyImpact.shake(self, HIT_SHAKE.x, HIT_SHAKE.y)
	MistyImpact.burst(get_parent(), global_position + Vector3.UP * 0.6, &"spark", 1.2)
	for actor: Node in hurt:
		if actor is Player:
			(actor as Player).apply_snare(snare_seconds, snare_speed_multiplier)


func _sink() -> void:
	_phase = Phase.SINK
	_age = 0.0
	if is_instance_valid(_cracks):
		MistyImpact.fade_cracks(_cracks)
		_cracks = null
	if not _caught and _erupted:
		MistyImpact.burst(get_parent(), global_position, &"mud", _radius * 0.8)


func _get_eruption() -> float:
	return clampf(1.0 - (_delay - _age) / ERUPT_SECONDS, 0.0, 1.0)


## Fingertips feel their way out, then the whole finger comes up.
func _get_poke_height() -> float:
	var poke := clampf(_age / 0.16, 0.0, 1.0) * POKE_SHARE
	return lerpf(poke, 1.0, 1.0 - pow(1.0 - _get_eruption(), 3.0))


func _pose_finger(index: int, facing: Basis) -> void:
	var angle := deg_to_rad(FINGER_ANGLES_DEGREES[index])
	var rim := Vector3(cos(angle), 0.0, -sin(angle)) * _radius * RIM_SHARE
	var side := signf(rim.x) if absf(rim.x) > 0.1 else 1.0
	var shown := POKE_SHARE
	var lean := OPEN_LEAN_RADIANS
	var pull := 0.0
	match _phase:
		Phase.POKE:
			shown = _get_poke_height()
			lean += sin(_age * 42.0 + index * 1.7) * 0.07 * (1.0 - _get_eruption())
		Phase.HOLD:
			var shut := clampf(_age / SNAP_SECONDS, 0.0, 1.0)
			shown = 1.0
			lean = lerpf(OPEN_LEAN_RADIANS, SHUT_LEAN_RADIANS, shut * shut)
			# A hard stop that rings out; a caught target is squeezed until it lets go.
			lean += sin(_age * 60.0) * 0.12 * exp(-_age * 12.0) * shut
			if _caught:
				lean -= absf(sin(_age * 9.0)) * 0.06
			pull = SHUT_PULL * shut
		Phase.SINK:
			shown = _sink_height * (1.0 - pow(clampf(_age / SINK_SECONDS, 0.0, 1.0), 2.0))
			if not _cancelled:
				lean = SHUT_LEAN_RADIANS
				pull = SHUT_PULL
	var finger := _fingers[index]
	var height := FINGER_REGION.size.y * clampf(shown, 0.01, 1.0)
	finger.visible = shown > 0.02
	# Cut at the ground instead of squashed: the finger really comes out of the mud.
	finger.region_rect = Rect2(FINGER_REGION.position, Vector2(FINGER_REGION.size.x, height))
	finger.offset.y = height * 0.5
	finger.flip_h = side > 0.0
	var size := FINGER_SIZES[index] * _radius * HEIGHT_PER_RADIUS
	size /= FINGER_REGION.size.y * finger.pixel_size
	finger.global_transform = Transform3D(
		facing * Basis(Vector3.BACK, -lean * side) * Basis.from_scale(Vector3.ONE * size),
		global_position + rim * (1.0 - pull)
	)
	var mound := _mounds[index]
	var heap := clampf(shown / POKE_SHARE, 0.0, 1.0) * size * 0.9
	mound.visible = heap > 0.02
	mound.global_transform = Transform3D(
		facing * Basis.from_scale(Vector3.ONE * maxf(0.01, heap)),
		global_position + rim * (1.0 - pull) + facing.z * 0.06
	)


func _make_part(region: Rect2) -> Sprite3D:
	var part := Sprite3D.new()
	part.texture = TEXTURE
	part.region_enabled = true
	part.region_rect = region
	part.shaded = true
	part.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	part.offset.y = region.size.y * 0.5
	part.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(part)
	return part
