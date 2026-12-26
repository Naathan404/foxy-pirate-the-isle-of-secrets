class_name PauseMenu
extends CanvasLayer
## In-game pause menu. Escape opens a page that slides in from the left while ink spreads from the
## left edge. GameManager owns the tree pause (State.PAUSE_MENU); this node only asks for it.

enum Phase { CLOSED, OPENING, OPEN, SETTINGS, CONFIRMING, CLOSING, LEAVING, REWARD }

const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")
const CANCEL_ACTION := &"ui_cancel"
## Extra pause key on Web, where Escape also leaves fullscreen. Ignored if the player binds it.
const WEB_PAUSE_KEY := KEY_P
## Losing this much of the window in one step means fullscreen was left, not a border drag.
const FULLSCREEN_EXIT_AREA_RATIO := 0.75
const WINDOW_SETTLE_SECONDS := 0.3
const INK_PROGRESS_PARAM := &"progress"
const INK_HIDDEN := 0.0
const INK_SHOWN := 1.0
const PAGE_FADE_RATIO := 0.6
const BUILDINGS_DIRECTORY := "res://data/buildings"
const TUTORIAL_GROUP := &"skippable_tutorial"
const SECRET_CODE := preload("res://ui/pause_menu/secret_code.gd")
const SECRET_CHARM_ID := &"echo_step"
const SECRET_PRESENTATION: PackedScene = preload(
	"res://gameplay/charms/progression/charm_secret_presentation.tscn"
)

@export_group("Motion")
@export_range(0.1, 1.5, 0.01, "suffix:s") var ink_open_seconds: float = 0.55
@export_range(0.1, 1.0, 0.01, "suffix:s") var page_open_seconds: float = 0.4
@export_range(0.05, 1.0, 0.01, "suffix:s") var ink_close_seconds: float = 0.3
@export_range(0.05, 0.8, 0.01, "suffix:s") var page_close_seconds: float = 0.24
@export_range(40.0, 900.0, 1.0, "suffix:px") var slide_distance_pixels: float = 420.0
@export_range(1.0, 1.3, 0.01) var button_lift: float = 1.06

var _phase: Phase = Phase.CLOSED
var _previous_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var _tween: Tween
var _secret_code := SECRET_CODE.new()
var _settled_window_area := 0
var _window_settle_timer: Timer

@onready var _audio := get_node("/root/AudioManager")
@onready var _root: Control = %Root
@onready var _background: TextureRect = %Background
@onready var _slide: Control = %Slide
@onready var _title: Label = %Title
@onready var _actions: Control = %Actions
@onready var _confirmation: Control = %Confirmation
@onready var _effects: Control = %Effects
@onready var _resume_button: Button = %ResumeButton
@onready var _settings_button: Button = %SettingsButton
@onready var _quit_button: Button = %QuitButton
@onready var _stay_button: Button = %StayButton
@onready var _leave_button: Button = %LeaveButton
@onready var _fix_buildings_button: Button = %FixBuildingsButton
@onready var _fix_waystones_button: Button = %FixWaystonesButton
@onready var _skip_tutorial_button: Button = %SkipTutorialButton
@onready var _settings: SettingsMenu = %SettingsMenu
@onready var _difficulty: DifficultyBadge = %Difficulty


func _ready() -> void:
	get_node("/root/GameSettings").bindings_changed.connect(_refresh_key_hint)
	_refresh_key_hint()
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_window().focus_exited.connect(_pause_on_focus_loss)
	get_window().focus_entered.connect(set_process.bind(false))
	set_process(false)
	_root.hide()
	_resume_button.pressed.connect(_request_close)
	_settings_button.pressed.connect(_open_settings)
	_settings.closed.connect(_close_settings)
	_quit_button.pressed.connect(_confirm_leave)
	_stay_button.pressed.connect(_cancel_leave)
	_leave_button.pressed.connect(_request_leave)
	_fix_buildings_button.visible = OS.is_debug_build()
	_fix_buildings_button.pressed.connect(_debug_fix_all_buildings)
	_fix_waystones_button.visible = OS.is_debug_build()
	_fix_waystones_button.pressed.connect(_debug_fix_waystones)
	_skip_tutorial_button.pressed.connect(_skip_tutorial)
	for button: Button in [
		_resume_button,
		_settings_button,
		_quit_button,
		_fix_buildings_button,
		_fix_waystones_button,
		_skip_tutorial_button,
		_stay_button,
		_leave_button,
	]:
		InventoryHoverFeedback.attach(button, null, button_lift)
		_audio.bind_menu_focus(button)
	get_node("/root/GameManager").scene_transition_finished.connect(_on_transition_finished)
	if OS.has_feature("web"):
		_watch_window_size()


## Touch has no keys to name.
func _refresh_key_hint() -> void:
	($Root/Slide/Page/Content/Actions/Hint as CanvasItem).visibility_layer = (
		0 if TOUCH_UI.enabled() else 1
	)


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_pause_on_focus_loss()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		set_process(false)


func _pause_on_focus_loss() -> void:
	_secret_code.reset()
	# Try immediately before a background browser tab stops receiving frames.
	set_process(true)
	_try_auto_pause()


func _process(_delta: float) -> void:
	# A transition or closing panel may still own the pause when focus is lost.
	_try_auto_pause()


func _try_auto_pause() -> void:
	if _phase != Phase.CLOSED or get_tree().paused:
		return
	var player := get_parent() as Player
	if player != null and is_instance_valid(player.potion_selector):
		player.potion_selector.cancel_selection()
	if _open():
		set_process(false)


## Browsers take Escape to leave fullscreen and the game cannot block it (an embedded frame may
## not lock the keyboard), so the shrinking canvas is what tells us to pause.
func _watch_window_size() -> void:
	_window_settle_timer = Timer.new()
	_window_settle_timer.one_shot = true
	_window_settle_timer.ignore_time_scale = true
	_window_settle_timer.wait_time = WINDOW_SETTLE_SECONDS
	_window_settle_timer.timeout.connect(_settle_window_area)
	add_child(_window_settle_timer)
	get_window().size_changed.connect(_on_window_size_changed)
	_settle_window_area()


func _settle_window_area() -> void:
	_settled_window_area = get_window().size.x * get_window().size.y


func _on_window_size_changed() -> void:
	var area := get_window().size.x * get_window().size.y
	if area < _settled_window_area * FULLSCREEN_EXIT_AREA_RATIO:
		_settled_window_area = area
		_secret_code.reset()
		_try_auto_pause()
	_window_settle_timer.start()


# Ahead of the GUI, so the last two presses of the code neither close the menu nor click.
func _input(event: InputEvent) -> void:
	if _phase != Phase.OPEN:
		return
	var result := _secret_code.feed(event)
	if result == SECRET_CODE.Result.PASS:
		return
	get_viewport().set_input_as_handled()
	if result == SECRET_CODE.Result.COMPLETE:
		_claim_secret_charm()


# Unhandled on purpose: shops, the forge, the inventory and the potion wheel consume Escape
# first, so one press never closes a panel and opens this menu.
func _unhandled_input(event: InputEvent) -> void:
	var web_pause := _is_web_pause_key(event) and _phase in [Phase.CLOSED, Phase.OPEN]
	if not (web_pause or event.is_action_pressed(CANCEL_ACTION)) or event.is_echo():
		return
	match _phase:
		Phase.CLOSED:
			if _open():
				get_viewport().set_input_as_handled()
		Phase.OPEN:
			_request_close()
			get_viewport().set_input_as_handled()
		Phase.CONFIRMING:
			_cancel_leave()
			get_viewport().set_input_as_handled()
		_:
			# Opening, closing or leaving: swallow the key so it cannot repeat the action.
			get_viewport().set_input_as_handled()


func _is_web_pause_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if not OS.has_feature("web") or key == null or not key.pressed:
		return false
	if key.physical_keycode != WEB_PAUSE_KEY:
		return false
	for action: StringName in InputMap.get_actions():
		if event.is_action(action):
			return false
	return true


func _exit_tree() -> void:
	_kill_tween()
	if _phase == Phase.CLOSED:
		return
	Input.mouse_mode = _previous_mouse_mode
	# No-op while GameManager is mid-transition: it resumes the tree itself.
	get_node("/root/GameManager").exit_pause_menu()


func is_open() -> bool:
	return _phase != Phase.CLOSED


func _open() -> bool:
	var player := get_parent() as Player
	var tutorial := _get_skippable_tutorial()
	if player != null:
		if player.dead or player.falling_into_void or player.potion_selection_active:
			return false
		if player.dialogue_restricted:
			return false
		if player.is_gameplay_input_blocked() and tutorial == null:
			return false
		if is_instance_valid(player.inventory_ui) and player.inventory_ui.is_open():
			return false
	if not get_node("/root/GameManager").enter_pause_menu():
		return false
	_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
	_previous_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_phase = Phase.OPENING
	_secret_code.reset()
	_skip_tutorial_button.visible = tutorial != null
	_root.show()
	_difficulty.show_difficulty(get_node("/root/GameManager").get_difficulty_id())
	_set_buttons_disabled(true)
	_set_ink_progress(INK_HIDDEN)
	_slide.position.x = -slide_distance_pixels
	_slide.modulate.a = 0.0
	_kill_tween()
	_tween = create_tween().set_parallel()
	_tween.set_ignore_time_scale(true)
	var ink := _tween.tween_method(_set_ink_progress, INK_HIDDEN, INK_SHOWN, ink_open_seconds)
	ink.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var slide := _tween.tween_property(_slide, "position:x", 0.0, page_open_seconds)
	slide.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_slide, "modulate:a", 1.0, page_open_seconds * PAGE_FADE_RATIO)
	_tween.chain().tween_callback(_on_opened)
	return true


func _on_opened() -> void:
	_phase = Phase.OPEN
	_set_buttons_disabled(false)
	_resume_button.grab_focus()
	InventoryMenuFx.burst(_title, _effects)


func _open_settings() -> void:
	if _phase != Phase.OPEN:
		return
	_phase = Phase.SETTINGS
	_secret_code.reset()
	_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
	_slide.hide()
	_settings.open()


func _close_settings() -> void:
	_phase = Phase.OPEN
	_slide.show()
	_settings_button.grab_focus()


func _confirm_leave() -> void:
	if _phase != Phase.OPEN:
		return
	_phase = Phase.CONFIRMING
	_secret_code.reset()
	var warning := _confirmation.get_node("Warning") as Label
	warning.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	warning.text = get_node("/root/GameManager").unsaved_progress.leave_message()
	_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
	_actions.hide()
	_confirmation.show()
	_stay_button.grab_focus()


func _cancel_leave() -> void:
	if _phase != Phase.CONFIRMING:
		return
	_audio.play_menu_cue(_audio.MenuCue.BACK)
	_restore_after_failed_leave()


func _request_close() -> void:
	if _phase != Phase.OPEN:
		return
	_audio.play_menu_cue(_audio.MenuCue.BACK)
	_phase = Phase.CLOSING
	_set_buttons_disabled(true)
	_kill_tween()
	_tween = create_tween().set_parallel()
	_tween.set_ignore_time_scale(true)
	var ink := _tween.tween_method(
		_set_ink_progress, _ink_progress(), INK_HIDDEN, ink_close_seconds
	)
	ink.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var slide := _tween.tween_property(
		_slide, "position:x", -slide_distance_pixels, page_close_seconds
	)
	slide.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(_slide, "modulate:a", 0.0, page_close_seconds)
	_tween.chain().tween_callback(_finish_close)


func _finish_close() -> void:
	_root.hide()
	_phase = Phase.CLOSED
	Input.mouse_mode = _previous_mouse_mode
	get_node("/root/GameManager").exit_pause_menu()


func _request_leave() -> void:
	if _phase != Phase.CONFIRMING:
		return
	_phase = Phase.LEAVING
	_set_buttons_disabled(true)
	if not get_node("/root/GameManager").return_to_main_menu():
		_audio.play_menu_cue(_audio.MenuCue.ERROR)
		_restore_after_failed_leave()
	else:
		_audio.play_menu_cue(_audio.MenuCue.CONFIRM)


## GameManager emits this after every transition, including a failed one that left this scene.
func _on_transition_finished() -> void:
	if _phase == Phase.LEAVING and is_inside_tree():
		_restore_after_failed_leave()


func _restore_after_failed_leave() -> void:
	_phase = Phase.OPEN
	_confirmation.hide()
	_actions.show()
	_set_buttons_disabled(false)
	_quit_button.grab_focus()


## Ownership is only granted when the reveal is absorbed; an owned Charm just chimes.
func _claim_secret_charm() -> void:
	var player := get_parent() as Player
	if player == null or player.dead or not is_instance_valid(player.charm_registry):
		return
	var registry := player.charm_registry
	var charm := registry.get_definition(SECRET_CHARM_ID)
	if charm == null:
		return
	_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
	if registry.is_owned(SECRET_CHARM_ID):
		return
	_phase = Phase.REWARD
	_root.hide()
	var reveal := SECRET_PRESENTATION.instantiate()
	get_tree().root.add_child(reveal)
	reveal.finished.connect(_on_secret_reveal_finished, CONNECT_ONE_SHOT)
	reveal.begin_secret(charm, player)


func _on_secret_reveal_finished() -> void:
	# The reveal also ends when the room is torn down under it.
	if not is_inside_tree() or _phase != Phase.REWARD:
		return
	_phase = Phase.OPEN
	_root.show()
	_resume_button.grab_focus()


func _set_buttons_disabled(disabled: bool) -> void:
	_resume_button.disabled = disabled
	_settings_button.disabled = disabled
	_quit_button.disabled = disabled
	_fix_buildings_button.disabled = disabled
	_fix_waystones_button.disabled = disabled
	_skip_tutorial_button.disabled = disabled
	_stay_button.disabled = disabled
	_leave_button.disabled = disabled


func _get_skippable_tutorial() -> Node:
	var tutorial := get_tree().get_first_node_in_group(TUTORIAL_GROUP)
	return tutorial if is_instance_valid(tutorial) and tutorial.call(&"can_skip_tutorial") else null


func _skip_tutorial() -> void:
	if _phase != Phase.OPEN:
		return
	var tutorial := _get_skippable_tutorial()
	if tutorial == null:
		return
	_phase = Phase.LEAVING
	_set_buttons_disabled(true)
	if tutorial.call(&"skip_tutorial"):
		_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
	else:
		_audio.play_menu_cue(_audio.MenuCue.ERROR)
		_restore_after_failed_leave()


func _debug_fix_waystones() -> void:
	if not OS.is_debug_build() or _phase != Phase.OPEN:
		return
	var session := get_node("/root/GameManager")
	for entry: String in ResourceLoader.list_directory(BUILDINGS_DIRECTORY):
		if entry.get_extension() != "tres":
			continue
		var building := load(BUILDINGS_DIRECTORY.path_join(entry)) as BuildingDefinition
		if building != null and not building.travel_scene.is_empty():
			session.set_story_flag(building.flag)
	_request_close()


func _debug_fix_all_buildings() -> void:
	if not OS.is_debug_build() or _phase != Phase.OPEN:
		return
	var session := get_node("/root/GameManager")
	for entry: String in ResourceLoader.list_directory(BUILDINGS_DIRECTORY):
		if entry.get_extension() != "tres":
			continue
		var building := load(BUILDINGS_DIRECTORY.path_join(entry)) as BuildingDefinition
		if building != null and not building.is_restored(session):
			session.set_story_flag(building.flag)
	session.quest_board.debug_repair()
	_request_close()


func _set_ink_progress(progress: float) -> void:
	(_background.material as ShaderMaterial).set_shader_parameter(INK_PROGRESS_PARAM, progress)


func _ink_progress() -> float:
	return float((_background.material as ShaderMaterial).get_shader_parameter(INK_PROGRESS_PARAM))


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
