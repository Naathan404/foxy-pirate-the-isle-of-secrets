class_name JournalUnlockToast
extends Control
## Small "new knowledge unlocked" card for Journey entries, in a screen corner. Several
## discoveries made together take turns. It only presents; NoteProgress owns what is unlocked.

const TEXT := preload("res://ui/localization/game_text.gd")
const INPUT_ICONS := preload("res://ui/shared/input_icons.gd")
const UI_ICONS := preload("res://ui/shared/ui_icons.gd")
const UI_SOUNDS := preload("res://ui/shared/ui_sounds.gd")
const NOTE_ICON: Texture2D = preload("res://assets/sprites/items/Monster_Notes.png")
const DIARY_ICON: Texture2D = preload("res://assets/sprites/items/Boss_Diary.png")
## Portraits at most this wide are pixel art.
const PIXEL_ART_MAX_PIXELS := 300
const CREATURE_CAPTION := "Creature"
const ELITE_CAPTION := "Elite creature"
const BOSS_CAPTION := "JOURNAL_UNLOCK_BOSS_CAPTION"
const VIEW_HINT := "JOURNAL_UNLOCK_VIEW_HINT"
const INVENTORY_ACTION := &"inventory"
const HINT_KEY_HEIGHT_PIXELS := 36
## Long creature names shrink to fit instead of being cut off.
const TITLE_FONT_SIZE := 23
const TITLE_MIN_FONT_SIZE := 17

@export_group("Timing")
@export_range(0.05, 1.0, 0.01, "suffix:s") var enter_seconds: float = 0.35
@export_range(0.5, 8.0, 0.1, "suffix:s") var hold_seconds: float = 3.2
## Shorter hold while more discoveries wait their turn.
@export_range(0.5, 8.0, 0.1, "suffix:s") var queued_hold_seconds: float = 1.9
@export_range(0.05, 1.0, 0.01, "suffix:s") var exit_seconds: float = 0.35

@export_group("Motion")
@export_range(0.0, 400.0, 1.0, "suffix:px") var slide_pixels: float = 90.0
@export_range(1.0, 2.0, 0.01) var portrait_pop_scale: float = 1.25
@export_range(-40.0, 6.0, 0.5, "suffix:dB") var chime_volume_db: float = -9.0

var _queue: Array[MonsterNote] = []
var _tween: Tween
var _rest_x: float = 0.0
var _current_note: MonsterNote

@onready var _banner: Control = $Banner
@onready var _portrait: TextureRect = %Portrait
@onready var _title: Label = %Title
@onready var _caption: Label = %Caption
@onready var _kind_icon: TextureRect = %KindIcon
@onready var _sparkles: Control = %Sparkles
@onready var _view_hint: RichTextLabel = %ViewHint


func _ready() -> void:
	_rest_x = _banner.position.x
	_banner.hide()
	var progress := get_node_or_null("/root/NoteProgress")
	if progress != null:
		progress.discovered.connect(enqueue)
	var settings := get_node_or_null("/root/GameSettings")
	if settings != null:
		settings.bindings_changed.connect(_update_view_hint)
	_update_view_hint()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_update_view_hint()
		if _current_note != null:
			_present(_current_note)


func enqueue(note: MonsterNote) -> void:
	if note == null:
		return
	_queue.append(note)
	# Deferred, so discoveries made in the same frame know they have to share the time.
	if _queue.size() == 1 and (_tween == null or not _tween.is_valid()):
		_show_next.call_deferred()


func _show_next() -> void:
	if _queue.is_empty():
		_banner.hide()
		_tween = null
		_current_note = null
		return
	_present(_queue.pop_front())
	_animate()
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play_ui(UI_SOUNDS.BLUEPRINT_REVEAL, chime_volume_db)


func _present(note: MonsterNote) -> void:
	_current_note = note
	_update_view_hint()
	var boss := note.layout == MonsterNote.Layout.BOSS
	var art := note.portrait
	if art == null and note.pickup_item != null:
		art = note.pickup_item.icon
	if art == null:
		art = DIARY_ICON if boss else NOTE_ICON
	_portrait.texture = art
	_portrait.texture_filter = (
		CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if art.get_width() > PIXEL_ART_MAX_PIXELS
		else CanvasItem.TEXTURE_FILTER_NEAREST
	)
	_title.text = TEXT.text(note.display_name)
	InventoryMenuFormat.fit_font_size(_title, _title.size.x, TITLE_FONT_SIZE, TITLE_MIN_FONT_SIZE)
	if boss:
		_caption.text = TEXT.text(BOSS_CAPTION)
		_kind_icon.texture = UI_ICONS.BOSS
	elif note.is_elite:
		_caption.text = TEXT.text(ELITE_CAPTION)
		_kind_icon.texture = UI_ICONS.ELITE
	else:
		_caption.text = TEXT.text(CREATURE_CAPTION)
		_kind_icon.texture = UI_ICONS.CREATURE


func _update_view_hint() -> void:
	var key := InventoryMenuFormat.action_key(INVENTORY_ACTION)
	_view_hint.text = TEXT.text(VIEW_HINT) % INPUT_ICONS.binding_hint(key, HINT_KEY_HEIGHT_PIXELS)


## Runs on real time, so a hitstop on the killing blow does not stall the banner.
func _animate() -> void:
	_banner.show()
	_banner.modulate.a = 0.0
	_banner.position.x = _rest_x + slide_pixels
	_portrait.pivot_offset = _portrait.size * 0.5
	_portrait.scale = Vector2.ONE * portrait_pop_scale
	_sparkles.modulate.a = 0.0
	_tween = create_tween().set_ignore_time_scale(true)
	_tween.tween_property(_banner, "modulate:a", 1.0, enter_seconds)
	(
		_tween
		. parallel()
		. tween_property(_banner, "position:x", _rest_x, enter_seconds)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)
	(
		_tween
		. parallel()
		. tween_property(_portrait, "scale", Vector2.ONE, enter_seconds * 1.4)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)
	_tween.parallel().tween_property(_sparkles, "modulate:a", 1.0, enter_seconds)
	_tween.tween_interval(hold_seconds if _queue.is_empty() else queued_hold_seconds)
	_tween.tween_property(_banner, "modulate:a", 0.0, exit_seconds)
	(
		_tween
		. parallel()
		. tween_property(_banner, "position:x", _rest_x + slide_pixels, exit_seconds)
		. set_ease(Tween.EASE_IN)
	)
	_tween.tween_callback(_show_next)
