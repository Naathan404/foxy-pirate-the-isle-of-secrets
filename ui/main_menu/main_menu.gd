class_name MainMenu
extends Control
## Entry scene: Continue and New Game lead to the save-file step, where the chosen slot is
## loaded or becomes the slot of a fresh run through GameManager. Quit closes the game.
## The first visit of a run starts on the landing page, with the logo centered and no buttons.
## Title feedback and particles stay separate from the layered sea backdrop and gameplay.

const SWEEP_PARAM := &"sweep"
const MENU_TRANSLATIONS := preload("res://ui/localization/menu_translations.gd")
const DIFFICULTY_PANEL := preload("res://ui/main_menu/difficulty_panel.gd")
const HALF_RATIO := 0.5
const EMBER_BAND_HEIGHT_PIXELS := 14.0
const NO_SLOT := -1
## A finished Coral Valley run for playing on from there. `tools/` is left out of exported games,
## so only people running the project see it.
const PREPARED_SAVE_PATH := "res://tools/saves/coral_valley_complete.json"
## Every run needs Foxy, and Foxy brings most weapons, charms and HUD with it.
const PLAYER_SCENE_PATH := "res://gameplay/player/foxy.tscn"
## The logo and the tagline float on their own slow rhythms once they have landed.
const LOGO_BOB_PIXELS := 3.0
const LOGO_BOB_SECONDS := 3.4
const TAGLINE_BOB_PIXELS := 2.0
const TAGLINE_BOB_SECONDS := 4.1
## The wordmark shrinks and rises to leave room for the three slots.
const SLOT_STEP_TITLE_SCALE := 0.68
const SLOT_STEP_TITLE_LIFT_PIXELS := 62.0
const TITLE_MOVE_SECONDS := 0.45
const LANDING_SCENE := preload("res://ui/main_menu/landing_page.tscn")
const LANDING_TITLE_SCALE := 1.2
## Height of the centered logo on the landing page, as a share of the screen.
const LANDING_TITLE_CENTER_RATIO := 0.4
const LANDING_TITLE_MOVE_SECONDS := 0.7
const LANDING_BUTTONS_DELAY_SECONDS := 0.35
## Dims the painted sea so the centered logo reads over the pale sails.
const LANDING_SEA_TINT := Color(0.5, 0.45, 0.52)

## First gameplay scene of a new run. Continue starts at the saved campfire instead.
@export_file("*.tscn") var gameplay_scene: String = "res://world/biomes/tutorial/wake_shore.tscn"
@export_group("Intro")
@export_range(0.05, 1.0, 0.05, "suffix:s") var title_fade_seconds: float = 0.5
@export_range(1.0, 1.6, 0.01) var title_slam_scale: float = 1.08
@export_range(0.1, 1.5, 0.05, "suffix:s") var title_slam_seconds: float = 0.9
## The logo drops in from this far above its place and bounces to rest.
@export_range(0.0, 300.0, 5.0, "suffix:px") var logo_drop_pixels: float = 90.0
@export_range(0.0, 2.0, 0.05, "suffix:s") var tagline_delay_seconds: float = 0.7
@export_range(0.1, 2.0, 0.05, "suffix:s") var tagline_reveal_seconds: float = 0.75
## The tagline opens out sideways from this share of its width.
@export_range(0.1, 1.0, 0.05) var tagline_start_width_ratio: float = 0.45
@export_range(0.0, 60.0, 1.0, "suffix:px") var tagline_rise_pixels: float = 14.0
@export_range(0.0, 1.0, 0.05, "suffix:s") var buttons_delay_seconds: float = 0.45
@export_range(1.0, 1.3, 0.01) var button_lift: float = 1.06
@export_group("Ambient")
@export_range(1.0, 20.0, 0.5, "suffix:s") var glint_interval_seconds: float = 5.0
@export_range(0.3, 3.0, 0.1, "suffix:s") var glint_seconds: float = 1.4
@export_group("Play Flash")
@export_range(0.0, 1.0, 0.05) var flash_alpha: float = 0.5
@export_range(0.05, 1.0, 0.05, "suffix:s") var flash_seconds: float = 0.3

var _intro_tween: Tween
var _title_tween: Tween
var _flash_tween: Tween
var _starting: bool = false
var _has_valid_save: bool = false
## Room of the most recent save, where Continue most likely goes.
var _newest_save_scene := ""
## Null when this copy of the game does not come with one.
var _prepared_save: SaveGameFile
## Slot the running Continue request is loading.
var _loading_slot: int = NO_SLOT
var _new_game_slot: int = NO_SLOT
var _difficulty: DifficultyPanel
var _ready_for_feedback: bool = false
var _glint_clock: float = 0.0
var _float_clock_seconds: float = 0.0
var _floating: bool = false
var _logo_rest_y: float
var _tagline_rest_y: float
var _landing: MainMenuLanding

@onready var _audio := get_node("/root/AudioManager")
@onready var _background: Control = %Background
@onready var _center: Control = $Center
@onready var _title_block: Control = %TitleBlock
@onready var _title: TextureRect = %Title
@onready var _tagline: TextureRect = %Subtitle
@onready var _embers: CPUParticles2D = %Embers
@onready var _dust: CPUParticles2D = %Dust
@onready var _flash: ColorRect = %Flash
@onready var _continue_button: Button = %ContinueButton
@onready var _new_game_button: Button = %NewGameButton
@onready var _settings_button: Button = %SettingsButton
@onready var _quit_button: Button = %QuitButton
@onready var _settings: SettingsMenu = %SettingsMenu
@onready var _save_status: Label = %SaveStatus
@onready var _save_slots: SaveSlotPanel = %SaveSlots


func _ready() -> void:
	MENU_TRANSLATIONS.apply_theme(self)
	# A fresh session starts at the menu; saved files are never touched.
	var manager := get_node("/root/GameManager")
	manager.reset_session()
	manager.saved_game_loaded.connect(_on_saved_game_loaded)
	_continue_button.pressed.connect(_on_continue_pressed)
	_new_game_button.pressed.connect(_on_new_game_pressed)
	_settings_button.pressed.connect(_open_settings)
	_settings.closed.connect(_close_settings)
	_quit_button.pressed.connect(_on_quit_pressed)
	if FileAccess.file_exists(PREPARED_SAVE_PATH):
		_prepared_save = SaveGameFile.new(PREPARED_SAVE_PATH)
	_save_slots.slot_chosen.connect(_on_slot_chosen)
	_save_slots.prepared_chosen.connect(_on_prepared_chosen)
	_save_slots.erase_confirmed.connect(_on_erase_confirmed)
	_save_slots.back_requested.connect(_close_save_slots)
	_difficulty = DIFFICULTY_PANEL.new()
	_difficulty.name = "DifficultyPanel"
	add_child(_difficulty)
	_difficulty.confirmed.connect(_on_difficulty_confirmed)
	_difficulty.back_requested.connect(_back_from_difficulty)
	_title_block.offset_transform_enabled = true
	_title_block.offset_transform_pivot_ratio = Vector2(HALF_RATIO, 0.0)
	for button: Button in _get_buttons():
		InventoryHoverFeedback.attach(button, null, button_lift)
		button.mouse_entered.connect(_on_button_highlighted.bind(button))
		button.focus_entered.connect(_on_button_highlighted.bind(button))
	get_viewport().size_changed.connect(_layout_particles)
	_layout_particles()
	_background.resized.connect(_update_pivots)
	_update_pivots()
	_logo_rest_y = _title.position.y
	_tagline_rest_y = _tagline.position.y
	_refresh_save_summary()
	var likely: Array[String] = [PLAYER_SCENE_PATH, gameplay_scene]
	if not _newest_save_scene.is_empty():
		likely.append(_newest_save_scene)
	manager.preload_scenes(likely)
	_play_intro()
	if MainMenuLanding.is_pending():
		_show_landing()
	else:
		_focus_default_button()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		MENU_TRANSLATIONS.apply_theme(self)
		_refresh_save_summary()


func _process(delta: float) -> void:
	_update_glint(delta)
	_float_title(delta)


func _exit_tree() -> void:
	for tween: Tween in [_intro_tween, _title_tween, _flash_tween]:
		if tween != null and tween.is_valid():
			tween.kill()


func _play_intro() -> void:
	_title_block.modulate.a = 1.0
	_title.modulate.a = 0.0
	_title.scale = Vector2.ONE * title_slam_scale
	_title.position.y = _logo_rest_y - logo_drop_pixels
	_tagline.modulate.a = 0.0
	_tagline.scale = Vector2(tagline_start_width_ratio, 1.0)
	_tagline.position.y = _tagline_rest_y + tagline_rise_pixels
	_set_glint(1.0)
	_intro_tween = create_tween().set_parallel()
	_intro_tween.set_ignore_time_scale(true)
	_intro_tween.tween_property(_title, "modulate:a", 1.0, title_fade_seconds)
	var drop := _intro_tween.tween_property(_title, "position:y", _logo_rest_y, title_slam_seconds)
	drop.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var slam := _intro_tween.tween_property(_title, "scale", Vector2.ONE, title_slam_seconds)
	slam.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_intro_tween.tween_callback(_on_title_landed).set_delay(title_slam_seconds)
	_play_tagline_reveal()
	_intro_tween.tween_callback(_pop_in_buttons).set_delay(buttons_delay_seconds)


## The tagline arrives after the logo has landed, opening out sideways while it rises.
func _play_tagline_reveal() -> void:
	var fade := _intro_tween.tween_property(
		_tagline, "modulate:a", 1.0, tagline_reveal_seconds * 0.6
	)
	fade.set_delay(tagline_delay_seconds)
	var widen := _intro_tween.tween_property(_tagline, "scale", Vector2.ONE, tagline_reveal_seconds)
	widen.set_delay(tagline_delay_seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var rise := _intro_tween.tween_property(
		_tagline, "position:y", _tagline_rest_y, tagline_reveal_seconds
	)
	rise.set_delay(tagline_delay_seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_intro_tween.tween_callback(_on_tagline_landed).set_delay(
		tagline_delay_seconds + tagline_reveal_seconds
	)


func _on_tagline_landed() -> void:
	_floating = true
	InventoryMenuFx.burst(_tagline)


## Once both parts have landed they drift apart a little, so the title never sits dead still.
func _float_title(delta: float) -> void:
	if not _floating:
		return
	_float_clock_seconds += delta
	_title.position.y = (
		_logo_rest_y + sin(TAU * _float_clock_seconds / LOGO_BOB_SECONDS) * (LOGO_BOB_PIXELS)
	)
	_tagline.position.y = (
		_tagline_rest_y
		+ sin(TAU * _float_clock_seconds / TAGLINE_BOB_SECONDS + PI) * TAGLINE_BOB_PIXELS
	)


## The landing page covers the menu: buttons wait offstage while the logo takes the middle.
func _show_landing() -> void:
	_landing = LANDING_SCENE.instantiate() as MainMenuLanding
	_landing.continue_requested.connect(_on_landing_continue_requested)
	add_child(_landing)
	# Below the build badge and effect layers, above the menu itself.
	move_child(_landing, _save_slots.get_index() + 1)
	_background.modulate = LANDING_SEA_TINT
	_set_main_buttons_focusable(false)
	for control: Control in _get_main_controls():
		control.modulate.a = 0.0
		control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center.sort_children.connect(_place_landing_title)
	get_viewport().size_changed.connect(_place_landing_title)
	_place_landing_title.call_deferred()


func _place_landing_title() -> void:
	if _landing == null:
		return
	var screen := get_viewport_rect().size
	var origin := _center.position + _title_block.position
	var scaled_size := _title_block.size * LANDING_TITLE_SCALE
	# The offset transform scales around the top center of the logo.
	var target := Vector2(
		screen.x * HALF_RATIO - _title_block.size.x * HALF_RATIO,
		screen.y * LANDING_TITLE_CENTER_RATIO - scaled_size.y * HALF_RATIO
	)
	_title_block.offset_transform_scale = Vector2.ONE * LANDING_TITLE_SCALE
	_title_block.offset_transform_position = target - origin


func _on_landing_continue_requested() -> void:
	_landing = null
	_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
	_play_flash()
	_move_title(1.0, Vector2.ZERO, LANDING_TITLE_MOVE_SECONDS)
	# The sea lights up again while the logo glides back to its column.
	_title_tween.tween_property(_background, "modulate", Color.WHITE, LANDING_TITLE_MOVE_SECONDS)
	_set_main_buttons_focusable(true)
	var settle_seconds := MenuSlide.enter(_get_main_controls(), LANDING_BUTTONS_DELAY_SECONDS)
	# Focus waits for the buttons to arrive, so its sparkle lands on them.
	var focus_tween := create_tween().set_ignore_time_scale(true)
	focus_tween.tween_callback(_focus_after_landing).set_delay(settle_seconds)


func _focus_after_landing() -> void:
	if not _starting and not _save_slots.is_open() and get_viewport().gui_get_focus_owner() == null:
		_focus_default_button()


func _pop_in_buttons() -> void:
	if _landing == null and not _save_slots.is_open():
		InventoryMenuFx.stagger_in(_get_buttons())


func _on_title_landed() -> void:
	_ready_for_feedback = true
	_glint_clock = 0.0
	InventoryMenuFx.burst(_title)


func _update_glint(delta: float) -> void:
	if not _ready_for_feedback:
		return
	_glint_clock += delta
	_set_glint(clampf(_glint_clock / glint_seconds, 0.0, 1.0))
	if _glint_clock >= glint_interval_seconds:
		_glint_clock = 0.0


func _set_glint(progress: float) -> void:
	(_title.material as ShaderMaterial).set_shader_parameter(SWEEP_PARAM, progress)


func _update_pivots() -> void:
	_title_block.pivot_offset = _title_block.size * HALF_RATIO


## Embers rise from the bottom edge; dust drifts over the whole screen.
func _layout_particles() -> void:
	var screen := get_viewport_rect().size
	_embers.position = Vector2(screen.x * HALF_RATIO, screen.y + EMBER_BAND_HEIGHT_PIXELS)
	_embers.emission_rect_extents = Vector2(screen.x * HALF_RATIO, EMBER_BAND_HEIGHT_PIXELS)
	_dust.position = screen * HALF_RATIO
	_dust.emission_rect_extents = screen * HALF_RATIO


func _on_button_highlighted(button: Button) -> void:
	if _ready_for_feedback and not _starting and not button.disabled:
		_audio.play_menu_cue(_audio.MenuCue.FOCUS)
		InventoryMenuFx.burst(button)


func _on_continue_pressed() -> void:
	if _starting or _settings.visible or _save_slots.is_open() or _continue_button.disabled:
		return
	_open_save_slots(SaveSlotPanel.Mode.CONTINUE)


func _on_new_game_pressed() -> void:
	if _starting or _settings.visible or _save_slots.is_open():
		return
	_open_save_slots(SaveSlotPanel.Mode.NEW_GAME)


func _open_settings() -> void:
	if _starting or _landing != null or _save_slots.is_open() or _settings.visible:
		return
	_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
	_set_main_buttons_focusable(false)
	_settings.open()


func _close_settings() -> void:
	_set_main_buttons_focusable(true)
	_settings_button.grab_focus()


## The main buttons leave to the left, then the save files arrive the same way.
func _open_save_slots(mode: SaveSlotPanel.Mode) -> void:
	_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
	_set_main_buttons_focusable(false)
	var leave_seconds := MenuSlide.leave(_get_main_controls())
	_move_title(SLOT_STEP_TITLE_SCALE, Vector2(0.0, -SLOT_STEP_TITLE_LIFT_PIXELS))
	_loading_slot = NO_SLOT
	_save_slots.open(mode, _read_saves(), leave_seconds, _prepared_save != null)


func _close_save_slots() -> void:
	if _starting or not _save_slots.is_open():
		return
	_audio.play_menu_cue(_audio.MenuCue.BACK)
	var leave_seconds := _save_slots.close()
	_refresh_save_summary()
	_move_title(1.0, Vector2.ZERO)
	_set_main_buttons_focusable(true)
	MenuSlide.enter(_get_main_controls(), leave_seconds)
	_focus_default_button()


func _move_title(
	title_scale: float, offset_pixels: Vector2, seconds: float = TITLE_MOVE_SECONDS
) -> void:
	if _title_tween != null and _title_tween.is_valid():
		_title_tween.kill()
		_background.modulate = Color.WHITE
	_title_tween = create_tween().set_parallel().set_ignore_time_scale(true)
	_title_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_title_tween.tween_property(
		_title_block, "offset_transform_scale", Vector2.ONE * title_scale, seconds
	)
	_title_tween.tween_property(_title_block, "offset_transform_position", offset_pixels, seconds)


func _on_slot_chosen(index: int) -> void:
	var manager := get_node("/root/GameManager")
	if _starting or _difficulty.visible:
		return
	_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
	var continuing := _save_slots.get_mode() == SaveSlotPanel.Mode.CONTINUE
	if not continuing:
		_new_game_slot = index
		_save_slots.set_locked(true)
		_save_slots.hide()
		_difficulty.open()
		return
	if not manager.select_save_slot(index):
		return
	_begin_start(_save_slots.get_card(index).select_button)
	if continuing:
		_loading_slot = index
		var error: Error = manager.load_saved_game()
		if error != OK:
			_show_load_failure(error)


func _on_prepared_chosen(index: int) -> void:
	var manager := get_node("/root/GameManager")
	if _starting or not manager.select_save_slot(index):
		return
	_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
	_begin_start(_save_slots.get_card(index).select_button)
	_loading_slot = NO_SLOT
	var error: Error = manager.load_saved_game(_prepared_save)
	if error != OK:
		_show_load_failure(error)


func _on_difficulty_confirmed(id: StringName) -> void:
	var manager := get_node("/root/GameManager")
	if _starting or not _difficulty.visible or not manager.select_save_slot(_new_game_slot):
		return
	_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
	_difficulty.set_locked(true)
	_begin_start(_difficulty.start_button)
	if not manager.start_new_game(gameplay_scene, id):
		_audio.play_menu_cue(_audio.MenuCue.ERROR)
		_end_start()
		_difficulty.set_locked(false)


func _back_from_difficulty() -> void:
	if _starting:
		return
	_audio.play_menu_cue(_audio.MenuCue.BACK)
	_difficulty.hide()
	_save_slots.show()
	_save_slots.set_locked(false)
	_save_slots.get_card(_new_game_slot).select_button.grab_focus()
	_new_game_slot = NO_SLOT


func _on_erase_confirmed(index: int) -> void:
	if _starting:
		return
	var error: Error = get_node("/root/GameManager").save_slots[index].delete()
	_save_slots.refresh(_read_saves())
	_refresh_save_summary()
	if error != OK:
		_audio.play_menu_cue(_audio.MenuCue.ERROR)
		_save_slots.show_failure(index, tr("MENU_ERASE_ERROR") % error_string(error))


## A rejected Continue leaves this menu in place; say why instead of failing silently.
func _on_saved_game_loaded(error: Error) -> void:
	if error != OK and is_inside_tree():
		_show_load_failure(error)


func _show_load_failure(error: Error) -> void:
	_audio.play_menu_cue(_audio.MenuCue.ERROR)
	_end_start()
	var reason := tr("MENU_LOAD_ERROR") % error_string(error)
	_save_status.text = reason
	# The slot may still parse, but this run cannot reach it; the panel keeps it locked.
	_save_slots.show_failure(_loading_slot, reason)


func _read_saves() -> Array[SaveGameFile.ReadResult]:
	var saves: Array[SaveGameFile.ReadResult] = []
	for slot: SaveGameFile in get_node("/root/GameManager").save_slots:
		saves.append(slot.read())
	return saves


## Continue is offered when any slot loads; the line below names the newest save.
func _refresh_save_summary() -> void:
	var newest: SaveGameFile.ReadResult = null
	var damaged: SaveGameFile.ReadResult = null
	var saves := _read_saves()
	for saved: SaveGameFile.ReadResult in saves:
		if saved.error != OK:
			if damaged == null and not saved.is_empty():
				damaged = saved
		elif newest == null or saved.saved_at_unix() > newest.saved_at_unix():
			newest = saved
	_has_valid_save = newest != null
	_newest_save_scene = GameSaveSnapshot.get_scene_path(newest.payload) if newest != null else ""
	_continue_button.disabled = not _has_valid_save and _prepared_save == null
	var shown := newest if newest != null else damaged
	_save_status.text = MENU_TRANSLATIONS.describe_save(shown if shown != null else saves[0])


func _begin_start(button: Button) -> void:
	_starting = true
	_save_slots.set_locked(true)
	InventoryMenuFx.burst(button)
	_play_flash()


func _end_start() -> void:
	_starting = false
	_save_slots.set_locked(false)


func _focus_default_button() -> void:
	if _has_valid_save:
		_continue_button.grab_focus()
	else:
		_new_game_button.grab_focus()


func _get_buttons() -> Array[Button]:
	return [_continue_button, _new_game_button, _settings_button, _quit_button]


func _get_main_controls() -> Array[Control]:
	return [_continue_button, _new_game_button, _settings_button, _quit_button, _save_status]


## Hidden buttons stay in the layout, so they must also drop out of keyboard navigation.
func _set_main_buttons_focusable(focusable: bool) -> void:
	for button: Button in _get_buttons():
		if not focusable and button.has_focus():
			button.release_focus()
		button.focus_mode = Control.FOCUS_ALL if focusable else Control.FOCUS_NONE


func _play_flash() -> void:
	_flash.modulate.a = flash_alpha
	_flash_tween = create_tween()
	_flash_tween.set_ignore_time_scale(true)
	_flash_tween.tween_property(_flash, "modulate:a", 0.0, flash_seconds)


func _on_quit_pressed() -> void:
	if _starting or _settings.visible or _save_slots.is_open():
		return
	_starting = true
	get_tree().quit()
