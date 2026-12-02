extends CanvasLayer
## Tutorial reuses inventory fonts and the existing dialogue paper/nameplate.

signal dialogue_finished
signal speech_changed(active: bool)

const MENU_THEME := preload("res://gameplay/inventory/menu/inventory_menu_theme.tres")
const PAPER := preload("res://dialog/ui/dialogue_paper.tres")
const NAMEPLATE := preload("res://dialog/ui/dialogue_nameplate.tres")
const MOUSE_LEFT := preload("res://assets/ui/HUD_Fox/mouse_left.svg")
const EYES := preload("res://gameplay/npcs/pico/waking_eyes.gdshader")
const TYPE_SPEED := 42.0
const KEY_HEIGHT_PIXELS := 30
const KEY_TEXTURES := {
	"w": preload("res://assets/ui/HUD_Fox/Keys/key_w.svg"),
	"a": preload("res://assets/ui/HUD_Fox/Keys/key_a.svg"),
	"s": preload("res://assets/ui/HUD_Fox/Keys/key_s.svg"),
	"d": preload("res://assets/ui/HUD_Fox/Keys/key_d.svg"),
	"r": preload("res://assets/ui/HUD_Fox/Keys/key_r.svg"),
	"f": preload("res://assets/ui/HUD_Fox/Keys/key_f.svg"),
	"shift": preload("res://assets/ui/HUD_Fox/Keys/key_shift.svg"),
	"tab": preload("res://assets/ui/HUD_Fox/Keys/key_tab.svg"),
	"enter": preload("res://assets/ui/HUD_Fox/Keys/key_enter.svg"),
	"mouse_left": MOUSE_LEFT,
}

var talking := false
var _lines: PackedStringArray = []
var _line_index := 0
var _letters := 0.0
var _dialogue: PanelContainer
var _body: RichTextLabel
var _objective: RichTextLabel
var _reminder: RichTextLabel
var _eyes: ColorRect
var _root: Control
var _speech_active := false
var _reminder_speech_seconds := 0.0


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
	_eyes = ColorRect.new()
	_root.add_child(_eyes)
	_eyes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_eyes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = EYES
	_eyes.material = material


func _process(delta: float) -> void:
	if talking:
		_letters += delta * TYPE_SPEED
		_body.visible_characters = int(_letters)
		_set_speech_active(_letters < _body.get_total_character_count())
	elif _reminder_speech_seconds > 0.0:
		_reminder_speech_seconds = maxf(0.0, _reminder_speech_seconds - delta)
		_set_speech_active(_reminder_speech_seconds > 0.0)


func _input(event: InputEvent) -> void:
	if not talking or get_tree().paused:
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
		dialogue_finished.emit()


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


func _set_eye_open(value: float) -> void:
	(_eyes.material as ShaderMaterial).set_shader_parameter("openness", value)


func _set_eye_haze(value: float) -> void:
	(_eyes.material as ShaderMaterial).set_shader_parameter("haze", value)


func say(lines: PackedStringArray) -> void:
	_lines = lines
	_line_index = 0
	talking = true
	_reminder.text = ""
	_reminder_speech_seconds = 0.0
	_dialogue.show()
	_show_line()


func set_objective(title: String, instruction: String) -> void:
	_objective.text = _with_key_images(title + "\n" + instruction)
	_reminder.text = ""
	_reminder_speech_seconds = 0.0
	if not talking:
		_set_speech_active(false)


func remind(text: String) -> void:
	_reminder.text = _with_key_images("Pico: " + text)
	_reminder_speech_seconds = _reminder.get_total_character_count() / TYPE_SPEED
	_set_speech_active(not text.is_empty())


func _show_line() -> void:
	_body.text = _with_key_images(_lines[_line_index])
	_letters = 0.0
	_body.visible_characters = 0
	_set_speech_active(true)


func _set_speech_active(active: bool) -> void:
	if active == _speech_active:
		return
	_speech_active = active
	speech_changed.emit(active)


func _build_objective() -> void:
	var panel := PanelContainer.new()
	_root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left = -410.0
	panel.offset_right = -24.0
	panel.offset_top = 24.0
	panel.add_theme_stylebox_override("panel", PAPER)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := VBoxContainer.new()
	panel.add_child(column)
	_objective = _rich_label(22)
	column.add_child(_objective)
	_objective.custom_minimum_size.x = 290.0
	_reminder = _rich_label(18)
	_reminder.modulate = Color("c59c87")
	column.add_child(_reminder)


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
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_body)
	var advance := HBoxContainer.new()
	advance.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(advance)
	var mouse := TextureRect.new()
	mouse.texture = MOUSE_LEFT
	mouse.custom_minimum_size = Vector2(24, 30)
	mouse.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mouse.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	advance.add_child(mouse)
	var hint := _rich_label(18)
	hint.text = _with_key_images("Continue  /  [key=enter]")
	hint.custom_minimum_size.x = 142.0
	advance.add_child(hint)
	_dialogue.hide()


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
