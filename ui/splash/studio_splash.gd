extends Control
## Boot scene: the studio logo dashes in, blinks, and the studio name decodes under it. Any key,
## click or pad button skips ahead. It leads to the main menu and never plays again that run.

const ARRIVAL_RENDER := preload("res://core/utils/arrival_render.gd")
const STEPPED_SCENE_READER := preload("res://core/autoload/stepped_scene_reader.gd")
const DASH_SOUND: AudioStream = preload("res://assets/audio/combat/dash.wav")
const ARRIVE_SOUND: AudioStream = preload("res://assets/audio/ui/charm_reveal.wav")
const BLINK_SOUND: AudioStream = preload("res://assets/audio/ui/studio_blink.wav")
const DASH_VOLUME_DB := -4.0
const ARRIVE_VOLUME_DB := -10.0
const BLINK_VOLUME_DB := -8.0
## One entry per blink; the second chirps higher so the pair reads as "blink-blink".
const BLINK_PITCHES: Array[float] = [1.0, 1.18]

const STUDIO_NAME := "MEOWGABYTE"
const SCRAMBLE_GLYPHS := "01#$%&<>/=+*"
const NAME_FONT_SIZE := 44
const NAME_EMBOLDEN := 0.9
const NAME_LETTER_GAP_PIXELS := 8.0
const NAME_RISE_PIXELS := 18.0
const SCRAMBLE_STEPS_PER_SECOND := 24.0
## Share of a letter's reveal during which it still shows random glyphs.
const SCRAMBLE_SHARE := 0.65

## Enough for the renderer to draw the logo and set up its shader, too little to see.
const UNSEEN_ALPHA := 0.01
## On the Web shaders are set up in the background, and what needs one is left out until then.
const LOGO_SHADER_WAIT_SECONDS := 1.5
const MENU_SHADER_WAIT_SECONDS := 5.0
## Without threads: how long one frame reads files of the menu while the logo holds still.
const READ_STEP_MSEC := 12
const START_DELAY_SECONDS := 0.2
const DASH_SECONDS := 0.55
const DASH_FADE_SECONDS := 0.18
const DASH_DISTANCE_PIXELS := 620.0
const DASH_SMEAR := 0.16
const DASH_SPLIT := 0.022
const DASH_STRETCH := Vector2(1.18, 0.9)
const LANDING_SQUASH := Vector2(0.9, 1.1)
const SETTLE_SECONDS := 0.5
const NAME_LETTER_STAGGER_SECONDS := 0.06
const NAME_LETTER_SECONDS := 0.3
const BLINK_DELAY_SECONDS := 0.75
const BLINK_HALF_SECONDS := 0.07
const BLINK_GAP_SECONDS := 0.12
const HOLD_SECONDS := 0.9
const FADE_OUT_SECONDS := 0.4
const MENU_REVEAL_SECONDS := 0.45
## Above the main menu and its effect layers while the black cover lifts.
const COVER_LAYER := 100

@export_file("*.tscn") var next_scene: String = "res://ui/main_menu/main_menu.tscn"

var _font := FontVariation.new()
var _name_clock_seconds := -1.0
var _timeline: Tween
var _leaving := false
## Without threads: holds the files of the menu until it opens.
var _reader: STEPPED_SCENE_READER

@onready var _content: Control = $Content
@onready var _logo: TextureRect = $Content/Logo
@onready var _name: Control = $Content/StudioName
@onready var _logo_material := _logo.material as ShaderMaterial


func _ready() -> void:
	_font.base_font = ThemeDB.fallback_font
	_font.variation_embolden = NAME_EMBOLDEN
	_name.draw.connect(_draw_name)
	_logo.offset_transform_enabled = true
	_logo.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	_logo.modulate.a = UNSEEN_ALPHA
	_logo.offset_transform_position = Vector2(-DASH_DISTANCE_PIXELS, 0.0)
	_logo.offset_transform_scale = DASH_STRETCH
	# Without threads (Web) the request would block here; see _read_next_scene().
	if OS.has_feature("threads"):
		BackgroundSceneLoader.request(next_scene)
	await ARRIVAL_RENDER.wait_until_drawable(get_tree(), LOGO_SHADER_WAIT_SECONDS)
	if not _leaving:
		_play()


func _process(delta: float) -> void:
	if _name_clock_seconds >= 0.0:
		_name_clock_seconds += delta
		_name.queue_redraw()


func _input(event: InputEvent) -> void:
	var pressed := (
		event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton
	)
	if not pressed or not event.is_pressed() or event.is_echo():
		return
	# Consumed so the same press does not also dismiss the menu's landing page.
	get_viewport().set_input_as_handled()
	_leave()


func _play() -> void:
	_set_logo_parameter(DASH_SMEAR, &"smear")
	_set_logo_parameter(DASH_SPLIT, &"split")
	_timeline = create_tween()
	_timeline.tween_interval(START_DELAY_SECONDS)
	_timeline.tween_callback(_play_sound.bind(DASH_SOUND, DASH_VOLUME_DB))
	var dash := _timeline.tween_property(
		_logo, "offset_transform_position", Vector2.ZERO, DASH_SECONDS
	)
	dash.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_timeline.parallel().tween_property(_logo, "modulate:a", 1.0, DASH_FADE_SECONDS)
	_timeline.parallel().tween_method(
		_set_logo_parameter.bind(&"smear"), DASH_SMEAR, 0.0, DASH_SECONDS
	)
	_timeline.parallel().tween_method(
		_set_logo_parameter.bind(&"split"), DASH_SPLIT, 0.0, DASH_SECONDS
	)
	_timeline.tween_callback(_on_logo_landed)
	_timeline.tween_interval(BLINK_DELAY_SECONDS)
	for pitch: float in BLINK_PITCHES:
		_timeline.tween_callback(_play_sound.bind(BLINK_SOUND, BLINK_VOLUME_DB, pitch))
		_timeline.tween_method(_set_logo_parameter.bind(&"eye_open"), 1.0, 0.0, BLINK_HALF_SECONDS)
		_timeline.tween_method(_set_logo_parameter.bind(&"eye_open"), 0.0, 1.0, BLINK_HALF_SECONDS)
		_timeline.tween_interval(BLINK_GAP_SECONDS)
	_timeline.tween_callback(_read_next_scene)
	_timeline.tween_interval(HOLD_SECONDS)
	_timeline.tween_callback(_leave)


func _on_logo_landed() -> void:
	_name_clock_seconds = 0.0
	_play_sound(ARRIVE_SOUND, ARRIVE_VOLUME_DB)
	_logo.offset_transform_scale = LANDING_SQUASH
	var settle := create_tween().tween_property(
		_logo, "offset_transform_scale", Vector2.ONE, SETTLE_SECONDS
	)
	settle.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Without threads: reads the menu a few files at a time while nothing on the screen moves.
## Whatever is left when the splash ends is read on the black frame.
func _read_next_scene() -> void:
	if OS.has_feature("threads"):
		return
	_reader = STEPPED_SCENE_READER.new([next_scene])
	while not _leaving and not _reader.advance(READ_STEP_MSEC):
		await get_tree().process_frame


func _leave() -> void:
	if _leaving:
		return
	_leaving = true
	if _timeline != null:
		_timeline.kill()
	var fade := create_tween()
	fade.tween_property(_content, "modulate:a", 0.0, FADE_OUT_SECONDS)
	fade.tween_callback(_open_next_scene)


## A black cover stays on the root across the change, so the menu fades in instead of popping.
func _open_next_scene() -> void:
	var cover := CanvasLayer.new()
	cover.layer = COVER_LAYER
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_child(black)
	var tree := get_tree()
	tree.root.add_child(cover)
	var reveal := cover.create_tween()
	reveal.tween_property(black, "color:a", 0.0, MENU_REVEAL_SECONDS)
	reveal.tween_callback(cover.queue_free)
	reveal.pause()
	tree.scene_changed.connect(_lift_cover.bind(tree, reveal), CONNECT_ONE_SHOT)
	var error := ERR_CANT_OPEN
	if OS.has_feature("threads"):
		var scene := ResourceLoader.load_threaded_get(next_scene) as PackedScene
		if scene != null:
			error = tree.change_scene_to_packed(scene)
	else:
		error = tree.change_scene_to_file(next_scene)
	if error != OK:
		push_error("StudioSplash: cannot open '%s' (%s)." % [next_scene, error_string(error)])
		cover.queue_free()


## Static, because the splash is gone by the time the whole menu can be drawn.
static func _lift_cover(tree: SceneTree, reveal: Tween) -> void:
	await ARRIVAL_RENDER.wait_until_drawable(tree, MENU_SHADER_WAIT_SECONDS)
	reveal.play()


func _set_logo_parameter(value: float, parameter: StringName) -> void:
	_logo_material.set_shader_parameter(parameter, value)


func _play_sound(stream: AudioStream, volume_db: float, pitch := 1.0) -> void:
	get_node("/root/AudioManager").play_ui(stream, volume_db, pitch)


## Each letter rises into place, flickering through random glyphs before it settles.
func _draw_name() -> void:
	if _name_clock_seconds < 0.0:
		return
	var widths := PackedFloat32Array()
	var total := -NAME_LETTER_GAP_PIXELS
	for letter in STUDIO_NAME:
		var width := _font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_FONT_SIZE).x
		widths.append(width)
		total += width + NAME_LETTER_GAP_PIXELS
	var x := (_name.size.x - total) * 0.5
	var baseline := _font.get_ascent(NAME_FONT_SIZE)
	for index in STUDIO_NAME.length():
		var started := _name_clock_seconds - index * NAME_LETTER_STAGGER_SECONDS
		var progress := clampf(started / NAME_LETTER_SECONDS, 0.0, 1.0)
		if progress > 0.0:
			var glyph := STUDIO_NAME[index]
			if progress < SCRAMBLE_SHARE:
				var step := int(_name_clock_seconds * SCRAMBLE_STEPS_PER_SECOND) + index * 5
				glyph = SCRAMBLE_GLYPHS[step % SCRAMBLE_GLYPHS.length()]
			var rise := NAME_RISE_PIXELS * pow(1.0 - progress, 3.0)
			_font.draw_string(
				_name.get_canvas_item(),
				Vector2(x, baseline + rise),
				glyph,
				HORIZONTAL_ALIGNMENT_CENTER,
				widths[index],
				NAME_FONT_SIZE,
				Color(1.0, 1.0, 1.0, progress)
			)
		x += widths[index] + NAME_LETTER_GAP_PIXELS
