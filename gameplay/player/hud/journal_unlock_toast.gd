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
const DIARY_CAPTION := "JOURNAL_UNLOCK_DIARY_CAPTION"
const CHARM_CAPTION := "JOURNAL_KIND_CHARM"
const CHARM_NOTE_PATH := "res://data/notes/charm_%s.tres"
const VIEW_HINT := "JOURNAL_UNLOCK_VIEW_HINT"
const INVENTORY_ACTION := &"inventory"
## Companion pages open when their story flag is set, not through combat.
const COMPANION_NOTES: Array[MonsterNote] = [
	preload("res://data/notes/pico_captain_log.tres"),
	preload("res://data/notes/pico_final_days.tres"),
	preload("res://data/notes/pico_undated_pages.tres"),
	preload("res://data/notes/silas_old_ledger.tres"),
	preload("res://data/notes/tortuga_forge_journal.tres"),
	preload("res://data/notes/madame_croak_formulas.tres"),
]
const HINT_KEY_HEIGHT_PIXELS := 36
## Cards that become ready together sit one above the other instead of covering each other.
const MAX_STACKED_CARDS := 3
## Every card on screen belongs to this group; conversations wait until it is empty.
const ON_SCREEN_GROUP := &"journal_card_on_screen"
## The card that owns the queue of discoveries, without the extra copies made for a stack.
const QUEUE_GROUP := &"journal_card_queue"
const STACK_GAP_PIXELS := 12.0
## Long creature names shrink to fit instead of being cut off.
const TITLE_FONT_SIZE := 23
const TITLE_MIN_FONT_SIZE := 16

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
var _registry: CharmRegistry
var _rest_y: float = 0.0
## Extra copies made for a stack only present their one card and then free themselves.
var _is_stack_extra := false
var _stack_index := 0

@onready var _banner: Control = $Banner
@onready var _portrait: TextureRect = %Portrait
@onready var _title: Label = %Title
@onready var _caption: Label = %Caption
@onready var _kind_icon: TextureRect = %KindIcon
@onready var _sparkles: Control = %Sparkles
@onready var _view_hint: RichTextLabel = %ViewHint


static func is_showing(tree: SceneTree) -> bool:
	return tree != null and tree.get_first_node_in_group(ON_SCREEN_GROUP) != null


## True while a card is on screen or still waiting for its turn.
static func is_pending(tree: SceneTree) -> bool:
	if tree == null:
		return false
	var owner := tree.get_first_node_in_group(QUEUE_GROUP) as JournalUnlockToast
	return is_showing(tree) or (owner != null and not owner._queue.is_empty())


func _ready() -> void:
	_rest_x = _banner.position.x
	_rest_y = _banner.position.y
	_banner.hide()
	if _is_stack_extra:
		_update_view_hint()
		return
	add_to_group(QUEUE_GROUP)
	var progress := get_node_or_null("/root/NoteProgress")
	if progress != null:
		progress.discovered.connect(enqueue)
	var manager := get_node_or_null("/root/GameManager")
	if manager != null:
		manager.story_flag_set.connect(_on_story_flag_set)
		manager.player_changed.connect(_bind_player)
		_bind_player(manager.get("player"))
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


## A card appears only in ordinary play. Menus, shops, dialogue and cutscenes make it wait,
## and the next frame also lets discoveries made together share the time.
func _process(_delta: float) -> void:
	if _queue.is_empty() or (_tween != null and _tween.is_valid()):
		return
	if _is_ordinary_play():
		_show_next()


func _is_ordinary_play() -> bool:
	var manager := get_node_or_null("/root/GameManager")
	if manager == null:
		return true
	if manager.state != manager.State.PLAYING or get_tree().paused:
		return false
	var player: Variant = manager.get("player")
	if is_instance_valid(player) and (
		player.dead or player.dialogue_restricted or player.is_gameplay_input_blocked()
	):
		return false
	var dialogic := get_node_or_null("/root/Dialogic")
	return dialogic == null or dialogic.get("current_timeline") == null


## A Charm page opens the first time its Charm is found. Restoring a save is not a find.
func _bind_player(player: Variant) -> void:
	if is_instance_valid(_registry) and _registry.charm_owned.is_connected(_on_charm_owned):
		_registry.charm_owned.disconnect(_on_charm_owned)
	_registry = null
	if is_instance_valid(player) and player.get("charm_registry") != null:
		_registry = player.charm_registry
		_registry.charm_owned.connect(_on_charm_owned)


func _on_charm_owned(charm_id: StringName) -> void:
	var path := CHARM_NOTE_PATH % charm_id
	var progress := get_node_or_null("/root/NoteProgress")
	if _registry.is_restoring or progress == null or not ResourceLoader.exists(path):
		return
	progress.discover(load(path) as MonsterNote)


func _on_story_flag_set(flag: StringName) -> void:
	var progress := get_node_or_null("/root/NoteProgress")
	if progress == null:
		return
	for note: MonsterNote in COMPANION_NOTES:
		if note.unlock_flag == flag:
			progress.discover(note)


func _show_next() -> void:
	var batch: Array[MonsterNote] = []
	while not _queue.is_empty() and batch.size() < MAX_STACKED_CARDS:
		batch.append(_queue.pop_front())
	_present(batch[0])
	_animate()
	for index in range(1, batch.size()):
		_spawn_stacked(batch[index], index)
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play_ui(UI_SOUNDS.BLUEPRINT_REVEAL, chime_volume_db)


func _spawn_stacked(note: MonsterNote, index: int) -> void:
	var extra := (load(scene_file_path) as PackedScene).instantiate() as JournalUnlockToast
	extra._is_stack_extra = true
	extra._stack_index = index
	get_parent().add_child(extra)
	extra._show_stacked(note)


func _show_stacked(note: MonsterNote) -> void:
	_banner.position.y = _rest_y - _stack_index * (_banner.size.y + STACK_GAP_PIXELS)
	_present(note)
	_animate()


func _present(note: MonsterNote) -> void:
	_current_note = note
	_update_view_hint()
	var boss := note.layout == MonsterNote.Layout.BOSS
	var art := note.portrait
	if art == null and note.charm != null:
		art = note.charm.sprite
	var diary := boss or note.layout == MonsterNote.Layout.COMPANION
	if art == null and note.pickup_item != null:
		art = note.pickup_item.icon
	if art == null:
		art = DIARY_ICON if diary else NOTE_ICON
	_portrait.texture = art
	_portrait.texture_filter = (
		CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if art.get_width() > PIXEL_ART_MAX_PIXELS
		else CanvasItem.TEXTURE_FILTER_NEAREST
	)
	# A two-line journal title (book name, then whose book) reads on one line here.
	_title.text = TEXT.text(note.display_name).replace("\n", " · ")
	InventoryMenuFormat.fit_font_size(_title, _title.size.x, TITLE_FONT_SIZE, TITLE_MIN_FONT_SIZE)
	if boss:
		_caption.text = TEXT.text(BOSS_CAPTION)
		_kind_icon.texture = UI_ICONS.BOSS
	elif note.layout == MonsterNote.Layout.CHARM:
		_caption.text = TEXT.text(CHARM_CAPTION)
		_kind_icon.texture = UI_ICONS.CHARM
	elif note.layout == MonsterNote.Layout.COMPANION:
		_caption.text = TEXT.text(DIARY_CAPTION)
		_kind_icon.texture = UI_ICONS.COMPANION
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
	add_to_group(ON_SCREEN_GROUP)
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
	_tween.tween_callback(_finish_card)


func _finish_card() -> void:
	_banner.hide()
	remove_from_group(ON_SCREEN_GROUP)
	_tween = null
	_current_note = null
	if _is_stack_extra:
		queue_free()
