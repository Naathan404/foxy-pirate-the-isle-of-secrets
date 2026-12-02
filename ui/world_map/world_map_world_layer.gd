@tool
class_name WorldMapWorldLayer
extends RefCounted
## The world layer of a `WorldMapCanvas`: one island per biome, the sea lanes between
## them and their name plates.

const LOCKED_TEXT := "Locked"
const FOCUS_GROW := 1.07
const PLATE_DROP_RATIO := 0.34
const PLATE_PADDING_PIXELS := Vector2(18.0, 3.0)
const LOCKED_DROP_PIXELS := 10.0
const ROUTE_BEND_PIXELS := 34.0
const ROUTE_SAMPLES := 24
const BOAT_PIXELS := 46.0
const BOAT_SPEED := 0.09
const BOAT := preload("res://assets/sprites/biomes/beach/harbor_boat.png")


static func draw(map: WorldMapCanvas, target: int, zoom: float) -> void:
	var alpha := 1.0 - zoom
	map.draw_set_transform_matrix(map._world_transform(target, zoom))
	var world := map._world_transform(target, zoom)
	map._islets.add_routes(
		func(item: CanvasItem) -> void:
			item.draw_set_transform_matrix(world)
			for link: Vector2i in map.world_map.get_biome_links():
				_sea_route(map, item, link, alpha)
	)
	for index in map.world_map.biomes.size():
		_island(map, index, world, alpha)


## A curved shipping lane between two biomes; a boat plies the lanes Foxy has sailed.
static func _sea_route(map: WorldMapCanvas, item: CanvasItem, link: Vector2i, alpha: float) -> void:
	var sailed := (
		map.get_status(link.x) == BiomeMapData.Status.EXPLORED
		or map.get_status(link.y) == BiomeMapData.Status.EXPLORED
	)
	if not sailed:
		return
	var from := map._island_body_center(link.x)
	var to := map._island_body_center(link.y)
	var bend := (to - from).orthogonal().normalized() * ROUTE_BEND_PIXELS
	var control := from.lerp(to, WorldMapCanvas.HALF) + bend
	var path := PackedVector2Array()
	for step in ROUTE_SAMPLES + 1:
		var t := float(step) / ROUTE_SAMPLES
		path.append(from.lerp(control, t).lerp(control.lerp(to, t), t))
	WorldMapArt.dashed_route(
		item,
		path,
		map._faded(map.highlight_color, alpha),
		map.pier_width_pixels * WorldMapCanvas.HALF,
		0.0,
		map._time()
	)
	# Out and back, spending the voyage between the two shores.
	var voyage := pingpong(map._time() * BOAT_SPEED, 1.0)
	var t := lerpf(0.39, 0.61, smoothstep(0.0, 1.0, voyage))
	var at := from.lerp(control, t).lerp(control.lerp(to, t), t)
	at.y += sin(map._time() * 2.2) * WorldMapCanvas.ROOM_BOB_PIXELS - BOAT_PIXELS * 0.2
	var eastward := fmod(map._time() * BOAT_SPEED, 2.0) < 1.0
	var width := BOAT_PIXELS if eastward == (to.x >= from.x) else -BOAT_PIXELS
	WorldMapArt.glow(
		item, at + Vector2(0.0, BOAT_PIXELS * 0.34), BOAT_PIXELS * 0.5, Color(0, 0, 0, 0.4 * alpha)
	)
	item.draw_texture_rect(
		BOAT,
		Rect2(at - Vector2(width, BOAT_PIXELS) * WorldMapCanvas.HALF, Vector2(width, BOAT_PIXELS)),
		false,
		Color(1, 1, 1, alpha)
	)


static func _island(map: WorldMapCanvas, index: int, world: Transform2D, alpha: float) -> void:
	var biome := map.world_map.biomes[index]
	var status := map.get_status(index)
	var charted := status in [BiomeMapData.Status.EXPLORED, BiomeMapData.Status.UNEXPLORED]
	var focused := index == map.focused_index
	var time := map._time()
	var center := map._island_body_center(index)
	var half := map.island_size_pixels * WorldMapCanvas.ISLAND_BODY_RATIO
	if focused:
		half *= FOCUS_GROW
		center.x += map.shake_offset_pixels
		WorldMapArt.glow(
			map, center, half.x * 1.5, map._faded(Color(map.highlight_color, 0.2), alpha)
		)
		WorldMapArt.ping(
			map, center, half.x * 0.9, map._faded(Color(map.highlight_color, 0.55), alpha), time
		)

	var land := WorldMapCanvas.UNKNOWN_LAND
	if status == BiomeMapData.Status.EXPLORED:
		land = biome.accent.darkened(0.14)
	elif status == BiomeMapData.Status.UNEXPLORED:
		land = biome.accent.darkened(0.52)
	var key := String(biome.biome_id)
	var seen := 0.0
	if charted:
		seen = 1.0 if status == BiomeMapData.Status.EXPLORED else WorldMapCanvas.HALF
	var paint := func(item: CanvasItem, ref: Vector2) -> void:
		WorldMapArt.island(
			item,
			key,
			Vector2.ZERO,
			ref,
			land,
			1.0,
			0.0,
			WorldMapArt.ISLAND_SQUARENESS,
			WorldMapArt.ISLAND_JITTER,
			false
		)
		if seen > 0.0:
			var back := key + "back"
			WorldMapArt.scenery(item, biome.biome_id, back, Vector2.ZERO, ref * 0.72, 5, seen, 0.0)
			WorldMapArt.scenery(item, biome.biome_id, key, Vector2.ZERO, ref * 1.12, 5, seen, 0.0)
	var base := map.island_size_pixels * WorldMapCanvas.ISLAND_BODY_RATIO
	map._show_islet(key, "%s%d" % [land, status], world, center, half, base, alpha, paint)
	map._show_surf(
		key,
		WorldMapArt.ISLAND_SQUARENESS,
		WorldMapArt.ISLAND_JITTER,
		world,
		center,
		half,
		base,
		alpha
	)
	if not charted:
		WorldMapArt.mist(map, center, half, alpha, time, float(index))
		map._draw_glyph(center, half.y * 0.9, alpha)
	if focused:
		var unit := WorldMapArt.blob(key, WorldMapArt.ISLAND_SQUARENESS, WorldMapArt.ISLAND_JITTER)
		WorldMapArt.outline(
			map,
			WorldMapArt.place(unit, center, half, 1.09),
			map._faded(map.highlight_color, alpha),
			2.5
		)
	_name_plate(map, index, alpha)
	if index == map.get_current_biome_index():
		var tip := center + Vector2(-half.x * 0.5, -half.y * 0.35)
		WorldMapArt.fox_pin(map, tip, WorldMapCanvas.PIN_RADIUS_RANGE_PIXELS.x + 3.0, alpha, time)


static func _name_plate(map: WorldMapCanvas, index: int, alpha: float) -> void:
	var biome := map.world_map.biomes[index]
	var status := map.get_status(index)
	var title := (
		WorldMapCanvas.UNCHARTED_NAME
		if status == BiomeMapData.Status.UNCHARTED
		else biome.display_name
	)
	var font := map.get_theme_font(WorldMapCanvas.FONT_NAME, WorldMapCanvas.NAME_FONT_TYPE)
	var extent := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, map.name_font_size)
	var middle := (
		map._island_center(index) + Vector2(0.0, map.island_size_pixels.y * PLATE_DROP_RATIO)
	)
	if index == map.focused_index:
		middle.x += map.shake_offset_pixels
	var plate := Rect2(middle - extent * WorldMapCanvas.HALF, extent).grow_individual(
		PLATE_PADDING_PIXELS.x,
		PLATE_PADDING_PIXELS.y,
		PLATE_PADDING_PIXELS.x,
		PLATE_PADDING_PIXELS.y
	)
	var focused := index == map.focused_index
	var fill := Color(0.5, 0.13, 0.16, 0.96) if focused else Color(map.ink_color, 0.92)
	var border := map.highlight_color if focused else Color(map.muted_color, 0.7)
	map._draw_box(plate, fill, border, 2, 10, alpha)
	for side: float in [-1.0, 1.0]:
		var at := Vector2(
			plate.get_center().x + side * plate.size.x * WorldMapCanvas.HALF, middle.y
		)
		map._draw_spark(at, WorldMapCanvas.SPARK_PIXELS, alpha)
	var charted := status in [BiomeMapData.Status.EXPLORED, BiomeMapData.Status.UNEXPLORED]
	map._draw_centered_text(
		title,
		plate.position.x,
		middle.y,
		plate.size.x,
		WorldMapCanvas.NAME_FONT_TYPE,
		map.name_font_size,
		map._faded(map.text_color if charted else map.muted_color, alpha)
	)
	if status == BiomeMapData.Status.LOCKED:
		var under := Vector2(middle.x, plate.end.y + LOCKED_DROP_PIXELS)
		map._draw_centered_text(
			LOCKED_TEXT,
			plate.position.x,
			under.y,
			plate.size.x,
			WorldMapCanvas.DETAIL_FONT_TYPE,
			map.detail_font_size,
			map._faded(map.muted_color, alpha)
		)
