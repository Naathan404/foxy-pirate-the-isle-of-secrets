extends CanvasLayer
## Tutorial reuses inventory fonts and the existing dialogue paper/nameplate.

signal dialogue_finished
signal speech_changed(active: bool)

const MENU_THEME := preload("res://gameplay/inventory/menu/inventory_menu_theme.tres")
const PAPER := preload("res://dialog/ui/dialogue_paper.tres")
const NAMEPLATE := preload("res://dialog/ui/dialogue_nameplate.tres")
const TRACKER_MARGIN_PIXELS := Vector2(18.0, 12.0)
const MOUSE_LEFT := preload("res://assets/ui/HUD_Fox/mouse_left.svg")
const CONTINUE_ICON := preload("res://dialog/ui/dialogue_continue.tres")
const CONTINUE_ICON_SIZE_PIXELS := Vector2(104.0, 32.0)
const CONTINUE_FADE_SECONDS := 0.6
const CONTINUE_DIM_ALPHA := 0.55
const EYES := preload("res://gameplay/npcs/pico/waking_eyes.gdshader")
const TYPE_SPEED := 42.0
const FLOATING_FONT_SIZE := 32
const FLOATING_TEXT_TOP := 0.28
const FLOATING_TEXT_SIDE_MARGIN := 0.16
const FLOATING_WAVE := "[center][wave amp=12.0 freq=1.2]%s[/wave][/center]"
const TYPING_SOUND := preload("res://gameplay/ui/dialogue_typing_sound.gd")
const OBJECTIVE_FONT_SIZE := 17
const REMINDER_FONT_SIZE := 15
const OBJECTIVE_WIDTH_PIXELS := 250.0
const OBJECTIVE_MARGIN_PIXELS := 20.0
## A new objective shows its full instruction this long, then folds to title and progress.
const OBJECTIVE_DETAIL_SECONDS := 7.0
## The tracker fades to this opacity while Foxy stands behind it on screen.
const OBJECTIVE_COVERED_ALPHA := 0.3
const OBJECTIVE_FADE_PER_SECOND := 4.0
## Screen area above Foxy's feet that counts as her body when testing what the tracker covers.
const WATCHED_HALF_EXTENTS_PIXELS := Vector2(40.0, 90.0)
const TITLE_COLOR := "e8c07a"
## The quest card stays out of the way while this tracker is on screen.
const OBJECTIVE_GROUP := &"pico_objective"
const DONE_COLOR := "8fae7a"
const KEY_HEIGHT_PIXELS := 30
const KEY_TEXTURES := {
	"w": preload("res://assets/ui/HUD_Fox/Keys/key_w.svg"),
	"a": preload("res://assets/ui/HUD_Fox/Keys/key_a.svg"),
	"s": preload("res://assets/ui/HUD_Fox/Keys/key_s.svg"),
	"d": preload("res://assets/ui/HUD_Fox/Keys/key_d.svg"),
	"r": preload("res://assets/ui/HUD_Fox/Keys/key_r.svg"),
	"m": preload("res://assets/ui/HUD_Fox/Keys/key_m.svg"),
	"f": preload("res://assets/ui/HUD_Fox/Keys/key_f.svg"),
	"shift": preload("res://assets/ui/HUD_Fox/Keys/key_shift.svg"),
	"tab": preload("res://assets/ui/HUD_Fox/Keys/key_tab.svg"),
	"enter": preload("res://assets/ui/HUD_Fox/Keys/key_enter.svg"),
	"space": preload("res://assets/ui/HUD_Fox/Keys/key_space.svg"),
	"mouse_left": MOUSE_LEFT,
}

## Set before adding the UI. Only the New Game wake-up starts behind closed eyelids, which
## stay black until `open_eyes()`; later lessons start with the screen visible.
var starts_with_closed_eyes := true
## A dedicated lesson may own the gameplay pause while this UI continues accepting input.
var allow_paused_dialogue := false
## Foxy, so the tracker can fade when she walks under it. Optional.
var watched_node: Node3D
var talking := false
var _lines: PackedStringArray = []
var _line_index := 0
var _letters := 0.0
var _dialogue: PanelContainer
var _body: RichTextLabel
var _dialogue_body: RichTextLabel
var _floating_body: RichTextLabel
var _floating := false
var _continue_hint: TextureRect
var _objective_panel: PanelContainer
var _objective: RichTextLabel
var _objective_title := ""
var _objective_detail := ""
var _objective_progress := ""
var _detail_seconds := 0.0
var _reminder: RichTextLabel
var _eyes: ColorRect
var _veil: ColorRect
var _root: Control
var _speech_active := false
var _typing_sound: TYPING_SOUND
var _reminder_speech_seconds := 0.0

@onready var _audio := get_node("/root/AudioManager")


func _ready() -> void:
	# Below Inventory (15) and Quick Potions (20); above the ordinary world HUD.
	layer = 12
	_root = Control.new()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = MENU_THEME
	_build_objective()
	_build_dialogue()
	_build_floating_text()
	_typing_sound = TYPING_SOUND.new()
	add_child(_typing_sound)
	if not starts_with_closed_eyes:
		return
	_eyes = ColorRect.new()
	_root.add_child(_eyes)
	_eyes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_eyes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = EYES
	_eyes.material = material


func _process(delta: float) -> void:
	_update_objective(delta)
	if talking:
		_letters += delta * TYPE_SPEED
		_body.visible_characters = int(_letters)
		if _speech_active:
			_typing_sound.reveal(_body.get_parsed_text(), int(_letters))
		_set_speech_active(_letters < _body.get_total_character_count())
		_continue_hint.visible = _letters >= _body.get_total_character_count()
	elif _reminder_speech_seconds > 0.0:
		_reminder_speech_seconds = maxf(0.0, _reminder_speech_seconds - delta)
		_set_speech_active(_reminder_speech_seconds > 0.0)


func _input(event: InputEvent) -> void:
	if not talking or (get_tree().paused and not allow_paused_dialogue):
		return
	var clicked: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
	if not event.is_pressed() or event.is_echo():
		return
	if not clicked and not event.is_action_pressed("ui_accept"):
		return
	get_viewport().set_input_as_handled()
	if _letters < _body.get_total_character_count():
		_letters = _body.get_total_character_count()
		_body.visible_characters = -1
		_set_speech_active(false)
		return
	_line_index += 1
	if _line_index < _lines.size():
		_show_line()
	else:
		talking = false
		_set_speech_active(false)
		_dialogue.hide()
		_floating_body.hide()
		dialogue_finished.emit()


func _exit_tree() -> void:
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
	await wake.finished
	_eyes.hide()


## Hides the world behind plain black at once, e.g. while a scene finishes loading.
func cover_screen() -> void:
	if _veil == null:
		_veil = ColorRect.new()
		_veil.color = Color.BLACK
		_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(_veil)
		_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.modulate.a = 1.0
	_veil.show()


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


## Floating text is reserved for Foxy's thoughts before she opens her eyes.
func say(lines: PackedStringArray, floating: bool = false) -> void:
	_lines = lines
	_line_index = 0
	_floating = floating
	_body = _floating_body if floating else _dialogue_body
	talking = true
	_reminder.text = ""
	_reminder_speech_seconds = 0.0
	_dialogue.visible = not floating
	_floating_body.visible = floating
	_show_line()


## `progress` lines (counters) stay visible; `instruction` folds away after a few seconds.
## Updating only the progress of the same objective does not unfold it again.
func set_objective(title: String, instruction: String, progress: String = "") -> void:
	if title != _objective_title or instruction != _objective_detail:
		_detail_seconds = OBJECTIVE_DETAIL_SECONDS
	_objective_title = title
	_objective_detail = instruction
	_objective_progress = progress
	_render_objective()
	_reminder.text = ""
	_reminder_speech_seconds = 0.0
	if not talking:
		_set_speech_active(false)


func remind(text: String) -> void:
	_reminder.text = _with_key_images("Pico: " + text)
	_reminder_speech_seconds = _reminder.get_total_character_count() / TYPE_SPEED
	_set_speech_active(not text.is_empty())


## Counter line for the tracker, ticked and green once `held` reaches `needed`.
func format_progress(label: String, held: int, needed: int) -> String:
	var text := "%s  %d / %d" % [label, mini(held, needed), needed]
	return "[color=#%s]✓ %s[/color]" % [DONE_COLOR, text] if held >= needed else text


func _update_objective(delta: float) -> void:
	if _detail_seconds > 0.0:
		_detail_seconds = maxf(0.0, _detail_seconds - delta)
		if is_zero_approx(_detail_seconds):
			_render_objective()
	var target_alpha := OBJECTIVE_COVERED_ALPHA if _is_watched_node_covered() else 1.0
	_objective_panel.modulate.a = move_toward(
		_objective_panel.modulate.a, target_alpha, OBJECTIVE_FADE_PER_SECOND * delta
	)


func _render_objective() -> void:
	var lines := PackedStringArray()
	if not _objective_title.is_empty():
		lines.append("[color=#%s]%s[/color]" % [TITLE_COLOR, _objective_title])
	if _detail_seconds > 0.0 and not _objective_detail.is_empty():
		lines.append(_objective_detail)
	if not _objective_progress.is_empty():
		lines.append(_objective_progress)
	_objective.text = _with_key_images("\n".join(lines))
	_objective_panel.visible = not lines.is_empty()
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
	var text := _with_key_images(_lines[_line_index])
	_body.text = FLOATING_WAVE % text if _floating else text
	_letters = 0.0
	_body.visible_characters = 0
	_typing_sound.restart()
	_continue_hint.hide()
	_set_speech_active(true)


func _set_speech_active(active: bool) -> void:
	if active == _speech_active:
		return
	_speech_active = active
	if active:
		_audio.play_pico_line(self)
	else:
		_audio.stop_dialogue_cue(self)
	speech_changed.emit(active)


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
	_objective = _rich_label(OBJECTIVE_FONT_SIZE)
	column.add_child(_objective)
	_objective.custom_minimum_size.x = OBJECTIVE_WIDTH_PIXELS
	_reminder = _rich_label(REMINDER_FONT_SIZE)
	_reminder.modulate = Color("c59c87")
	column.add_child(_reminder)


## The dialogue paper's wide margins would make the tracker bulky.
func _tracker_paper() -> StyleBox:
	var paper := PAPER.duplicate() as StyleBox
	paper.content_margin_left = TRACKER_MARGIN_PIXELS.x
	paper.content_margin_right = TRACKER_MARGIN_PIXELS.x
	paper.content_margin_top = TRACKER_MARGIN_PIXELS.y
	paper.content_margin_bottom = TRACKER_MARGIN_PIXELS.y
	return paper


func _build_dialogue() -> void:
	_dialogue = PanelContainer.new()
	_root.add_child(_dialogue)
	_dialogue.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_dialogue.anchor_left = 0.16
	_dialogue.anchor_right = 0.84
	_dialogue.offset_top = -230.0
	_dialogue.offset_bottom = -24.0
	_dialogue.add_theme_stylebox_override("panel", PAPER)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dialogue.add_child(column)
	var name_panel := PanelContainer.new()
	name_panel.add_theme_stylebox_override("panel", NAMEPLATE)
	name_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(name_panel)
	var speaker := _label(24)
	speaker.autowrap_mode = TextServer.AUTOWRAP_OFF
	speaker.text = "Captain Pico"
	name_panel.add_child(speaker)
	_body = _rich_label(24)
	_dialogue_body = _body
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_body)
	var advance := HBoxContainer.new()
	advance.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(advance)
	_continue_hint = TextureRect.new()
	_continue_hint.texture = CONTINUE_ICON
	_continue_hint.custom_minimum_size = CONTINUE_ICON_SIZE_PIXELS
	_continue_hint.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_continue_hint.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_continue_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	advance.add_child(_continue_hint)
	var pulse := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	pulse.set_ease(Tween.EASE_IN_OUT)
	pulse.tween_property(_continue_hint, "modulate:a", CONTINUE_DIM_ALPHA, CONTINUE_FADE_SECONDS)
	pulse.tween_property(_continue_hint, "modulate:a", 1.0, CONTINUE_FADE_SECONDS)
	_dialogue.hide()


func _build_floating_text() -> void:
	_floating_body = _rich_label(FLOATING_FONT_SIZE)
	_root.add_child(_floating_body)
	_floating_body.anchor_left = FLOATING_TEXT_SIDE_MARGIN
	_floating_body.anchor_right = 1.0 - FLOATING_TEXT_SIDE_MARGIN
	_floating_body.anchor_top = FLOATING_TEXT_TOP
	_floating_body.anchor_bottom = FLOATING_TEXT_TOP
	_floating_body.add_theme_color_override("default_color", Color.WHITE)
	# Above the eyelids; no paper, nameplate or continue icon in the waking thoughts.
	_floating_body.z_index = 1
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
	label.add_theme_font_override("normal_font", MENU_THEME.default_font)
	label.add_theme_font_size_override("normal_font_size", font_size)
	label.add_theme_color_override("default_color", MENU_THEME.get_color("font_color", "Label"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _with_key_images(text: String) -> String:
	for key: String in KEY_TEXTURES:
		var texture: Texture2D = KEY_TEXTURES[key]
		var width := roundi(KEY_HEIGHT_PIXELS * texture.get_width() / float(texture.get_height()))
		var image_tag := (
			"[img=%dx%d]%s[/img]"
			% [
				width,
				KEY_HEIGHT_PIXELS,
				texture.resource_path,
			]
		)
		text = text.replace("[key=%s]" % key, image_tag)
	return text
