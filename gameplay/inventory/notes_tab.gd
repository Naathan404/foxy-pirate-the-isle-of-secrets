extends Control
## Journey page: a read-only bestiary of MonsterNote entries. Entries and their default unlock
## state are edited in the Inspector; runtime unlocks live in the NoteProgress autoload.

enum Filter { ALL, CREATURES, BOSSES, COMPANIONS, CHARMS }

const TEXT := preload("res://ui/localization/game_text.gd")
const UI_ICONS := preload("res://ui/shared/ui_icons.gd")
const SLOT_SCENE: PackedScene = preload("res://gameplay/inventory/menu/catalog_slot.tscn")
## Portraits at most this wide are pixel art.
const PIXEL_ART_MAX_PIXELS := 300
## Item art for notes/diaries without a portrait, matching the pickup that unlocks them.
const NOTE_ICON: Texture2D = preload("res://assets/sprites/items/Monster_Notes.png")
const DIARY_ICON: Texture2D = preload("res://assets/sprites/items/Boss_Diary.png")
const GRID_COLUMNS := 4
const MIN_VISIBLE_ROWS := 4
const FILTER_NAMES := {
	Filter.ALL: "entries",
	Filter.CREATURES: "creature entries",
	Filter.BOSSES: "boss entries",
	Filter.COMPANIONS: "JOURNAL_ENTRIES_COMPANIONS",
	Filter.CHARMS: "JOURNAL_ENTRIES_CHARMS",
}

@export var notes: Array[MonsterNote] = []

var _filter: Filter = Filter.ALL
var _entries: Array[MonsterNote] = []
var _selected_id: StringName = &""
var _slots: Array[InventoryCatalogSlot] = []
var _dirty: bool = true

@onready var _grid: GridContainer = %Grid
@onready var _counter_label: Label = %CounterLabel
@onready var _empty_label: Label = %EmptyLabel
@onready var _grid_scroll: ScrollContainer = %GridScroll
@onready var _detail: JournalDetailPanel = %Detail
@onready var _reader: JournalReader = %Reader
@onready var _filter_chips: Dictionary[Filter, InventoryFilterChip] = {
	Filter.ALL: %FilterAll,
	Filter.CREATURES: %FilterCreatures,
	Filter.BOSSES: %FilterBosses,
	Filter.COMPANIONS: %FilterCompanions,
	Filter.CHARMS: %FilterCharms,
}


func _ready() -> void:
	for filter: Filter in _filter_chips:
		_filter_chips[filter].pressed.connect(_set_filter.bind(filter))
	_detail.step_requested.connect(_step_entry)
	_detail.reader_requested.connect(_open_reader)
	visibility_changed.connect(_on_visibility_changed)
	_progress().changed.connect(_on_note_progress_changed)
	refresh()


## Changes and saves a note state without modifying the authored resource.
func set_note_unlocked(note_id: StringName, unlocked: bool) -> bool:
	for note in notes:
		if note != null and note.note_id == note_id:
			return _progress().set_unlocked(note_id, unlocked)
	return false


func is_note_unlocked(note: MonsterNote) -> bool:
	if _progress().is_unlocked(note):
		return true
	if note.charm != null:
		return _owns_charm(note.charm.charm_id)
	return not note.unlock_flag.is_empty() and _manager().has_story_flag(note.unlock_flag)


func _manager() -> Node:
	return get_node("/root/GameManager")


func _progress() -> Node:
	return get_node("/root/NoteProgress")


func _owns_charm(charm_id: StringName) -> bool:
	var player := _manager().player as Player
	return is_instance_valid(player) and player.charm_registry.is_owned(charm_id)


func refresh() -> void:
	_dirty = false
	if not is_node_ready():
		return
	_rebuild_entries()
	var selected := _find_entry(_selected_id)
	if selected == null and not _entries.is_empty():
		selected = _first_unlocked_entry()
		_selected_id = selected.note_id if selected != null else _entries[0].note_id
	_refresh_grid()
	_render_detail(_find_entry(_selected_id))


## Entrance animation played by the menu when this page appears.
func play_intro() -> void:
	InventoryMenuFx.stagger_in(_slots)
	_detail.play_turn()


func focus_default() -> void:
	var index := _index_of(_selected_id)
	var target: Control = _slots[index] if index >= 0 else _filter_chips[_filter]
	target.grab_focus.call_deferred()


func _on_note_progress_changed(_note_id: StringName) -> void:
	if is_visible_in_tree():
		refresh()
	else:
		_dirty = true


func _on_visibility_changed() -> void:
	# Flags and owned charms change outside NoteProgress, so reopening always rereads them.
	if is_visible_in_tree():
		refresh()
	else:
		# The reader is its own canvas layer, so hiding the menu does not hide it.
		_reader.close(true)


func _set_filter(filter: Filter) -> void:
	var changed := filter != _filter
	_filter = filter
	refresh()
	if changed:
		InventoryMenuFx.stagger_in(_slots)


## Keeps the authored catalog order; entries without an ID are skipped as before.
func _rebuild_entries() -> void:
	_entries.clear()
	var found: int = 0
	var total: int = 0
	for note in notes:
		if note == null or note.note_id.is_empty():
			continue
		total += 1
		found += 1 if is_note_unlocked(note) else 0
		if _matches(note):
			_entries.append(note)
	_counter_label.text = "%d/%d" % [found, total]
	for filter: Filter in _filter_chips:
		_filter_chips[filter].set_active(filter == _filter)


func _matches(note: MonsterNote) -> bool:
	match _filter:
		Filter.CREATURES:
			return note.layout == MonsterNote.Layout.MONSTER
		Filter.BOSSES:
			return note.layout == MonsterNote.Layout.BOSS
		Filter.COMPANIONS:
			return note.layout == MonsterNote.Layout.COMPANION
		Filter.CHARMS:
			return note.layout == MonsterNote.Layout.CHARM
	return true


func _refresh_grid() -> void:
	var rows: int = maxi(MIN_VISIBLE_ROWS, ceili(float(_entries.size()) / GRID_COLUMNS))
	var cell_count: int = rows * GRID_COLUMNS
	while _slots.size() < cell_count:
		var slot := SLOT_SCENE.instantiate() as InventoryCatalogSlot
		slot.icon_texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_grid.add_child(slot)
		slot.pressed.connect(get_node("/root/AudioManager").play_bag_selection)
		slot.pressed.connect(_select_index.bind(_slots.size()))
		_slots.append(slot)
	for index in range(_slots.size()):
		var slot := _slots[index]
		slot.visible = index < cell_count
		if index >= _entries.size():
			slot.present_placeholder()
			continue
		var note := _entries[index]
		var unlocked := is_note_unlocked(note)
		var boss := note.layout == MonsterNote.Layout.BOSS
		var badge: Texture2D = UI_ICONS.BOSS if boss else null
		if not boss and note.is_elite and unlocked:
			badge = UI_ICONS.ELITE
		slot.set_icon_filter(_filter_for(_portrait_of(note)))
		slot.present(_portrait_of(note) if unlocked else null, unlocked, not unlocked, badge)
		slot.set_selected(note.note_id == _selected_id)
		slot.tooltip_text = TEXT.text(note.display_name) if unlocked else _locked_tooltip(note)
	_empty_label.visible = _entries.is_empty()
	_empty_label.text = (TEXT.text("GAME_TEXT_0525") % TEXT.text(FILTER_NAMES[_filter]))


func _locked_tooltip(note: MonsterNote) -> String:
	match note.layout:
		MonsterNote.Layout.COMPANION:
			return TEXT.text("JOURNAL_TOOLTIP_COMPANION_LOCKED")
		MonsterNote.Layout.CHARM:
			return TEXT.text("JOURNAL_TOOLTIP_CHARM_LOCKED")
	var kind := "boss" if note.layout == MonsterNote.Layout.BOSS else "creature"
	return TEXT.text("GAME_TEXT_0866") % TEXT.text(kind)


func _select_index(index: int) -> void:
	if index < _entries.size():
		var changed := _entries[index].note_id != _selected_id
		_selected_id = _entries[index].note_id
		refresh()
		if changed:
			_detail.play_turn()


## Turns to the neighbouring entry of the current filter, wrapping at both ends.
func _step_entry(offset: int) -> void:
	var index := _index_of(_selected_id)
	if index < 0:
		return
	var next := wrapi(index + offset, 0, _entries.size())
	_select_index(next)
	_grid_scroll.ensure_control_visible(_slots[next])


func _render_detail(note: MonsterNote) -> void:
	if note == null:
		_detail.show_empty()
		return
	var number := _index_of(note.note_id) + 1
	if not is_note_unlocked(note):
		_detail.show_locked(note, number, _entries.size())
		return
	var portrait := _portrait_of(note)
	_detail.show_note(
		note,
		portrait,
		_filter_for(portrait),
		number,
		_entries.size(),
		_progress().is_unread(note.note_id)
	)


## Opening a page in the reader is what counts as reading it, so its magnifier stops glowing.
func _open_reader() -> void:
	var note := _find_entry(_selected_id)
	if note == null or not is_note_unlocked(note):
		return
	var portrait := _portrait_of(note)
	_reader.open(note, portrait, _filter_for(portrait))
	_progress().mark_read(note.note_id)
	_detail.set_unread(false)


## Small pixel sprites stay crisp; painted portraits are smoothed as they shrink.
func _filter_for(texture: Texture2D) -> CanvasItem.TextureFilter:
	if texture != null and texture.get_width() > PIXEL_ART_MAX_PIXELS:
		return CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return CanvasItem.TEXTURE_FILTER_NEAREST


func _portrait_of(note: MonsterNote) -> Texture2D:
	if note.portrait != null:
		return note.portrait
	if note.charm != null and note.charm.sprite != null:
		return note.charm.sprite
	if note.pickup_item != null and note.pickup_item.icon != null:
		return note.pickup_item.icon
	var diary := note.layout in [MonsterNote.Layout.BOSS, MonsterNote.Layout.COMPANION]
	return DIARY_ICON if diary else NOTE_ICON


func _first_unlocked_entry() -> MonsterNote:
	for note in _entries:
		if is_note_unlocked(note):
			return note
	return null


func _find_entry(note_id: StringName) -> MonsterNote:
	var index := _index_of(note_id)
	return _entries[index] if index >= 0 else null


func _index_of(note_id: StringName) -> int:
	for index in range(_entries.size()):
		if _entries[index].note_id == note_id:
			return index
	return -1
