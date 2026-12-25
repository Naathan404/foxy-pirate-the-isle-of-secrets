@tool
class_name WorldMapArt
extends RefCounted
## Chart drawing helpers: authored terrain illustrations, rope piers, mist and Foxy's pin.
## Procedural shapes remain available for veiled rooms and chart decorations.

const UI_ICONS := preload("res://ui/shared/ui_icons.gd")
const INK := Color(0.1, 0.06, 0.07)
const SAND := Color(0.93, 0.81, 0.57)
const FOAM := Color(0.9, 0.98, 0.96)
const PARCHMENT := Color(0.96, 0.89, 0.74)
const WOOD := Color(0.72, 0.52, 0.33)
const WOOD_LIGHT := Color(0.9, 0.74, 0.5)
const LEAF := Color(0.24, 0.47, 0.27)
const TRUNK := Color(0.45, 0.29, 0.18)
const CORAL_PINK := Color(0.95, 0.5, 0.5)
const CORAL_GOLD := Color(0.98, 0.72, 0.4)
const STONE := Color(0.45, 0.42, 0.47)
const LAVA := Color(1.0, 0.48, 0.16)
const SNOW := Color(0.92, 0.96, 1.0)
const SWAMP_GLOW := Color(0.72, 0.9, 0.4)
const MIST := Color(0.62, 0.66, 0.74)

const FLAG_RED := Color("e34238")
const FLAG_HEIGHT_PIXELS := 28.0
const FLAG_POSITION := Vector2(0.16, 0.43)
const BLOB_POINTS := 40
const MIN_POLYGON_PIXELS := 1.6
const SCENERY_SPOTS := 5
## Props stop shrinking below this island half size, so small islets stay readable.
const MIN_SCENERY_BASIS_PIXELS := 34.0
## Superellipse exponents: rooms stay squarish so the grid still reads, biomes are rounder.
const ROOM_SQUARENESS := 3.4
const ISLAND_SQUARENESS := 2.3
const ROOM_JITTER := 0.09
const ISLAND_JITTER := 0.13
const HALO_SCALE := 1.34
const FOAM_SCALE := 1.17
const BEACH_SCALE := 1.04
const LAND_SCALE := 0.84
const CROWN_SCALE := 0.56
const DASH_PIXELS := 9.0
const PLANK_SPACING_PIXELS := 9.0
const CORNER_STEPS := 6
const ROOM_FOG_TINT := Color(0.64, 0.71, 0.67, 0.36)
const ROOM_FOG_SCALE := Vector2(1.0, 0.42)
const ROOM_FOG_RADIUS_RATIO := 0.72
const ROOM_FOG_LIFT_RATIO := 0.22
const ROOM_FOG_DRIFT_RATIO := 0.06
const ROOM_FOG_DRIFT_SPEED := 0.4
const ROOM_FOG_PUFF_COUNT := 3
const ROOM_FOG_PUFF_SPACING := 0.6
const ROOM_FOG_PUFF_SWAY := 0.2

static var _blob_cache: Dictionary[String, PackedVector2Array] = {}
static var _soft_dot: GradientTexture2D
static var _room_art_bounds: Dictionary[Texture2D, Rect2] = {}


## Finds the visible paint of a room picture. Reading a picture back from the graphics card
## stops the game for a moment, so loading screens do this before the map is opened.
static func measure_room_art(texture: Texture2D) -> void:
	if texture == null or is_room_art_measured(texture):
		return
	var image := texture.get_image()
	if image == null:
		return
	if image.is_compressed():
		image.decompress()
	_room_art_bounds[texture] = Rect2(image.get_used_rect())


static func is_room_art_measured(texture: Texture2D) -> bool:
	return _room_art_bounds.has(texture)


## Fit the visible paint, ignoring the generous transparent margins of generated icons.
## Only the draw region changes: the source PNG and the world-layer artwork stay intact.
static func room_illustration(
	item: CanvasItem, texture: Texture2D, center: Vector2, half: Vector2
) -> void:
	measure_room_art(texture)
	var source: Rect2 = _room_art_bounds.get(texture, Rect2())
	if not source.has_area():
		return
	var fit := minf(half.x * 2.0 / source.size.x, half.y * 2.0 / source.size.y)
	var extent := source.size * fit
	item.draw_texture_rect_region(texture, Rect2(center - extent * 0.5, extent), source)


## Fits the painted terrain without stretching its trees, buildings or stonework.
static func illustration(
	item: CanvasItem, texture: Texture2D, center: Vector2, half: Vector2, tint: Color
) -> void:
	if texture == null:
		return
	var image_size := texture.get_size()
	var scale_factor := minf(half.x * 2.0 / image_size.x, half.y * 2.0 / image_size.y)
	var extent := image_size * scale_factor
	item.draw_texture_rect(texture, Rect2(center - extent * 0.5, extent), false, tint)


## Outline of an island in unit space (-1..1), the same every time for the same `key`.
static func blob(key: String, squareness: float, jitter: float) -> PackedVector2Array:
	var cache_key := "%s|%.1f|%.2f" % [key, squareness, jitter]
	if _blob_cache.has(cache_key):
		return _blob_cache[cache_key]
	var random := RandomNumberGenerator.new()
	random.seed = hash(cache_key)
	var first_phase := random.randf() * TAU
	var second_phase := random.randf() * TAU
	var points := PackedVector2Array()
	for index in BLOB_POINTS:
		var angle := TAU * index / BLOB_POINTS
		var direction := Vector2(cos(angle), sin(angle))
		var radius := pow(
			pow(absf(direction.x), squareness) + pow(absf(direction.y), squareness),
			-1.0 / squareness
		)
		var wobble := sin(angle * 3.0 + first_phase) * 0.6 + sin(angle * 5.0 + second_phase) * 0.4
		radius *= 1.0 + wobble * jitter + random.randf_range(-jitter, jitter) * 0.3
		points.append(direction * radius)
	_blob_cache[cache_key] = points
	return points


static func place(
	unit: PackedVector2Array, center: Vector2, half: Vector2, scale: float = 1.0
) -> PackedVector2Array:
	var points := PackedVector2Array()
	points.resize(unit.size())
	for index in unit.size():
		points[index] = center + unit[index] * half * scale
	return points


static func fill(item: CanvasItem, points: PackedVector2Array, color: Color) -> void:
	if color.a <= 0.004:
		return
	# Slivers (an islet still surfacing) cannot be triangulated.
	var bounds := Rect2(points[0], Vector2.ZERO)
	for point in points:
		bounds = bounds.expand(point)
	if minf(bounds.size.x, bounds.size.y) < MIN_POLYGON_PIXELS:
		return
	item.draw_colored_polygon(points, color)


static func outline(
	item: CanvasItem, points: PackedVector2Array, color: Color, width: float
) -> void:
	var closed := points.duplicate()
	closed.append(points[0])
	item.draw_polyline(closed, color, width, true)


## Shallows, breathing surf, shadow, beach and land of one island.
static func island(
	item: CanvasItem,
	key: String,
	center: Vector2,
	half: Vector2,
	land: Color,
	alpha: float,
	time: float,
	squareness: float = ROOM_SQUARENESS,
	jitter: float = ROOM_JITTER,
	surfing: bool = true
) -> void:
	if half.x < 2.0 or half.y < 2.0:
		return
	var unit := blob(key, squareness, jitter)
	var phase := float(hash(key) % 628) * 0.01
	var surf := sin(time * 1.6 + phase)
	var shallows := land.lerp(FOAM, 0.25)
	fill(item, place(unit, center, half, HALO_SCALE), Color(shallows, 0.16 * alpha))
	if surfing:
		outline(
			item,
			place(unit, center, half, FOAM_SCALE + surf * 0.035),
			Color(FOAM, (0.34 - surf * 0.14) * alpha),
			1.6
		)
	var shadow := center + Vector2(0.0, half.y * 0.2)
	fill(item, place(unit, shadow, half, BEACH_SCALE), Color(INK, 0.45 * alpha))
	var beach := place(unit, center, half, BEACH_SCALE)
	fill(item, beach, Color(SAND.lerp(land, 0.18), alpha))
	outline(item, beach, Color(INK, 0.9 * alpha), 2.0)
	var lift := Vector2(0.0, -half.y * 0.05)
	fill(item, place(unit, center + lift, half, LAND_SCALE), Color(land, alpha))
	var crown := center + Vector2(-half.x * 0.12, -half.y * 0.18)
	fill(item, place(unit, crown, half, CROWN_SCALE), Color(land.lightened(0.16), alpha))


## Small props scattered around the rim of an island, themed by biome.
static func scenery(
	item: CanvasItem,
	biome_id: StringName,
	key: String,
	center: Vector2,
	half: Vector2,
	count: int,
	alpha: float,
	time: float
) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = hash(key)
	var start := random.randf() * TAU
	var size := maxf(minf(half.x, half.y), MIN_SCENERY_BASIS_PIXELS)
	for index in mini(count, SCENERY_SPOTS):
		# Spread over the lower and side rim, leaving the middle for markers.
		var angle := start + TAU * index / SCENERY_SPOTS + random.randf_range(-0.3, 0.3)
		var spot := center + Vector2(cos(angle), sin(angle)) * half * random.randf_range(0.5, 0.64)
		var kind := random.randi() % 3
		var scale := size * random.randf_range(0.8, 1.15)
		var sway := sin(time * 1.4 + angle * 3.0)
		match biome_id:
			&"coral_valley":
				if kind == 0:
					_palm(item, spot, scale * 0.36, sway, alpha)
				elif kind == 1:
					_coral(item, spot, scale * 0.24, CORAL_PINK, alpha)
				else:
					_coral(item, spot, scale * 0.2, CORAL_GOLD, alpha)
			&"hub":
				if kind == 0:
					_palm(item, spot, scale * 0.36, sway, alpha)
				elif kind == 1:
					_hut(item, spot, scale * 0.22, alpha)
				else:
					_rock(item, spot, scale * 0.09, alpha)
			&"misty_swamp":
				_reeds(item, spot, scale * 0.28, sway, alpha)
				if kind == 0:
					glow(item, spot, scale * 0.16, Color(SWAMP_GLOW, (0.5 + sway * 0.3) * alpha))
			&"smithy_mountain":
				_peak(item, spot, scale * 0.34, LAVA, alpha)
			&"frostwind_graveyard":
				if kind == 0:
					_grave(item, spot, scale * 0.22, alpha)
				else:
					_peak(item, spot, scale * 0.28, SNOW, alpha)
			_:
				_rock(item, spot, scale * 0.16, alpha)


## A soft round light.
static func glow(item: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	if _soft_dot == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		gradient.colors = PackedColorArray(
			[Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)]
		)
		_soft_dot = GradientTexture2D.new()
		_soft_dot.gradient = gradient
		_soft_dot.fill = GradientTexture2D.FILL_RADIAL
		_soft_dot.fill_from = Vector2(0.5, 0.5)
		_soft_dot.fill_to = Vector2(1.0, 0.5)
		_soft_dot.width = 64
		_soft_dot.height = 64
	var rect := Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
	item.draw_texture_rect(_soft_dot, rect, false, color)


## Rolling mist: soft puffs circling slowly around `center`.
static func mist(
	item: CanvasItem, center: Vector2, half: Vector2, alpha: float, time: float, seed_phase: float
) -> void:
	var radius := minf(half.x, half.y)
	for index in 6:
		var angle := seed_phase + TAU * index / 6.0 + time * (0.18 if index % 2 == 0 else -0.13)
		var drift := Vector2(cos(angle), sin(angle * 1.3)) * half * 0.55
		var breathe := 1.0 + sin(time * 0.9 + index * 1.9) * 0.12
		var tone := MIST.darkened(0.25 + 0.08 * (index % 3))
		glow(item, center + drift, radius * 0.82 * breathe, Color(tone, 0.34 * alpha))


## Light foreground mist leaves the terrain readable and stays below room markers.
static func room_fog(
	item: CanvasItem, room: RoomMapData, center: Vector2, half: Vector2, alpha: float, time: float
) -> void:
	if not room.dense_fog:
		return
	var phase := float(room.cell.x + room.cell.y)
	var drift := sin(time * ROOM_FOG_DRIFT_SPEED + phase) * half.x * ROOM_FOG_DRIFT_RATIO
	var origin := center + Vector2(drift, -half.y * ROOM_FOG_LIFT_RATIO)
	item.draw_set_transform(origin, 0.0, ROOM_FOG_SCALE)
	var radius := minf(half.x, half.y) * ROOM_FOG_RADIUS_RATIO
	for index in ROOM_FOG_PUFF_COUNT:
		var offset := Vector2(
			(index - 1) * radius * ROOM_FOG_PUFF_SPACING,
			sin(phase + index) * radius * ROOM_FOG_PUFF_SWAY
		)
		glow(item, offset, radius, Color(ROOM_FOG_TINT, ROOM_FOG_TINT.a * alpha))
	item.draw_set_transform(Vector2.ZERO)


## A rope-and-plank pier along an axis-aligned route, with its corners rounded off.
static func pier(
	item: CanvasItem, route: PackedVector2Array, width: float, alpha: float, corner: float
) -> void:
	var path := rounded(route, corner)
	var shadow := PackedVector2Array()
	for point in path:
		shadow.append(point + Vector2(0.0, width * 0.7))
	item.draw_polyline(shadow, Color(INK, 0.35 * alpha), width + 3.0, true)
	item.draw_polyline(path, Color(INK, alpha), width + 4.0, true)
	item.draw_polyline(path, Color(WOOD, alpha), width, true)
	for sample: Transform2D in _walk(path, PLANK_SPACING_PIXELS, 0.0):
		var across := sample.y * width * 0.5
		item.draw_line(
			sample.origin - across, sample.origin + across, Color(WOOD_LIGHT, 0.9 * alpha), 2.0
		)


## A route nobody has sailed yet: dashes that creep along it.
static func dashed_route(
	item: CanvasItem,
	route: PackedVector2Array,
	color: Color,
	width: float,
	corner: float,
	time: float
) -> void:
	var path := rounded(route, corner)
	var shift := fmod(time * 14.0, DASH_PIXELS * 2.0)
	for sample: Transform2D in _walk(path, DASH_PIXELS * 2.0, shift):
		var reach := sample.x * DASH_PIXELS * 0.5
		item.draw_line(sample.origin - reach, sample.origin + reach, color, width, true)


static func rounded(route: PackedVector2Array, corner: float) -> PackedVector2Array:
	if route.size() < 3:
		return route
	var path := PackedVector2Array([route[0]])
	for index in range(1, route.size() - 1):
		var here := route[index]
		var before := route[index - 1] - here
		var after := route[index + 1] - here
		var radius := minf(corner, minf(before.length(), after.length()) * 0.5)
		if radius < 1.0:
			path.append(here)
			continue
		var from := here + before.normalized() * radius
		var to := here + after.normalized() * radius
		for step in CORNER_STEPS + 1:
			var t := float(step) / CORNER_STEPS
			path.append(from.lerp(here, t).lerp(here.lerp(to, t), t))
	path.append(route[route.size() - 1])
	return path


## A forked pennant on the west rim leaves the centre free for quest and rest icons.
static func room_flag(item: CanvasItem, rect: Rect2, alpha: float) -> void:
	var foot := rect.position + rect.size * FLAG_POSITION
	var top := foot + Vector2.UP * FLAG_HEIGHT_PIXELS
	var ink := Color(INK, alpha)
	item.draw_line(foot, top, ink, 5.0, true)
	item.draw_line(foot, top, Color(PARCHMENT, alpha), 2.0, true)
	var pennant := PackedVector2Array([
		top, top + Vector2(21, 2), top + Vector2(15, 8), top + Vector2(21, 15),
		top + Vector2(0, 13),
	])
	item.draw_colored_polygon(pennant, Color(FLAG_RED, alpha))
	pennant.append(top)
	item.draw_polyline(pennant, ink, 2.0, true)
	item.draw_circle(top + Vector2(7, 7), 2.5, Color(PARCHMENT, alpha), true, -1, true)
	item.draw_circle(top, 3.0, Color(CORAL_GOLD, alpha), true, -1, true)


## Foxy's portrait on a bobbing pin whose tip rests at `tip`.
static func fox_pin(
	item: CanvasItem, tip: Vector2, radius: float, alpha: float, time: float
) -> void:
	var bob := absf(sin(time * 2.6)) * radius * 0.32
	var head := tip + Vector2(0.0, -radius * 1.55 - bob)
	glow(item, tip, radius * 0.8, Color(INK, 0.5 * alpha))
	var point := PackedVector2Array(
		[
			head + Vector2(-radius * 0.55, radius * 0.7),
			head + Vector2(radius * 0.55, radius * 0.7),
			head + Vector2(0.0, radius * 1.5),
		]
	)
	fill(item, point, Color(PARCHMENT, alpha))
	outline(item, point, Color(INK, alpha), 2.0)
	item.draw_circle(head, radius + 3.5, Color(INK, alpha))
	item.draw_circle(head, radius + 1.5, Color(PARCHMENT, alpha))
	item.draw_circle(head, radius - 1.5, Color(0.22, 0.1, 0.12, alpha))
	var extent := (
		UI_ICONS.PLAYER_PORTRAIT.get_size()
		* (radius * 1.85 / UI_ICONS.PLAYER_PORTRAIT.get_size().y)
	)
	item.draw_texture_rect(
		UI_ICONS.PLAYER_PORTRAIT, Rect2(head - extent * 0.5, extent), false, Color(1, 1, 1, alpha)
	)


## Rings spreading from a spot, like a sonar ping on the water.
static func ping(
	item: CanvasItem, center: Vector2, radius: float, color: Color, time: float
) -> void:
	for index in 3:
		var t := fmod(time * 0.55 + index / 3.0, 1.0)
		item.draw_arc(
			center,
			radius * (0.65 + t * 0.9),
			0.0,
			TAU,
			48,
			Color(color, color.a * (1.0 - t) * 0.8),
			2.5 * (1.0 - t) + 0.5,
			true
		)


static func compass(item: CanvasItem, center: Vector2, radius: float, time: float) -> void:
	var sway := sin(time * 0.6) * 0.09 + sin(time * 1.7) * 0.025
	glow(item, center, radius * 1.5, Color(INK, 0.75))
	item.draw_arc(center, radius, 0.0, TAU, 48, Color(PARCHMENT, 0.55), 1.5, true)
	item.draw_arc(center, radius * 0.78, 0.0, TAU, 48, Color(PARCHMENT, 0.25), 1.0, true)
	for index in 32:
		var tick := Vector2.from_angle(TAU * index / 32.0)
		var inner := 0.86 if index % 4 == 0 else 0.93
		item.draw_line(
			center + tick * radius * inner, center + tick * radius, Color(PARCHMENT, 0.5), 1.0
		)
	for index in 8:
		var major := index % 2 == 0
		var direction := Vector2.from_angle(TAU * index / 8.0 - PI * 0.5 + sway)
		var length := radius * (0.98 if major else 0.55)
		var side := direction.orthogonal() * radius * (0.14 if major else 0.09)
		var tip := center + direction * length
		var color := CORAL_PINK.darkened(0.18) if index == 0 else PARCHMENT
		fill(item, PackedVector2Array([center, center + side, tip]), Color(color, 0.95))
		fill(
			item, PackedVector2Array([center, tip, center - side]), Color(color.darkened(0.4), 0.95)
		)
	item.draw_circle(center, radius * 0.09, INK)
	item.draw_circle(center, radius * 0.045, PARCHMENT)


## Two gulls gliding across the chart now and then.
static func gulls(item: CanvasItem, area: Vector2, time: float) -> void:
	for index in 3:
		var travel := fmod(time * (0.028 + index * 0.006) + index * 0.41, 1.4) - 0.2
		var height := area.y * (0.14 + 0.27 * index) + sin(time * 0.8 + index * 2.0) * 9.0
		var at := Vector2(area.x * travel, height)
		var flap := sin(time * 5.5 + index * 1.7) * 3.5
		var wing := 8.0 - index
		var shape := PackedVector2Array(
			[
				at + Vector2(-wing, -flap),
				at + Vector2(-wing * 0.45, -2.0),
				at,
				at + Vector2(wing * 0.45, -2.0),
				at + Vector2(wing, -flap),
			]
		)
		item.draw_polyline(shape, Color(FOAM, 0.55), 1.8, true)


static func _walk(path: PackedVector2Array, spacing: float, shift: float) -> Array[Transform2D]:
	var samples: Array[Transform2D] = []
	var next := shift + spacing * 0.5
	var travelled := 0.0
	for index in range(path.size() - 1):
		var span := path[index + 1] - path[index]
		var length := span.length()
		if length <= 0.0:
			continue
		var direction := span / length
		while next <= travelled + length:
			var origin := path[index] + direction * (next - travelled)
			samples.append(Transform2D(direction, direction.orthogonal(), origin))
			next += spacing
		travelled += length
	return samples


static func _palm(item: CanvasItem, at: Vector2, size: float, sway: float, alpha: float) -> void:
	var top := at + Vector2(size * 0.2 + sway * size * 0.1, -size)
	var bend := at.lerp(top, 0.5) + Vector2(-size * 0.14, 0.0)
	var trunk := PackedVector2Array([at, bend, top])
	item.draw_polyline(trunk, Color(INK, alpha), maxf(3.0, size * 0.24), true)
	item.draw_polyline(trunk, Color(TRUNK.lightened(0.2), alpha), maxf(1.5, size * 0.13), true)
	for index in 5:
		var angle := -PI + index * PI / 4.0 + sway * 0.12
		var tip := top + Vector2(cos(angle), sin(angle) * 0.55 + 0.18) * size * 0.72
		var side := (tip - top).orthogonal() * 0.24
		var leaf := PackedVector2Array([top, top.lerp(tip, 0.5) + side, tip])
		leaf.append(top.lerp(tip, 0.5) - side * 0.35)
		fill(item, leaf, Color(LEAF.lightened(0.08 * (index % 2)), alpha))


static func _coral(item: CanvasItem, at: Vector2, size: float, color: Color, alpha: float) -> void:
	for index in 3:
		var tip := at + Vector2((index - 1) * size * 0.75, -size * (1.2 if index == 1 else 0.85))
		var width := maxf(2.0, size * 0.34)
		item.draw_line(at, tip, Color(INK, alpha), width + 2.0, true)
		item.draw_line(at, tip, Color(color, alpha), width, true)
		item.draw_circle(tip, width * 0.62, Color(color.lightened(0.2), alpha))


static func _rock(item: CanvasItem, at: Vector2, size: float, alpha: float) -> void:
	item.draw_circle(at, size + 1.5, Color(INK, alpha))
	item.draw_circle(at, size, Color(STONE, alpha))
	item.draw_circle(
		at + Vector2(-0.3, -0.35) * size, size * 0.45, Color(STONE.lightened(0.3), alpha)
	)


static func _hut(item: CanvasItem, at: Vector2, size: float, alpha: float) -> void:
	var wall := Rect2(at + Vector2(-size * 0.7, -size * 0.8), Vector2(size * 1.4, size * 0.9))
	item.draw_rect(wall.grow(1.5), Color(INK, alpha))
	item.draw_rect(wall, Color(WOOD_LIGHT, alpha))
	var roof := PackedVector2Array(
		[
			at + Vector2(-size, -size * 0.75),
			at + Vector2(0.0, -size * 1.7),
			at + Vector2(size, -size * 0.75),
		]
	)
	fill(item, roof, Color(CORAL_PINK.darkened(0.35), alpha))
	outline(item, roof, Color(INK, alpha), 1.5)
	item.draw_rect(
		Rect2(at + Vector2(-size * 0.16, -size * 0.4), Vector2(size * 0.32, size * 0.5)),
		Color(INK, alpha)
	)


static func _reeds(item: CanvasItem, at: Vector2, size: float, sway: float, alpha: float) -> void:
	for index in 4:
		var foot := at + Vector2((index - 1.5) * size * 0.28, 0.0)
		var tip := foot + Vector2(sway * size * 0.18, -size * (0.7 + 0.18 * (index % 3)))
		item.draw_line(foot, tip, Color(LEAF.darkened(0.2), alpha), 2.0, true)
		item.draw_circle(tip, 2.0, Color(TRUNK, alpha))


static func _peak(item: CanvasItem, at: Vector2, size: float, cap: Color, alpha: float) -> void:
	var mountain := PackedVector2Array(
		[at + Vector2(-size, 0.0), at + Vector2(0.0, -size * 1.25), at + Vector2(size, 0.0)]
	)
	fill(item, mountain, Color(STONE.darkened(0.15), alpha))
	outline(item, mountain, Color(INK, alpha), 1.5)
	var top := PackedVector2Array(
		[
			at + Vector2(-size * 0.34, -size * 0.82),
			at + Vector2(0.0, -size * 1.25),
			at + Vector2(size * 0.34, -size * 0.82),
			at + Vector2(0.0, -size * 0.62),
		]
	)
	fill(item, top, Color(cap, alpha))


static func _grave(item: CanvasItem, at: Vector2, size: float, alpha: float) -> void:
	var stone := Rect2(at + Vector2(-size * 0.45, -size), Vector2(size * 0.9, size))
	item.draw_rect(stone.grow(1.5), Color(INK, alpha))
	item.draw_circle(
		Vector2(at.x, stone.position.y), size * 0.45, Color(SNOW.darkened(0.35), alpha)
	)
	item.draw_rect(stone, Color(SNOW.darkened(0.35), alpha))
	item.draw_line(
		at + Vector2(0.0, -size * 0.95), at + Vector2(0.0, -size * 0.35), Color(INK, alpha), 2.0
	)
	item.draw_line(
		at + Vector2(-size * 0.22, -size * 0.75),
		at + Vector2(size * 0.22, -size * 0.75),
		Color(INK, alpha),
		2.0
	)
