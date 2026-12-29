@tool
class_name WorldMapQuests
extends RefCounted
## Quest marks on the chart of a `WorldMapCanvas`. A pearl rumor is a wide ring somewhere
## around its place until Foxy has stood in the exact room, then a tight ring and a pin there, and
## a tick once the pearl is hers. The quest followed on the HUD flies a flag over its room. No
## arrows and no routes: the chart says where, never how. The clues of a side errand
## (`QuestStep.clue_room`) are marked the same way in gold.

enum Kind { REGION, PIN, DONE, OBJECTIVE, BOARD, CLUE_REGION, CLUE_PIN }

const TEXT := preload("res://ui/localization/game_text.gd")
const ICONS := preload("res://gameplay/quests/story/quest_icons.gd")
const REGION_KINDS: Array[Kind] = [Kind.REGION, Kind.CLUE_REGION]
const PIN_KINDS: Array[Kind] = [Kind.PIN, Kind.CLUE_PIN]
const CLUE_KINDS: Array[Kind] = [Kind.CLUE_REGION, Kind.CLUE_PIN]
const ACTIVE := 1
const COMPLETED := 2
## Radius of a rumor's search ring and how far its centre strays from the true room, in cells.
const REGION_RADIUS_CELLS := 1.25
const REGION_DRIFT_CELLS := 0.6
## Ring around a room Foxy already knows, centred on it.
const PIN_RADIUS_CELLS := 0.8
## Strong enough to stand out from the sea.
const REGION_FILL_ALPHA := 0.32
const REGION_EDGE_ALPHA := 0.95
const REGION_EDGE_PIXELS := 3.0
const REGION_DASHES := 18
const DASH_SHARE := 0.62
const PIN_ICON_CELLS := 0.62
const DONE_ICON_CELLS := 0.46
## Icon art carries a margin, so it is drawn a little larger than its symbol.
const ICON_ART_SCALE := 1.35
const PIN_LIFT_CELLS := 0.55
const BOB_CELLS := 0.05
const RUMOR_COLOR := Color(0.72, 1.0, 0.5)
## Clues of side errands, so they are never taken for a pearl or a star shard.
const CLUE_COLOR := Color(1.0, 0.72, 0.16)
const CLUE_LINE := "MAP_CLUE_LINE"
const RUMOR_LINE := "Rumor: %s"
const FOUND_LINE := "MAP_RUMOR_FOUND_LINE"
const OBJECTIVE_LINE := "Objective: %s"
const BOARD_LINE := "BOARD_QUEST_MAP_LINE"


## What the chart should mark in `biome`: {"kind": Kind, "quest": StoryQuest, "room": String}.
static func marks(map: Control, biome: BiomeMapData, progress: MapProgress) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var quests := _tracker(map)
	if quests == null or progress == null:
		return found
	var tracked: StoryQuest = quests.get_tracked()
	for quest: StoryQuest in quests.CATALOG.quests:
		var status: int = quests.get_status(quest)
		if quest.category != StoryQuest.Category.RUMOR or status == 0:
			continue
		var exact := quest.map_room if quest.exact_room.is_empty() else quest.exact_room
		var stood_there := progress.has_visited(exact)
		var kind := Kind.REGION
		var room := quest.map_room
		if stood_there:
			kind = Kind.DONE if status == COMPLETED else Kind.PIN
			room = exact
		elif status == COMPLETED:
			continue
		if biome.find_room(room) != null:
			found.append({"kind": kind, "quest": quest, "room": room})
	found.append_array(_clue_marks(quests, biome, progress))
	if (
		tracked != null
		and tracked.category != StoryQuest.Category.RUMOR
		and biome.find_room(tracked.map_room) != null
	):
		found.append({"kind": Kind.OBJECTIVE, "quest": tracked, "room": tracked.map_room})
	var board: QuestBoardProgress = map.get_node("/root/GameManager").quest_board
	var step := board.get_current_step()
	if step != null and not board.is_complete() and biome.find_room(step.room) != null:
		found.append({"kind": Kind.BOARD, "quest": board.active, "room": step.room})
	return found


## Draws every mark of `biome`; `grid` maps map cells to canvas pixels.
static func draw(
	map: Control,
	biome: BiomeMapData,
	progress: MapProgress,
	grid: Transform2D,
	alpha: float,
	time: float
) -> void:
	var cell := grid.get_scale().x
	var list := marks(map, biome, progress)
	# Rings first, so no pin is ever washed over by another rumor's area.
	for mark: Dictionary in list:
		if mark.kind in REGION_KINDS or mark.kind in PIN_KINDS:
			_draw_region(map, biome, mark, grid, alpha)
	for mark: Dictionary in list:
		var center := grid * Vector2(biome.find_room(mark.room).cell)
		var bob := Vector2(0.0, sin(time * 3.0 + center.x) * BOB_CELLS * cell)
		match mark.kind:
			Kind.PIN:
				var at := center + Vector2(-0.32, -PIN_LIFT_CELLS) * cell + bob
				draw_icon(map, ICONS.RUMOR, at, PIN_ICON_CELLS * cell, alpha)
			Kind.CLUE_PIN:
				var at := center + Vector2(-0.32, -PIN_LIFT_CELLS) * cell + bob
				draw_icon(map, ICONS.SIDE, at, PIN_ICON_CELLS * cell, alpha)
			Kind.DONE:
				var at := center + Vector2(-0.34, -0.3) * cell
				draw_icon(map, ICONS.COMPLETED, at, DONE_ICON_CELLS * cell, alpha)
			Kind.BOARD:
				var at := center + Vector2(0.0, -PIN_LIFT_CELLS) * cell + bob
				draw_icon(map, ICONS.BOARD, at, PIN_ICON_CELLS * cell, alpha)
			Kind.OBJECTIVE:
				var at := center + Vector2(0.32, -PIN_LIFT_CELLS) * cell + bob
				draw_icon(map, ICONS.TRACKED, at, PIN_ICON_CELLS * cell, alpha)


## Lines for the card of a hovered room.
static func room_lines(
	map: Control, biome: BiomeMapData, progress: MapProgress, scene_path: String
) -> PackedStringArray:
	var lines := PackedStringArray()
	for mark: Dictionary in marks(map, biome, progress):
		if mark.room != scene_path or mark.kind in REGION_KINDS:
			continue
		var format := TEXT.text(OBJECTIVE_LINE)
		if mark.kind == Kind.PIN:
			format = TEXT.text(RUMOR_LINE)
		elif mark.kind == Kind.CLUE_PIN:
			format = TEXT.text(CLUE_LINE)
		elif mark.kind == Kind.DONE:
			format = TEXT.text(FOUND_LINE)
		elif mark.kind == Kind.BOARD:
			format = TEXT.text(BOARD_LINE)
		lines.append(format % TEXT.text(mark.quest.title))
	return lines


static func _clue_marks(
	quests: Node, biome: BiomeMapData, progress: MapProgress
) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for quest: StoryQuest in quests.CATALOG.quests:
		for step: QuestStep in quests.get_open_clues(quest):
			if biome.find_room(step.clue_room) == null:
				continue
			var stood_there := progress.has_visited(step.clue_room)
			var kind := Kind.CLUE_PIN if stood_there else Kind.CLUE_REGION
			found.append({"kind": kind, "quest": quest, "room": step.clue_room})
	return found


## Where a ring is centred: off the true room by a fixed amount per mark, close enough that the
## room is always inside.
static func region_center(mark: Dictionary, room_cell: Vector2) -> Vector2:
	var seed_text := String(mark.quest.id)
	if mark.kind == Kind.CLUE_REGION:
		seed_text += String(mark.room)
	var angle := float(hash(seed_text) % 360) / 360.0 * TAU
	return room_cell + Vector2.from_angle(angle) * REGION_DRIFT_CELLS


static func _draw_region(
	map: Control, biome: BiomeMapData, mark: Dictionary, grid: Transform2D, alpha: float
) -> void:
	var cell := grid.get_scale().x
	var is_known: bool = mark.kind in PIN_KINDS
	var room_cell := Vector2(biome.find_room(mark.room).cell)
	var center := grid * (room_cell if is_known else region_center(mark, room_cell))
	var radius := (PIN_RADIUS_CELLS if is_known else REGION_RADIUS_CELLS) * cell
	var is_clue: bool = mark.kind in CLUE_KINDS
	var color := CLUE_COLOR if is_clue else RUMOR_COLOR
	map.draw_circle(center, radius, Color(color, REGION_FILL_ALPHA * alpha))
	var step := TAU / REGION_DASHES
	for dash in REGION_DASHES:
		map.draw_arc(
			center,
			radius,
			dash * step,
			(dash + DASH_SHARE) * step,
			6,
			Color(color, REGION_EDGE_ALPHA * alpha),
			REGION_EDGE_PIXELS,
			true
		)
	if is_known:
		return
	var icon := ICONS.SIDE if is_clue else ICONS.RUMOR
	draw_icon(map, icon, center, PIN_ICON_CELLS * cell, alpha * REGION_EDGE_ALPHA)


static func draw_icon(
	map: Control, texture: Texture2D, center: Vector2, side: float, alpha: float
) -> void:
	var size := Vector2.ONE * side * ICON_ART_SCALE
	map.draw_texture_rect(texture, Rect2(center - size * 0.5, size), false, Color(1, 1, 1, alpha))


## Null in the editor preview and wherever GameManager is absent.
static func _tracker(map: Control) -> Node:
	if Engine.is_editor_hint() or not map.is_inside_tree():
		return null
	var session := map.get_node_or_null("/root/GameManager")
	return session.story_quests if session != null else null
