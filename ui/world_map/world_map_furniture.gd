@tool
class_name WorldMapFurniture
extends RefCounted
## What frames the chart of a `WorldMapCanvas`: border and compass, legend and the card
## shown for a hovered islet.

enum LegendIcon { SAFE, CURRENT, EXPLORED, UNEXPLORED, BLACK_MARKET, BOSS, RUMOR, OBJECTIVE }

const TEXT := preload("res://ui/localization/game_text.gd")
const UI_ICONS := preload("res://ui/shared/ui_icons.gd")
const COMPASS_RADIUS_PIXELS := 34.0
const COMPASS_MARGIN_PIXELS := 54.0
const FRAME_CORNER_PIXELS := 18
const TOOLTIP_PADDING_PIXELS := Vector2(14.0, 9.0)
const TOOLTIP_GAP_PIXELS := 14.0
const CURRENT_TEXT := "You are here"
const SAFE_TEXT := "Campfire - safe to rest"
const MARKET_TEXT := "Black Market"
const BOSS_TEXT := "Boss"
const UNEXPLORED_TEXT := "Unexplored shore"
const ROOM_PREFIX := "room_"
const ROOM_FORMAT := "Room %s"
## The room number under a room's name is drawn smaller than the other detail lines.
const NUMBER_LINE_SCALE := 0.8
const LEGEND: Dictionary[LegendIcon, String] = {
	LegendIcon.SAFE: "Safe room",
	LegendIcon.CURRENT: "You are here",
	LegendIcon.EXPLORED: "Explored",
	LegendIcon.UNEXPLORED: "Unexplored",
	LegendIcon.BLACK_MARKET: "Black Market",
	LegendIcon.BOSS: BOSS_TEXT,
	LegendIcon.RUMOR: "Rumor",
	LegendIcon.OBJECTIVE: "Objective",
}


## The chart's double border and its slowly swaying compass.
static func frame(map: WorldMapCanvas) -> void:
	var rect := Rect2(Vector2.ZERO, map.size)
	map._draw_box(
		rect, Color.TRANSPARENT, Color(map.muted_color, 0.85), 3, FRAME_CORNER_PIXELS, 1.0
	)
	map._draw_box(
		rect.grow(-7.0),
		Color.TRANSPARENT,
		Color(map.muted_color, 0.3),
		1,
		FRAME_CORNER_PIXELS - 6,
		1.0
	)
	for corner: Vector2 in [
		Vector2.ZERO, Vector2(map.size.x, 0.0), Vector2(0.0, map.size.y), map.size
	]:
		var inward := (map.size * WorldMapCanvas.HALF - corner).sign()
		map._draw_spark(corner + inward * 9.0, WorldMapCanvas.SPARK_PIXELS * 1.5, 1.0)
	var at := Vector2(map.size.x - COMPASS_MARGIN_PIXELS, COMPASS_MARGIN_PIXELS)
	WorldMapArt.compass(map, at, COMPASS_RADIUS_PIXELS, map._time())


## Row of icon and caption pairs centred under the chart, explaining its symbols.
static func legend(map: WorldMapCanvas, accent: Color, alpha: float) -> void:
	var font := map.get_theme_font(WorldMapCanvas.FONT_NAME, WorldMapCanvas.DETAIL_FONT_TYPE)
	var widths: Dictionary[LegendIcon, float] = {}
	var total := -map.legend_gap_pixels
	for icon: LegendIcon in LEGEND:
		widths[icon] = (
			font
			. get_string_size(
				TEXT.text(LEGEND[icon]), HORIZONTAL_ALIGNMENT_LEFT, -1, map.detail_font_size
			)
			. x
		)
		total += map.legend_icon_pixels + 8.0 + widths[icon] + map.legend_gap_pixels
	var middle_y := map.size.y - WorldMapCanvas.LEGEND_BAND_PIXELS * WorldMapCanvas.HALF - 6.0
	var x := (map.size.x - total) * WorldMapCanvas.HALF
	var panel := Rect2(x - 20.0, middle_y - 18.0, total + 40.0, 36.0)
	map._draw_box(panel, Color(map.ink_color, 0.86), Color(map.muted_color, 0.55), 1, 18, alpha)
	for icon: LegendIcon in LEGEND:
		_legend_icon(
			map,
			icon,
			Vector2(x + map.legend_icon_pixels * WorldMapCanvas.HALF, middle_y),
			accent,
			alpha
		)
		var text_left := x + map.legend_icon_pixels + 8.0
		map._draw_centered_text(
			TEXT.text(LEGEND[icon]),
			text_left,
			middle_y,
			widths[icon],
			WorldMapCanvas.DETAIL_FONT_TYPE,
			map.detail_font_size,
			map._faded(map.text_color, alpha)
		)
		x = text_left + widths[icon] + map.legend_gap_pixels


static func _legend_icon(
	map: WorldMapCanvas, icon: LegendIcon, center: Vector2, accent: Color, alpha: float
) -> void:
	var half := Vector2.ONE * map.legend_icon_pixels * WorldMapCanvas.HALF
	match icon:
		LegendIcon.SAFE:
			map._draw_flame_badge(center, map.legend_icon_pixels * WorldMapCanvas.HALF, alpha)
		LegendIcon.CURRENT:
			WorldMapArt.fox_pin(map, center + Vector2(0.0, half.y + 2.0), 8.0, alpha, map._time())
		LegendIcon.EXPLORED:
			WorldMapArt.island(map, "legend", center, half * 0.9, accent, alpha, map._time())
		LegendIcon.UNEXPLORED:
			WorldMapArt.fill(
				map,
				WorldMapArt.place(
					WorldMapArt.blob(
						"legend", WorldMapArt.ROOM_SQUARENESS, WorldMapArt.ROOM_JITTER
					),
					center,
					half
				),
				map._faded(WorldMapCanvas.VEILED_LAND, alpha)
			)
			WorldMapArt.mist(map, center, half, alpha, map._time(), 0.0)
		LegendIcon.BLACK_MARKET:
			map._draw_market_icon(center, map.legend_icon_pixels, alpha)
		LegendIcon.BOSS:
			map._draw_map_icon(UI_ICONS.BOSS, center, map.legend_icon_pixels, alpha)
		LegendIcon.RUMOR:
			WorldMapQuests.draw_icon(map, WorldMapQuests.ICONS.RUMOR, center, half.x * 2.0, alpha)
		LegendIcon.OBJECTIVE:
			WorldMapQuests.draw_icon(map, WorldMapQuests.ICONS.TRACKED, center, half.x * 2.0, alpha)


## A card beside the hovered islet: its name and what is there.
static func tooltip(
	map: WorldMapCanvas, biome: BiomeMapData, room: RoomMapData, alpha: float
) -> void:
	var visited := map._progress.has_visited(room.scene_path)
	var title := WorldMapCanvas.UNCHARTED_NAME
	var lines := PackedStringArray()
	var has_number_line := false
	if visited:
		title = (
			TEXT.text(room.display_name)
			if not TEXT.text(room.display_name).is_empty()
			else _room_number(room)
		)
		# A named room keeps its number as a small secondary line under the name.
		if not TEXT.text(room.display_name).is_empty() and _is_numbered_room(room):
			lines.append(_room_number(room))
			has_number_line = true
		if room.scene_path == map._progress.current_room:
			lines.append(TEXT.text(CURRENT_TEXT))
		if room.marker == RoomMapData.Marker.BLACK_MARKET:
			lines.append(TEXT.text(MARKET_TEXT))
		if room.marker == RoomMapData.Marker.BOSS:
			lines.append(TEXT.text(BOSS_TEXT))
		if map.is_rest_room(room):
			lines.append(TEXT.text(SAFE_TEXT))
		lines.append_array(WorldMapQuests.room_lines(map, biome, map._progress, room.scene_path))
	else:
		lines.append(TEXT.text(UNEXPLORED_TEXT))

	var title_font := map.get_theme_font(WorldMapCanvas.FONT_NAME, WorldMapCanvas.NAME_FONT_TYPE)
	var font := map.get_theme_font(WorldMapCanvas.FONT_NAME, WorldMapCanvas.DETAIL_FONT_TYPE)
	var width := (
		title_font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, map.name_font_size).x
	)
	for line in lines:
		width = maxf(
			width, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, map.detail_font_size).x
		)
	var line_height := map.detail_font_size + 6.0
	var title_height := map.name_font_size + 6.0
	var card := (
		Vector2(width, title_height + line_height * lines.size()) + TOOLTIP_PADDING_PIXELS * 2.0
	)
	var anchor := map.get_room_screen_position(room)
	var reach := map._grid_transform(biome, map._chart_area()).get_scale().x * WorldMapCanvas.HALF
	var at := anchor + Vector2(reach + TOOLTIP_GAP_PIXELS, -card.y * WorldMapCanvas.HALF)
	if at.x + card.x > map.size.x - TOOLTIP_GAP_PIXELS:
		at.x = anchor.x - reach - TOOLTIP_GAP_PIXELS - card.x
	at.y = clampf(at.y, TOOLTIP_GAP_PIXELS, map.size.y - card.y - TOOLTIP_GAP_PIXELS)
	var rect := Rect2(at, card)
	map._draw_box(
		Rect2(at + Vector2(0.0, 5.0), card), Color(0, 0, 0, 0.45), Color.TRANSPARENT, 0, 12, alpha
	)
	map._draw_box(rect, Color(0.17, 0.09, 0.12, 0.97), map.highlight_color, 2, 12, alpha)
	map._draw_spark(
		Vector2(rect.get_center().x, rect.position.y), WorldMapCanvas.SPARK_PIXELS * 1.2, alpha
	)
	var left := at.x + TOOLTIP_PADDING_PIXELS.x
	var y := at.y + TOOLTIP_PADDING_PIXELS.y + title_height * WorldMapCanvas.HALF
	map._draw_centered_text(
		title,
		left,
		y,
		width,
		WorldMapCanvas.NAME_FONT_TYPE,
		map.name_font_size,
		map._faded(map.highlight_color, alpha)
	)
	y += title_height * WorldMapCanvas.HALF + line_height * WorldMapCanvas.HALF
	for index in lines.size():
		var is_number_line := has_number_line and index == 0
		var line_color := map.muted_color if is_number_line else map.text_color
		var line_size := (
			maxi(int(map.detail_font_size * NUMBER_LINE_SCALE), 1)
			if is_number_line
			else map.detail_font_size
		)
		map._draw_centered_text(
			lines[index],
			left,
			y,
			width,
			WorldMapCanvas.DETAIL_FONT_TYPE,
			line_size,
			map._faded(line_color, alpha)
		)
		y += line_height


static func _is_numbered_room(room: RoomMapData) -> bool:
	return room.scene_path.get_file().begins_with(ROOM_PREFIX)


static func _room_number(room: RoomMapData) -> String:
	var file := room.scene_path.get_file().get_basename()
	if file.begins_with(ROOM_PREFIX):
		return TEXT.text(ROOM_FORMAT) % file.trim_prefix(ROOM_PREFIX)
	return TEXT.text(file.capitalize())
