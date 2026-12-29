extends CanvasLayer
## Tutorial reuses inventory fonts and the existing dialogue paper/nameplate.

signal dialogue_finished
signal speech_changed(active: bool, mood: PICO_MOODS.Mood)
## Emitted during `open_eyes()` once the eyelids no longer hide the scene.
signal eyes_nearly_open

const TEXT_FORMAT := preload("res://gameplay/ui/dialogue_text_format.gd")
const PICO_MOODS := preload("res://gameplay/npcs/pico/pico_moods.gd")
const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")
const TYPING_SOUND := preload("res://gameplay/ui/dialogue_typing_sound.gd")
const UI_STYLES := preload("res://ui/shared/ui_styles.gd")
const UI_FONTS := preload("res://ui/shared/ui_fonts.gd")
const INPUT_ICONS := preload("res://ui/shared/input_icons.gd")
const MOBILE_LAYOUT := preload("res://gameplay/player/hud/mobile_layout.gd")
const OBJECTIVE_FEEDBACK := preload("res://gameplay/quests/quest_hud_feedback.gd")
const OBJECTIVE_FEEDBACK_SECONDS := 3.0
const TRACKER_MARGIN_PIXELS := Vector2(18.0, 12.0)
const CONTINUE_ICON_SIZE_PIXELS := Vector2(104.0, 32.0)
## Match Pirate Dialogue's Dialogic textbox, including its overhanging nameplate.
const DIALOGUE_SIZE_PIXELS := Vector2(900.0, 196.0)
const DIALOGUE_BOTTOM_MARGIN_PIXELS := 22.0
const DIALOGUE_SIDE_MARGIN_PIXELS := 24.0
## Room left between the touch stick and a box Foxy walks and talks under.
const STICK_GAP_PIXELS := 14.0
const NAMEPLATE_OFFSET_PIXELS := Vector2(24.0, -40.0)
const SPEAKER_FONT_SIZE := 30
const DIALOGUE_FONT_SIZE := 26
const CONTINUE_OFFSET_PIXELS := Vector2(-137.0, -44.0)
const CONTINUE_FADE_SECONDS := 0.6
const CONTINUE_DIM_ALPHA := 0.55
const EYES := preload("res://gameplay/npcs/pico/waking_eyes.gdshader")
## Into the last, 1.6 s long, opening of the eyes.
const EYES_NEARLY_OPEN_SECONDS := 1.3
const TYPE_SPEED := 42.0
const FLOATING_FONT_SIZE := 32
const FLOATING_TEXT_SIDE_MARGIN := 0.16
const FLOATING_WAVE := "[center][wave amp=12.0 freq=1.2]%s[/wave][/center]"
const OBJECTIVE_FONT_SIZE := 17
const REMINDER_FONT_SIZE := 15
const OBJECTIVE_WIDTH_PIXELS := 250.0
## Wider on touch: fewer wrapped lines keep the tracker above the thumb buttons.
const TOUCH_OBJECTIVE_WIDTH_PIXELS := 340.0
const OBJECTIVE_MARGIN_PIXELS := 20.0
## The tracker fades to this opacity while Foxy stands behind it on screen.
const OBJECTIVE_COVERED_ALPHA := 0.65
const OBJECTIVE_FADE_PER_SECOND := 4.0
## Screen area above Foxy's feet that counts as her body when testing what the tracker covers.
const WATCHED_HALF_EXTENTS_PIXELS := Vector2(40.0, 90.0)
const TITLE_COLOR := "e8c07a"
## The quest card stays out of the way while this tracker is on screen.
const OBJECTIVE_GROUP := &"pico_objective"
const DONE_COLOR := "8fae7a"
const MATERIAL_KEYS := {
	"Pebble": "DIALOGUE_PEBBLE",
	"Fiber": "DIALOGUE_FIBER",
	"Wood Log": "DIALOGUE_WOOD_LOG",
}

## Set before adding the UI. Only the New Game wake-up starts behind closed eyelids, which
## stay black until `open_eyes()`; later lessons start with the screen visible.
var starts_with_closed_eyes := true
## A dedicated lesson may own the gameplay pause while this UI continues accepting input.
var allow_paused_dialogue := false
## Foxy, so the tracker can fade when she walks under it. Optional.
var watched_node: Node3D
var talking := false
## The objective line on screen; the touch overlay highlights the button it asks for.
var objective_instruction: String:
	get:
		return _objective_detail
## Set by a lesson whose objective line does not name its button. A new objective clears it.
var highlighted_action := &""
var _lines: PackedStringArray = []
var _line_index := 0
var _letters := 0.0
var _dialogue: Control
var _name_panel: PanelContainer
var _speaker: Label
var _body: RichTextLabel
var _dialogue_body: RichTextLabel
var _floating_body: RichTextLabel
var _floating := false
var _allow_movement := false
var _continue_hint: TextureRect
var _objective_panel: PanelContainer
var _objective: RichTextLabel
var _objective_title := ""
var _objective_detail := ""
var _objective_progress := ""
var _objective_feedback: Label
var _objective_feedback_text := ""
var _objective_feedback_seconds := 0.0
var _objective_pulse: Tween
var _objective_pending_pulse := false
var _objective_finished := false
var _reminder: RichTextLabel
var _eyes: ColorRect
var _veil: ColorRect
var _root: Control
var _speech_active := false
var _speech_mood := PICO_MOODS.Mood.NORMAL
var _reminder_speech_seconds := 0.0
var _typing_sound: TYPING_SOUND
var _spoken_text := ""

@onready var _audio := get_node("/root/AudioManager")


func _ready() -> void:
	add_to_group("mobile_dialogue_ui")
	# Below Inventory (15) and Quick Potions (20); above the ordinary world HUD.
	layer = 12
	_typing_sound = TYPING_SOUND.new()
	add_child(_typing_sound)
	_root = Control.new()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UI_STYLES.MENU_THEME
	_build_objective()
	get_node("/root/GameSettings").bindings_changed.connect(_on_bindings_changed)
	_build_dialogue()
	_build_floating_text()
	_fit_dialogue()
	if not starts_with_closed_eyes:
		return
	_eyes = ColorRect.new()
	_root.add_child(_eyes)
	_eyes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_eyes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = EYES
	_eyes.material = material


func _notification(what: int) -> void:
	if what != NOTIFICATION_TRANSLATION_CHANGED or not is_node_ready():
		return
	_render_objective()
	if talking:
		var line_finished := _letters >= _body.get_total_character_count()
		var text := _format_input_hints(_lines[_line_index])
		_body.text = FLOATING_WAVE % text if _floating else text
		_spoken_text = _body.get_parsed_text()
		if line_finished:
			_letters = _body.get_total_character_count()
			_body.visible_characters = -1
		else:
			_body.visible_characters = int(_letters)


func _process(delta: float) -> void:
	_update_objective(delta)
	# Touch screens are small: the tracker steps aside while someone is speaking.
	_objective_panel.self_modulate.a = 0.0 if talking and TOUCH_UI.enabled() else 1.0
	_objective.visible = not (talking and TOUCH_UI.enabled())
	_objective_feedback.modulate.a = 0.0 if talking and TOUCH_UI.enabled() else 1.0
	if talking:
		var total_characters := _body.get_total_character_count()
		if _letters < total_characters:
			_letters = minf(_letters + delta * TYPE_SPEED, total_characters)
			_body.visible_characters = int(_letters)
			_typing_sound.reveal(_spoken_text, _body.visible_characters)
		var line_finished := _letters >= total_characters
		_set_speech_active(not line_finished)
		_continue_hint.visible = line_finished
	elif _reminder_speech_seconds > 0.0:
		_reminder_speech_seconds = maxf(0.0, _reminder_speech_seconds - delta)
		_set_speech_active(_reminder_speech_seconds > 0.0)


func _input(event: InputEvent) -> void:
	if not talking or (get_tree().paused and not allow_paused_dialogue):
		return
	var clicked: bool = (
		not _allow_movement
		and event is InputEventMouseButton
		and event.button_index == MOUSE_BUTTON_LEFT
	)
	if not event.is_pressed():
		return
	if (
		not clicked
		and not (
			event.is_action_pressed("ui_accept", true)
			or event.is_action_pressed("dialogic_default_action", true)
		)
	):
		return
	# Charm sockets poll Input, so consuming the event alone does not reserve Space.
	if _allow_movement and InputMap.event_is_action(event, &"charm_slot_space"):
		Input.action_release(&"charm_slot_space")
	if event.is_echo():
		return
	get_viewport().set_input_as_handled()
	if _letters < _body.get_total_character_count():
		_letters = _body.get_total_character_count()
		_body.visible_characters = -1
		_typing_sound.stop()
		_set_speech_active(false)
		return
	_line_index += 1
	if _line_index < _lines.size():
		_show_line()
	else:
		_restrict_player(false)
		talking = false
		_typing_sound.stop()
		_set_speech_active(false)
		_dialogue.hide()
		_floating_body.hide()
		dialogue_finished.emit()


func _exit_tree() -> void:
	_restrict_player(false)
	if is_instance_valid(_audio):
		_audio.stop_dialogue_cue(self)


func open_eyes() -> void:
	var wake := create_tween()
	wake.tween_interval(0.8)
	wake.tween_method(_set_eye_open, 0.0, 0.25, 1.4)
	wake.tween_method(_set_eye_open, 0.25, 0.05, 0.4)
	wake.tween_method(_set_eye_open, 0.05, 0.65, 1.8)
	wake.tween_method(_set_eye_open, 0.65, 0.28, 0.3)
	wake.tween_method(_set_eye_open, 0.28, 1.0, 1.6)
	wake.parallel().tween_method(_set_eye_haze, 1.0, 0.0, 1.6)
	wake.parallel().tween_callback(eyes_nearly_open.emit).set_delay(EYES_NEARLY_OPEN_SECONDS)
	await wake.finished
	_eyes.hide()


## Hides the world behind plain black at once, e.g. while a scene finishes loading.
func cover_screen() -> void:
	_ensure_veil()
	_veil.modulate.a = 1.0
	_veil.show()


## Darkens the world to plain black over `seconds`; `reveal_screen()` brings it back.
func darken_screen(seconds: float) -> void:
	_ensure_veil()
	_veil.modulate.a = 0.0
	_veil.show()
	var fade := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade.tween_property(_veil, "modulate:a", 1.0, seconds)
	await fade.finished


func _ensure_veil() -> void:
	if _veil != null:
		return
	_veil = ColorRect.new()
	_veil.color = Color.BLACK
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_veil)
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Brightens the screen from `cover_screen()` back to the world over `seconds`.
func reveal_screen(seconds: float) -> void:
	if _veil == null or not _veil.visible:
		return
	var fade := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade.tween_property(_veil, "modulate:a", 0.0, seconds)
	await fade.finished
	_veil.hide()


func _set_eye_open(value: float) -> void:
	(_eyes.material as ShaderMaterial).set_shader_parameter("openness", value)


func _set_eye_haze(value: float) -> void:
	(_eyes.material as ShaderMaterial).set_shader_parameter("haze", value)


## While Foxy may walk during a line, every other action (menu, map, bag, dash) is off.
func _restrict_player(value: bool) -> void:
	var manager := get_node_or_null("/root/GameManager")
	var player: Variant = manager.get("player") if manager != null else null
	if is_instance_valid(player):
		player.dialogue_restricted = value


## Floating text is reserved for Foxy's thoughts before she opens her eyes.
func say(lines: PackedStringArray, floating: bool = false, allow_movement: bool = false) -> void:
	# A journal card is on screen: Pico speaks once it is gone.
	while JournalUnlockToast.is_showing(get_tree()):
		await get_tree().process_frame
		if not is_inside_tree():
			return
	_lines = lines
	_line_index = 0
	_floating = floating
	_allow_movement = allow_movement
	_restrict_player(allow_movement)
	if TOUCH_UI.enabled():
		_continue_hint.texture = UI_STYLES.DIALOGUE_CONTINUE_TOUCH
	else:
		_continue_hint.texture = (
			INPUT_ICONS.KEY_SPACE if allow_movement else UI_STYLES.DIALOGUE_CONTINUE
		)
	_body = _floating_body if floating else _dialogue_body
	talking = true
	_reminder.text = ""
	_reminder_speech_seconds = 0.0
	_dialogue.visible = not floating
	_layout_dialogue()
	_floating_body.visible = floating
	_show_line()


## Title, instruction and `progress` (counters) all stay until the objective changes.
## `same_task` rewords the instruction under an unchanged title without ticking it off as done.
func set_objective(
	title: String, instruction: String, progress: String = "", same_task: bool = false
) -> void:
	var changed := title != _objective_title or instruction != _objective_detail
	if changed and not (same_task and title == _objective_title):
		_queue_objective_feedback()
	if changed:
		highlighted_action = &""
	_objective_title = title
	_objective_detail = instruction
	_objective_progress = progress
	_render_objective()
	_reminder.text = ""
	_reminder_speech_seconds = 0.0
	if not talking:
		_set_speech_active(false)


## Show completion while leaving the current directions available.
func complete_objective() -> void:
	if _objective_title.is_empty() and _objective_detail.is_empty():
		return
	_queue_objective_feedback()
	_render_objective()


func get_objective_bounds() -> Rect2:
	return _objective_panel.get_global_rect() if _objective_panel.visible else Rect2()


func remind(text: String, with_voice: bool = true) -> void:
	_reminder.text = "Pico: " + _format_input_hints(text)
	if not with_voice:
		return
	_reminder_speech_seconds = _reminder.get_total_character_count() / TYPE_SPEED
	_set_speech_active(not text.is_empty())
	if not talking and not text.is_empty():
		_audio.play_pico_reminder(self)


## Counter line for the tracker, ticked and green once `held` reaches `needed`.
func item_name(display_name: String) -> String:
	return tr(MATERIAL_KEYS.get(display_name, display_name))


func format_progress(label: String, held: int, needed: int) -> String:
	var text := "%s  %d / %d" % [item_name(label), mini(held, needed), needed]
	return "[color=#%s]✓ %s[/color]" % [DONE_COLOR, text] if held >= needed else text


func _queue_objective_feedback() -> void:
	var previous := _objective_title if not _objective_title.is_empty() else _objective_detail
	_objective_finished = not previous.is_empty()
	_objective_feedback_text = previous
	_objective_feedback_seconds = OBJECTIVE_FEEDBACK_SECONDS
	_objective_pending_pulse = true


func _update_objective(delta: float) -> void:
	var target_alpha := OBJECTIVE_COVERED_ALPHA if _is_watched_node_covered() else 1.0
	_objective_panel.modulate.a = move_toward(
		_objective_panel.modulate.a, target_alpha, OBJECTIVE_FADE_PER_SECOND * delta
	)
	var session := get_node("/root/GameManager")
	if not visible or talking or session.state != session.State.PLAYING:
		return
	if _objective_pending_pulse and _objective_panel.visible:
		if _objective_finished:
			_audio.play_menu_cue(_audio.MenuCue.QUEST_COMPLETE)
		_objective_pulse = OBJECTIVE_FEEDBACK.play(
			_objective_panel, _objective_pulse, _objective_finished
		)
		_objective_pending_pulse = false
	if _objective_feedback_seconds > 0.0:
		_objective_feedback_seconds = maxf(0.0, _objective_feedback_seconds - delta)
		if _objective_feedback_seconds == 0.0:
			_render_objective()


func _render_objective() -> void:
	var lines := PackedStringArray()
	if not _objective_title.is_empty():
		lines.append("[color=#%s]%s[/color]" % [TITLE_COLOR, tr(_objective_title)])
	if not _objective_detail.is_empty():
		lines.append(tr(_objective_detail))
	if not _objective_progress.is_empty():
		lines.append(tr(_objective_progress))
	_objective.text = _format_input_hints("\n".join(lines))
	_objective_feedback.visible = _objective_feedback_seconds > 0.0
	_objective_feedback.add_theme_color_override(
		"font_color", Color(DONE_COLOR if _objective_finished else TITLE_COLOR)
	)
	_objective_feedback.text = (
		tr("HUD_OBJECTIVE_COMPLETE_FORMAT") % tr(_objective_feedback_text)
		if _objective_finished
		else tr("NEW OBJECTIVE")
	)
	_objective_panel.visible = not lines.is_empty() or _objective_feedback.visible
	_objective_panel.reset_size()
	if _objective_panel.visible:
		add_to_group(OBJECTIVE_GROUP)
	elif is_in_group(OBJECTIVE_GROUP):
		remove_from_group(OBJECTIVE_GROUP)


func _is_watched_node_covered() -> bool:
	if not is_instance_valid(watched_node) or not _objective_panel.visible:
		return false
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.is_position_behind(watched_node.global_position):
		return false
	var feet := camera.unproject_position(watched_node.global_position)
	var body := Rect2(
		feet - Vector2(WATCHED_HALF_EXTENTS_PIXELS.x, WATCHED_HALF_EXTENTS_PIXELS.y * 2.0),
		WATCHED_HALF_EXTENTS_PIXELS * 2.0
	)
	return _objective_panel.get_global_rect().intersects(body)


func _show_line() -> void:
	_audio.stop_dialogue_cue(self)
	_typing_sound.restart()
	var is_pico := _is_pico_line()
	_speaker.text = "DIALOGUE_NAME_PICO" if is_pico else "DIALOGUE_NAME_FOXY"
	var text := _format_input_hints(_lines[_line_index])
	_body.text = FLOATING_WAVE % text if _floating else text
	_spoken_text = _body.get_parsed_text()
	_letters = 0.0
	_body.visible_characters = 0
	_continue_hint.hide()
	if is_pico and not _spoken_text.strip_edges().is_empty():
		_audio.play_pico_line(self)
	_set_speech_active(true)


func _format_input_hints(text: String) -> String:
	return TEXT_FORMAT.format(tr(TOUCH_UI.key(text)))


func _set_speech_active(active: bool) -> void:
	active = active and _is_pico_line()
	var mood := (
		PICO_MOODS.mood_of(_lines[_line_index]) if active and talking else PICO_MOODS.Mood.NORMAL
	)
	if active == _speech_active and mood == _speech_mood:
		return
	_speech_active = active
	_speech_mood = mood
	if not active:
		_audio.stop_dialogue_cue(self)
	speech_changed.emit(active, mood)


func _is_pico_line() -> bool:
	return not talking or (not _floating and not _lines[_line_index].begins_with("FOXY_"))


func _build_objective() -> void:
	var panel := PanelContainer.new()
	_objective_panel = panel
	_root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.offset_left = -OBJECTIVE_MARGIN_PIXELS
	panel.offset_right = -OBJECTIVE_MARGIN_PIXELS
	panel.offset_top = OBJECTIVE_MARGIN_PIXELS
	panel.add_theme_stylebox_override("panel", _tracker_paper())
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.visible = false
	var column := VBoxContainer.new()
	panel.add_child(column)
	# Rich text recomputes its height after wrapping; shrink again once that settles.
	column.minimum_size_changed.connect(panel.reset_size.call_deferred)
	_objective = _rich_label(OBJECTIVE_FONT_SIZE)
	column.add_child(_objective)
	_objective_feedback = Label.new()
	_objective_feedback.theme_type_variation = &"BodyLabel"
	_objective_feedback.add_theme_font_size_override("font_size", REMINDER_FONT_SIZE)
	_objective_feedback.add_theme_color_override("font_color", Color(DONE_COLOR))
	_objective_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_feedback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objective_feedback.hide()
	column.add_child(_objective_feedback)
	_reminder = _rich_label(REMINDER_FONT_SIZE)
	_reminder.modulate = Color("c59c87")
	column.add_child(_reminder)
	_fit_objective_width()


## The player can swap between the touch and PC controls during a lesson.
func _on_bindings_changed() -> void:
	_fit_objective_width()
	_fit_dialogue()
	_render_objective()


func _fit_objective_width() -> void:
	var width := TOUCH_OBJECTIVE_WIDTH_PIXELS if TOUCH_UI.enabled() else OBJECTIVE_WIDTH_PIXELS
	_objective.custom_minimum_size.x = width
	_objective_feedback.custom_minimum_size.x = width


## The dialogue paper's wide margins would make the tracker bulky.
func _tracker_paper() -> StyleBox:
	var paper := UI_STYLES.DIALOGUE_PAPER.duplicate() as StyleBox
	paper.content_margin_left = TRACKER_MARGIN_PIXELS.x
	paper.content_margin_right = TRACKER_MARGIN_PIXELS.x
	paper.content_margin_top = TRACKER_MARGIN_PIXELS.y
	paper.content_margin_bottom = TRACKER_MARGIN_PIXELS.y
	return paper


func _build_dialogue() -> void:
	_dialogue = Control.new()
	_root.add_child(_dialogue)
	_dialogue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialogue.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_layout_dialogue()
	_root.resized.connect(_layout_dialogue)
	var paper := PanelContainer.new()
	_dialogue.add_child(paper)
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.add_theme_stylebox_override("panel", UI_STYLES.DIALOGUE_PAPER)
	_dialogue_body = _rich_label(DIALOGUE_FONT_SIZE)
	_dialogue_body.add_theme_font_override("normal_font", UI_FONTS.BODY)
	_dialogue_body.add_theme_color_override("default_color", Color(0.96, 0.89, 0.77))
	paper.add_child(_dialogue_body)
	_body = _dialogue_body
	var name_panel := PanelContainer.new()
	_name_panel = name_panel
	name_panel.add_theme_stylebox_override("panel", UI_STYLES.DIALOGUE_NAMEPLATE)
	_dialogue.add_child(name_panel)
	name_panel.position = NAMEPLATE_OFFSET_PIXELS
	name_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speaker = _label(SPEAKER_FONT_SIZE)
	_speaker.add_theme_font_override("font", UI_FONTS.TITLE)
	_speaker.add_theme_color_override("font_color", Color(0.98, 0.93, 0.86))
	_speaker.autowrap_mode = TextServer.AUTOWRAP_OFF
	_speaker.text = "DIALOGUE_NAME_PICO"
	name_panel.add_child(_speaker)
	_speaker.minimum_size_changed.connect(name_panel.reset_size)
	var advance := Control.new()
	advance.size_flags_horizontal = Control.SIZE_SHRINK_END
	advance.size_flags_vertical = Control.SIZE_SHRINK_END
	advance.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.add_child(advance)
	_continue_hint = TextureRect.new()
	_continue_hint.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_continue_hint.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_continue_hint.texture = (
		UI_STYLES.DIALOGUE_CONTINUE_TOUCH if TOUCH_UI.enabled() else UI_STYLES.DIALOGUE_CONTINUE
	)
	_continue_hint.position = CONTINUE_OFFSET_PIXELS
	_continue_hint.size = CONTINUE_ICON_SIZE_PIXELS
	_continue_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	advance.add_child(_continue_hint)
	var pulse := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	pulse.set_ease(Tween.EASE_IN_OUT)
	pulse.tween_property(_continue_hint, "modulate:a", CONTINUE_DIM_ALPHA, CONTINUE_FADE_SECONDS)
	pulse.tween_property(_continue_hint, "modulate:a", 1.0, CONTINUE_FADE_SECONDS)
	_dialogue.hide()


## Text, nameplate and continue icon grow with the box on touch.
func _fit_dialogue() -> void:
	var grow := UI_STYLES.dialogue_scale()
	var text_size := roundi(DIALOGUE_FONT_SIZE * grow)
	_dialogue_body.add_theme_font_size_override("normal_font_size", text_size)
	_speaker.add_theme_font_size_override("font_size", roundi(SPEAKER_FONT_SIZE * grow))
	_name_panel.position = NAMEPLATE_OFFSET_PIXELS * Vector2(1.0, grow)
	_continue_hint.size = CONTINUE_ICON_SIZE_PIXELS * grow
	_continue_hint.position = CONTINUE_OFFSET_PIXELS * grow
	var floating_size := roundi(FLOATING_FONT_SIZE * grow)
	_floating_body.add_theme_font_size_override("normal_font_size", floating_size)
	_layout_dialogue()


func _layout_dialogue() -> void:
	var box := DIALOGUE_SIZE_PIXELS * UI_STYLES.dialogue_scale()
	var from := DIALOGUE_SIDE_MARGIN_PIXELS
	if _allow_movement and TOUCH_UI.enabled():
		from = maxf(from, _stick_edge() + STICK_GAP_PIXELS)
	var to := _root.size.x - DIALOGUE_SIDE_MARGIN_PIXELS
	var width := minf(box.x, to - from)
	# Centred unless that would put the box over the stick.
	var left := clampf((_root.size.x - width) * 0.5, from, to - width) - _root.size.x * 0.5
	_dialogue.offset_left = left
	_dialogue.offset_right = left + width
	_dialogue.offset_top = -box.y - DIALOGUE_BOTTOM_MARGIN_PIXELS
	_dialogue.offset_bottom = -DIALOGUE_BOTTOM_MARGIN_PIXELS


## Right edge of the stick where the player keeps it; none when they moved it off the left half.
func _stick_edge() -> float:
	var bounds := MOBILE_LAYOUT.safe_bounds(self)
	var values := MOBILE_LAYOUT.entry(get_node("/root/GameSettings"), MOBILE_LAYOUT.MOVE)
	var radius: float = MOBILE_LAYOUT.DEFAULTS[MOBILE_LAYOUT.MOVE][2] * values.scale * 0.5
	var center := clampf(values.center.x, radius, bounds.size.x - radius)
	var edge := bounds.position.x + center + radius
	return edge if edge < _root.size.x * 0.5 else 0.0


func _build_floating_text() -> void:
	var center := VBoxContainer.new()
	_root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.anchor_left = FLOATING_TEXT_SIDE_MARGIN
	center.anchor_right = 1.0 - FLOATING_TEXT_SIDE_MARGIN
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Above the eyelids; no paper, nameplate or continue icon in the waking thoughts.
	center.z_index = 1
	_floating_body = _rich_label(FLOATING_FONT_SIZE)
	center.add_child(_floating_body)
	_floating_body.add_theme_color_override("default_color", Color.WHITE)
	_floating_body.hide()


func _label(font_size: int) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _rich_label(font_size: int) -> RichTextLabel:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.add_theme_font_override("normal_font", UI_STYLES.MENU_THEME.default_font)
	label.add_theme_font_size_override("normal_font_size", font_size)
	label.add_theme_color_override(
		"default_color", UI_STYLES.MENU_THEME.get_color("font_color", "Label")
	)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
