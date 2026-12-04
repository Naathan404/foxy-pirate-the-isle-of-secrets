@tool
class_name NightMarketDressing
extends Node3D
## Procedural black market dressing: sagging lantern strings, flat rugs, light pools on the
## sand, fireflies, coin glints and low mist. Generated children are never saved with the scene.

enum Tone { AMBER, TEAL, VIOLET }

const TONE_COLORS: Array[Color] = [
	Color(1.0, 0.6, 0.22),
	Color(0.25, 0.95, 0.78),
	Color(0.68, 0.38, 1.0),
]
const STRING_SEGMENTS := 18
const BULB_EVERY_SEGMENTS := 2
const STRING_SAG_METERS := 0.85
const CORD_RADIUS_METERS := 0.025
const POLE_RADIUS_METERS := 0.09
const BULB_RADIUS_METERS := 0.13
const BULB_DROP_METERS := 0.2
const BULB_ENERGY := 2.6
const BULB_SIDES := 8
const ROD_SIDES := 5
const CORD_COLOR := Color(0.17, 0.1, 0.09)
const WOOD_COLOR := Color(0.28, 0.16, 0.11)
const RUG_HEIGHT_METERS := 0.025
const RUG_PIXELS_PER_METER := 24
const RUG_BORDER_PIXELS := 5
const RUG_STRIPE_PIXELS := 18
const RUG_FRINGE_PIXELS := 6
const RUG_CLOTH := Color(0.4, 0.09, 0.15)
const RUG_STRIPE := Color(0.14, 0.27, 0.29)
const RUG_TRIM := Color(0.76, 0.57, 0.28)
const POOL_HEIGHT_METERS := 0.045
const POOL_ALPHA := 0.3
const FLICKER_SPEED := 2.3
const FLICKER_RATIO := 0.12
const PHASE_STEP := 1.7
const DOT_PIXELS := 32
const FIREFLY_COUNT := 46
const FIREFLY_SIZE_METERS := 0.16
const FIREFLY_LIFETIME_SECONDS := 7.0
const FIREFLY_HEIGHT_METERS := 1.8
const COIN_COUNT := 14
const COIN_SIZE_METERS := 0.12
const COIN_LIFETIME_SECONDS := 1.6
const MIST_COUNT := 9
const MIST_SIZE_METERS := 7.0
const MIST_LIFETIME_SECONDS := 12.0
const MIST_COLOR := Color(0.45, 0.38, 0.72, 0.14)
const MIST_HEIGHT_METERS := 0.7

## Lantern strings as pairs of pole tops: entries 0-1 form one string, 2-3 the next.
@export var string_ends: PackedVector3Array = PackedVector3Array()
## Rugs on the sand: x, z, width, depth in metres.
@export var rugs: Array[Vector4] = []
## Light pools on the sand: x, z, radius in metres, Tone.
@export var light_pools: Array[Vector4] = []
## Half extents of the area the fireflies and mist drift over.
@export var ambience_extents_meters := Vector2(13.0, 13.0)
## Where coins catch the light, in front of the trader's counter.
@export var coin_glint_center := Vector3(0.0, 1.0, -7.5)
@export var flicker_lights: Array[OmniLight3D] = []

var _clock_seconds := 0.0
var _base_energies := PackedFloat32Array()
var _bulb_materials: Array[StandardMaterial3D] = []
var _pool_materials: Array[StandardMaterial3D] = []
var _dot: GradientTexture2D


func _ready() -> void:
	_dot = _build_dot()
	for tone: Color in TONE_COLORS:
		_bulb_materials.append(_build_bulb_material(tone))
		_pool_materials.append(_build_pool_material(tone))
	for light: OmniLight3D in flicker_lights:
		_base_energies.append(light.light_energy)
	_build_strings()
	for rug: Vector4 in rugs:
		_build_rug(rug)
	for pool: Vector4 in light_pools:
		_build_pool(pool)
	_build_fireflies()
	_build_coin_glints()
	_build_mist()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_clock_seconds += delta
	for index: int in flicker_lights.size():
		var wave := _get_flicker(index)
		flicker_lights[index].light_energy = _base_energies[index] * (1.0 + FLICKER_RATIO * wave)
	for index: int in _bulb_materials.size():
		var wave := _get_flicker(index)
		_bulb_materials[index].emission_energy_multiplier = BULB_ENERGY * (1.0 + wave * 0.25)


## Two detuned sines read as an unsteady flame without any randomness per frame.
func _get_flicker(index: int) -> float:
	var time := _clock_seconds * FLICKER_SPEED + index * PHASE_STEP
	return (sin(time) + sin(time * 2.7)) * 0.5


## Cords and poles merge into one mesh per material and bulbs share one MultiMesh per
## tone, so the strings cost a handful of draw calls however long they are.
func _build_strings() -> void:
	var cords := SurfaceTool.new()
	var poles := SurfaceTool.new()
	var bulb_spots: Array[PackedVector3Array] = []
	for tone: Color in TONE_COLORS:
		bulb_spots.append(PackedVector3Array())
	var bulb_count := 0
	for pair: int in floori(string_ends.size() * 0.5):
		var start := string_ends[pair * 2]
		var end := string_ends[pair * 2 + 1]
		for top: Vector3 in [start, end]:
			_append_rod(poles, Vector3(top.x, 0.0, top.z), top, POLE_RADIUS_METERS)
		var previous := start
		for step: int in range(1, STRING_SEGMENTS + 1):
			var ratio := float(step) / STRING_SEGMENTS
			var point := start.lerp(end, ratio)
			point.y -= sin(ratio * PI) * STRING_SAG_METERS
			_append_rod(cords, previous, point, CORD_RADIUS_METERS)
			previous = point
			if step % BULB_EVERY_SEGMENTS != 0 or step == STRING_SEGMENTS:
				continue
			bulb_spots[bulb_count % bulb_spots.size()].append(
				point + Vector3.DOWN * BULB_DROP_METERS
			)
			bulb_count += 1
	if bulb_count == 0:
		return
	_add_mesh(cords.commit(), _build_flat_material(CORD_COLOR))
	_add_mesh(poles.commit(), _build_flat_material(WOOD_COLOR))
	for tone: int in bulb_spots.size():
		_add_bulbs(bulb_spots[tone], _bulb_materials[tone])


func _append_rod(surface: SurfaceTool, from: Vector3, to: Vector3, radius: float) -> void:
	var span := to - from
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = span.length()
	mesh.radial_segments = ROD_SIDES
	mesh.rings = 0
	var rotation_to_span := Basis(Quaternion(Vector3.UP, span.normalized()))
	surface.append_from(mesh, 0, Transform3D(rotation_to_span, from + span * 0.5))


func _add_bulbs(spots: PackedVector3Array, material: Material) -> void:
	var bulb := SphereMesh.new()
	bulb.radius = BULB_RADIUS_METERS
	bulb.height = BULB_RADIUS_METERS * 2.6
	bulb.radial_segments = BULB_SIDES
	bulb.rings = floori(BULB_SIDES * 0.5)
	var bulbs := MultiMesh.new()
	bulbs.transform_format = MultiMesh.TRANSFORM_3D
	bulbs.mesh = bulb
	bulbs.instance_count = spots.size()
	for index: int in spots.size():
		bulbs.set_instance_transform(index, Transform3D(Basis.IDENTITY, spots[index]))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = bulbs
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


## Rugs are flat cloth, so they may lie on the ground rather than stand as props.
func _build_rug(rug: Vector4) -> void:
	var width := roundi(rug.z * RUG_PIXELS_PER_METER)
	var depth := roundi(rug.w * RUG_PIXELS_PER_METER)
	var image := Image.create_empty(width, depth, false, Image.FORMAT_RGBA8)
	image.fill(RUG_CLOTH)
	for x: int in range(RUG_STRIPE_PIXELS, width, RUG_STRIPE_PIXELS * 2):
		image.fill_rect(Rect2i(x, 0, RUG_STRIPE_PIXELS / 2, depth), RUG_STRIPE)
	var border := RUG_BORDER_PIXELS
	for inset: int in [border, border * 3]:
		var inner := Rect2i(inset, inset, width - inset * 2, depth - inset * 2)
		image.fill_rect(Rect2i(inner.position, Vector2i(inner.size.x, 2)), RUG_TRIM)
		image.fill_rect(Rect2i(inner.position.x, inner.end.y - 2, inner.size.x, 2), RUG_TRIM)
		image.fill_rect(Rect2i(inner.position, Vector2i(2, inner.size.y)), RUG_TRIM)
		image.fill_rect(Rect2i(inner.end.x - 2, inner.position.y, 2, inner.size.y), RUG_TRIM)
	# Fringe: gaps cut into both short ends.
	for y: int in range(0, depth, 4):
		image.fill_rect(Rect2i(0, y, RUG_FRINGE_PIXELS / 2, 2), Color.TRANSPARENT)
		image.fill_rect(Rect2i(width - RUG_FRINGE_PIXELS / 2, y, 3, 2), Color.TRANSPARENT)
	var material := StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.roughness = 1.0
	var plane := PlaneMesh.new()
	plane.size = Vector2(rug.z, rug.w)
	_add_mesh(plane, material).position = Vector3(rug.x, RUG_HEIGHT_METERS, rug.y)


## Painted light costs no light slots, so every stall can have its own colour.
func _build_pool(pool: Vector4) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * pool.z * 2.0
	var tone := clampi(int(pool.w), 0, _pool_materials.size() - 1)
	_add_mesh(plane, _pool_materials[tone]).position = Vector3(pool.x, POOL_HEIGHT_METERS, pool.y)


func _build_fireflies() -> void:
	for tone: Color in [TONE_COLORS[Tone.AMBER], TONE_COLORS[Tone.TEAL]]:
		var flies := _build_particles(
			FIREFLY_COUNT / 2, FIREFLY_LIFETIME_SECONDS, FIREFLY_SIZE_METERS, tone, true
		)
		flies.emission_box_extents = Vector3(
			ambience_extents_meters.x, 1.2, ambience_extents_meters.y
		)
		flies.position.y = FIREFLY_HEIGHT_METERS
		flies.spread = 180.0
		flies.initial_velocity_min = 0.1
		flies.initial_velocity_max = 0.45


func _build_coin_glints() -> void:
	var coins := _build_particles(
		COIN_COUNT, COIN_LIFETIME_SECONDS, COIN_SIZE_METERS, TONE_COLORS[Tone.AMBER], true
	)
	coins.emission_box_extents = Vector3(2.8, 0.5, 0.6)
	coins.position = coin_glint_center
	coins.initial_velocity_min = 0.05
	coins.initial_velocity_max = 0.2


func _build_mist() -> void:
	var mist := _build_particles(
		MIST_COUNT, MIST_LIFETIME_SECONDS, MIST_SIZE_METERS, MIST_COLOR, false
	)
	mist.emission_box_extents = Vector3(ambience_extents_meters.x, 0.2, ambience_extents_meters.y)
	mist.position.y = MIST_HEIGHT_METERS
	mist.direction = Vector3.RIGHT
	mist.spread = 25.0
	mist.initial_velocity_min = 0.15
	mist.initial_velocity_max = 0.45


func _build_particles(
	amount: int, lifetime: float, size: float, color: Color, additive: bool
) -> CPUParticles3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = _dot
	if additive:
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = material
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	fade.colors = PackedColorArray([Color(color, 0.0), color, color, Color(color, 0.0)])
	var particles := CPUParticles3D.new()
	particles.mesh = quad
	particles.amount = amount
	particles.lifetime = lifetime
	particles.preprocess = lifetime
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.gravity = Vector3.ZERO
	particles.scale_amount_min = 0.5
	particles.color_ramp = fade
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(particles)
	return particles


func _add_mesh(mesh: Mesh, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	return instance


func _build_flat_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	return material


func _build_bulb_material(tone: Color) -> StandardMaterial3D:
	var material := _build_flat_material(tone)
	material.emission_enabled = true
	material.emission = tone
	material.emission_energy_multiplier = BULB_ENERGY
	return material


func _build_pool_material(tone: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_color = Color(tone, POOL_ALPHA)
	material.albedo_texture = _dot
	return material


func _build_dot() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = DOT_PIXELS
	texture.height = DOT_PIXELS
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	return texture
