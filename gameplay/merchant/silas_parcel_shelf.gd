class_name SilasParcelShelf
extends Control
## The Crates page: this shipment's sealed crates, the Charm guarantee and the Charms a crate
## can still hold.

signal crate_selected

const CHEST_CLOSED := preload("res://assets/sprites/objects/chest_closed.png")
const CHEST_OPENED := preload("res://assets/sprites/objects/chest_opened.png")
const PAPER := preload("res://assets/ui/HUD_Fox/Rewards/Reward_Card_Paper.png")
const ITEM_TEXT := preload("res://gameplay/merchant/silas_item_text.gd")
const CRATE_SIZE := Vector2(150, 170)
const CRATE_STEP := 162.0
const CRATE_TOP := 14.0
const PAPER_TINT := Color(1.2, 1.08, 1.12)
const GOLD := Color(0.86, 0.65, 0.34)
const CREAM := Color(0.96, 0.89, 0.77)
const SEAL := Color(0.55, 0.11, 0.16)
const OPENED_TINT := Color(1, 1, 1, 0.45)
const SELECTED_LIFT := 6.0
const PIP_TOP := 234.0
const PIP_SIZE := Vector2(62, 12)
const PIP_STEP := 72.0
const CHARM_TOP := 298.0
const CHARM_CELL := 58.0
const CHARM_COLUMNS := 8
const CHARM_ROWS := 2

var selected := 0

var _state: SilasParcelState
var _has_charms := false
var _crates: Array[Button] = []
var _chests: Array[TextureRect] = []
var _titles: Array[Label] = []
var _pity_label: Label
var _charm_title: Label
var _charm_icons: Control


func _ready() -> void:
	for index in SilasParcels.CRATES_PER_SHIPMENT:
		_make_crate(index)
	_pity_label = _add_label(self, Rect2(0, 198, 480, 28), &"BodyLabel", 20)
	_charm_title = _add_label(self, Rect2(0, 264, 480, 28), &"MutedLabel", 18)
	_charm_icons = Control.new()
	_charm_icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_charm_icons.position = Vector2(8, CHARM_TOP)
	add_child(_charm_icons)


func present(context: SilasParcels.Context, state: SilasParcelState) -> void:
	_state = state
	if state.is_opened(selected):
		for index in SilasParcels.CRATES_PER_SHIPMENT:
			if not state.is_opened(index):
				selected = index
				break
	var pool := SilasParcels.charm_pool(context)
	_has_charms = not pool.is_empty()
	for index in _crates.size():
		_present_crate(index)
	var left := SilasParcels.GUARANTEE_CRATES - state.crates_without_charm
	if not _has_charms:
		_pity_label.text = tr("SILAS_PARCEL_NO_CHARMS")
	elif left <= 1:
		_pity_label.text = tr("SILAS_PARCEL_PITY_NEXT")
	else:
		_pity_label.text = tr("SILAS_PARCEL_PITY") % left
	_charm_title.visible = _has_charms
	_charm_title.text = tr("SILAS_PARCEL_CHARMS")
	_present_charms(pool)
	queue_redraw()


func get_selected_button() -> Button:
	return _crates[selected]


## One pip per crate towards the guaranteed Charm; the last one is outlined in cream.
func _draw() -> void:
	if _state == null or not _has_charms:
		return
	var width := PIP_STEP * (SilasParcels.GUARANTEE_CRATES - 1) + PIP_SIZE.x
	var left := (size.x - width) * 0.5
	for index in SilasParcels.GUARANTEE_CRATES:
		var pip := Rect2(Vector2(left + PIP_STEP * index, PIP_TOP), PIP_SIZE)
		var last := index == SilasParcels.GUARANTEE_CRATES - 1
		draw_rect(pip, GOLD if index < _state.crates_without_charm else Color(0, 0, 0, 0.4))
		draw_rect(pip, CREAM if last else Color(GOLD, 0.7), false, 2.0 if last else 1.0)


func _make_crate(index: int) -> void:
	var crate := Button.new()
	crate.flat = true
	crate.size = CRATE_SIZE
	crate.position = Vector2(CRATE_STEP * index + 3.0, CRATE_TOP)
	crate.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	crate.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	crate.pressed.connect(_select.bind(index))
	crate.focus_entered.connect(_select.bind(index))
	crate.draw.connect(_draw_crate.bind(index))
	add_child(crate)
	InventoryHoverFeedback.attach(crate)
	_crates.append(crate)
	var chest := TextureRect.new()
	chest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	chest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	chest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chest.position = Vector2(11, 20)
	chest.size = Vector2(128, 100)
	crate.add_child(chest)
	_chests.append(chest)
	_titles.append(_add_label(crate, Rect2(6, 122, 138, 30), &"BodyLabel", 21))


func _present_crate(index: int) -> void:
	var opened := _state.is_opened(index)
	_chests[index].texture = CHEST_OPENED if opened else CHEST_CLOSED
	_chests[index].modulate = OPENED_TINT if opened else Color.WHITE
	_titles[index].text = (
		tr("SILAS_PARCEL_OPENED") if opened else tr("SILAS_PARCEL_NUMBER") % (index + 1)
	)
	_titles[index].modulate = OPENED_TINT if opened else Color.WHITE
	_crates[index].position.y = CRATE_TOP - (SELECTED_LIFT if index == selected else 0.0)
	_crates[index].queue_redraw()


## Torn paper behind the chest, a cream frame when picked and a wax seal while still shut.
func _draw_crate(index: int) -> void:
	var crate := _crates[index]
	var card := Rect2(Vector2.ZERO, CRATE_SIZE)
	crate.draw_texture_rect(PAPER, card, false, PAPER_TINT)
	if index == selected:
		crate.draw_rect(card.grow(2.0), CREAM, false, 2.0)
	if _state == null or _state.is_opened(index):
		return
	var center := Vector2(CRATE_SIZE.x - 20.0, 20.0)
	crate.draw_circle(center, 13.0, SEAL, true, -1.0, true)
	crate.draw_arc(center, 13.0, 0.0, TAU, 24, CREAM, 1.5, true)
	crate.draw_arc(center, 8.0, 0.0, TAU, 24, Color(GOLD, 0.8), 1.0, true)


func _select(index: int) -> void:
	if index == selected or _state == null:
		return
	selected = index
	for other in _crates.size():
		_present_crate(other)
	crate_selected.emit()


func _present_charms(pool: Array[BaseItem]) -> void:
	for child: Node in _charm_icons.get_children():
		_charm_icons.remove_child(child)
		child.queue_free()
	var room := CHARM_COLUMNS * CHARM_ROWS
	var shown := pool.size() if pool.size() <= room else room - 1
	for index in shown:
		var charm := pool[index]
		var icon := TextureRect.new()
		icon.texture = charm.icon
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = _charm_cell(index) + Vector2.ONE * 4.0
		icon.size = Vector2.ONE * (CHARM_CELL - 8.0)
		icon.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		icon.tooltip_text = "%s\n%s" % [tr(charm.display_name), ITEM_TEXT.description(charm)]
		_charm_icons.add_child(icon)
	if shown < pool.size():
		var cell := Rect2(_charm_cell(shown), Vector2.ONE * CHARM_CELL)
		_add_label(_charm_icons, cell, &"BodyLabel", 22).text = "+%d" % (pool.size() - shown)


func _charm_cell(index: int) -> Vector2:
	var row := floori(float(index) / CHARM_COLUMNS)
	return Vector2(index % CHARM_COLUMNS, row) * CHARM_CELL


func _add_label(parent: Control, rect: Rect2, variation: StringName, font_size: int) -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	label.add_theme_font_size_override("font_size", font_size)
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = rect.position
	label.size = rect.size
	parent.add_child(label)
	return label
