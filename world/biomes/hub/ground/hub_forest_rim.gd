@tool
class_name HubForestRim
extends Node3D
## Grows backdrop pines and tall grass just outside a HubTerrain's outline and hands the same
## outline to the edge darkness. Scenery only: no collision, never breaks. Generated nodes are
## never saved with the scene; `generation_seed` keeps the forest the same every visit.

## One band of plants along the outline.
enum Row { UNDERGROWTH, NEAR, FAR }

const FOLIAGE_SHADER: Shader = preload("res://world/biomes/hub/ground/hub_rim_foliage.gdshader")
## Matches MAX_RECTS in hub_edge_darkness.gdshader.
const MAX_DARKNESS_RECTS := 40
const ROW_OFFSETS_METERS: Array[float] = [0.45, 1.5, 4.4]
const ROW_SPACING_METERS: Array[float] = [2.3, 3.1, 3.6]
const ROW_MIN_GAP_METERS: Array[float] = [1.7, 2.2, 2.6]
const ROW_JITTER_METERS: Array[float] = [0.35, 0.7, 1.2]
const TREE_PIXEL_SIZE := 0.0062
const GRASS_PIXEL_SIZE := 0.0023
const SCALE_MIN := 0.78
const SCALE_MAX := 1.12
## A plant with floor close behind it (north of it) stands between that floor and the camera,
## so it grows short and low enough to frame the edge without hiding anyone on it.
const SCREEN_REACH_METERS := 8
const SCREEN_HALF_WIDTH_METERS := 1.5
const SCREEN_SCALE := 0.48
const SCREEN_SINK_METERS := 0.15
## Plants fade into the dark with the distance of their foot from the ground.
const SHADE_START_METERS := 0.3
const SHADE_FULL_METERS := 7.5
const SHADE_STRENGTH := 0.82
const BASE_SINK_METERS := 0.15
## Share of a point's row offset it must keep from every floor, rejecting inner corners.
const CLEARANCE_RATIO := 0.7
const ROW_TINTS: Array[Color] = [
	Color(0.8, 0.86, 0.74), Color(0.88, 0.94, 0.86), Color(0.58, 0.68, 0.66)
]
const TINT_VARIATION := 0.14

@export var terrain: HubTerrain
@export var tree_textures: Array[Texture2D] = []
@export var grass_textures: Array[Texture2D] = []
## Gaps kept open for gates, exits and paths: x, z, radius in metres.
@export var clearings: Array[Vector3] = []
@export var generation_seed := 7
## South-facing edges sit between the ground and the camera; plants there crowd the view.
@export var plant_south_edges := false
## Full-screen quad using hub_edge_darkness.gdshader.
@export var darkness: MeshInstance3D

var _random := RandomNumberGenerator.new()
var _floors: Array[Rect2] = []
var _taken: Array[PackedVector2Array] = []


func _ready() -> void:
	if terrain == null:
		push_warning("HubForestRim: assign the terrain to surround.")
		return
	_random.seed = generation_seed
	var origin := Vector2(terrain.global_position.x, terrain.global_position.z)
	for rect: Rect2 in terrain.get_floor_rects():
		_floors.append(Rect2(rect.position + origin, rect.size))
	_feed_darkness()
	_grow()


func _feed_darkness() -> void:
	if darkness == null:
		return
	var material := darkness.material_override as ShaderMaterial
	if material == null:
		push_warning("HubForestRim: the darkness quad needs a ShaderMaterial.")
		return
	var packed: Array[Vector4] = []
	var outline: Array[Rect2] = []
	for rect in _floors:
		# Paths inside lawns do not change the union's signed distance.
		var contained := false
		for other in _floors:
			if other != rect and other.encloses(rect):
				contained = true
				break
		if not contained and not outline.has(rect):
			outline.append(rect)
	for rect: Rect2 in outline.slice(0, MAX_DARKNESS_RECTS):
		var center := rect.get_center()
		packed.append(Vector4(center.x, center.y, rect.size.x * 0.5, rect.size.y * 0.5))
	material.set_shader_parameter("rects", packed)
	material.set_shader_parameter("rect_count", packed.size())


func _grow() -> void:
	var placements: Dictionary[Texture2D, Array] = {}
	for row: int in Row.size():
		_taken.append(PackedVector2Array())
		var textures := grass_textures if row == Row.UNDERGROWTH else tree_textures
		if textures.is_empty():
			continue
		for rect: Rect2 in _floors:
			_walk_outline(rect, row, textures, placements)
	for texture: Texture2D in placements:
		var pixel_size := GRASS_PIXEL_SIZE if texture in grass_textures else TREE_PIXEL_SIZE
		_add_batch(texture, pixel_size, placements[texture])


## Steps along the four sides of one floor rectangle, planting outward from each.
func _walk_outline(
	rect: Rect2, row: Row, textures: Array[Texture2D], placements: Dictionary
) -> void:
	var corners: Array[Vector2] = [
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y),
	]
	var normals: Array[Vector2] = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]
	for side: int in corners.size():
		if normals[side] == Vector2.DOWN and not plant_south_edges:
			continue
		var from := corners[side]
		var to := corners[(side + 1) % corners.size()]
		var steps := ceili(from.distance_to(to) / ROW_SPACING_METERS[row])
		for step: int in steps + 1:
			var edge := from.lerp(to, float(step) / maxi(steps, 1))
			_try_plant(edge, normals[side], row, textures, placements)


func _try_plant(
	edge: Vector2, normal: Vector2, row: Row, textures: Array[Texture2D], placements: Dictionary
) -> void:
	var offset := ROW_OFFSETS_METERS[row]
	var jitter := ROW_JITTER_METERS[row]
	var point := edge + normal * (offset + _random.randf_range(-jitter, jitter) * 0.5)
	point += normal.orthogonal() * _random.randf_range(-jitter, jitter)
	if not _is_open(point, offset * CLEARANCE_RATIO, row):
		return
	_taken[row].append(point)
	var screens := row != Row.UNDERGROWTH and _screens_floor(point)
	var size := _random.randf_range(SCALE_MIN, SCALE_MAX) * (SCREEN_SCALE if screens else 1.0)
	var height := -(SCREEN_SINK_METERS if screens else BASE_SINK_METERS)
	var shade := (1.0 - _random.randf() * TINT_VARIATION) * _get_distance_shade(point)
	var texture := textures[_random.randi() % textures.size()]
	if not placements.has(texture):
		placements[texture] = []
	(
		placements[texture]
		. append(
			{
				"transform":
				Transform3D(
					Basis.from_scale(Vector3.ONE * size), Vector3(point.x, height, point.y)
				),
				"color": ROW_TINTS[row] * Color(shade, shade, shade),
				"custom": Color(_random.randf(), _random.randf(), 0.0),
			}
		)
	)


func _is_open(point: Vector2, floor_clearance: float, row: Row) -> bool:
	for rect: Rect2 in _floors:
		var nearest := point.clamp(rect.position, rect.end)
		if rect.has_point(point) or point.distance_to(nearest) < floor_clearance:
			return false
	for clearing: Vector3 in clearings:
		if point.distance_to(Vector2(clearing.x, clearing.y)) < clearing.z:
			return false
	for other: Vector2 in _taken[row]:
		if point.distance_to(other) < ROW_MIN_GAP_METERS[row]:
			return false
	return true


func _screens_floor(point: Vector2) -> bool:
	for reach: int in range(1, SCREEN_REACH_METERS + 1):
		for side: float in [-SCREEN_HALF_WIDTH_METERS, 0.0, SCREEN_HALF_WIDTH_METERS]:
			var behind := point + Vector2(side, -reach)
			for rect: Rect2 in _floors:
				if rect.has_point(behind):
					return true
	return false


func _get_distance_shade(point: Vector2) -> float:
	var nearest := INF
	for rect: Rect2 in _floors:
		nearest = minf(nearest, point.distance_to(point.clamp(rect.position, rect.end)))
	return 1.0 - SHADE_STRENGTH * smoothstep(SHADE_START_METERS, SHADE_FULL_METERS, nearest)


## One MultiMesh per texture keeps hundreds of plants at a handful of draw calls.
func _add_batch(texture: Texture2D, pixel_size: float, plants: Array) -> void:
	var quad := QuadMesh.new()
	quad.size = texture.get_size() * pixel_size
	# The foot of the art is the pivot.
	quad.center_offset = Vector3(0.0, quad.size.y * 0.5, 0.0)
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = plants.size()
	for index: int in plants.size():
		multimesh.set_instance_transform(index, plants[index].transform)
		multimesh.set_instance_color(index, plants[index].color)
		multimesh.set_instance_custom_data(index, plants[index].custom)
	var material := ShaderMaterial.new()
	material.shader = FOLIAGE_SHADER
	material.set_shader_parameter("albedo_texture", texture)
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = multimesh
	batch.material_override = material
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)
