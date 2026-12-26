extends Control
## Curse announcement: an ink band tears open, heavy letters slam in, lightning and a
## shockwave burst outward, then it all drifts away. Cosmetic; gameplay timing stays in the stage.

signal finished

const UI_FONTS := preload("res://ui/shared/ui_fonts.gd")
const DESIGN_SIZE := Vector2(1000.0, 200.0)
const SCREEN_MARGIN := 30.0
const SCREEN_Y_RATIO := 0.7
const REVEAL_SECONDS := 0.85
const FADE_SECONDS := 0.45
const BAND_OPEN_SECONDS := 0.28
const IMPACT_SECONDS := 0.42
const SHAKE_SECONDS := 0.4
const SHAKE_PIXELS := 11.0
const SHAKE_SPEED := 67.0
const FLASH_SECONDS := 0.5
const FLASH_ALPHA := 0.42
const BAND_HALF_HEIGHT := 66.0
const BAND_ALPHA := 0.74
const BAND_SEGMENTS := 48
const BAND_TEAR_PIXELS := 7.0
const BAND_COLOR := Color(0.07, 0.015, 0.11)
const RULE_OFFSET := 55.0
const RULE_HALF_LENGTH := 470.0
const GEM_RADIUS := 9.0
const MOTE_COUNT := 46
const MOTE_REACH := Vector2(500.0, 105.0)
const MOTE_RISE := 62.0
const MOTE_SPEED := 0.31
const MOTE_ANGLE_STEP := 2.399963
const BURST_SECONDS := 0.9
const BOLT_SEGMENTS := 14
const BOLT_REACH := 540.0
const BOLT_JITTER := 24.0
const RING_RADIUS := Vector2(520.0, 150.0)
const RING_SEGMENTS := 72
## Extra weight for the thin English title font. The Vietnamese one is already heavy, and
## thickening it closes up the tone marks.
const ENGLISH_EMBOLDEN := 1.2

var _clock := 0.0
var _accent := Color("c77dff")
var _open := 0.0
var _reveal := 0.0
var _dissolve := 0.0

@onready var _panel: Control = $Panel
@onready var _lettering: BossCurseLettering = $Panel/Lettering
@onready var _mist: ColorRect = $Panel/Mist
@onready var _flash: ColorRect = $Flash


func _ready() -> void:
	get_viewport().size_changed.connect(_resize_banner)
	_resize_banner()
	modulate.a = 0.0
	_flash.modulate.a = 0.0


func _process(delta: float) -> void:
	_clock += delta
	_lettering.reveal = _reveal
	_lettering.dissolve = _dissolve
	_lettering.position = _get_shake()
	_flash.modulate.a = FLASH_ALPHA * maxf(0.0, 1.0 - _clock / FLASH_SECONDS)
	queue_redraw()


func _draw() -> void:
	var factor := _panel.scale.x
	var origin := _panel.position + DESIGN_SIZE * factor * 0.5
	draw_set_transform(origin + _get_shake() * factor * 0.5, 0.0, Vector2.ONE * factor)
	_draw_band()
	_draw_rules()
	_draw_burst()
	_draw_motes()
	draw_set_transform(Vector2.ZERO)


func play(_phase_title: String, subtitle: String, accent: Color, hold_seconds: float) -> void:
	_accent = Color("c77dff").lerp(accent, 0.35)
	_prepare_lettering(subtitle)
	_lettering.accent = _accent
	(_mist.material as ShaderMaterial).set_shader_parameter("mist_color", _accent)
	_flash.color = _accent.lightened(0.4)
	_clock = 0.0
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "modulate:a", 1.0, BAND_OPEN_SECONDS)
	var open := tween.tween_property(self, "_open", 1.0, BAND_OPEN_SECONDS)
	open.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "_reveal", 1.0, REVEAL_SECONDS)
	# Keep the original stage duration: reveal and hold together still last fade + hold.
	tween.chain().tween_interval(maxf(0.0, hold_seconds + FADE_SECONDS - REVEAL_SECONDS))
	tween.chain().tween_property(self, "_dissolve", 1.0, FADE_SECONDS)
	tween.parallel().tween_property(self, "_open", 0.0, FADE_SECONDS).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(self, "modulate:a", 0.0, FADE_SECONDS).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(func(): finished.emit())


## The frame kicks once as the last letters land.
func _get_shake() -> Vector2:
	var since := _clock - IMPACT_SECONDS
	if since < 0.0 or since > SHAKE_SECONDS:
		return Vector2.ZERO
	var power := SHAKE_PIXELS * pow(1.0 - since / SHAKE_SECONDS, 2.0)
	return Vector2(sin(since * SHAKE_SPEED), cos(since * SHAKE_SPEED * 1.31)) * power


## A torn ink stripe keeps the letters readable over any background.
func _draw_band() -> void:
	var half_width := get_viewport_rect().size.x / maxf(_panel.scale.x, 0.01) * 0.5
	var height := BAND_HALF_HEIGHT * _open
	for side: float in [-1.0, 1.0]:
		for index: int in BAND_SEGMENTS:
			var from := _get_band_edge(index, side, half_width, height)
			var to := _get_band_edge(index + 1, side, half_width, height)
			var from_alpha := _get_band_alpha(index)
			var to_alpha := _get_band_alpha(index + 1)
			if height < 1.0:
				continue
			draw_polygon(
				PackedVector2Array([Vector2(from.x, 0.0), Vector2(to.x, 0.0), to, from]),
				PackedColorArray(
					[
						Color(BAND_COLOR, from_alpha),
						Color(BAND_COLOR, to_alpha),
						Color(BAND_COLOR, to_alpha * 0.8),
						Color(BAND_COLOR, from_alpha * 0.8),
					]
				)
			)


func _get_band_edge(index: int, side: float, half_width: float, height: float) -> Vector2:
	var x := lerpf(-half_width, half_width, float(index) / BAND_SEGMENTS)
	var tear := sin(index * 7.31 + side * 2.0) + sin(index * 3.17)
	return Vector2(x, side * (height + tear * BAND_TEAR_PIXELS * 0.5 * _open))


func _get_band_alpha(index: int) -> float:
	return sin(PI * index / BAND_SEGMENTS) * BAND_ALPHA


func _draw_rules() -> void:
	var length := RULE_HALF_LENGTH * _open
	var bright := _accent.lightened(0.45)
	for y: float in [-RULE_OFFSET, RULE_OFFSET]:
		for side: float in [-1.0, 1.0]:
			var points := PackedVector2Array([Vector2(0.0, y), Vector2(side * length, y)])
			draw_polyline_colors(points, PackedColorArray([bright, Color(bright, 0.0)]), 2.0, true)
		_draw_diamond(Vector2(0.0, y), GEM_RADIUS * _open, bright)
		for side: float in [-1.0, 1.0]:
			_draw_diamond(Vector2(side * GEM_RADIUS * 2.6, y), GEM_RADIUS * 0.45 * _open, bright)


## One outward lightning pulse with a shockwave ring.
func _draw_burst() -> void:
	var burst := clampf((_clock - IMPACT_SECONDS * 0.5) / BURST_SECONDS, 0.0, 1.0)
	if burst <= 0.0 or burst >= 1.0:
		return
	var fade := 1.0 - burst
	var spread := 1.0 - fade * fade
	var ring := PackedVector2Array()
	for index: int in RING_SEGMENTS + 1:
		ring.append(Vector2.from_angle(TAU * index / RING_SEGMENTS) * RING_RADIUS * spread)
	draw_polyline(ring, Color(_accent.lightened(0.3), fade * 0.6), 1.0 + fade * 5.0, true)
	var flicker := floorf(_clock * 24.0)
	for side: float in [-1.0, 1.0]:
		var points := PackedVector2Array()
		for index: int in BOLT_SEGMENTS + 1:
			var along := float(index) / BOLT_SEGMENTS
			var jitter := sin(index * 13.7 + flicker * 5.1 + side) * BOLT_JITTER * sin(along * PI)
			points.append(Vector2(side * along * BOLT_REACH * spread, jitter))
		draw_polyline(points, Color(_accent, fade * 0.25), 12.0, true)
		draw_polyline(points, Color(_accent.lightened(0.6), fade), 2.0, true)


func _draw_motes() -> void:
	for index: int in MOTE_COUNT:
		var angle := float(index) * MOTE_ANGLE_STEP
		var progress := fmod(_clock * MOTE_SPEED + float(index) / MOTE_COUNT, 1.0)
		var point := Vector2(cos(angle), sin(angle)) * MOTE_REACH * (0.35 + progress * 0.65)
		point.y -= progress * MOTE_RISE
		var tint := _accent.lightened(0.35)
		tint.a = sin(progress * PI) * 0.75 * _open
		_draw_diamond(point, 1.5 + float(index % 3), tint)


func _draw_diamond(center: Vector2, radius: float, color: Color) -> void:
	if radius < 0.5:
		return
	draw_colored_polygon(
		PackedVector2Array(
			[
				center + Vector2(0.0, -radius * 1.4),
				center + Vector2(radius, 0.0),
				center + Vector2(0.0, radius * 1.4),
				center + Vector2(-radius, 0.0),
			]
		),
		color
	)


## Shows the letters of all `subtitles` for as long as the banner lives. The loading screen draws it
## behind its cover, so that its shader and heavy glyphs are ready before the fight needs them.
func prewarm(subtitles: PackedStringArray) -> void:
	await ready
	var lines := PackedStringArray()
	for subtitle: String in subtitles:
		lines.append(tr(subtitle))
	_prepare_lettering(" ".join(lines))
	_reveal = 1.0
	_open = 1.0
	modulate.a = 1.0


func _resize_banner() -> void:
	var viewport := get_viewport().get_visible_rect().size
	var factor := minf(1.0, (viewport.x - SCREEN_MARGIN * 2.0) / DESIGN_SIZE.x)
	_panel.scale = Vector2.ONE * factor
	_panel.position = Vector2(
		(viewport.x - DESIGN_SIZE.x * factor) * 0.5,
		viewport.y * SCREEN_Y_RATIO - DESIGN_SIZE.y * factor * 0.5
	)


## The letters are drawn by hand, so both the translation and its font are applied here.
func _prepare_lettering(subtitle: String) -> void:
	var heavy := _lettering.font as FontVariation
	# Through a variable: GDScript folds `UI_FONTS.TITLE.base_font` when the script compiles,
	# which keeps whichever language's font was set at that moment.
	var title: FontVariation = UI_FONTS.TITLE
	heavy.base_font = title.base_font
	var vietnamese := TranslationServer.get_locale().begins_with("vi")
	heavy.variation_embolden = 0.0 if vietnamese else ENGLISH_EMBOLDEN
	_lettering.text = tr(subtitle)
