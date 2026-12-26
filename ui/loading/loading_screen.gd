class_name VoyageLoadingScreen
extends Control
## Presentation only. GameManager owns loading, pause, arrival and error recovery.

const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")
const TEXT := preload("res://ui/localization/game_text.gd")
const WORLD_MAP: WorldMapData = preload("res://world/world_map/world_map.tres")
const DESIGN_SIZE := Vector2(1280, 720)
const PARALLAX_SMOOTHING := 4.0
const RESOURCE_PROGRESS_END := 0.78
const ARRIVAL_PROGRESS := 0.86
const LANDING_PROGRESS := 0.95
const TIP_FADE_SECONDS := 0.35
const REVEAL_FADE_SECONDS := 0.25
const MAX_ANIMATION_DELTA := 0.1

@export_range(0.0, 40.0, 1.0, "suffix:px") var parallax_pixels: float = 18.0
@export_range(0.0, 2.0, 0.05, "suffix:s") var minimum_display_seconds: float = 0.7
@export_range(0.5, 4.0, 0.1) var progress_per_second: float = 1.8
@export_range(3.0, 12.0, 0.5, "suffix:s") var tip_interval_seconds: float = 6.0
@export var tips: Array[String] = [
	"Crafted weapons go to your arsenal. Equip them from the Inventory.",
	"Silas buys spare materials. Make room in your bag before setting sail.",
	"Keep a backup potion ready before your main bottle runs dry.",
	"Thunderpike thrusts can pierce a line of enemies.",
	"Rest at a safe campfire to save your voyage.",
	"The Dagger rewards close combat. Chain quick cuts into a heavy finisher.",
	"A returning dagger can hit enemies on its way out and on its way back.",
	"Stand still to aim your Dagger's throw. Choose a safe opening first.",
	"Hold attack with the Storm Bow to keep firing at enemies ahead.",
	"The Storm Bow plants your feet while shooting. Keep some distance.",
	"Release Stormstring early for a smaller volley, or charge for more arrows.",
	"Line enemies up before striking with the Thunderpike to hit several at once.",
	"Thunderpike thrusts pierce enemies, but walls still stop the strike.",
	"Meteor Staff blasts cover an area. Aim where enemies gather.",
	"The Meteor Staff keeps you still while casting. Make room before you begin.",
	"Get close with the Hellfire Blunderbuss: more pellets land the nearer the enemy stands.",
	"The Hellfire Blunderbuss holds 4 shells. Count your shots and step back while it reloads.",
	"Broadside Blast hurls enemies back and kicks you backwards. Mind the edges.",
	"Break destructible grass and seaweed for a chance to gather Fiber.",
	"Break destructible stones for a chance to gather Pebble.",
	"Chop destructible trees and fallen logs for a chance to gather Wood Log.",
	"Materials rarely drop in Castaway Cove. Venture out to gather more.",
	"Check your supplies before leaving the hub: arrows, potions, and bag space.",
	"Use Silas's quick quantity buttons to buy arrows in bulk.",
	"Silas's MAX button selects a quantity. Check the total before buying.",
	"Silas gets fresh stock as your travels continue. Visit him again later.",
	"Silas sells more than supplies. Check his selection for unfamiliar Charms.",
	"Read both sides of a forge comparison. Stronger bonuses can have a cost.",
	"Attack speed shows attacks per second. A higher number means faster attacks.",
	"Set Main and Backup potions in the Inventory before heading into danger.",
	"An empty main potion does not switch itself. Swap to your backup.",
	"Small and large potions of the same kind share a carrying limit.",
	"Dual Essence restores both health and stamina with a single bottle.",
]

var _target_progress: float = 0.0
var _displayed_progress: float = 0.0
var _elapsed_seconds: float = 0.0
var _last_tick_usec: int = 0
var _tip_index: int = 0
var _pointer := Vector2.ZERO

@onready var _background: VoyageLoadingSea = %Background
@onready var _stage: Control = %Stage
@onready var _chart: VoyageChart = %VoyageChart
@onready var _destination: Label = %Destination
@onready var _status: Label = %Status
@onready var _progress_bar: ProgressBar = %Progress
@onready var _percentage: Label = %Percentage
@onready var _tip: Label = %Tip
@onready var _progress_tip: TextureRect = %ProgressTip


func _ready() -> void:
	get_viewport().size_changed.connect(_layout)
	_layout()
	end()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var real_delta := minf(float(now - _last_tick_usec) / 1000000.0, MAX_ANIMATION_DELTA)
	_last_tick_usec = now
	_elapsed_seconds += real_delta
	var screen := get_viewport_rect().size.max(Vector2.ONE)
	var target := (get_viewport().get_mouse_position() / screen - Vector2.ONE * 0.5) * 2.0
	_pointer = _pointer.lerp(
		target.clamp(-Vector2.ONE, Vector2.ONE), 1.0 - exp(-real_delta * PARALLAX_SMOOTHING)
	)
	_background.animate(_elapsed_seconds, _pointer, parallax_pixels)
	_displayed_progress = move_toward(
		_displayed_progress, _target_progress, real_delta * progress_per_second
	)
	_progress_bar.value = _displayed_progress
	_percentage.text = "%d%%" % floori(_displayed_progress * 100.0)
	_progress_tip.position.x = (
		_progress_bar.position.x
		+ _progress_bar.size.x * _displayed_progress
		- _progress_tip.size.x * 0.5
	)
	_chart.animate(_elapsed_seconds, _displayed_progress, _pointer)
	_update_tip()


func begin(scene_path: String, show_full_screen: bool) -> void:
	_target_progress = 0.0
	_displayed_progress = 0.0
	_elapsed_seconds = 0.0
	_last_tick_usec = Time.get_ticks_usec()
	_pointer = Vector2.ZERO
	_progress_bar.value = 0.0
	_percentage.text = "0%"
	modulate.a = 0.0
	_destination.text = _destination_name(scene_path)
	_status.text = TEXT.text("GAME_TEXT_0215")
	if not tips.is_empty():
		_tip_index = (_tip_index + 1) % tips.size()
		_tip.text = TOUCH_UI.key(tips[_tip_index])
	_tip.modulate.a = 1.0
	_chart.animate(0.0, 0.0, Vector2.ZERO)
	_background.animate(0.0, Vector2.ZERO, parallax_pixels)
	_progress_tip.position.x = _progress_bar.position.x - _progress_tip.size.x * 0.5
	visible = show_full_screen
	set_process(show_full_screen)


## Brings the chart up over the black fade when a trip begun without it turns out long.
func reveal() -> void:
	if visible:
		return
	_elapsed_seconds = 0.0
	_last_tick_usec = Time.get_ticks_usec()
	modulate.a = 0.0
	show()
	set_process(true)
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_ignore_time_scale(true)
	tween.tween_property(self, "modulate:a", 1.0, REVEAL_FADE_SECONDS)


func report_resources(ratio: float) -> void:
	_target_progress = maxf(_target_progress, clampf(ratio, 0.0, 1.0) * RESOURCE_PROGRESS_END)


func prepare_arrival() -> void:
	_target_progress = maxf(_target_progress, ARRIVAL_PROGRESS)
	_status.text = TEXT.text("GAME_TEXT_0619")


## `ratio` is the share of the room's effects that is ready.
func report_preparation(ratio: float) -> void:
	_target_progress = maxf(
		_target_progress, lerpf(ARRIVAL_PROGRESS, LANDING_PROGRESS, clampf(ratio, 0.0, 1.0))
	)


func prepare_render() -> void:
	_target_progress = maxf(_target_progress, LANDING_PROGRESS)
	_status.text = TEXT.text("GAME_TEXT_0318")


func finish(success: bool) -> void:
	if not visible:
		return
	if not success:
		_status.text = TEXT.text("GAME_TEXT_0818")
		return
	_target_progress = 1.0
	_status.text = TEXT.text("GAME_TEXT_0459")
	while _displayed_progress < 1.0 or _elapsed_seconds < minimum_display_seconds:
		await get_tree().process_frame


func end() -> void:
	hide()
	set_process(false)


func _layout() -> void:
	var screen := get_viewport_rect().size
	var fit := minf(screen.x / DESIGN_SIZE.x, screen.y / DESIGN_SIZE.y)
	_stage.size = DESIGN_SIZE
	_stage.scale = Vector2.ONE * fit
	_stage.position = (screen - DESIGN_SIZE * fit) * 0.5


func _update_tip() -> void:
	if tips.is_empty():
		_tip.text = ""
		return
	var cycle := fmod(_elapsed_seconds, tip_interval_seconds)
	if cycle < TIP_FADE_SECONDS and _elapsed_seconds >= tip_interval_seconds:
		_tip.modulate.a = cycle / TIP_FADE_SECONDS
		var next_index := (
			(_tip_index + floori(_elapsed_seconds / tip_interval_seconds)) % tips.size()
		)
		_tip.text = TOUCH_UI.key(tips[next_index])
	elif cycle > tip_interval_seconds - TIP_FADE_SECONDS:
		_tip.modulate.a = (tip_interval_seconds - cycle) / TIP_FADE_SECONDS
	else:
		_tip.modulate.a = 1.0


func _destination_name(scene_path: String) -> String:
	# Exported scene references may be UIDs, including the Main Menu's New Game scene.
	if scene_path.begins_with("uid://"):
		var scene_uid := ResourceUID.text_to_id(scene_path)
		if not ResourceUID.has_id(scene_uid):
			return TEXT.text("GAME_TEXT_0863")
		scene_path = ResourceUID.get_id_path(scene_uid)
	match scene_path.get_file().get_basename():
		"wake_shore":
			return TEXT.text("Wreckwake Shore")
		"silas_tent":
			return TEXT.text("GAME_TEXT_0736")
		"castaway_grove":
			return TEXT.text("Castaway Grove")
		"main_menu":
			return TEXT.text("GAME_TEXT_0480")
	var biome := WORLD_MAP.find_biome_of_room(scene_path)
	if biome != null:
		return TEXT.text(biome.display_name)
	return TEXT.text("GAME_TEXT_0863")
