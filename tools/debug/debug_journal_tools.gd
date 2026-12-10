extends VBoxContainer
## Editor-only Journal unlocks for testing. Pages open through NoteProgress.discover(), exactly
## as when they are found in play: the unlock card shows and each magnifier glows until read.

const TEXT := preload("res://ui/localization/game_text.gd")
const FONTS := preload("res://ui/shared/ui_fonts.gd")
const NOTE_DIRECTORY := "res://data/notes"
const RESOURCE_EXTENSION := "tres"
const INPUT_HEIGHT := 32.0
const FEEDBACK_FONT_SIZE := 14
## Button caption for each kind of page this tool can unlock.
const LAYOUT_BUTTONS: Dictionary[MonsterNote.Layout, String] = {
	MonsterNote.Layout.MONSTER: "DEBUG_JOURNAL_UNLOCK_CREATURES",
	MonsterNote.Layout.BOSS: "DEBUG_JOURNAL_UNLOCK_BOSSES",
	MonsterNote.Layout.COMPANION: "DEBUG_JOURNAL_UNLOCK_COMPANIONS",
}

var _notes: Array[MonsterNote] = []
var _buttons: Dictionary[MonsterNote.Layout, Button] = {}
var _feedback: Label


func setup() -> void:
	name = "JournalTools"
	_notes = _load_notes()
	add_theme_font_override("font", FONTS.BODY)
	add_theme_constant_override("separation", 8)
	var title := Label.new()
	title.text = "Journal"
	add_child(title)
	for layout: MonsterNote.Layout in LAYOUT_BUTTONS:
		var button := Button.new()
		button.text = LAYOUT_BUTTONS[layout]
		button.tooltip_text = "DEBUG_JOURNAL_UNLOCK_HINT"
		button.custom_minimum_size.y = INPUT_HEIGHT
		button.pressed.connect(_unlock_layout.bind(layout))
		add_child(button)
		_buttons[layout] = button
	_feedback = Label.new()
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback.add_theme_font_size_override("font_size", FEEDBACK_FONT_SIZE)
	add_child(_feedback)
	_progress().changed.connect(_refresh.unbind(1))
	_refresh()


func _progress() -> Node:
	return get_node("/root/NoteProgress")


## A button stays enabled while its kind still has a locked page.
func _refresh() -> void:
	for layout: MonsterNote.Layout in _buttons:
		_buttons[layout].disabled = _locked_notes(layout).is_empty()


func _unlock_layout(layout: MonsterNote.Layout) -> void:
	if not OS.has_feature("editor") or not OS.is_debug_build():
		return
	var opened := 0
	for note: MonsterNote in _locked_notes(layout):
		if _progress().discover(note):
			opened += 1
	_feedback.text = (
		TEXT.text("DEBUG_JOURNAL_UNLOCKED") % opened
		if opened > 0
		else TEXT.text("DEBUG_JOURNAL_NOTHING_NEW")
	)
	_refresh()


func _locked_notes(layout: MonsterNote.Layout) -> Array[MonsterNote]:
	var locked: Array[MonsterNote] = []
	for note: MonsterNote in _notes:
		if note.layout == layout and not _progress().is_unlocked(note):
			locked.append(note)
	return locked


## Every page resource in the notes folder; the Journal lists the same files.
func _load_notes() -> Array[MonsterNote]:
	var notes: Array[MonsterNote] = []
	for entry: String in ResourceLoader.list_directory(NOTE_DIRECTORY):
		if entry.get_extension() != RESOURCE_EXTENSION:
			continue
		var note := ResourceLoader.load(NOTE_DIRECTORY.path_join(entry)) as MonsterNote
		if note != null and not note.note_id.is_empty():
			notes.append(note)
	return notes
