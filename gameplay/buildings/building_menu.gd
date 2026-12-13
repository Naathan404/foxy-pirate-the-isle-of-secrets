class_name BuildingMenu
extends CanvasLayer

signal repair_requested
signal close_requested
signal travel_requested(destination: BuildingDefinition)

const TEXT := preload("res://ui/localization/game_text.gd")
const UI_ICONS := preload("res://ui/shared/ui_icons.gd")
const WORLD_MAP_SCENE := preload("res://ui/world_map/world_map.tscn")
const COST_ICON_SIZE := Vector2(28, 28)
const MISSING_COLOR := Color("#f59183")

var _routes: Array[BuildingDefinition] = []
var _building: BuildingDefinition
var _travel_map: WorldMap
var _direct_travel := false

@onready var _root: Control = $Root
@onready var _title: Label = %Title
@onready var _benefit: Label = %Benefit
@onready var _image: TextureRect = %Preview
@onready var _status: Label = %Status
@onready var _costs: VBoxContainer = %Costs
@onready var _repair: Button = %Repair
@onready var _travel: Button = %Travel
@onready var _back: Button = %Back


func _ready() -> void:
	_repair.pressed.connect(repair_requested.emit)
	_back.pressed.connect(close_requested.emit)
	_travel.pressed.connect(_open_travel_map)


func _input(event: InputEvent) -> void:
	if (
		visible
		and _travel_map == null
		and event.is_action_pressed(&"ui_cancel")
		and not event.is_echo()
	):
		get_viewport().set_input_as_handled()
		close_requested.emit()


func enable_direct_travel() -> void:
	_direct_travel = true
	_root.hide()


func present(
	building: BuildingDefinition,
	artwork: Texture2D,
	session: Node,
	routes: Array[BuildingDefinition],
	checking_routes: bool = false,
) -> void:
	var restored := building.is_restored(session)
	_building = building
	_title.text = TEXT.text(building.display_name())
	_benefit.text = TEXT.text(building.benefit)
	var preview := AtlasTexture.new()
	preview.atlas = artwork
	var frame_size := Vector2(artwork.get_width() * 0.5, artwork.get_height())
	preview.region = Rect2(Vector2(frame_size.x, 0), frame_size)
	_image.texture = preview
	_status.text = (TEXT.text("GAME_TEXT_0667") if restored else TEXT.text("GAME_TEXT_0488"))
	_costs.visible = not restored
	for row in _costs.get_children():
		_costs.remove_child(row)
		row.queue_free()
	if not restored:
		var gold := building.repair_gold(session)
		if gold > 0:
			_add_cost(
				TEXT.text("GAME_TEXT_0401"),
				session.gold_wallet.get_balance(),
				gold,
				UI_ICONS.GOLD_COIN
			)
		var cost := building.repair_materials(session)
		for item: BaseItem in cost:
			_add_cost(
				TEXT.text(item.display_name),
				session.inventory.count_item(item.item_id),
				cost[item],
				item.icon
			)
	_repair.visible = not restored
	_repair.disabled = not building.can_repair(session)
	_routes = routes
	_travel.visible = restored and not building.travel_scene.is_empty()
	_travel.disabled = checking_routes
	_travel.text = TEXT.text("Open travel map")
	if checking_routes:
		_status.text = TEXT.text("Checking destinations...")
	elif routes.is_empty() and restored and not building.travel_scene.is_empty():
		_status.text = TEXT.text("No destinations available")
	if not _repair.disabled:
		_repair.grab_focus()
	elif _travel.visible and not _travel.disabled:
		_travel.grab_focus()
	else:
		_back.grab_focus()
	if _direct_travel:
		if _travel_map == null:
			_open_travel_map()
		if is_instance_valid(_travel_map):
			_travel_map.update_waystone_routes(_routes, checking_routes)


func show_travel_failure() -> void:
	_status.text = TEXT.text("GAME_TEXT_0813")
	if is_instance_valid(_travel_map):
		_travel_map.show_waystone_failure()
	var audio := get_node("/root/AudioManager")
	audio.play_menu_cue(audio.MenuCue.ERROR)


func _add_cost(label: String, held: int, required: int, icon: Texture2D) -> void:
	var row := HBoxContainer.new()
	var image := TextureRect.new()
	image.texture = icon
	image.custom_minimum_size = COST_ICON_SIZE
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var name_label := Label.new()
	name_label.text = label
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var counts := Label.new()
	counts.text = "%d / %d" % [held, required]
	if held < required:
		counts.modulate = MISSING_COLOR
	row.add_child(image)
	row.add_child(name_label)
	row.add_child(counts)
	_costs.add_child(row)


func _open_travel_map() -> void:
	if _travel_map != null or _building == null or (_travel.disabled and not _direct_travel):
		return
	_travel_map = WORLD_MAP_SCENE.instantiate() as WorldMap
	_travel_map.layer = layer + 1
	add_child(_travel_map)
	_travel_map.waystone_selected.connect(_on_map_destination_selected)
	_travel_map.waystone_closed.connect(_on_map_closed)
	_root.hide()
	_travel_map.open_for_waystones(_routes, _routes, _building)


func _on_map_destination_selected(destination: BuildingDefinition) -> void:
	if is_instance_valid(_travel_map):
		_travel_map.queue_free()
	_travel_map = null
	if not _direct_travel:
		_root.show()
	travel_requested.emit(destination)


func _on_map_closed() -> void:
	if is_instance_valid(_travel_map):
		_travel_map.queue_free()
	_travel_map = null
	if _direct_travel:
		close_requested.emit()
		return
	_root.show()
	_travel.grab_focus()
