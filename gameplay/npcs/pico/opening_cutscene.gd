extends CanvasLayer
## Opening comic played once before Foxy wakes on the shore: twelve panels laid out like manga
## pages, narrated in subtitles. Click, Space or Enter shows the next beat; Escape skips all.
## Add it while the loading screen still covers the room, so that its pictures are read by then;
## it stays hidden until `play()`.
## Script: docs/lore/FOXY_PIRATE_OPENING_CUTSCENE_2026-12-18.md.

signal finished

enum Effect { NONE, KRAKEN_DIM, KRAKEN_REVEAL, YEARS_LATER, STORM, DREAM_LIGHT, VISION }

const UI_FONTS := preload("res://ui/shared/ui_fonts.gd")
const UI_STYLES := preload("res://ui/shared/ui_styles.gd")
const THUNDER := preload("res://assets/audio/world/thunder_crack.wav")
const STORM_SOUND := preload("res://assets/audio/world/blubberbeard_storm.wav")
const SEEN_FLAG := &"opening_cutscene_seen"
const ART_DIR := "res://assets/sprites/cutscenes/opening/"
const HINT_KEY := "OPENING_CUTSCENE_HINT"
const SKIP_SIZE_PIXELS := Vector2(170.0, 60.0)
const SKIP_MARGIN_PIXELS := 24.0
const SKIP_FONT_SIZE := 24
const SKIP_ICON_PIXELS := 30
const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")
const FOXY_NAME := "Foxy"
## Above the tutorial UI (12) and the HUD, below the pause menu (30) and scene loading (128).
const CANVAS_LAYER := 25
const PAGE_COLOR := Color("140e13")
const FRAME_COLOR := Color("f2e4c4")
const SHADOW_COLOR := Color(0.0, 0.0, 0.0, 0.6)
const NARRATION_COLOR := Color("f4ead2")
const SPEAKER_COLOR := Color("e8c07a")
const SUBTITLE_BACK_COLOR := Color(0.03, 0.02, 0.04, 0.82)
const FRAME_WIDTH_PIXELS := 5
const SHADOW_SIZE_PIXELS := 14
const SUBTITLE_FONT_SIZE := 30
const SPEAKER_FONT_SIZE := 28
const TITLE_FONT_SIZE := 72
const HINT_FONT_SIZE := 20
const SUBTITLE_WIDTH_RATIO := 0.8
## Narrower on touch, so the larger text stays clear of the Skip button.
const TOUCH_SUBTITLE_WIDTH_RATIO := 0.68
const SUBTITLE_BOTTOM_MARGIN_PIXELS := 28.0
const SUBTITLE_PADDING_PIXELS := Vector2(28.0, 14.0)
const HINT_MARGIN_PIXELS := Vector2(24.0, 18.0)
const PANEL_IN_SECONDS := 0.45
const PANEL_IN_SCALE := 0.94
const PAGE_OUT_SECONDS := 0.45
const SUBTITLE_FADE_SECONDS := 0.25
const DRIFT_START_SCALE := 1.06
const DRIFT_END_SCALE := 1.14
const DRIFT_SECONDS := 10.0
const READ_BASE_SECONDS := 1.0
const READ_SECONDS_PER_CHARACTER := 0.032
const READ_MIN_SECONDS := 1.9
const READ_MAX_SECONDS := 4.6
## Ignores presses left over from the loading screen or the New Game click.
const INPUT_GUARD_SECONDS := 0.6
const SKIP_FADE_SECONDS := 0.5
const WHITE_OUT_SECONDS := 1.6
const REVEAL_SECONDS := 1.2
const KRAKEN_DIM_BRIGHTNESS := 0.18
const KRAKEN_DIM_END_BRIGHTNESS := 0.32
const KRAKEN_REVEAL_SECONDS := 1.1
const FLASH_ALPHA := 0.7
const FLASH_SECONDS := 0.6
const THUNDER_VOLUME_DB := -4.0
const STORM_VOLUME_DB := -8.0
## F11: the storm drowns out as Foxy sinks instead of stopping at once.
const STORM_FADE_SECONDS := 1.8
const SILENT_DB := -40.0
const SHAKE_PIXELS := 10.0
const SHAKE_SECONDS := 2.4
const SHAKE_STEPS := 24
const DREAM_START_BRIGHTNESS := 0.55
const DREAM_TINT := Color(1.15, 1.08, 0.92)
const VISION_IN_SECONDS := 1.4
const YEARS_LATER_SECONDS := 2.4
const TITLE_FADE_SECONDS := 0.6
const FULL := Rect2(0.0, 0.0, 1.0, 1.0)
## Two staggered panels per page, read top-left to bottom-right like a comic strip.
const UPPER_LEFT := Rect2(0.03, 0.04, 0.46, 0.36)
const LOWER_RIGHT := Rect2(0.30, 0.42, 0.67, 0.36)
const TOP_WIDE := Rect2(0.03, 0.04, 0.50, 0.36)
const TOP_NARROW := Rect2(0.55, 0.04, 0.42, 0.36)
const BOTTOM_NARROW := Rect2(0.03, 0.42, 0.31, 0.36)
const BOTTOM_WIDE := Rect2(0.36, 0.42, 0.61, 0.36)
const DREAM_RECT := Rect2(0.29, 0.12, 0.42, 0.5)
const BEATS: Array[Dictionary] = [
	{"page": 1, "art": "intro_island_discovery", "rect": TOP_WIDE, "text": "OPENING_NARRATION_01"},
	{"page": 1, "art": "intro_island_festival", "rect": TOP_NARROW, "text": "OPENING_NARRATION_02"},
	{
		"page": 1,
		"art": "intro_island_prayer",
		"rect": BOTTOM_NARROW,
		"text": "OPENING_NARRATION_03"
	},
	{"page": 1, "art": "intro_mist_outbreak", "rect": BOTTOM_WIDE, "text": "OPENING_NARRATION_04"},
	{"page": 2, "art": "intro_survivor_ship", "rect": UPPER_LEFT, "text": "OPENING_NARRATION_05"},
	{"page": 2, "art": "intro_tavern_rumor", "rect": LOWER_RIGHT, "text": "OPENING_NARRATION_06"},
	{
		"page": 3,
		"art": "intro_kraken_legend",
		"rect": FULL,
		"text": "OPENING_NARRATION_07",
		"effect": Effect.KRAKEN_DIM,
	},
	{"page": 3, "text": "OPENING_NARRATION_08", "effect": Effect.KRAKEN_REVEAL},
	{"page": 4, "text": "OPENING_YEARS_LATER", "effect": Effect.YEARS_LATER},
	{
		"page": 5,
		"art": "intro_foxy_map",
		"rect": UPPER_LEFT,
		"text": "OPENING_FOXY_01",
		"foxy": true
	},
	{
		"page": 5,
		"art": "intro_foxy_departure",
		"rect": LOWER_RIGHT,
		"text": "OPENING_FOXY_02",
		"foxy": true,
	},
	{
		"page": 6,
		"art": "intro_whirlpool",
		"rect": FULL,
		"text": "OPENING_FOXY_03",
		"foxy": true,
		"effect": Effect.STORM,
	},
	{
		"page": 7,
		"art": "intro_foxy_dreaming",
		"rect": DREAM_RECT,
		"text": "OPENING_FOXY_04",
		"foxy": true,
		"effect": Effect.DREAM_LIGHT,
	},
	{
		"page": 8,
		"art": "intro_island_vision",
		"rect": FULL,
		"text": "OPENING_FOXY_05",
		"foxy": true,
		"effect": Effect.VISION,
		"min_seconds": 4.5,
	},
]

var _beat_index := -1
var _beat_seconds_left := 0.0
var _elapsed_seconds := 0.0
var _page := 0
var _ending := false
## A page turn is under way; presses wait so panels never appear out of order.
var _turning_page := false
var _subtitle_key := ""
## Pictures asked for and not shown yet.
var _requested_art: Array[String] = []
var _current_art: Control
## The slow tint of the current panel; the next beat stops it so two tweens never fight.
var _tint_tween: Tween
var _storm_voice: AudioStreamPlayer
var _root: Control
var _stage: Control
var _subtitle_box: PanelContainer
var _speaker: Label
var _subtitle: Label
var _title: Label
var _hint: Label
var _skip_button: Button
var _flash: ColorRect
var _veil: ColorRect

@onready var _audio := get_node("/root/AudioManager")


static func has_played(manager: Node) -> bool:
	return manager.has_story_flag(SEEN_FLAG)


static func mark_played(manager: Node) -> void:
	manager.set_story_flag(SEEN_FLAG)


func _ready() -> void:
	layer = CANVAS_LAYER
	hide()
	set_process(false)
	set_process_input(false)
	_build()
	_request_art()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_hint.text = tr(_hint_key())
		if not _subtitle_key.is_empty():
			_subtitle.text = tr(_subtitle_key)


func _process(delta: float) -> void:
	_elapsed_seconds += delta
	if _ending:
		return
	_beat_seconds_left -= delta
	if _beat_seconds_left <= 0.0:
		_next_beat()


## Every press is held here until the comic is gone, so none reaches the waking lines below.
func _input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	# A finger also arrives as an emulated click; only the touch itself turns the page.
	if mouse != null and mouse.device == InputEvent.DEVICE_ID_EMULATION:
		get_viewport().set_input_as_handled()
		return
	var touch := event as InputEventScreenTouch
	var skip := event.is_action(&"ui_cancel") or _is_on_skip(touch, mouse)
	var advance := (
		event.is_action(&"ui_accept")
		or event.is_action(&"dialogic_default_action")
		or (mouse != null and mouse.button_index == MOUSE_BUTTON_LEFT)
		or touch != null
	)
	if not skip and not advance:
		return
	get_viewport().set_input_as_handled()
	if _ending or not event.is_pressed() or event.is_echo():
		return
	if _elapsed_seconds < INPUT_GUARD_SECONDS:
		return
	if skip:
		_skip()
	elif not _turning_page:
		_next_beat()


func _is_on_skip(touch: InputEventScreenTouch, mouse: InputEventMouseButton) -> bool:
	if _skip_button == null or (touch == null and mouse == null):
		return false
	var point := touch.position if touch != null else mouse.position
	return _skip_button.get_global_rect().has_point(point)


func _exit_tree() -> void:
	_stop_storm()
	# A request that nobody collects would keep its picture in memory for good.
	for art: String in _requested_art.duplicate():
		_take_art(art)


func play() -> void:
	add_to_group("mobile_cutscene_ui")
	show()
	set_process(true)
	set_process_input(true)
	_next_beat()


func _next_beat() -> void:
	_beat_index += 1
	if _beat_index >= BEATS.size():
		_finish()
		return
	_play_beat(BEATS[_beat_index])


func _play_beat(beat: Dictionary) -> void:
	if beat.get("effect", Effect.NONE) == Effect.DREAM_LIGHT:
		_fade_storm()
	else:
		_stop_storm()
	_hide_subtitle()
	var delay := 0.0
	var page: int = beat["page"]
	if page != _page:
		_page = page
		delay = _clear_page()
	var effect: Effect = beat.get("effect", Effect.NONE)
	var read_seconds := _read_seconds(tr(beat["text"]))
	if effect == Effect.YEARS_LATER:
		read_seconds = YEARS_LATER_SECONDS
	read_seconds = maxf(read_seconds, beat.get("min_seconds", 0.0))
	# The subtitle fades in with the panel, so reading starts as the panel appears.
	_beat_seconds_left = delay + read_seconds
	if delay <= 0.0:
		_show_beat(beat)
		return
	_turning_page = true
	var wait := create_tween()
	wait.tween_interval(delay)
	wait.tween_callback(_show_beat.bind(beat))


func _show_beat(beat: Dictionary) -> void:
	_turning_page = false
	if _ending:
		return
	if _tint_tween != null:
		_tint_tween.kill()
	var effect: Effect = beat.get("effect", Effect.NONE)
	if beat.has("art"):
		_current_art = _add_panel(beat["art"], beat["rect"], effect)
	match effect:
		Effect.YEARS_LATER:
			_show_title(beat["text"])
			return
		Effect.KRAKEN_DIM:
			_set_brightness(KRAKEN_DIM_BRIGHTNESS, _current_art)
			_tint_tween = _tween_on(_current_art)
			_tint_tween.tween_method(
				_set_brightness.bind(_current_art),
				KRAKEN_DIM_BRIGHTNESS,
				KRAKEN_DIM_END_BRIGHTNESS,
				_beat_seconds_left
			)
		Effect.KRAKEN_REVEAL:
			_reveal_kraken()
		Effect.STORM:
			_play_sound(THUNDER, THUNDER_VOLUME_DB)
			_storm_voice = _play_sound(STORM_SOUND, STORM_VOLUME_DB)
			_shake_stage()
		Effect.DREAM_LIGHT:
			_tint_tween = _tween_on(_current_art)
			_tint_tween.tween_method(
				_set_tint.bind(_current_art),
				Color.WHITE * DREAM_START_BRIGHTNESS,
				DREAM_TINT,
				_beat_seconds_left
			)
	_show_subtitle(beat["text"], beat.get("foxy", false))


func _add_panel(art: String, rect: Rect2, effect: Effect) -> Control:
	var full_screen := rect == FULL
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(holder)
	_anchor(holder, rect)
	if not full_screen:
		holder.add_child(_frame_panel(true))
	var clip := Control.new()
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(clip)
	clip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var picture := TextureRect.new()
	picture.name = "Picture"
	picture.texture = _take_art(art)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_keep_pivot_centered(picture)
	_keep_pivot_centered(holder)
	if not full_screen:
		holder.add_child(_frame_panel(false))
	picture.scale = Vector2.ONE * DRIFT_START_SCALE
	var drift := picture.create_tween()
	drift.tween_property(picture, "scale", Vector2.ONE * DRIFT_END_SCALE, DRIFT_SECONDS)
	var in_seconds := VISION_IN_SECONDS if effect == Effect.VISION else PANEL_IN_SECONDS
	holder.modulate.a = 0.0
	holder.scale = Vector2.ONE * (1.0 if full_screen else PANEL_IN_SCALE)
	var entrance := holder.create_tween().set_parallel().set_trans(Tween.TRANS_BACK)
	entrance.set_ease(Tween.EASE_OUT)
	entrance.tween_property(holder, "modulate:a", 1.0, in_seconds)
	entrance.tween_property(holder, "scale", Vector2.ONE, in_seconds)
	return holder


## The back panel casts the shadow; the front one draws the border over the picture.
func _frame_panel(back: bool) -> Panel:
	var style := StyleBoxFlat.new()
	if back:
		style.bg_color = PAGE_COLOR
		style.shadow_color = SHADOW_COLOR
		style.shadow_size = SHADOW_SIZE_PIXELS
	else:
		style.draw_center = false
		style.border_color = FRAME_COLOR
		style.set_border_width_all(FRAME_WIDTH_PIXELS)
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return panel


## Fades out every panel on the page; returns how long the next panel should wait.
func _clear_page() -> float:
	_title.hide()
	var panels := _stage.get_children()
	if panels.is_empty():
		return 0.0
	_current_art = null
	for panel: Node in panels:
		var fade := create_tween()
		fade.tween_property(panel, "modulate:a", 0.0, PAGE_OUT_SECONDS)
		fade.tween_callback(panel.queue_free)
	return PAGE_OUT_SECONDS


func _reveal_kraken() -> void:
	if is_instance_valid(_current_art):
		_tint_tween = _tween_on(_current_art)
		_tint_tween.tween_method(
			_set_brightness.bind(_current_art),
			KRAKEN_DIM_END_BRIGHTNESS,
			1.0,
			KRAKEN_REVEAL_SECONDS
		)
	_flash.color.a = FLASH_ALPHA
	var flash := create_tween()
	flash.tween_property(_flash, "color:a", 0.0, FLASH_SECONDS)
	_play_sound(THUNDER, THUNDER_VOLUME_DB)


func _shake_stage() -> void:
	var shake := create_tween()
	var step_seconds := SHAKE_SECONDS / SHAKE_STEPS
	for step in SHAKE_STEPS:
		var strength := SHAKE_PIXELS * (1.0 - float(step) / SHAKE_STEPS)
		var offset := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * strength
		shake.tween_property(_stage, "position", offset, step_seconds)
	shake.tween_property(_stage, "position", Vector2.ZERO, step_seconds)


func _show_title(key: String) -> void:
	_title.text = tr(key)
	_title.modulate.a = 0.0
	_title.show()
	var fade := create_tween()
	fade.tween_property(_title, "modulate:a", 1.0, TITLE_FADE_SECONDS)
	fade.tween_interval(YEARS_LATER_SECONDS - TITLE_FADE_SECONDS * 2.0)
	fade.tween_property(_title, "modulate:a", 0.0, TITLE_FADE_SECONDS)


func _show_subtitle(key: String, foxy: bool) -> void:
	_subtitle_key = key
	_subtitle.text = tr(key)
	_speaker.visible = foxy
	_subtitle_box.modulate.a = 0.0
	_subtitle_box.show()
	var fade := create_tween()
	fade.tween_property(_subtitle_box, "modulate:a", 1.0, SUBTITLE_FADE_SECONDS)


func _hide_subtitle() -> void:
	_subtitle_key = ""
	_subtitle_box.hide()


func _skip() -> void:
	_ending = true
	_stop_storm()
	var fade := create_tween()
	fade.tween_property(_root, "modulate:a", 0.0, SKIP_FADE_SECONDS)
	fade.tween_callback(_close)


## Light floods the dream, then the white lifts onto Foxy's closed eyes beneath this layer.
func _finish() -> void:
	_ending = true
	_hide_subtitle()
	_hint.hide()
	_veil.show()
	var white_out := create_tween()
	white_out.tween_property(_veil, "color:a", 1.0, WHITE_OUT_SECONDS)
	white_out.tween_callback(_stage.hide)
	white_out.tween_callback(_page_back_hide)
	white_out.tween_property(_root, "modulate:a", 0.0, REVEAL_SECONDS)
	white_out.tween_callback(_close)


func _page_back_hide() -> void:
	(_root.get_node("PageBack") as CanvasItem).hide()


func _close() -> void:
	finished.emit()
	queue_free()


func _stop_storm() -> void:
	if is_instance_valid(_storm_voice) and _storm_voice.stream == STORM_SOUND:
		_storm_voice.stop()
	_storm_voice = null


func _fade_storm() -> void:
	if not is_instance_valid(_storm_voice) or _storm_voice.stream != STORM_SOUND:
		return
	var voice := _storm_voice
	_storm_voice = null
	var fade := voice.create_tween()
	fade.tween_property(voice, "volume_db", SILENT_DB, STORM_FADE_SECONDS)
	fade.tween_callback(_stop_if_storm.bind(voice))


## The pooled voice may already be playing another sound by the time the fade ends.
func _stop_if_storm(voice: AudioStreamPlayer) -> void:
	if voice.stream == STORM_SOUND:
		voice.stop()


func _play_sound(stream: AudioStream, volume_db: float) -> AudioStreamPlayer:
	if not is_instance_valid(_audio):
		return null
	return _audio.play_sfx(stream, volume_db)


## Bound to the panel, so turning the page cannot leave a tween calling into a freed panel.
func _tween_on(target: Control) -> Tween:
	return create_tween().bind_node(target)


func _read_seconds(text: String) -> float:
	var seconds := READ_BASE_SECONDS + text.length() * READ_SECONDS_PER_CHARACTER
	return clampf(seconds, READ_MIN_SECONDS, READ_MAX_SECONDS)


## Without threads (Web) a request returns only once its picture is read, so each picture gets a
## frame of its own.
func _request_art() -> void:
	for beat: Dictionary in BEATS:
		if not beat.has("art"):
			continue
		ResourceLoader.load_threaded_request(_art_path(beat["art"]), "Texture2D")
		_requested_art.append(beat["art"])
		if not OS.has_feature("threads"):
			await get_tree().process_frame


## Pages do not come back, so only the panel holds a picture from here on.
func _take_art(art: String) -> Texture2D:
	if not _requested_art.has(art):
		return load(_art_path(art)) as Texture2D
	_requested_art.erase(art)
	return ResourceLoader.load_threaded_get(_art_path(art)) as Texture2D


func _art_path(art: String) -> String:
	return ART_DIR + art + ".webp"


func _set_brightness(value: float, target: Control) -> void:
	_set_tint(Color(value, value, value), target)


func _set_tint(tint: Color, target: Control) -> void:
	if is_instance_valid(target):
		target.modulate = Color(tint.r, tint.g, tint.b, target.modulate.a)


func _anchor(control: Control, rect: Rect2) -> void:
	control.anchor_left = rect.position.x
	control.anchor_top = rect.position.y
	control.anchor_right = rect.end.x
	control.anchor_bottom = rect.end.y
	control.offset_left = 0.0
	control.offset_top = 0.0
	control.offset_right = 0.0
	control.offset_bottom = 0.0


func _keep_pivot_centered(control: Control) -> void:
	control.resized.connect(func() -> void: control.pivot_offset = control.size * 0.5)


func _build() -> void:
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var back := ColorRect.new()
	back.name = "PageBack"
	back.color = PAGE_COLOR
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_stage)
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash = _full_rect_color(Color(1.0, 1.0, 1.0, 0.0))
	_build_title()
	_build_subtitle()
	_build_hint()
	if TOUCH_UI.enabled():
		_build_skip_button()
	_veil = _full_rect_color(Color(1.0, 1.0, 1.0, 0.0))
	_veil.hide()


func _full_rect_color(color: Color) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = color
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return rect


func _build_title() -> void:
	_title = Label.new()
	_title.add_theme_font_override("font", UI_FONTS.TITLE)
	_title.add_theme_font_size_override("font_size", TITLE_FONT_SIZE)
	_title.add_theme_color_override("font_color", NARRATION_COLOR)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_root.add_child(_title)
	_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title.hide()


func _build_subtitle() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = SUBTITLE_BACK_COLOR
	style.set_corner_radius_all(10)
	style.content_margin_left = SUBTITLE_PADDING_PIXELS.x
	style.content_margin_right = SUBTITLE_PADDING_PIXELS.x
	style.content_margin_top = SUBTITLE_PADDING_PIXELS.y
	style.content_margin_bottom = SUBTITLE_PADDING_PIXELS.y
	_subtitle_box = PanelContainer.new()
	_subtitle_box.add_theme_stylebox_override("panel", style)
	_subtitle_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_subtitle_box)
	var ratio := TOUCH_SUBTITLE_WIDTH_RATIO if TOUCH_UI.enabled() else SUBTITLE_WIDTH_RATIO
	var side := (1.0 - ratio) * 0.5
	_subtitle_box.anchor_left = side
	_subtitle_box.anchor_right = 1.0 - side
	_subtitle_box.anchor_top = 1.0
	_subtitle_box.anchor_bottom = 1.0
	_subtitle_box.offset_bottom = -SUBTITLE_BOTTOM_MARGIN_PIXELS
	_subtitle_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle_box.add_child(lines)
	_speaker = Label.new()
	_speaker.text = FOXY_NAME
	_speaker.add_theme_font_override("font", UI_FONTS.TITLE)
	var grow := UI_STYLES.dialogue_scale()
	_speaker.add_theme_font_size_override("font_size", roundi(SPEAKER_FONT_SIZE * grow))
	_speaker.add_theme_color_override("font_color", SPEAKER_COLOR)
	lines.add_child(_speaker)
	_subtitle = Label.new()
	_subtitle.add_theme_font_override("font", UI_FONTS.BODY)
	_subtitle.add_theme_font_size_override("font_size", roundi(SUBTITLE_FONT_SIZE * grow))
	_subtitle.add_theme_color_override("font_color", NARRATION_COLOR)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lines.add_child(_subtitle)
	_subtitle_box.hide()


func _build_hint() -> void:
	_hint = Label.new()
	_hint.text = tr(_hint_key())
	_hint.add_theme_font_override("font", UI_FONTS.BODY)
	_hint.add_theme_font_size_override("font_size", HINT_FONT_SIZE)
	_hint.add_theme_color_override("font_color", Color(NARRATION_COLOR, 0.75))
	_hint.add_theme_color_override("font_outline_color", Color.BLACK)
	_hint.add_theme_constant_override("outline_size", 6)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(_hint)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hint.offset_right = -HINT_MARGIN_PIXELS.x
	_hint.offset_top = HINT_MARGIN_PIXELS.y


func _hint_key() -> StringName:
	return TOUCH_UI.key(HINT_KEY)


func _build_skip_button() -> void:
	_skip_button = Button.new()
	_skip_button.text = "MOBILE_SKIP"
	_skip_button.icon = TOUCH_UI.BACK_ICON
	_skip_button.focus_mode = Control.FOCUS_NONE
	_skip_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skip_button.add_theme_font_override("font", UI_FONTS.BODY)
	_skip_button.add_theme_font_size_override("font_size", SKIP_FONT_SIZE)
	_skip_button.add_theme_constant_override("icon_max_width", SKIP_ICON_PIXELS)
	_root.add_child(_skip_button)
	_skip_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_skip_button.offset_right = -SKIP_MARGIN_PIXELS
	_skip_button.offset_bottom = -SKIP_MARGIN_PIXELS
	_skip_button.offset_left = -SKIP_MARGIN_PIXELS - SKIP_SIZE_PIXELS.x
	_skip_button.offset_top = -SKIP_MARGIN_PIXELS - SKIP_SIZE_PIXELS.y
