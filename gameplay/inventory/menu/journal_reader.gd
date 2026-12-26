class_name JournalReader
extends CanvasLayer
## Full-page reader for one Journal entry, opened only from the page's magnifier. Inside it the
## player can only scroll the text; Esc (ui_cancel) closes it and leaves the Inventory open.
## Every other key or button is held back so the Inventory underneath cannot react.
##
## Creature and boss pages keep the portrait, facts and notes on the left and the story on the
## right. Companion and charm pages keep the keepsake on the left and the writing on the right.

const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")
const TEXT := preload("res://ui/localization/game_text.gd")
const PORTRAIT_GLOW: Material = preload("res://gameplay/inventory/menu/icon_glow_material.tres")
const HEALTH_ICON: Texture2D = preload("res://assets/ui/HUD_Fox/Journey/health_icon.svg")
const ATTACK_ICON: Texture2D = preload("res://assets/ui/HUD_Fox/Journey/attack_icon.svg")
const ELITE_ICON: Texture2D = preload("res://assets/ui/HUD_Fox/Journey/Elite_Icon.png")
const SCROLL_HINT := "JOURNAL_READER_SCROLL_HINT"
const CLOSE_ACTION := &"ui_cancel"
const PAPER_RECT_PARAM := &"rect_size"
const CENTER_RATIO := 0.5
## The portrait glow spills past each edge by this share of the portrait.
const PORTRAIT_GLOW_SPILL := 0.24
## The elite badge sits on the portrait's top-right corner, nudged out by this much.
const ELITE_BADGE_NUDGE := Vector2(6.0, -4.0)
const TAG_GAP_PIXELS := 8
## Sized so the widest row (a Vietnamese elite page) still fits beside the portrait.
const TAG_FONT_SIZE := 20
const STAT_FONT_SIZE := 22
const STAT_ICON_PIXELS := 22.0
const HEADER_GAP_PIXELS := 16
## Space above the large portrait of a charm page, whose column starts at the top.
const KEEPSAKE_TOP_GAP_PIXELS := 22.0
## Space between the large portrait and the name.
const KEEPSAKE_NAME_GAP_PIXELS := 24.0
## Scroll distance under which a column counts as read to the end.
const SCROLL_END_SLACK_PIXELS := 2.0

@export_group("Text")
@export_range(16, 48, 1) var heading_size: int = 32
@export_range(14, 36, 1) var body_size: int = 27
## Creature notes in the left column hold more blocks, so they use slightly smaller text.
@export_range(14, 40, 1) var side_heading_size: int = 28
@export_range(12, 32, 1) var side_body_size: int = 24
@export_range(16.0, 64.0, 1.0, "suffix:px") var loot_icon_pixels: float = 32.0

@export_group("Portrait")
@export_range(48.0, 160.0, 1.0, "suffix:px") var creature_portrait_pixels: float = 96.0
@export_range(96.0, 240.0, 1.0, "suffix:px") var keepsake_portrait_pixels: float = 168.0
@export_range(16.0, 40.0, 1.0, "suffix:px") var elite_badge_pixels: float = 28.0

@export_group("Motion")
@export_range(0.05, 0.6, 0.01, "suffix:s") var open_seconds: float = 0.22
@export_range(0.05, 0.6, 0.01, "suffix:s") var close_seconds: float = 0.14
@export_range(0.8, 1.0, 0.01) var closed_paper_scale: float = 0.96

var _note: MonsterNote
var _portrait: Texture2D
var _portrait_filter: CanvasItem.TextureFilter = CanvasItem.TEXTURE_FILTER_NEAREST
var _is_open := false
var _tween: Tween
var _main_text: JournalPageText
var _side_text: JournalPageText

@onready var _root: Control = %Root
@onready var _embers: CPUParticles2D = %Embers
@onready var _paper: NinePatchRect = %Paper
@onready var _left: VBoxContainer = %Left
@onready var _left_page: Control = %LeftPage
@onready var _header: VBoxContainer = %Header
@onready var _left_sections: VBoxContainer = %LeftSections
@onready var _right_sections: VBoxContainer = %RightSections
@onready var _fades: Dictionary[ScrollContainer, Control] = {
	%LeftScroll: %LeftFade,
	%RightScroll: %RightFade,
}


func _ready() -> void:
	($Root/BackHint as Button).pressed.connect(close)
	get_node("/root/GameSettings").bindings_changed.connect(_refresh_scroll_hint)
	_refresh_scroll_hint()
	_main_text = JournalPageText.new(heading_size, body_size, loot_icon_pixels)
	_side_text = JournalPageText.new(side_heading_size, side_body_size, loot_icon_pixels)
	for scroll: ScrollContainer in _fades:
		var bar := scroll.get_v_scroll_bar()
		bar.value_changed.connect(_on_scroll_changed)
		bar.changed.connect(_update_fades)
	_paper.resized.connect(_update_paper_mask)
	_update_paper_mask()
	hide()


## Touch swipes where the desktop rolls the wheel.
func _refresh_scroll_hint() -> void:
	($Root/ScrollHint/Wheel as CanvasItem).visible = not TOUCH_UI.enabled()
	($Root/ScrollHint/Label as Label).text = TOUCH_UI.key(SCROLL_HINT)


## Runs before the Inventory's own input handling, which sits higher in the tree.
func _input(event: InputEvent) -> void:
	# Stays strict while the closing fade plays, so a key cannot reach the menu underneath.
	if not visible:
		return
	if _is_open and event.is_action_pressed(CLOSE_ACTION):
		close()
	if (
		event is InputEventKey
		or event is InputEventJoypadButton
		or event is InputEventJoypadMotion
		or event is InputEventAction
	):
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and _is_open:
		_render()


func open(
	note: MonsterNote, portrait: Texture2D, portrait_filter: CanvasItem.TextureFilter
) -> void:
	if note == null:
		return
	_note = note
	_portrait = portrait
	_portrait_filter = portrait_filter
	_render()
	if _is_open:
		return
	_is_open = true
	layer = _host_layer() + 1
	show()
	_embers.emitting = true
	_embers.restart()
	var audio := _audio_manager()
	if audio != null:
		audio.play_menu_cue(audio.MenuCue.CONFIRM)
	_kill_tween()
	_root.modulate.a = 0.0
	_paper.pivot_offset = _paper.size * CENTER_RATIO
	_paper.scale = Vector2.ONE * closed_paper_scale
	_tween = create_tween().set_parallel()
	_tween.tween_property(_root, "modulate:a", 1.0, open_seconds)
	(
		_tween
		. tween_property(_paper, "scale", Vector2.ONE, open_seconds)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)


## `immediate` skips the fade, for when the Journal itself is leaving the screen.
func close(immediate: bool = false) -> void:
	if not visible:
		return
	var was_open := _is_open
	_is_open = false
	_kill_tween()
	if immediate:
		_finish_close()
		return
	var audio := _audio_manager()
	if was_open and audio != null:
		audio.play_menu_cue(audio.MenuCue.BACK)
	_tween = create_tween().set_parallel()
	_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(_root, "modulate:a", 0.0, close_seconds)
	_tween.tween_property(_paper, "scale", Vector2.ONE * closed_paper_scale, close_seconds)
	_tween.chain().tween_callback(_finish_close)


func is_open() -> bool:
	return _is_open


func _render() -> void:
	for box: Container in [_header, _left_sections, _right_sections]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	for scroll: ScrollContainer in _fades:
		scroll.scroll_vertical = 0
	# A companion page has only its keepsake on the left, so it sits in the middle of the column.
	var keepsake_only := _note.layout == MonsterNote.Layout.COMPANION
	_left.alignment = (
		BoxContainer.ALIGNMENT_CENTER if keepsake_only else BoxContainer.ALIGNMENT_BEGIN
	)
	_left_page.visible = not keepsake_only
	match _note.layout:
		MonsterNote.Layout.COMPANION:
			_add_keepsake_header(false)
			_main_text.add_body(_right_sections, TEXT.text(_note.description))
			_main_text.add_section(
				_right_sections, TEXT.text("GAME_TEXT_0810"), TEXT.text(_note.story)
			)
		MonsterNote.Layout.CHARM:
			_add_keepsake_header(true)
			_add_charm_writing()
		MonsterNote.Layout.BOSS:
			_add_creature_header()
			_side_text.add_section(
				_left_sections, TEXT.text("GAME_TEXT_0803"), TEXT.text(_note.description)
			)
			_side_text.add_section(
				_left_sections, TEXT.text("GAME_TEXT_0151"), TEXT.text(_note.behavior)
			)
			_side_text.add_tip(
				_left_sections, TEXT.text("GAME_TEXT_0606"), TEXT.text(_note.strategy)
			)
			_add_story()
		_:
			_add_creature_header()
			_side_text.add_body(_left_sections, TEXT.text(_note.description))
			_side_text.add_section(
				_left_sections, TEXT.text("GAME_TEXT_0152"), TEXT.text(_note.behavior)
			)
			_side_text.add_tip(
				_left_sections, TEXT.text("GAME_TEXT_0357"), TEXT.text(_note.strategy)
			)
			_add_story()
	if _right_sections.get_child_count() == 0:
		_main_text.add_body(_right_sections, TEXT.text("GAME_TEXT_0817"))
	_update_fades.call_deferred()


## Creature notes end with the spoils on the left; the story fills the right.
func _add_story() -> void:
	if _note.enemy_data != null:
		_side_text.add_spoils(_left_sections, _note.enemy_data)
	_main_text.add_dated_section(
		_right_sections,
		TEXT.text("GAME_TEXT_0810"),
		JournalPageText.written(_note.memory_date),
		TEXT.text(_note.story)
	)


## The imprint stays under the charm; the memory and Foxy's note fill the right.
func _add_charm_writing() -> void:
	_side_text.add_tip(
		_left_sections, TEXT.text("JOURNAL_CHARM_IMPRINT"), JournalPageText.written(_note.imprint)
	)
	_main_text.add_charm_memory(_right_sections, _note)
	_main_text.add_section(
		_right_sections,
		TEXT.text("JOURNAL_CHARM_FOXY_NOTE"),
		JournalPageText.written(_note.foxy_note)
	)


## Small portrait beside the name, kind and combat numbers.
func _add_creature_header() -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", HEADER_GAP_PIXELS)
	_header.add_child(row)
	row.add_child(_make_portrait(creature_portrait_pixels))
	var info := VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", TAG_GAP_PIXELS)
	row.add_child(info)
	info.add_child(_make_name(HORIZONTAL_ALIGNMENT_LEFT))
	var facts := HFlowContainer.new()
	facts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	facts.add_theme_constant_override("h_separation", TAG_GAP_PIXELS)
	facts.add_theme_constant_override("v_separation", TAG_GAP_PIXELS)
	info.add_child(facts)
	facts.add_child(_make_kind_tag())
	if _note.enemy_data != null:
		var data := _note.enemy_data
		facts.add_child(
			_make_stat_tag(HEALTH_ICON, InventoryMenuFormat.number(data.max_hp), "Health")
		)
		facts.add_child(
			_make_stat_tag(
				ATTACK_ICON, InventoryMenuFormat.number(data.attack_damage), "Attack damage"
			)
		)


## Large portrait centred over the name and kind.
func _add_keepsake_header(top_gap: bool) -> void:
	if top_gap:
		_header.add_child(_make_gap(KEEPSAKE_TOP_GAP_PIXELS))
	var portrait := _make_portrait(keepsake_portrait_pixels)
	portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_header.add_child(portrait)
	_header.add_child(_make_gap(KEEPSAKE_NAME_GAP_PIXELS))
	_header.add_child(_make_name(HORIZONTAL_ALIGNMENT_CENTER))
	var tag := _make_kind_tag()
	tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_header.add_child(tag)


func _make_portrait(pixels: float) -> Control:
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = Vector2.ONE * pixels
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var glow := ColorRect.new()
	glow.material = PORTRAIT_GLOW
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.position = Vector2.ONE * -pixels * PORTRAIT_GLOW_SPILL
	glow.size = Vector2.ONE * pixels * (1.0 + PORTRAIT_GLOW_SPILL * 2.0)
	holder.add_child(glow)
	var picture := TextureRect.new()
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.texture = _portrait
	picture.texture_filter = _portrait_filter
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.size = Vector2.ONE * pixels
	holder.add_child(picture)
	if _note.is_elite and _note.layout != MonsterNote.Layout.BOSS:
		var badge := TextureRect.new()
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.texture = ELITE_ICON
		badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		badge.size = Vector2.ONE * elite_badge_pixels
		badge.position = Vector2(pixels - elite_badge_pixels, 0.0) + ELITE_BADGE_NUDGE
		holder.add_child(badge)
	return holder


func _make_name(alignment: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.theme_type_variation = &"NameLabel"
	label.text = TEXT.text(_note.display_name)
	label.horizontal_alignment = alignment
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _make_kind_tag() -> PanelContainer:
	var tag := PanelContainer.new()
	tag.theme_type_variation = &"JournalTag"
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := Label.new()
	label.theme_type_variation = &"MutedLabel"
	label.add_theme_font_size_override("font_size", TAG_FONT_SIZE)
	label.add_theme_color_override("font_color", JournalPageText.kind_tint(_note))
	label.text = JournalPageText.kind_label(_note)
	tag.add_child(label)
	return tag


## `tooltip` is a translation key; the tag shows it on hover.
func _make_stat_tag(icon: Texture2D, value: String, tooltip: String) -> PanelContainer:
	var tag := PanelContainer.new()
	tag.theme_type_variation = &"JournalTag"
	tag.tooltip_text = tooltip
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", TAG_GAP_PIXELS)
	tag.add_child(row)
	var picture := TextureRect.new()
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.texture = icon
	picture.custom_minimum_size = Vector2.ONE * STAT_ICON_PIXELS
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(picture)
	var label := Label.new()
	label.theme_type_variation = &"BodyLabel"
	label.add_theme_font_size_override("font_size", STAT_FONT_SIZE)
	label.text = value
	row.add_child(label)
	return tag


func _make_gap(height_pixels: float) -> Control:
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.custom_minimum_size.y = height_pixels
	return gap


## Sits one canvas layer above the menu that holds the Journal, so it covers the whole menu and
## takes its clicks.
func _host_layer() -> int:
	var parent_item := get_parent() as CanvasItem
	var host := parent_item.get_canvas_layer_node() if parent_item != null else null
	return host.layer if host != null else 0


func _audio_manager() -> Node:
	return get_node_or_null(^"/root/AudioManager")


func _finish_close() -> void:
	_kill_tween()
	hide()
	_embers.emitting = false
	_root.modulate.a = 1.0
	_paper.scale = Vector2.ONE


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


func _update_paper_mask() -> void:
	(_paper.material as ShaderMaterial).set_shader_parameter(PAPER_RECT_PARAM, _paper.size)


func _on_scroll_changed(_value: float) -> void:
	_update_fades()


## A fade at the foot of a column tells the player the text goes on below.
func _update_fades() -> void:
	for scroll: ScrollContainer in _fades:
		var bar := scroll.get_v_scroll_bar()
		_fades[scroll].visible = bar.max_value - bar.page - bar.value > SCROLL_END_SLACK_PIXELS
