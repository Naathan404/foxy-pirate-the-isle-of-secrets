class_name MistyBoneSpikes
extends MistyStrike
## Bones that stab the marked ground. Either the skeleton throws them straight up and they come
## down point first on every marked spot, or ribs break out of the ground all around it. They
## hurt once per target for as long as they stand, and nobody before or after that.

const TEXTURE := preload("res://assets/sprites/enemies/misty_skeleton/bone_spikes.png")
const SPIKE_REGION := Rect2(0, 0, 112, 256)
const RIB_REGION := Rect2(112, 0, 144, 256)
const THROW_SOUND := preload("res://assets/audio/enemies/bone_rattle.wav")
const LAND_SOUND := preload("res://assets/audio/enemies/crab_slam.wav")
const THROW_VOLUME_DB := -9.0
const LAND_VOLUME_DB := -8.0
## The bones of one spot: place in radii (x sideways, y towards the camera), then height in radii.
const SPOT_BONES: Array[Vector3] = [
	Vector3(0.0, 0.0, 2.3), Vector3(-0.56, 0.22, 1.5), Vector3(0.58, 0.16, 1.65)
]
const SPOT_LEANS: Array[float] = [0.05, 0.24, -0.22]
## The circles of ribs of a ring: distance from the middle in radii, count, height in radii.
const RING_CIRCLES: Array[Vector3] = [Vector3(0.84, 13.0, 0.62), Vector3(0.48, 7.0, 0.42)]
const SIZE_JITTER := 0.12
const SKY_METERS := 9.0
## The skeleton gathers strength for this share of the wind-up before the bones leave it.
const THROW_SHARE := 0.2
const RISE_SECONDS := 0.4
const FALL_SECONDS := 0.5
## Share of the fall at a steady speed; the rest of it gathers speed until the bone lands.
const FALL_STEADY_SHARE := 0.15
const ORDER_SECONDS := 0.02
## Pale copies that lag behind a falling bone.
const GHOST_COUNT := 2
const GHOST_LAG_SECONDS := 0.035
const GHOST_TINT := Color(0.86, 0.95, 0.9, 0.42)
## How much of a planted bone shows above the ground.
const PLANTED_SHARE := 0.86
const POKE_SHARE := 0.24
const ERUPT_SECONDS := 0.3
## The tips of a ring come up one after another and are all there by this share of the wind-up.
const RING_CLOSED_SHARE := 0.7
const RING_POKE_SHARE := 0.12
## Long enough to be seen, but shorter than `follow_through`.
const STAND_SECONDS := 0.6
const SINK_SECONDS := 0.45
const RING_ABOUT_RADIANS := 0.1
const SHAKE := Vector2(7.0, 0.2)
## Throws its victim off the bones.
const PUSH := 0.85


class Bone:
	var sprite: Sprite3D
	var ghosts: Array[Sprite3D] = []
	var region: Rect2
	var at := Vector3.ZERO
	var height := 1.0
	var lean := 0.0
	var flipped := false
	## Its turn: seconds for a thrown bone, a share of the wind-up for a rib.
	var order := 0.0
	var is_thrown := false


var _spots: Array[Vector3] = []
var _radius := 1.0
var _delay := 1.0
## Where the thrown bones leave the skeleton.
var _from := Vector3.ZERO
var _is_ring := false
var _age := 0.0
var _landed := false
var _cancelled := false
var _bones: Array[Bone] = []
var _cracks: MeshInstance3D


## Bones thrown up at `from` come down on every one of `spots` in `delay` seconds.
func setup(
	source: MistySkeleton, spots: Array[Vector3], radius: float, delay: float, from: Vector3
) -> void:
	_setup_source(source)
	_tag = &"bone_spikes"
	_push = PUSH
	_spots = spots
	_radius = radius
	_delay = delay
	_from = from


## Ribs break out of the ground everywhere within `radius` of `center` in `delay` seconds.
func setup_ring(source: MistySkeleton, center: Vector3, radius: float, delay: float) -> void:
	setup(source, [center], radius, delay, center)
	_is_ring = true


func _ready() -> void:
	super()
	if _is_ring:
		_add_ribs(_spots[0])
		_cracks = MistyImpact.add_cracks(get_parent(), _spots[0], _radius)
	else:
		for index in _spots.size():
			_add_spot_bones(_spots[index], index)
	get_node("/root/AudioManager").play_sfx_3d(
		THROW_SOUND, _from, THROW_VOLUME_DB, randf_range(0.85, 1.0)
	)


func _exit_tree() -> void:
	if is_instance_valid(_cracks) and not _cracks.is_queued_for_deletion():
		_cracks.queue_free()


## The skeleton was interrupted: the bones crumble without stabbing.
func cancel() -> void:
	if _landed or _cancelled:
		return
	_cancelled = true
	_age = 0.0
	_fade_cracks()


func _physics_process(delta: float) -> void:
	_age += delta
	if _cancelled or _landed:
		if _landed and _age <= STAND_SECONDS:
			_hurt()
		var end := SINK_SECONDS if _cancelled else STAND_SECONDS + SINK_SECONDS
		if _age >= end:
			queue_free()
		return
	if is_instance_valid(_cracks):
		MistyImpact.open_cracks(_cracks, _age / _delay)
	if _age >= _delay:
		_land()


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not is_instance_valid(camera):
		return
	var facing := camera.global_basis.orthonormalized()
	for bone: Bone in _bones:
		if _cancelled:
			_pose_crumbling(bone, facing)
		elif _landed:
			_pose_standing(bone, facing)
		elif _is_ring:
			_pose_rib(bone, facing)
		else:
			_pose_thrown(bone, facing)


func _land() -> void:
	_landed = true
	_age = 0.0
	_fade_cracks()
	for spot: Vector3 in _spots:
		MistyImpact.smash(get_parent(), spot, _radius, not _is_ring)
	MistyImpact.shake(self, SHAKE.x, SHAKE.y)
	get_node("/root/AudioManager").play_sfx_3d(
		LAND_SOUND, _spots[0], LAND_VOLUME_DB, randf_range(1.0, 1.15)
	)
	_hurt()


func _hurt() -> void:
	for spot: Vector3 in _spots:
		_hit_around(spot, _radius, Vector3.UP)


func _fade_cracks() -> void:
	if is_instance_valid(_cracks):
		MistyImpact.fade_cracks(_cracks)
	_cracks = null


func _add_spot_bones(spot: Vector3, spot_index: int) -> void:
	for index in SPOT_BONES.size():
		var place := SPOT_BONES[index]
		var bone := _add_bone(
			SPIKE_REGION, spot + Vector3(place.x, 0.0, place.y) * _radius, place.z * _radius
		)
		bone.lean = SPOT_LEANS[index]
		bone.order = ORDER_SECONDS * (spot_index + index)
		bone.is_thrown = true
		for _ghost in GHOST_COUNT:
			var ghost := _make_sprite(SPIKE_REGION)
			ghost.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
			ghost.modulate = GHOST_TINT
			bone.ghosts.append(ghost)


func _add_ribs(center: Vector3) -> void:
	var total := 0.0
	for circle: Vector3 in RING_CIRCLES:
		total += circle.y
	for circle: Vector3 in RING_CIRCLES:
		for index in int(circle.y):
			var around := Vector3.BACK.rotated(Vector3.UP, TAU * index / circle.y)
			var bone := _add_bone(
				RIB_REGION, center + around * circle.x * _radius, circle.z * _radius
			)
			# Bent outwards, like a crown of thorns.
			bone.flipped = around.x < 0.0
			bone.lean = -around.x * RING_ABOUT_RADIANS
			bone.order = (_bones.size() - 1) / total * (RING_CLOSED_SHARE - RING_POKE_SHARE)


func _add_bone(region: Rect2, at: Vector3, height: float) -> Bone:
	var bone := Bone.new()
	bone.sprite = _make_sprite(region)
	bone.region = region
	bone.at = at
	bone.height = height * randf_range(1.0 - SIZE_JITTER, 1.0 + SIZE_JITTER)
	_bones.append(bone)
	return bone


func _make_sprite(region: Rect2) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = TEXTURE
	sprite.region_enabled = true
	sprite.region_rect = region
	sprite.shaded = false
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	sprite.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	sprite.visible = false
	add_child(sprite)
	return sprite


## Point first up out of the skeleton, out of sight, then down on the mark, its copies behind it.
func _pose_thrown(bone: Bone, facing: Basis) -> void:
	_place_thrown(bone, bone.sprite, _age, facing)
	for index in bone.ghosts.size():
		_place_thrown(bone, bone.ghosts[index], _age - GHOST_LAG_SECONDS * (index + 1), facing)


func _place_thrown(bone: Bone, sprite: Sprite3D, age: float, facing: Basis) -> void:
	var rise := (age - _delay * THROW_SHARE - bone.order) / RISE_SECONDS
	var fall := 1.0 - (_delay - age) / FALL_SECONDS
	if rise >= 0.0 and rise <= 1.0:
		var at := _from + Vector3.UP * SKY_METERS * rise * rise
		_draw(bone, sprite, at, 1.0, PI + bone.lean, facing)
	elif fall >= 0.0 and rise > 1.0:
		var share := minf(fall, 1.0)
		var fallen := lerpf(share * share, share, FALL_STEADY_SHARE)
		var height := SKY_METERS * (1.0 - fallen)
		_draw(bone, sprite, bone.at + Vector3.UP * height, 1.0, bone.lean, facing)
	else:
		sprite.visible = false


## First only the tips, one after another around the circle, then all of it at once.
func _pose_rib(bone: Bone, facing: Basis) -> void:
	var poke := clampf((_age / _delay - bone.order) / RING_POKE_SHARE, 0.0, 1.0) * POKE_SHARE
	var erupt := clampf(1.0 - (_delay - _age) / ERUPT_SECONDS, 0.0, 1.0)
	var tremble := sin(_age * 46.0 + bone.order * 40.0) * 0.05 * (1.0 - erupt)
	var shown := lerpf(poke, 1.0, ease(erupt, 0.45))
	_draw(bone, bone.sprite, bone.at, shown, bone.lean + tremble, facing)


func _pose_standing(bone: Bone, facing: Basis) -> void:
	for ghost: Sprite3D in bone.ghosts:
		ghost.visible = false
	var sunk := clampf((_age - STAND_SECONDS) / SINK_SECONDS, 0.0, 1.0)
	var shown := PLANTED_SHARE if bone.is_thrown else 1.0
	# A hard stop that rings out.
	var ringing := sin(_age * 62.0) * 0.13 * exp(-_age * 13.0)
	_draw(bone, bone.sprite, bone.at, shown * (1.0 - sunk * sunk), bone.lean + ringing, facing)


func _pose_crumbling(bone: Bone, facing: Basis) -> void:
	for ghost: Sprite3D in bone.ghosts:
		ghost.visible = false
	if bone.is_thrown:
		# Still in the air: it is simply gone.
		bone.sprite.visible = false
		return
	var left := 1.0 - clampf(_age / SINK_SECONDS, 0.0, 1.0)
	_draw(bone, bone.sprite, bone.at, POKE_SHARE * left, bone.lean, facing)


## Cut at the ground instead of squashed, so a bone really goes into the mud.
func _draw(
	bone: Bone, sprite: Sprite3D, at: Vector3, shown: float, lean: float, facing: Basis
) -> void:
	sprite.visible = shown > 0.02
	if not sprite.visible:
		return
	var pixels := bone.region.size.y * shown
	sprite.region_rect = Rect2(bone.region.position, Vector2(bone.region.size.x, pixels))
	sprite.offset.y = pixels * 0.5
	sprite.flip_h = bone.flipped
	var size := bone.height / (bone.region.size.y * sprite.pixel_size)
	sprite.global_transform = Transform3D(
		facing * Basis(Vector3.BACK, lean) * Basis.from_scale(Vector3.ONE * size), at
	)
