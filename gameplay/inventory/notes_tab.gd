extends Control
## Journey page: a read-only bestiary of MonsterNote entries. Entries and their default unlock
## state are edited in the Inspector; runtime unlocks live in the NoteProgress autoload.

enum Filter { ALL, CREATURES, BOSSES }

const SLOT_SCENE: PackedScene = preload("res://gameplay/inventory/menu/catalog_slot.tscn")
const BOSS_BADGE: Texture2D = preload("res://assets/ui/HUD_Fox/Journey/Boss_Icon.png")
const ELITE_BADGE: Texture2D = preload("res://assets/ui/HUD_Fox/Journey/Elite_Icon.png")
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
@onready var _filter_chips: Dictionary[Filter, InventoryFilterChip] = {
	Filter.ALL: %FilterAll,
	Filter.CREATURES: %FilterCreatures,
	Filter.BOSSES: %FilterBosses,
}


func _ready() -> void:
	for filter: Filter in _filter_chips:
		_filter_chips[filter].pressed.connect(_set_filter.bind(filter))
	_detail.step_requested.connect(_step_entry)
	visibility_changed.connect(_on_visibility_changed)
	get_node("/root/NoteProgress").changed.connect(_on_note_progress_changed)
	refresh()


## Changes and saves a note state without modifying the authored resource.
func set_note_unlocked(note_id: StringName, unlocked: bool) -> bool:
	for note in notes:
		if note != null and note.note_id == note_id:
			return get_node("/root/NoteProgress").set_unlocked(note_id, unlocked)
	return false


func is_note_unlocked(note: MonsterNote) -> bool:
	return get_node("/root/NoteProgress").is_unlocked(note)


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
	if is_visible_in_tree() and _dirty:
		refresh()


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
	return true


func _refresh_grid() -> void:
	var rows: int = maxi(MIN_VISIBLE_ROWS, ceili(float(_entries.size()) / GRID_COLUMNS))
	var cell_count: int = rows * GRID_COLUMNS
	while _slots.size() < cell_count:
		var slot := SLOT_SCENE.instantiate() as InventoryCatalogSlot
		slot.icon_texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_grid.add_child(slot)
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
		var badge: Texture2D = BOSS_BADGE if boss else null
		if not boss and note.is_elite and unlocked:
			badge = ELITE_BADGE
		slot.set_icon_filter(_filter_for(_portrait_of(note)))
		slot.present(_portrait_of(note) if unlocked else null, unlocked, not unlocked, badge)
		slot.set_selected(note.note_id == _selected_id)
		slot.tooltip_text = (
			note.display_name if unlocked else "Undiscovered %s" % ("boss" if boss else "creature")
		)
	_empty_label.visible = _entries.is_empty()
	_empty_label.text = "No %s in this journey yet." % FILTER_NAMES[_filter]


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
	_detail.show_note(note, portrait, _filter_for(portrait), number, _entries.size())


## Small pixel sprites stay crisp; painted portraits are smoothed as they shrink.
func _filter_for(texture: Texture2D) -> CanvasItem.TextureFilter:
	if texture != null and texture.get_width() > PIXEL_ART_MAX_PIXELS:
		return CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return CanvasItem.TEXTURE_FILTER_NEAREST


func _portrait_of(note: MonsterNote) -> Texture2D:
	if note.portrait != null:
		return note.portrait
	if note.pickup_item != null and note.pickup_item.icon != null:
		return note.pickup_item.icon
	return DIARY_ICON if note.layout == MonsterNote.Layout.BOSS else NOTE_ICON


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
