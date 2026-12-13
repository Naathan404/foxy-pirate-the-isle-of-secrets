@tool
class_name WorldMapCanvas
extends Control
## Draws the world map as a living sea chart: biomes are islands laid out by `world_cell`,
## and a biome's rooms are islets joined by rope piers. `zoom_progress` blends from the world
## layer (0) into `zoom_index`'s rooms (1). Terrain uses authored map textures.
## In the editor everything is previewed as explored; the Inspector buttons rebuild the data
## from the room scenes so a new biome shows up after one click.

signal biome_hovered(index: int)
signal biome_pressed(index: int)
signal back_pressed
signal waystone_hovered(index: int)
signal waystone_pressed(index: int)

const TEXT := preload("res://ui/localization/game_text.gd")
const WAYSTONE_LAYER := preload("res://ui/world_map/world_map_waystone_layer.gd")
const UI_ICONS := preload("res://ui/shared/ui_icons.gd")
const QUEST_RING_RADIUS_CELLS := 0.55
const QUEST_RING_PULSES_PER_SECOND := 0.8
const QUEST_RING_POINTS := 40
const NO_BIOME := -1
const HALF := 0.5
const UNCHARTED_NAME := "???"
const UNKNOWN_GLYPH := "?"
const MS_PER_SECOND := 1000.0
const NAME_FONT_TYPE := &"NameLabel"
const DETAIL_FONT_TYPE := &"MutedLabel"
const FONT_NAME := &"font"
const CHECKPOINT_ICON_SIZE_RATIO := 0.72
const MARKET_ICON_SIZE_RATIO := 0.68
const BOSS_ICON_SIZE_RATIO := 0.78
const LANDMARK_MARKET_OFFSET_RATIO := Vector2(-0.34, -0.12)
const LANDMARK_MARKET_SCALE := 0.62
const NPC_RADIUS_RATIO := 0.15
const ICON_OUTLINE_PIXELS := 1.5
const WHEEL_ZOOM_STEP := 1.15
const BADGE_OFFSET_RATIO := Vector2(0.34, -0.34)
const BADGE_RADIUS_RATIO := 0.24
const GLOW_RADIUS_RATIO := 0.95
const ROOM_BOB_PIXELS := 1.5
const EXIT_LABEL_HALF_PIXELS := 76.0
const ISLAND_BOB_PIXELS := 3.5
const VEILED_LAND := Color(0.15, 0.17, 0.23)
const MARKET_GLOW := Color(1.0, 0.8, 0.38)
## Seconds an islet takes to surface, and the delay per grid step away from Foxy.
const REVEAL_SECONDS := 0.34
const REVEAL_STEP_SECONDS := 0.035
const REVEAL_OVERSHOOT := 1.7
## World layer: the island body sits above its name plate.
const ISLAND_BODY_RATIO := Vector2(0.45, 0.4)
const ISLAND_BODY_LIFT_RATIO := -0.14
## The whole archipelago sits a little low, clear of the frame's top edge.
const ARCHIPELAGO_DROP_PIXELS := 9.0
const SPARK_PIXELS := 16.0
## Room layer: bands kept free for the progress chip above and the legend below.
const CHART_TOP_PIXELS := 12.0
const LEGEND_BAND_PIXELS := 50.0
const PIN_RADIUS_RATIO := 0.27
const PIN_RADIUS_RANGE_PIXELS := Vector2(13.0, 26.0)
const SMALL_FONT_RATIO := 0.86
const WAYSTONE_PIN_RADIUS_PIXELS := 14.0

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
@export var island_size_pixels: Vector2 = Vector2(224, 140)
@export var island_spacing_pixels: Vector2 = Vector2(356, 168)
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

## Room scene ringed as the place a quest points at; empty for none.
var highlight_room: String = ""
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
var waystone_focus := -1:
	set(value):
		waystone_focus = value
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
var _islets: WorldMapIslets
var _waystones: Array[BuildingDefinition] = []
var _waystone_routes: Array[BuildingDefinition] = []
var _waystone_origin: StringName = &""
var _waystone_mode := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_islets = WorldMapIslets.new(self)


func _process(_delta: float) -> void:
	# The chart keeps moving while the tree is paused behind the map.
	if not Engine.is_editor_hint() and is_visible_in_tree():
		mouse_default_cursor_shape = (
			Control.CURSOR_DRAG if _is_room_layer_shown() else Control.CURSOR_POINTING_HAND
		)
		_update_sea()
		queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hovered_room = null


func _draw() -> void:
	if world_map == null or _islets == null:
		return
	_islets.begin_frame()
	var target := zoom_index
	var zoom := zoom_progress
	if Engine.is_editor_hint():
		_use_editor_preview()
		target = _biome_index(preview_biome_id)
		zoom = 1.0 if target != NO_BIOME else 0.0
	if zoom < 1.0 or target == NO_BIOME:
		WorldMapWorldLayer.draw(self, target, zoom)
	if zoom > 0.0 and target != NO_BIOME:
		_draw_room_layer(target, zoom)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if _waystone_mode:
		WAYSTONE_LAYER.draw(self, _waystones)
	WorldMapArt.gulls(self, size, _time())
	WorldMapFurniture.frame(self)
	_islets.end_frame()


func _gui_input(event: InputEvent) -> void:
	if _waystone_mode:
		_handle_waystone_input(event)
		return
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


func configure_waystones(
	waystones: Array[BuildingDefinition], routes: Array[BuildingDefinition], origin: StringName
) -> void:
	_waystones = waystones
	_waystone_routes = routes
	_waystone_origin = origin
	_waystone_mode = true
	waystone_focus = -1
	for i: int in range(_waystones.size()):
		if is_waystone_available(i):
			waystone_focus = i
			break
	if waystone_focus < 0 and not _waystones.is_empty():
		waystone_focus = 0
	queue_redraw()


func is_waystone_available(index: int) -> bool:
	if index < 0 or index >= _waystones.size() or _waystones[index].flag == _waystone_origin:
		return false
	for route: BuildingDefinition in _waystone_routes:
		if route.flag == _waystones[index].flag:
			return true
	return false


func get_waystone_position(index: int) -> Vector2:
	if index < 0 or index >= _waystones.size():
		return Vector2(-1000.0, -1000.0)
	var biome_index := _waystone_biome_index(_waystones[index])
	if biome_index == NO_BIOME:
		return Vector2(-1000.0, -1000.0)
	var center := _world_transform(zoom_index, zoom_progress) * _island_body_center(biome_index)
	if zoom_progress <= 0.0 or biome_index != zoom_index:
		return center
	var biome := world_map.biomes[biome_index]
	var room := biome.find_room(_waystones[index].travel_scene)
	if room == null:
		return center
	var home := Rect2(
		_island_body_center(biome_index) - island_size_pixels * ISLAND_BODY_RATIO,
		island_size_pixels * ISLAND_BODY_RATIO * 2.0
	)
	var start := _world_transform(biome_index, zoom_progress) * home
	var area := _chart_area()
	var rect := Rect2(
		start.position.lerp(area.position, zoom_progress),
		start.size.lerp(area.size, zoom_progress)
	)
	return center.lerp(_grid_transform(biome, rect) * Vector2(room.cell), zoom_progress)


func get_waystone_biome_index(index: int) -> int:
	if index < 0 or index >= _waystones.size():
		return NO_BIOME
	return _waystone_biome_index(_waystones[index])


func is_waystone_visible(index: int) -> bool:
	var biome_index := get_waystone_biome_index(index)
	if biome_index == NO_BIOME:
		return false
	if zoom_progress <= 0.0:
		return true
	return biome_index == zoom_index


func _waystone_biome_index(waystone: BuildingDefinition) -> int:
	var biome := world_map.find_biome_of_room(waystone.travel_scene)
	if biome != null:
		return world_map.biomes.find(biome)
	for i: int in range(world_map.biomes.size()):
		var prefix := "res://world/biomes/%s/" % world_map.biomes[i].biome_id
		if waystone.travel_scene.begins_with(prefix):
			return i
	return NO_BIOME


func _handle_waystone_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if _dragging_view:
			_view_offset += motion.relative
			_clamp_view()
			queue_redraw()
			return
		var index := _waystone_at(motion.position)
		if index >= 0 and index != waystone_focus:
			waystone_focus = index
			waystone_hovered.emit(index)
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.pressed and button.button_index == MOUSE_BUTTON_RIGHT:
			back_pressed.emit()
			accept_event()
			return
		if button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
			var index := _waystone_at(button.position)
			if index >= 0:
				waystone_focus = index
				if zoom_progress <= 0.0:
					biome_pressed.emit(get_waystone_biome_index(index))
				else:
					waystone_pressed.emit(index)
				accept_event()
				return
			if zoom_progress <= 0.0:
				var biome_index := _biome_at(button.position)
				if biome_index != NO_BIOME:
					biome_pressed.emit(biome_index)
					accept_event()
					return
		if _is_room_layer_shown() and _handle_view_button(button):
			accept_event()


func _waystone_at(point: Vector2) -> int:
	for i: int in range(_waystones.size()):
		if is_waystone_visible(i) and (
			point.distance_to(get_waystone_position(i)) <= WAYSTONE_PIN_RADIUS_PIXELS + 5.0
		):
			return i
	return -1


## Snapshot of the session shown by the map; it does not change while the map is open.
func show_progress(progress: MapProgress, unlocked_biomes: Dictionary[StringName, bool]) -> void:
	_progress = progress
	_unlocked = unlocked_biomes
	_frontier = world_map.get_frontier_rooms(progress)
	queue_redraw()


func get_status(index: int) -> BiomeMapData.Status:
	var biome := world_map.biomes[index]
	if _waystone_mode:
		for waystone: BuildingDefinition in _waystones:
			if (
				_waystone_biome_index(waystone) == index
				and _progress.has_visited(waystone.travel_scene)
			):
				return BiomeMapData.Status.EXPLORED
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
	WorldMapFurniture.legend(self, biome.accent, zoom)
	if _is_room_layer_shown() and _hovered_room != null and not _dragging_view:
		WorldMapFurniture.tooltip(self, biome, _hovered_room, zoom)


func _draw_rooms(biome: BiomeMapData, grid: Transform2D, alpha: float) -> void:
	var cell_pixels := grid.get_scale().x
	var time := _time()
	_islets.add_routes(func(item: CanvasItem) -> void: _draw_links(item, biome, grid, alpha))
	# Islands are painted once at their settled size, then scaled into place.
	var settled := _grid_transform(biome, _chart_area()).get_scale().x / _view_scale
	var current: RoomMapData
	var current_rect := Rect2()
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
		var extent := room.display_size * cell_pixels * _room_fill(biome, visited) * surfaced
		if room == _hovered_room:
			extent *= biome.room_hover_scale
		var rect := Rect2(center - extent * HALF, extent)
		if visited:
			_draw_visited_room(biome, room, rect, settled, alpha)
		else:
			_draw_veiled_room(room, rect, settled, alpha, phase)
		if room.scene_path == _progress.current_room:
			current = room
			current_rect = rect
	WorldMapQuests.draw(self, biome, _progress, grid, alpha, time)
	_draw_quest_ring(biome, grid, alpha)
	if current != null:
		_draw_current(
			current_rect,
			cell_pixels,
			alpha,
			current.marker,
			_room_fill(biome, true) / room_fill_ratio
		)


## Pulsing rings around the room a quest points at, drawn even over uncharted water.
func _draw_quest_ring(biome: BiomeMapData, grid: Transform2D, alpha: float) -> void:
	var room := biome.find_room(highlight_room)
	if room == null:
		return
	var center := grid * Vector2(room.cell)
	var radius := grid.get_scale().x * QUEST_RING_RADIUS_CELLS
	var pulse := fmod(_time() * QUEST_RING_PULSES_PER_SECOND, 1.0)
	draw_arc(center, radius, 0.0, TAU, QUEST_RING_POINTS, _faded(highlight_color, alpha), 3.0, true)
	var wave := _faded(Color(highlight_color, 1.0 - pulse), alpha)
	draw_arc(center, radius * (1.0 + pulse), 0.0, TAU, QUEST_RING_POINTS, wave, 2.0, true)


func _draw_visited_room(
	biome: BiomeMapData, room: RoomMapData, rect: Rect2, settled: float, alpha: float
) -> void:
	var center := rect.get_center()
	var half := rect.size * HALF
	# Enlarge terrain without also inflating every symbol and washing it in gold.
	var room_size := minf(rect.size.x, rect.size.y) * room_fill_ratio / _room_fill(biome, true)
	var time := _time()
	var marked := room.marker != RoomMapData.Marker.NONE
	if is_rest_room(room) or marked:
		var warmth := (
			MARKET_GLOW if room.marker == RoomMapData.Marker.BLACK_MARKET else safe_room_color
		)
		var flicker := 0.34 + sin(time * 5.0 + center.x) * 0.05 + sin(time * 11.0) * 0.025
		WorldMapArt.glow(
			self, center, room_size * GLOW_RADIUS_RATIO, _faded(Color(warmth, flicker), alpha)
		)
	var texture := biome.get_room_texture(room)
	var paint := func(item: CanvasItem, ref: Vector2) -> void:
		if not biome.room_textures.is_empty():
			WorldMapArt.room_illustration(item, texture, Vector2.ZERO, ref)
		else:
			WorldMapArt.illustration(item, texture, Vector2.ZERO, ref, Color.WHITE)
	var base := room.display_size * settled * _room_fill(biome, true) * HALF
	var signature := "%s%s" % [texture, base.round()]
	_show_islet(room.scene_path, signature, Transform2D.IDENTITY, center, half, base, alpha, paint)
	if room == _hovered_room:
		WorldMapArt.glow(self, center, room_size, _faded(Color(highlight_color, 0.2), alpha))
	_draw_exits(biome, room, center, rect.size, alpha)
	WorldMapArt.room_fog(self, room, center, half, alpha, time)
	var icon_size := minf(room_size, max_room_cell_pixels * room_fill_ratio * _view_scale)
	if room.map_texture != null and room.marker == RoomMapData.Marker.BLACK_MARKET:
		# Keep the tent readable; its market symbol sits beside the roof instead of over it.
		_draw_marker(
			room.marker,
			center + LANDMARK_MARKET_OFFSET_RATIO * rect.size,
			icon_size * LANDMARK_MARKET_SCALE,
			alpha
		)
	else:
		_draw_marker(room.marker, center, icon_size, alpha)
	if is_rest_room(room) and room.marker != RoomMapData.Marker.CHECKPOINT:
		var bob := Vector2(0.0, sin(time * 3.0 + center.x) * ROOM_BOB_PIXELS)
		_draw_flame_badge(
			center + BADGE_OFFSET_RATIO * rect.size + bob, icon_size * BADGE_RADIUS_RATIO, alpha
		)


## Actual rest points, including campfires earned through progression; safety alone is not a fire.
func is_rest_room(room: RoomMapData) -> bool:
	if not room.has_campfire:
		return false
	if room.safe_room:
		return true
	var session := get_node_or_null("/root/GameManager")
	return (
		not room.safe_after_flag.is_empty()
		and session != null
		and bool(session.story_flags.get(room.safe_after_flag, false))
	)


## A room the player knows is there but has not entered: a shadow wrapped in rolling mist.
func _draw_veiled_room(
	room: RoomMapData, rect: Rect2, settled: float, alpha: float, phase: float
) -> void:
	var center := rect.get_center()
	var half := rect.size * HALF
	var paint := func(item: CanvasItem, ref: Vector2) -> void:
		var unit := WorldMapArt.blob(
			room.scene_path, WorldMapArt.ROOM_SQUARENESS, WorldMapArt.ROOM_JITTER
		)
		var shape := WorldMapArt.place(unit, Vector2.ZERO, ref)
		WorldMapArt.fill(item, shape, Color(VEILED_LAND, 0.92))
		WorldMapArt.outline(item, shape, Color(muted_color, 0.4), 1.5)
	var base := room.display_size * settled * room_fill_ratio * HALF
	var key := room.scene_path + "veil"
	_show_islet(key, str(base.round()), Transform2D.IDENTITY, center, half, base, alpha, paint)
	if room == _hovered_room:
		var edge := WorldMapArt.blob(
			room.scene_path, WorldMapArt.ROOM_SQUARENESS, WorldMapArt.ROOM_JITTER
		)
		WorldMapArt.outline(
			self, WorldMapArt.place(edge, center, half), _faded(highlight_color, alpha), 2.0
		)
	WorldMapArt.mist(self, center, half, alpha, _time(), phase)
	_draw_glyph(center, minf(half.x, half.y), alpha * (0.65 + sin(_time() * 2.0 + phase) * 0.25))


## Places a retained island: `paint(item, base)` draws it once around the origin with half
## size `base`; afterwards it is only transformed.
func _show_islet(
	key: String,
	signature: String,
	space: Transform2D,
	center: Vector2,
	half: Vector2,
	base: Vector2,
	alpha: float,
	paint: Callable
) -> void:
	if base.x < 1.0 or base.y < 1.0:
		return
	var placed := space * Transform2D(0.0, half / base, 0.0, center)
	_islets.show_islet(
		key, signature, placed, alpha, func(item: CanvasItem) -> void: paint.call(item, base)
	)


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


## Reuse the Inventory flame for rest points, with an ink edge instead of a geometric badge.
func _draw_flame_badge(center: Vector2, radius: float, alpha: float) -> void:
	_draw_map_icon(UI_ICONS.MAP_CHECKPOINT, center, radius * 2.0, alpha)


## Piers join rooms Foxy has walked between; a creeping dashed line leads into the unknown.
func _draw_links(item: CanvasItem, biome: BiomeMapData, grid: Transform2D, alpha: float) -> void:
	var half_cell := grid.get_scale().x * HALF
	var pier_width := pier_width_pixels * biome.room_pier_width_scale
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
				WorldMapArt.pier(item, route, pier_width, strength, half_cell * 0.5)
			else:
				WorldMapArt.dashed_route(
					item,
					route,
					_faded(Color(highlight_color, 0.65), strength),
					pier_width * HALF,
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
		if not TEXT.text(destination.display_name).is_empty():
			var under := base + Vector2(0.0, exit_arrow_pixels * 1.7)
			if forward.y != 0.0:
				under = tip + forward * exit_arrow_pixels
			# Keep the name inside the chart even for a door on its very edge.
			under.x = clampf(under.x, EXIT_LABEL_HALF_PIXELS, size.x - EXIT_LABEL_HALF_PIXELS)
			_draw_centered_text(
				TEXT.text(destination.display_name),
				under.x - EXIT_LABEL_HALF_PIXELS,
				under.y,
				EXIT_LABEL_HALF_PIXELS * 2.0,
				DETAIL_FONT_TYPE,
				roundi(detail_font_size * SMALL_FONT_RATIO),
				_faded(destination.accent.lightened(0.25), alpha)
			)


func _draw_marker(
	marker: RoomMapData.Marker, center: Vector2, room_size: float, alpha: float
) -> void:
	match marker:
		RoomMapData.Marker.CHECKPOINT:
			_draw_map_icon(
				UI_ICONS.MAP_CHECKPOINT, center, room_size * CHECKPOINT_ICON_SIZE_RATIO, alpha
			)
		RoomMapData.Marker.NPC:
			draw_circle(center, room_size * NPC_RADIUS_RATIO + 2.0, _faded(ink_color, alpha))
			draw_circle(center, room_size * NPC_RADIUS_RATIO, _faded(highlight_color, alpha))
		RoomMapData.Marker.BLACK_MARKET:
			_draw_market_icon(center, room_size * MARKET_ICON_SIZE_RATIO, alpha)
		RoomMapData.Marker.BOSS:
			_draw_map_icon(UI_ICONS.BOSS, center, room_size * BOSS_ICON_SIZE_RATIO, alpha)


func _draw_market_icon(center: Vector2, size_pixels: float, alpha: float) -> void:
	_draw_map_icon(UI_ICONS.MAP_MARKET, center, size_pixels, alpha)


func _draw_map_icon(texture: Texture2D, center: Vector2, size_pixels: float, alpha: float) -> void:
	var extent := texture.get_size() * (size_pixels / texture.get_size().y)
	var rect := Rect2(center - extent * HALF, extent)
	for offset: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var outline := Rect2(rect.position + offset * ICON_OUTLINE_PIXELS, rect.size)
		draw_texture_rect(texture, outline, false, _faded(ink_color, alpha))
	draw_texture_rect(texture, rect, false, Color(1, 1, 1, alpha))


## Sonar rings under the room Foxy is in, and Foxy's portrait pinned above it.
func _draw_current(
	rect: Rect2, cell_pixels: float, alpha: float, marker: RoomMapData.Marker, art_scale: float
) -> void:
	var center := rect.get_center()
	var reach := minf(rect.size.x, rect.size.y) * 0.72 / art_scale
	WorldMapArt.ping(self, center, reach, _faded(highlight_color, alpha), _time())
	var radius := clampf(
		cell_pixels * PIN_RADIUS_RATIO, PIN_RADIUS_RANGE_PIXELS.x, PIN_RADIUS_RANGE_PIXELS.y
	)
	var marked := marker != RoomMapData.Marker.NONE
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


func _draw_spark(center: Vector2, size_pixels: float, alpha: float) -> void:
	var extent := UI_ICONS.SPARK.get_size() * (size_pixels / UI_ICONS.SPARK.get_size().y)
	draw_texture_rect(
		UI_ICONS.SPARK, Rect2(center - extent * HALF, extent), false, Color(1.0, 0.86, 0.62, alpha)
	)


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


func _room_fill(biome: BiomeMapData, visited: bool) -> float:
	return (
		room_fill_ratio * biome.room_art_scale
		if visited and not biome.room_textures.is_empty()
		else room_fill_ratio
	)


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
		var extent := (
			room.display_size
			* grid.get_scale().x
			* _room_fill(biome, _progress.has_visited(room.scene_path))
		)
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
	var cell := Vector2(world_map.biomes[index].world_cell)
	return size * HALF + cell * island_spacing_pixels + Vector2(0.0, ARCHIPELAGO_DROP_PIXELS)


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
	print(TEXT.text("GAME_TEXT_0930") % world_map.resource_path)
	for line: String in report:
		print("  - " + line)
	world_map.emit_changed()
	queue_redraw()
