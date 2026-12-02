@tool
class_name WorldMapCanvas
extends Control
## Draws the world map as a living sea chart: biomes are islands laid out by `world_cell`,
## and a biome's rooms are islets joined by rope piers. `zoom_progress` blends from the world
## layer (0) into `zoom_index`'s rooms (1). Chart art lives in `WorldMapArt`.
## In the editor everything is previewed as explored; the Inspector buttons rebuild the data
## from the room scenes so a new biome shows up after one click.

signal biome_hovered(index: int)
signal biome_pressed(index: int)
signal back_pressed

enum LegendIcon { SAFE, CURRENT, EXPLORED, UNEXPLORED, BLACK_MARKET }

const NO_BIOME := -1
const HALF := 0.5
const UNCHARTED_NAME := "???"
const LOCKED_TEXT := "Locked"
const UNKNOWN_GLYPH := "?"
const MS_PER_SECOND := 1000.0
const NAME_FONT_TYPE := &"NameLabel"
const DETAIL_FONT_TYPE := &"MutedLabel"
const FONT_NAME := &"font"
const MARKET_ICON := preload("res://assets/ui/map/black_market_icon.tres")
const CHECKPOINT_ICON := preload("res://assets/ui/map/checkpoint_icon.tres")
const SPARK := preload("res://assets/ui/HUD_Fox/Weapons/Deco_2.png")
const BOAT := preload("res://assets/sprites/biomes/beach/harbor_boat.png")
const CHECKPOINT_ICON_SIZE_RATIO := 0.72
const MARKET_ICON_SIZE_RATIO := 0.68
const NPC_RADIUS_RATIO := 0.15
const ICON_OUTLINE_PIXELS := 1.5
const WHEEL_ZOOM_STEP := 1.15
const BADGE_OFFSET_RATIO := Vector2(0.34, -0.34)
const BADGE_RADIUS_RATIO := 0.24
const GLOW_RADIUS_RATIO := 0.95
const HOVER_GROW := 1.14
const FOCUS_GROW := 1.07
const ROOM_BOB_PIXELS := 1.5
const ISLAND_BOB_PIXELS := 3.5
const VEILED_LAND := Color(0.15, 0.17, 0.23)
const UNKNOWN_LAND := Color(0.19, 0.19, 0.25)
const MARKET_GLOW := Color(1.0, 0.8, 0.38)
## Seconds an islet takes to surface, and the delay per grid step away from Foxy.
const REVEAL_SECONDS := 0.34
const REVEAL_STEP_SECONDS := 0.035
const REVEAL_OVERSHOOT := 1.7
## World layer: the island body sits above its name plate.
const ISLAND_BODY_RATIO := Vector2(0.45, 0.4)
const ISLAND_BODY_LIFT_RATIO := -0.14
const PLATE_DROP_RATIO := 0.34
const PLATE_PADDING_PIXELS := Vector2(18.0, 3.0)
const SPARK_PIXELS := 16.0
const METER_SIZE_PIXELS := Vector2(96.0, 6.0)
const ROUTE_BEND_PIXELS := 34.0
const ROUTE_SAMPLES := 24
const BOAT_PIXELS := 38.0
const BOAT_SPEED := 0.09
## Room layer: bands kept free for the progress chip above and the legend below.
const CHART_TOP_PIXELS := 12.0
const LEGEND_BAND_PIXELS := 50.0
const PIN_RADIUS_RATIO := 0.27
const PIN_RADIUS_RANGE_PIXELS := Vector2(13.0, 26.0)
const CHIP_MARGIN_PIXELS := Vector2(18.0, 16.0)
const CHIP_SIZE_PIXELS := Vector2(196.0, 46.0)
const COMPASS_RADIUS_PIXELS := 34.0
const COMPASS_MARGIN_PIXELS := 54.0
const FRAME_CORNER_PIXELS := 18
const TOOLTIP_PADDING_PIXELS := Vector2(14.0, 9.0)
const TOOLTIP_GAP_PIXELS := 14.0
const SMALL_FONT_RATIO := 0.86
const CURRENT_TEXT := "You are here"
const SAFE_TEXT := "Campfire - safe to rest"
const MARKET_TEXT := "Black market"
const UNEXPLORED_TEXT := "Unexplored shore"
const PATHS_FORMAT := "Paths: %s"
const CHARTED_FORMAT := "Charted  %d / %d"
const ROOM_PREFIX := "room_"
const ROOM_FORMAT := "Room %s"
const DIRECTION_NAMES: Dictionary[RoomMapData.Direction, String] = {
	RoomMapData.Direction.UP: "North",
	RoomMapData.Direction.RIGHT: "East",
	RoomMapData.Direction.DOWN: "South",
	RoomMapData.Direction.LEFT: "West",
}
const LEGEND: Dictionary[LegendIcon, String] = {
	LegendIcon.SAFE: "Safe room",
	LegendIcon.CURRENT: "You are here",
	LegendIcon.EXPLORED: "Explored",
	LegendIcon.UNEXPLORED: "Unexplored",
	LegendIcon.BLACK_MARKET: "Black market",
}

@export var world_map: WorldMapData:
	set(value):
		if world_map == value:
			return
		if world_map != null and world_map.changed.is_connected(queue_redraw):
			world_map.changed.disconnect(queue_redraw)
		world_map = value
		if world_map != null:
			world_map.changed.connect(queue_redraw)
		queue_redraw()
## Optional animated water behind the chart; follows the map's pan and zoom.
@export var sea: ColorRect
## Reads every biome's map folder, adds new biomes and rooms, refreshes exits and saves.
@export_tool_button("Sync rooms from scenes", "Reload") var sync_rooms_action: Callable:
	get:
		return _sync_rooms.bind(false)
## Same as sync, but places every room again; authored cells are overwritten.
@export_tool_button("Re-layout all rooms", "GridContainer") var relayout_rooms_action: Callable:
	get:
		return _sync_rooms.bind(true)

@export_group("Editor Preview")
## Biome whose rooms the editor shows; empty shows the world layer.
@export var preview_biome_id: StringName = &"":
	set(value):
		preview_biome_id = value
		queue_redraw()

@export_group("World Layer")
@export var island_size_pixels: Vector2 = Vector2(250, 160)
@export var island_spacing_pixels: Vector2 = Vector2(310, 172)
@export_range(1.5, 6.0, 0.1) var zoom_in_scale: float = 3.0

@export_group("Room Layer")
@export_range(16.0, 160.0, 1.0, "suffix:px") var max_room_cell_pixels: float = 116.0
@export_range(0.3, 0.95, 0.01) var room_fill_ratio: float = 0.7
@export_range(1.0, 12.0, 0.5, "suffix:px") var pier_width_pixels: float = 6.0
@export_range(4.0, 30.0, 1.0, "suffix:px") var exit_arrow_pixels: float = 14.0
@export_range(1.0, 8.0, 0.1) var max_view_zoom: float = 4.0
@export_range(8.0, 40.0, 1.0, "suffix:px") var legend_icon_pixels: float = 20.0
@export_range(4.0, 60.0, 1.0, "suffix:px") var legend_gap_pixels: float = 24.0

@export_group("Colours")
@export var ink_color: Color = Color(0.1, 0.06, 0.07)
@export var text_color: Color = Color(0.98, 0.93, 0.84)
@export var muted_color: Color = Color(0.8, 0.66, 0.54)
@export var highlight_color: Color = Color(1.0, 0.9, 0.66)
@export var safe_room_color: Color = Color(1.0, 0.62, 0.24)
@export_range(8, 64, 1) var name_font_size: int = 26
@export_range(8, 40, 1) var detail_font_size: int = 17

var focused_index: int = NO_BIOME:
	set(value):
		focused_index = value
		queue_redraw()
var zoom_index: int = NO_BIOME:
	set(value):
		zoom_index = value
		reset_view()
var zoom_progress: float = 0.0:
	set(value):
		zoom_progress = clampf(value, 0.0, 1.0)
		queue_redraw()
## Sideways nudge of the focused island, used to refuse a locked biome.
var shake_offset_pixels: float = 0.0:
	set(value):
		shake_offset_pixels = value
		queue_redraw()

var _progress: MapProgress = MapProgress.new()
var _unlocked: Dictionary[StringName, bool] = {}
## Unentered rooms next to entered ones; every other unentered room stays off the map.
var _frontier: Dictionary[String, bool] = {}
var _hovered_index: int = NO_BIOME
## Player zoom and pan of the room layer: screen point = point * scale + offset.
var _view_scale: float = 1.0
var _view_offset: Vector2 = Vector2.ZERO
var _dragging_view: bool = false
var _hovered_room: RoomMapData
var _reveal_start_seconds: float = 0.0
var _box: StyleBoxFlat = StyleBoxFlat.new()


func _process(_delta: float) -> void:
	# The chart keeps moving while the tree is paused behind the map.
	if not Engine.is_editor_hint() and is_visible_in_tree():
		_update_sea()
		queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hovered_room = null


func _draw() -> void:
	if world_map == null:
		return
	var target := zoom_index
	var zoom := zoom_progress
	if Engine.is_editor_hint():
		_use_editor_preview()
		target = _biome_index(preview_biome_id)
		zoom = 1.0 if target != NO_BIOME else 0.0
	if zoom < 1.0 or target == NO_BIOME:
		_draw_world_layer(target, zoom)
	if zoom > 0.0 and target != NO_BIOME:
		_draw_room_layer(target, zoom)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	WorldMapArt.gulls(self, size, _time())
	_draw_frame()


func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and _dragging_view:
		_view_offset += motion.relative
		_clamp_view()
		queue_redraw()
		return
	if motion != null:
		_hovered_room = _room_at(motion.position)
		var index := _biome_at(motion.position)
		if index != _hovered_index:
			_hovered_index = index
			if index != NO_BIOME:
				biome_hovered.emit(index)
		return
	var button := event as InputEventMouseButton
	if button == null:
		return
	if _is_room_layer_shown():
		if _handle_view_button(button):
			accept_event()
			return
	if not button.pressed:
		return
	if button.button_index == MOUSE_BUTTON_LEFT:
		var index := _biome_at(button.position)
		if index != NO_BIOME:
			biome_pressed.emit(index)
			accept_event()
	elif button.button_index == MOUSE_BUTTON_RIGHT:
		back_pressed.emit()
		accept_event()


## Snapshot of the session shown by the map; it does not change while the map is open.
func show_progress(progress: MapProgress, unlocked_biomes: Dictionary[StringName, bool]) -> void:
	_progress = progress
	_unlocked = unlocked_biomes
	_frontier = world_map.get_frontier_rooms(progress)
	queue_redraw()


func get_status(index: int) -> BiomeMapData.Status:
	var biome := world_map.biomes[index]
	return biome.get_status(_progress, _unlocked.get(biome.biome_id, false))


## Back to the fitted view; called whenever another biome is shown.
func reset_view() -> void:
	_view_scale = 1.0
	_view_offset = Vector2.ZERO
	_dragging_view = false
	_hovered_room = null
	_reveal_start_seconds = _time()
	queue_redraw()


func get_progress() -> MapProgress:
	return _progress


func get_current_biome_index() -> int:
	return world_map.biomes.find(world_map.find_biome_of_room(_progress.current_room))


## Where `room` is drawn on the open room layer, in canvas coordinates.
func get_room_screen_position(room: RoomMapData) -> Vector2:
	if zoom_index == NO_BIOME:
		return Vector2.ZERO
	var biome := world_map.biomes[zoom_index]
	return _grid_transform(biome, _chart_area()) * Vector2(room.cell)


func _is_room_layer_shown() -> bool:
	return zoom_index != NO_BIOME and zoom_progress >= 1.0


## Wheel zooms around the cursor; dragging with a mouse button pans.
func _handle_view_button(button: InputEventMouseButton) -> bool:
	match button.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			_zoom_view(WHEEL_ZOOM_STEP, button.position)
		MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_view(1.0 / WHEEL_ZOOM_STEP, button.position)
		MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE:
			_dragging_view = button.pressed
		_:
			return false
	return true


func _zoom_view(factor: float, anchor: Vector2) -> void:
	var new_scale := clampf(_view_scale * factor, 1.0, max_view_zoom)
	var ratio := new_scale / _view_scale
	_view_offset = anchor - (anchor - _view_offset) * ratio
	_view_scale = new_scale
	_clamp_view()
	queue_redraw()


## Keeps the zoomed map covering the canvas so it cannot be dragged out of sight.
func _clamp_view() -> void:
	var slack := size * (_view_scale - 1.0)
	_view_offset = _view_offset.clamp(-slack, Vector2.ZERO)


func _draw_world_layer(target: int, zoom: float) -> void:
	var alpha := 1.0 - zoom
	draw_set_transform_matrix(_world_transform(target, zoom))
	for link: Vector2i in world_map.get_biome_links():
		_draw_sea_route(link, alpha)
	for index in world_map.biomes.size():
		_draw_biome_island(index, alpha)


## A curved shipping lane between two biomes; a boat plies the lanes Foxy has sailed.
func _draw_sea_route(link: Vector2i, alpha: float) -> void:
	var sailed := (
		get_status(link.x) == BiomeMapData.Status.EXPLORED
		or get_status(link.y) == BiomeMapData.Status.EXPLORED
	)
	if not sailed:
		return
	var from := _island_body_center(link.x)
	var to := _island_body_center(link.y)
	var bend := (to - from).orthogonal().normalized() * ROUTE_BEND_PIXELS
	var control := from.lerp(to, HALF) + bend
	var path := PackedVector2Array()
	for step in ROUTE_SAMPLES + 1:
		var t := float(step) / ROUTE_SAMPLES
		path.append(from.lerp(control, t).lerp(control.lerp(to, t), t))
	WorldMapArt.dashed_route(
		self, path, _faded(highlight_color, alpha), pier_width_pixels * HALF, 0.0, _time()
	)
	# Out and back, spending the voyage between the two shores.
	var voyage := pingpong(_time() * BOAT_SPEED, 1.0)
	var t := lerpf(0.34, 0.66, smoothstep(0.0, 1.0, voyage))
	var at := from.lerp(control, t).lerp(control.lerp(to, t), t)
	at.y += sin(_time() * 2.2) * ROOM_BOB_PIXELS - BOAT_PIXELS * 0.2
	var eastward := fmod(_time() * BOAT_SPEED, 2.0) < 1.0
	var width := BOAT_PIXELS if eastward == (to.x >= from.x) else -BOAT_PIXELS
	WorldMapArt.glow(
		self, at + Vector2(0.0, BOAT_PIXELS * 0.34), BOAT_PIXELS * 0.5, Color(0, 0, 0, 0.4 * alpha)
	)
	draw_texture_rect(
		BOAT,
		Rect2(at - Vector2(width, BOAT_PIXELS) * HALF, Vector2(width, BOAT_PIXELS)),
		false,
		Color(1, 1, 1, alpha)
	)


func _draw_biome_island(index: int, alpha: float) -> void:
	var biome := world_map.biomes[index]
	var status := get_status(index)
	var charted := status in [BiomeMapData.Status.EXPLORED, BiomeMapData.Status.UNEXPLORED]
	var focused := index == focused_index
	var time := _time()
	var center := _island_body_center(index)
	var half := island_size_pixels * ISLAND_BODY_RATIO
	if focused:
		half *= FOCUS_GROW
		center.x += shake_offset_pixels
		WorldMapArt.glow(self, center, half.x * 1.5, _faded(Color(highlight_color, 0.2), alpha))
		WorldMapArt.ping(
			self, center, half.x * 0.9, _faded(Color(highlight_color, 0.55), alpha), time
		)

	var land := UNKNOWN_LAND
	if status == BiomeMapData.Status.EXPLORED:
		land = biome.accent.darkened(0.14)
	elif status == BiomeMapData.Status.UNEXPLORED:
		land = biome.accent.darkened(0.52)
	var key := String(biome.biome_id)
	WorldMapArt.island(
		self,
		key,
		center,
		half,
		land,
		alpha,
		time,
		WorldMapArt.ISLAND_SQUARENESS,
		WorldMapArt.ISLAND_JITTER
	)
	if charted:
		var seen := alpha if status == BiomeMapData.Status.EXPLORED else alpha * HALF
		WorldMapArt.scenery(self, biome.biome_id, key + "back", center, half * 0.72, 5, seen, time)
		WorldMapArt.scenery(self, biome.biome_id, key, center, half * 1.12, 5, seen, time)
	else:
		WorldMapArt.mist(self, center, half, alpha, time, float(index))
		_draw_glyph(center, half.y * 0.9, alpha)
	if focused:
		var unit := WorldMapArt.blob(key, WorldMapArt.ISLAND_SQUARENESS, WorldMapArt.ISLAND_JITTER)
		WorldMapArt.outline(
			self, WorldMapArt.place(unit, center, half, 1.09), _faded(highlight_color, alpha), 2.5
		)
	_draw_name_plate(index, alpha)
	if index == get_current_biome_index():
		var tip := center + Vector2(-half.x * 0.5, -half.y * 0.35)
		WorldMapArt.fox_pin(self, tip, PIN_RADIUS_RANGE_PIXELS.x + 3.0, alpha, time)


func _draw_name_plate(index: int, alpha: float) -> void:
	var biome := world_map.biomes[index]
	var status := get_status(index)
	var title := UNCHARTED_NAME if status == BiomeMapData.Status.UNCHARTED else biome.display_name
	var font := get_theme_font(FONT_NAME, NAME_FONT_TYPE)
	var extent := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, name_font_size)
	var middle := _island_center(index) + Vector2(0.0, island_size_pixels.y * PLATE_DROP_RATIO)
	if index == focused_index:
		middle.x += shake_offset_pixels
	var plate := Rect2(middle - extent * HALF, extent).grow_individual(
		PLATE_PADDING_PIXELS.x,
		PLATE_PADDING_PIXELS.y,
		PLATE_PADDING_PIXELS.x,
		PLATE_PADDING_PIXELS.y
	)
	var focused := index == focused_index
	var fill := Color(0.5, 0.13, 0.16, 0.96) if focused else Color(ink_color, 0.92)
	var border := highlight_color if focused else Color(muted_color, 0.7)
	_draw_box(plate, fill, border, 2, 10, alpha)
	for side: float in [-1.0, 1.0]:
		var at := Vector2(plate.get_center().x + side * plate.size.x * HALF, middle.y)
		_draw_spark(at, SPARK_PIXELS, alpha)
	var charted := status in [BiomeMapData.Status.EXPLORED, BiomeMapData.Status.UNEXPLORED]
	_draw_centered_text(
		title,
		plate.position.x,
		middle.y,
		plate.size.x,
		NAME_FONT_TYPE,
		name_font_size,
		_faded(text_color if charted else muted_color, alpha)
	)
	var under := Vector2(middle.x, plate.end.y + METER_SIZE_PIXELS.y + 2.0)
	if charted:
		var known := biome.count_known(_progress)
		var ratio := float(biome.count_visited(_progress)) / maxi(1, known)
		_draw_meter(
			Rect2(under - METER_SIZE_PIXELS * HALF, METER_SIZE_PIXELS), ratio, biome.accent, alpha
		)
	elif status == BiomeMapData.Status.LOCKED:
		_draw_centered_text(
			LOCKED_TEXT,
			plate.position.x,
			under.y + 2.0,
			plate.size.x,
			DETAIL_FONT_TYPE,
			detail_font_size,
			_faded(muted_color, alpha)
		)


func _draw_room_layer(target: int, zoom: float) -> void:
	draw_set_transform_matrix(Transform2D.IDENTITY)
	# Grow the islets out of their biome island so the two layers read as one zoom.
	var home := Rect2(
		_island_body_center(target) - island_size_pixels * ISLAND_BODY_RATIO,
		island_size_pixels * ISLAND_BODY_RATIO * 2.0
	)
	var start := _world_transform(target, zoom) * home
	var area := _chart_area()
	var rect := Rect2(start.position.lerp(area.position, zoom), start.size.lerp(area.size, zoom))
	var biome := world_map.biomes[target]
	if not biome.rooms.is_empty():
		_draw_rooms(biome, _grid_transform(biome, rect), zoom)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	_draw_progress_chip(biome, zoom)
	_draw_legend(biome.accent, zoom)
	if _is_room_layer_shown() and _hovered_room != null and not _dragging_view:
		_draw_tooltip(biome, _hovered_room, zoom)


func _draw_rooms(biome: BiomeMapData, grid: Transform2D, alpha: float) -> void:
	var cell_pixels := grid.get_scale().x
	var time := _time()
	_draw_links(biome, grid, alpha)
	var current: RoomMapData
	var current_rect := Rect2()
	var captions: Array[Array] = []
	for room: RoomMapData in biome.rooms:
		var visited := _progress.has_visited(room.scene_path)
		if not visited and not _frontier.has(room.scene_path):
			continue
		var surfaced := _reveal(biome, room)
		if surfaced <= 0.0:
			continue
		var phase := float(hash(room.scene_path) % 628) * 0.01
		var center := grid * Vector2(room.cell)
		center.y += sin(time * 1.2 + phase) * ROOM_BOB_PIXELS
		var extent := room.display_size * cell_pixels * room_fill_ratio * surfaced
		if room == _hovered_room:
			extent *= HOVER_GROW
		var rect := Rect2(center - extent * HALF, extent)
		if visited:
			_draw_visited_room(biome, room, rect, alpha)
			if not room.display_name.is_empty():
				captions.append([room.display_name, rect])
		else:
			_draw_veiled_room(room, rect, alpha, phase)
		if room.scene_path == _progress.current_room:
			current = room
			current_rect = rect
	for caption: Array in captions:
		_draw_room_caption(caption[0], caption[1], alpha)
	if current != null:
		_draw_current(current_rect, cell_pixels, alpha, current.marker)


func _draw_visited_room(biome: BiomeMapData, room: RoomMapData, rect: Rect2, alpha: float) -> void:
	var center := rect.get_center()
	var half := rect.size * HALF
	var room_size := minf(rect.size.x, rect.size.y)
	var time := _time()
	var marked := room.marker != RoomMapData.Marker.NONE
	if room.safe_room or marked:
		var warmth := (
			MARKET_GLOW if room.marker == RoomMapData.Marker.BLACK_MARKET else safe_room_color
		)
		var flicker := 0.34 + sin(time * 5.0 + center.x) * 0.05 + sin(time * 11.0) * 0.025
		WorldMapArt.glow(
			self, center, room_size * GLOW_RADIUS_RATIO, _faded(Color(warmth, flicker), alpha)
		)
	# Neighbouring islets differ a little in tone, so the chart never reads as tiles.
	var tone := (float(hash(room.scene_path) % 9) - 4.0) * 0.025
	var land := biome.accent.darkened(maxf(0.0, tone)).lightened(maxf(0.0, -tone))
	land = land.darkened(0.1)
	WorldMapArt.island(self, room.scene_path, center, half, land, alpha, time)
	var props := 2 if marked or room.safe_room else 3
	WorldMapArt.scenery(self, biome.biome_id, room.scene_path, center, half, props, alpha, time)
	if room == _hovered_room:
		var unit := WorldMapArt.blob(
			room.scene_path, WorldMapArt.ROOM_SQUARENESS, WorldMapArt.ROOM_JITTER
		)
		WorldMapArt.outline(
			self, WorldMapArt.place(unit, center, half, 1.12), _faded(highlight_color, alpha), 2.5
		)
	_draw_exits(biome, room, center, rect.size, alpha)
	var icon_size := minf(room_size, max_room_cell_pixels * room_fill_ratio * _view_scale)
	_draw_marker(room.marker, center, icon_size, alpha)
	if room.safe_room and room.marker != RoomMapData.Marker.CHECKPOINT:
		var bob := Vector2(0.0, sin(time * 3.0 + center.x) * ROOM_BOB_PIXELS)
		_draw_flame_badge(
			center + BADGE_OFFSET_RATIO * rect.size + bob, icon_size * BADGE_RADIUS_RATIO, alpha
		)


## A room the player knows is there but has not entered: a shadow wrapped in rolling mist.
func _draw_veiled_room(room: RoomMapData, rect: Rect2, alpha: float, phase: float) -> void:
	var center := rect.get_center()
	var half := rect.size * HALF
	var unit := WorldMapArt.blob(
		room.scene_path, WorldMapArt.ROOM_SQUARENESS, WorldMapArt.ROOM_JITTER
	)
	var shape := WorldMapArt.place(unit, center, half)
	WorldMapArt.fill(self, shape, _faded(Color(VEILED_LAND, 0.92), alpha))
	var edge := highlight_color if room == _hovered_room else Color(muted_color, 0.4)
	WorldMapArt.outline(self, shape, _faded(edge, alpha), 1.5)
	WorldMapArt.mist(self, center, half, alpha, _time(), phase)
	_draw_glyph(center, minf(half.x, half.y), alpha * (0.65 + sin(_time() * 2.0 + phase) * 0.25))


func _draw_glyph(center: Vector2, reach: float, alpha: float) -> void:
	var font_size := maxi(10, roundi(reach * 0.95))
	var width := reach * 4.0
	_draw_centered_text(
		UNKNOWN_GLYPH,
		center.x - width * HALF,
		center.y,
		width,
		NAME_FONT_TYPE,
		font_size,
		_faded(Color(text_color, 0.75), alpha)
	)


func _draw_room_caption(text: String, room_rect: Rect2, alpha: float) -> void:
	var font := get_theme_font(FONT_NAME, DETAIL_FONT_TYPE)
	var extent := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, detail_font_size)
	var center := Vector2(room_rect.get_center().x, room_rect.end.y - extent.y * 0.2)
	var panel := Rect2(center - extent * HALF, extent).grow_individual(10.0, 1.0, 10.0, 1.0)
	_draw_box(panel, Color(ink_color, 0.94), Color(muted_color, 0.6), 1, 8, alpha)
	_draw_centered_text(
		text,
		panel.position.x,
		center.y,
		panel.size.x,
		DETAIL_FONT_TYPE,
		detail_font_size,
		_faded(text_color, alpha)
	)


## Reuse the Inventory flame for rest points, with an ink edge instead of a geometric badge.
func _draw_flame_badge(center: Vector2, radius: float, alpha: float) -> void:
	_draw_map_icon(CHECKPOINT_ICON, center, radius * 2.0, alpha)


## Piers join rooms Foxy has walked between; a creeping dashed line leads into the unknown.
func _draw_links(biome: BiomeMapData, grid: Transform2D, alpha: float) -> void:
	var half_cell := grid.get_scale().x * HALF
	var drawn: Dictionary[String, bool] = {}
	for room: RoomMapData in biome.rooms:
		for direction: RoomMapData.Direction in room.exits:
			var other := biome.find_room(room.exits[direction])
			if other == null or not _is_link_visible(room, other):
				continue
			var key := _pair_key(room.scene_path, other.scene_path)
			if drawn.has(key):
				continue
			drawn[key] = true
			var shown := minf(_reveal(biome, room), _reveal(biome, other))
			if shown <= 0.0:
				continue
			var route := _link_route(
				grid * Vector2(room.cell),
				grid * Vector2(other.cell),
				Vector2(RoomMapData.offset_of(direction)),
				half_cell
			)
			var strength := alpha * minf(shown, 1.0)
			if _progress.has_visited(room.scene_path) and _progress.has_visited(other.scene_path):
				WorldMapArt.pier(self, route, pier_width_pixels, strength, half_cell * 0.5)
			else:
				WorldMapArt.dashed_route(
					self,
					route,
					_faded(Color(highlight_color, 0.65), strength),
					pier_width_pixels * HALF,
					half_cell * 0.5,
					_time()
				)


## Axis-aligned route that leaves `from` through its door and enters `to` from the opposite
## side. Rooms the data places off the door's axis get one elbow in the gap instead of a
## diagonal. The turn is placed in the gap right outside the door, so it never crosses a room.
func _link_route(
	from: Vector2, to: Vector2, forward: Vector2, half_cell: float
) -> PackedVector2Array:
	var exit_point := from + forward * half_cell
	var entry_point := to - forward * half_cell
	var across := Vector2(absf(forward.y), absf(forward.x))
	if (entry_point - exit_point).dot(across) == 0.0:
		return PackedVector2Array([from, to])
	var slid := exit_point + across * (entry_point - exit_point).dot(across)
	return PackedVector2Array([from, exit_point, slid, entry_point, to])


## Bobbing arrows in the neighbouring biome's colour, with its name, mark doors that leave.
func _draw_exits(
	biome: BiomeMapData, room: RoomMapData, center: Vector2, room_extent: Vector2, alpha: float
) -> void:
	for direction: RoomMapData.Direction in room.exits:
		var destination := world_map.find_biome_of_room(room.exits[direction])
		if destination == null or destination == biome:
			continue
		var forward := Vector2(RoomMapData.offset_of(direction))
		var side := Vector2(-forward.y, forward.x) * exit_arrow_pixels * 0.7
		var reach := room_extent.dot(forward.abs()) * HALF
		var nudge := (sin(_time() * 3.4) + 1.0) * 2.5
		var base := center + forward * (reach + exit_arrow_pixels * 0.7 + nudge)
		var tip := base + forward * exit_arrow_pixels
		var arrow := PackedVector2Array([tip, base + side, base, base - side])
		arrow[2] = base + forward * exit_arrow_pixels * 0.3
		WorldMapArt.glow(
			self, base, exit_arrow_pixels * 1.6, _faded(Color(destination.accent, 0.45), alpha)
		)
		WorldMapArt.fill(self, arrow, _faded(destination.accent, alpha))
		WorldMapArt.outline(self, arrow, _faded(ink_color, alpha), 2.0)
		if not destination.display_name.is_empty():
			var under := base + Vector2(0.0, exit_arrow_pixels * 1.7)
			if forward.y != 0.0:
				under = tip + forward * exit_arrow_pixels
			_draw_centered_text(
				destination.display_name,
				under.x - 90.0,
				under.y,
				180.0,
				DETAIL_FONT_TYPE,
				roundi(detail_font_size * SMALL_FONT_RATIO),
				_faded(destination.accent.lightened(0.25), alpha)
			)


func _draw_marker(
	marker: RoomMapData.Marker, center: Vector2, room_size: float, alpha: float
) -> void:
	match marker:
		RoomMapData.Marker.CHECKPOINT:
			_draw_map_icon(CHECKPOINT_ICON, center, room_size * CHECKPOINT_ICON_SIZE_RATIO, alpha)
		RoomMapData.Marker.NPC:
			draw_circle(center, room_size * NPC_RADIUS_RATIO + 2.0, _faded(ink_color, alpha))
			draw_circle(center, room_size * NPC_RADIUS_RATIO, _faded(highlight_color, alpha))
		RoomMapData.Marker.BLACK_MARKET:
			_draw_market_icon(center, room_size * MARKET_ICON_SIZE_RATIO, alpha)


func _draw_market_icon(center: Vector2, size_pixels: float, alpha: float) -> void:
	_draw_map_icon(MARKET_ICON, center, size_pixels, alpha)


func _draw_map_icon(texture: Texture2D, center: Vector2, size_pixels: float, alpha: float) -> void:
	var extent := texture.get_size() * (size_pixels / texture.get_size().y)
	var rect := Rect2(center - extent * HALF, extent)
	for offset: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var outline := Rect2(rect.position + offset * ICON_OUTLINE_PIXELS, rect.size)
		draw_texture_rect(texture, outline, false, _faded(ink_color, alpha))
	draw_texture_rect(texture, rect, false, Color(1, 1, 1, alpha))


## Sonar rings under the room Foxy is in, and Foxy's portrait pinned above it.
func _draw_current(
	rect: Rect2, cell_pixels: float, alpha: float, marker: RoomMapData.Marker
) -> void:
	var center := rect.get_center()
	var reach := minf(rect.size.x, rect.size.y) * 0.72
	WorldMapArt.ping(self, center, reach, _faded(highlight_color, alpha), _time())
	var radius := clampf(
		cell_pixels * PIN_RADIUS_RATIO, PIN_RADIUS_RANGE_PIXELS.x, PIN_RADIUS_RANGE_PIXELS.y
	)
	var marked := marker in [RoomMapData.Marker.BLACK_MARKET, RoomMapData.Marker.CHECKPOINT]
	# A marked room keeps its symbol readable: the pin lands on its upper edge.
	var tip := center + Vector2(0.0, -rect.size.y * (0.42 if marked else 0.08))
	WorldMapArt.fox_pin(self, tip, radius, alpha, _time())


## A door is drawn once one side is entered and both rooms are on the map; a door into a
## hidden room stays a secret.
func _is_link_visible(room: RoomMapData, other: RoomMapData) -> bool:
	var room_visited := _progress.has_visited(room.scene_path)
	var other_visited := _progress.has_visited(other.scene_path)
	if not (room_visited or other_visited):
		return false
	return (
		(room_visited or _frontier.has(room.scene_path))
		and (other_visited or _frontier.has(other.scene_path))
	)


func _draw_progress_chip(biome: BiomeMapData, alpha: float) -> void:
	var rect := Rect2(CHIP_MARGIN_PIXELS, CHIP_SIZE_PIXELS)
	_draw_box(rect, Color(ink_color, 0.86), Color(muted_color, 0.7), 2, 12, alpha)
	var known := biome.count_known(_progress)
	var visited := biome.count_visited(_progress)
	_draw_centered_text(
		CHARTED_FORMAT % [visited, known],
		rect.position.x,
		rect.position.y + 16.0,
		rect.size.x,
		DETAIL_FONT_TYPE,
		detail_font_size,
		_faded(text_color, alpha)
	)
	var bar := Rect2(
		rect.position + Vector2(18.0, rect.size.y - 15.0), Vector2(rect.size.x - 36.0, 7.0)
	)
	_draw_meter(bar, float(visited) / maxi(1, known), biome.accent, alpha)
	_draw_spark(rect.position + Vector2(0.0, rect.size.y * HALF), SPARK_PIXELS, alpha)
	_draw_spark(rect.position + Vector2(rect.size.x, rect.size.y * HALF), SPARK_PIXELS, alpha)


## A gold-capped bar with a glint travelling along the filled part.
func _draw_meter(rect: Rect2, ratio: float, color: Color, alpha: float) -> void:
	var round_pixels := int(rect.size.y * HALF)
	_draw_box(rect.grow(1.5), ink_color, Color(muted_color, 0.6), 1, round_pixels + 1, alpha)
	var filled := rect.size.x * clampf(ratio, 0.0, 1.0)
	if filled < 1.0:
		return
	var bar := Rect2(rect.position, Vector2(filled, rect.size.y))
	_draw_box(bar, color, Color.TRANSPARENT, 0, round_pixels, alpha)
	var glint := fmod(_time() * 0.45, 1.6)
	if glint < 1.0:
		WorldMapArt.glow(
			self,
			bar.position + Vector2(filled * glint, rect.size.y * HALF),
			rect.size.y * 1.6,
			_faded(Color(1, 1, 1, 0.75), alpha)
		)


func _draw_spark(center: Vector2, size_pixels: float, alpha: float) -> void:
	var extent := SPARK.get_size() * (size_pixels / SPARK.get_size().y)
	draw_texture_rect(
		SPARK, Rect2(center - extent * HALF, extent), false, Color(1.0, 0.86, 0.62, alpha)
	)


## The chart's double border and its slowly swaying compass.
func _draw_frame() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	_draw_box(rect, Color.TRANSPARENT, Color(muted_color, 0.85), 3, FRAME_CORNER_PIXELS, 1.0)
	_draw_box(
		rect.grow(-7.0), Color.TRANSPARENT, Color(muted_color, 0.3), 1, FRAME_CORNER_PIXELS - 6, 1.0
	)
	for corner: Vector2 in [Vector2.ZERO, Vector2(size.x, 0.0), Vector2(0.0, size.y), size]:
		var inward := (size * HALF - corner).sign()
		_draw_spark(corner + inward * 9.0, SPARK_PIXELS * 1.5, 1.0)
	var at := Vector2(size.x - COMPASS_MARGIN_PIXELS, COMPASS_MARGIN_PIXELS)
	WorldMapArt.compass(self, at, COMPASS_RADIUS_PIXELS, _time())


## Row of icon and caption pairs centred under the chart, explaining its symbols.
func _draw_legend(accent: Color, alpha: float) -> void:
	var font := get_theme_font(FONT_NAME, DETAIL_FONT_TYPE)
	var widths: Dictionary[LegendIcon, float] = {}
	var total := -legend_gap_pixels
	for icon: LegendIcon in LEGEND:
		widths[icon] = (
			font.get_string_size(LEGEND[icon], HORIZONTAL_ALIGNMENT_LEFT, -1, detail_font_size).x
		)
		total += legend_icon_pixels + 8.0 + widths[icon] + legend_gap_pixels
	var middle_y := size.y - LEGEND_BAND_PIXELS * HALF - 6.0
	var x := (size.x - total) * HALF
	var panel := Rect2(x - 20.0, middle_y - 18.0, total + 40.0, 36.0)
	_draw_box(panel, Color(ink_color, 0.86), Color(muted_color, 0.55), 1, 18, alpha)
	for icon: LegendIcon in LEGEND:
		_draw_legend_icon(icon, Vector2(x + legend_icon_pixels * HALF, middle_y), accent, alpha)
		var text_left := x + legend_icon_pixels + 8.0
		_draw_centered_text(
			LEGEND[icon],
			text_left,
			middle_y,
			widths[icon],
			DETAIL_FONT_TYPE,
			detail_font_size,
			_faded(text_color, alpha)
		)
		x = text_left + widths[icon] + legend_gap_pixels


func _draw_legend_icon(icon: LegendIcon, center: Vector2, accent: Color, alpha: float) -> void:
	var half := Vector2.ONE * legend_icon_pixels * HALF
	match icon:
		LegendIcon.SAFE:
			_draw_flame_badge(center, legend_icon_pixels * HALF, alpha)
		LegendIcon.CURRENT:
			WorldMapArt.fox_pin(self, center + Vector2(0.0, half.y + 2.0), 8.0, alpha, _time())
		LegendIcon.EXPLORED:
			WorldMapArt.island(self, "legend", center, half * 0.9, accent, alpha, _time())
		LegendIcon.UNEXPLORED:
			WorldMapArt.fill(
				self,
				WorldMapArt.place(
					WorldMapArt.blob(
						"legend", WorldMapArt.ROOM_SQUARENESS, WorldMapArt.ROOM_JITTER
					),
					center,
					half
				),
				_faded(VEILED_LAND, alpha)
			)
			WorldMapArt.mist(self, center, half, alpha, _time(), 0.0)
		LegendIcon.BLACK_MARKET:
			_draw_market_icon(center, legend_icon_pixels, alpha)


## A card beside the hovered islet: its name, what is there and where its paths lead.
func _draw_tooltip(biome: BiomeMapData, room: RoomMapData, alpha: float) -> void:
	var visited := _progress.has_visited(room.scene_path)
	var title := UNCHARTED_NAME
	var lines := PackedStringArray()
	if visited:
		title = room.display_name if not room.display_name.is_empty() else _room_number(room)
		if room.scene_path == _progress.current_room:
			lines.append(CURRENT_TEXT)
		if room.marker == RoomMapData.Marker.BLACK_MARKET:
			lines.append(MARKET_TEXT)
		if room.safe_room:
			lines.append(SAFE_TEXT)
		var paths := PackedStringArray()
		for direction: RoomMapData.Direction in room.exits:
			var other := world_map.find_room(room.exits[direction])
			if other != null and (not other.hidden or _progress.has_visited(other.scene_path)):
				paths.append(DIRECTION_NAMES[direction])
		lines.append(PATHS_FORMAT % ", ".join(paths))
	else:
		lines.append(UNEXPLORED_TEXT)

	var title_font := get_theme_font(FONT_NAME, NAME_FONT_TYPE)
	var font := get_theme_font(FONT_NAME, DETAIL_FONT_TYPE)
	var width := title_font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, name_font_size).x
	for line in lines:
		width = maxf(
			width, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, detail_font_size).x
		)
	var line_height := detail_font_size + 6.0
	var title_height := name_font_size + 6.0
	var card := (
		Vector2(width, title_height + line_height * lines.size()) + TOOLTIP_PADDING_PIXELS * 2.0
	)
	var anchor := get_room_screen_position(room)
	var reach := _grid_transform(biome, _chart_area()).get_scale().x * HALF
	var at := anchor + Vector2(reach + TOOLTIP_GAP_PIXELS, -card.y * HALF)
	if at.x + card.x > size.x - TOOLTIP_GAP_PIXELS:
		at.x = anchor.x - reach - TOOLTIP_GAP_PIXELS - card.x
	at.y = clampf(at.y, TOOLTIP_GAP_PIXELS, size.y - card.y - TOOLTIP_GAP_PIXELS)
	var rect := Rect2(at, card)
	_draw_box(
		Rect2(at + Vector2(0.0, 5.0), card), Color(0, 0, 0, 0.45), Color.TRANSPARENT, 0, 12, alpha
	)
	_draw_box(rect, Color(0.17, 0.09, 0.12, 0.97), highlight_color, 2, 12, alpha)
	_draw_spark(Vector2(rect.get_center().x, rect.position.y), SPARK_PIXELS * 1.2, alpha)
	var left := at.x + TOOLTIP_PADDING_PIXELS.x
	var y := at.y + TOOLTIP_PADDING_PIXELS.y + title_height * HALF
	_draw_centered_text(
		title, left, y, width, NAME_FONT_TYPE, name_font_size, _faded(highlight_color, alpha)
	)
	y += title_height * HALF + line_height * HALF
	for line in lines:
		_draw_centered_text(
			line, left, y, width, DETAIL_FONT_TYPE, detail_font_size, _faded(text_color, alpha)
		)
		y += line_height


func _room_number(room: RoomMapData) -> String:
	var file := room.scene_path.get_file().get_basename()
	if file.begins_with(ROOM_PREFIX):
		return ROOM_FORMAT % file.trim_prefix(ROOM_PREFIX)
	return file.capitalize()


## How far a room has surfaced since this layer opened: 0 hidden, 1 settled, with a small
## overshoot. Islets surface in rings spreading out from Foxy.
func _reveal(biome: BiomeMapData, room: RoomMapData) -> float:
	if Engine.is_editor_hint():
		return 1.0
	var origin := biome.find_room(_progress.current_room)
	var from := origin.cell if origin != null else biome.rooms[0].cell
	var offset := (room.cell - from).abs()
	var elapsed := _time() - _reveal_start_seconds - (offset.x + offset.y) * REVEAL_STEP_SECONDS
	var t := clampf(elapsed / REVEAL_SECONDS, 0.0, 1.0)
	if t <= 0.0:
		return 0.0
	var back := t - 1.0
	return 1.0 + back * back * ((REVEAL_OVERSHOOT + 1.0) * back + REVEAL_OVERSHOOT)


func _room_at(point: Vector2) -> RoomMapData:
	if world_map == null or not _is_room_layer_shown():
		return null
	var biome := world_map.biomes[zoom_index]
	if biome.rooms.is_empty():
		return null
	var grid := _grid_transform(biome, _chart_area())
	for room: RoomMapData in biome.rooms:
		if not (_progress.has_visited(room.scene_path) or _frontier.has(room.scene_path)):
			continue
		var extent := room.display_size * grid.get_scale().x * room_fill_ratio
		if Rect2(grid * Vector2(room.cell) - extent * HALF, extent).has_point(point):
			return room
	return null


func _chart_area() -> Rect2:
	return Rect2(0.0, CHART_TOP_PIXELS, size.x, size.y - CHART_TOP_PIXELS - LEGEND_BAND_PIXELS)


func _update_sea() -> void:
	if sea == null:
		return
	var material := sea.material as ShaderMaterial
	if material == null:
		return
	# The water dives a little with the zoom, then follows the player's pan.
	var dive := lerpf(1.0, 1.35, zoom_progress)
	var scale_factor := _view_scale * dive
	var offset := _view_offset * dive + size * HALF * (1.0 - dive)
	material.set_shader_parameter("rect_size", sea.size)
	material.set_shader_parameter("view_scale", scale_factor)
	material.set_shader_parameter("view_offset", offset)
	var index := zoom_index if zoom_index != NO_BIOME else focused_index
	if index != NO_BIOME and world_map != null:
		material.set_shader_parameter("tint_color", world_map.biomes[index].accent)


func _time() -> float:
	return Time.get_ticks_msec() / MS_PER_SECOND


## Maps a room cell to its centre inside `rect`, keeping squares and centring the grid,
## with room to spare for exit arrows; the player's zoom and pan apply on top.
func _grid_transform(biome: BiomeMapData, rect: Rect2) -> Transform2D:
	var lowest := Vector2(biome.rooms[0].cell) - biome.rooms[0].display_size * HALF
	var highest := Vector2(biome.rooms[0].cell) + biome.rooms[0].display_size * HALF
	for room: RoomMapData in biome.rooms:
		lowest = lowest.min(Vector2(room.cell) - room.display_size * HALF)
		highest = highest.max(Vector2(room.cell) + room.display_size * HALF)
	var cells := highest - lowest + Vector2(1.6, 0.35)
	var cell_pixels := minf(rect.size.x / cells.x, rect.size.y / cells.y)
	cell_pixels = minf(cell_pixels, max_room_cell_pixels)
	var middle := (lowest + highest) * HALF
	var fitted := Transform2D(
		0.0, Vector2.ONE * cell_pixels, 0.0, rect.get_center() - middle * cell_pixels
	)
	return Transform2D(0.0, Vector2.ONE * _view_scale, 0.0, _view_offset) * fitted


## World layer placement: shrunk to fit the canvas, then zoomed towards `target`.
func _world_transform(target: int, zoom: float) -> Transform2D:
	var middle := size * HALF
	var focus := middle
	var scale_factor := _world_fit_scale()
	if target != NO_BIOME:
		focus = middle.lerp(_island_center(target), zoom)
		scale_factor *= lerpf(1.0, zoom_in_scale, zoom)
	return Transform2D(0.0, Vector2.ONE * scale_factor, 0.0, middle - focus * scale_factor)


## Never enlarges; shrinks so the farthest island still fits on small screens.
func _world_fit_scale() -> float:
	var reach := Vector2.ZERO
	for biome: BiomeMapData in world_map.biomes:
		reach = reach.max(Vector2(biome.world_cell.abs()))
	var extent := reach * island_spacing_pixels + island_size_pixels * HALF + Vector2.ONE * 6.0
	var available := size * HALF
	return minf(1.0, minf(available.x / extent.x, available.y / extent.y))


func _island_center(index: int) -> Vector2:
	return size * HALF + Vector2(world_map.biomes[index].world_cell) * island_spacing_pixels


## The island floats above its name plate and bobs gently on the swell.
func _island_body_center(index: int) -> Vector2:
	var lift := island_size_pixels.y * ISLAND_BODY_LIFT_RATIO
	var bob := 0.0 if Engine.is_editor_hint() else sin(_time() * 1.1 + index * 1.9)
	return _island_center(index) + Vector2(0.0, lift + bob * ISLAND_BOB_PIXELS)


func _island_rect(index: int) -> Rect2:
	return Rect2(_island_center(index) - island_size_pixels * HALF, island_size_pixels)


## Hit-testing only applies on the unzoomed world layer.
func _biome_at(point: Vector2) -> int:
	if world_map == null or zoom_progress > 0.0:
		return NO_BIOME
	var local := _world_transform(NO_BIOME, 0.0).affine_inverse() * point
	for index in world_map.biomes.size():
		if _island_rect(index).has_point(local):
			return index
	return NO_BIOME


func _biome_index(biome_id: StringName) -> int:
	if biome_id.is_empty():
		return NO_BIOME
	return world_map.biomes.find(world_map.find_biome(biome_id))


func _draw_box(
	rect: Rect2, fill: Color, border: Color, border_pixels: int, corner_pixels: int, alpha: float
) -> void:
	_box.bg_color = _faded(fill, alpha)
	_box.draw_center = fill.a > 0.0
	_box.border_color = _faded(border, alpha)
	_box.set_border_width_all(border_pixels)
	_box.set_corner_radius_all(corner_pixels)
	draw_style_box(_box, rect)


func _draw_centered_text(
	text: String,
	left: float,
	middle_y: float,
	width: float,
	font_type: StringName,
	font_size: int,
	color: Color
) -> void:
	var font := get_theme_font(FONT_NAME, font_type)
	var baseline := middle_y + (font.get_ascent(font_size) - font.get_descent(font_size)) * HALF
	draw_string(
		font, Vector2(left, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color
	)


func _faded(color: Color, alpha: float) -> Color:
	return Color(color, color.a * alpha)


func _pair_key(first: String, second: String) -> String:
	return first + "|" + second if first < second else second + "|" + first


## Editor preview: every room explored and every biome open, so layout problems show up.
func _use_editor_preview() -> void:
	_progress = MapProgress.new()
	_frontier.clear()
	_unlocked.clear()
	for biome: BiomeMapData in world_map.biomes:
		_unlocked[biome.biome_id] = true
		for room: RoomMapData in biome.rooms:
			_progress.enter_room(room.scene_path)
	_progress.current_room = ""


func _sync_rooms(relayout_all: bool) -> void:
	if world_map == null or world_map.resource_path.is_empty():
		push_warning("WorldMapCanvas: assign a saved WorldMapData resource before syncing.")
		return
	var report := WorldMapSync.sync(world_map, relayout_all)
	var error := ResourceSaver.save(world_map)
	if error != OK:
		push_error("WorldMapCanvas: cannot save %s (%s)." % [world_map.resource_path, error])
		return
	print("World map synced: %s" % world_map.resource_path)
	for line: String in report:
		print("  - " + line)
	world_map.emit_changed()
	queue_redraw()
