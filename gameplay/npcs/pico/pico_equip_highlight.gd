extends CanvasLayer
## Points at the next control to press inside the Inventory while Pico teaches equipping.
## It only reads the menu and the weapon owner, so the player still does every step.

const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")
const UI_STYLES := preload("res://ui/shared/ui_styles.gd")
const UI_FONTS := preload("res://ui/shared/ui_fonts.gd")
const TEXT_FORMAT := preload("res://gameplay/ui/dialogue_text_format.gd")
## The menu's own hand-brushed art, so the guide reads as part of the Inventory.
const FRAME_TEXTURE := preload("res://assets/ui/HUD_Fox/Weapons/Picked_Slot.png")
const POINTER_TEXTURE := preload("res://assets/ui/tutorial/guide_pointer.png")
## Above the Inventory (15), below Quick Potions (20).
const LAYER := 16
## The frame and ribbon art are drawn at half their pixel size to keep the brush strokes crisp.
const ART_SCALE := 0.5
const FRAME_MARGIN_PIXELS := 40
const FRAME_PADDING_PIXELS := 8.0
const PULSE_GROW_PIXELS := 4.0
const POINTER_SIZE_PIXELS := Vector2(44.0, 44.0)
## Caption sizes are in ribbon art pixels, before ART_SCALE.
const CAPTION_FONT_SIZE := 44
const KEY_HEIGHT_PIXELS := 52
const CAPTION_COLOR := Color(0.98, 0.93, 0.86)
const CAPTION_MARGIN_RIGHT_PIXELS := 44.0
const CAPTION_MARGIN_VERTICAL_PIXELS := 18.0
const GAP_PIXELS := 4.0
const SCREEN_MARGIN_PIXELS := 8.0
const BOB_PIXELS := 8.0
const PULSE_PERIOD_SECONDS := 1.0
const HINT_TAB := "PICO_EQUIP_HINT_TAB"
const HINT_PICK := "PICO_EQUIP_HINT_PICK"
const HINT_EQUIP := "PICO_EQUIP_HINT_EQUIP"
const HINT_CLOSE := "PICO_EQUIP_HINT_CLOSE"

var _inventory_ui: InventoryUI
var _weapons: WeaponController
var _weapon: WeaponData
var _target: Control
var _hint := ""
## Whether the ribbon sits beside the target instead of under it.
var _beside := false
var _clock_seconds := 0.0
var _frame: NinePatchRect
var _pointer: TextureRect
var _caption: PanelContainer
var _caption_text: RichTextLabel


func _ready() -> void:
	layer = LAYER
	# The Inventory pauses the tree, which is exactly when this has to run.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_frame()
	_build_pointer()
	_build_caption()
	hide()


func _process(delta: float) -> void:
	_find_target()
	visible = is_instance_valid(_target) and _target.is_visible_in_tree()
	if not visible:
		return
	_clock_seconds += delta
	_place(0.5 + 0.5 * sin(TAU * _clock_seconds / PULSE_PERIOD_SECONDS))


func setup(inventory_ui: InventoryUI, weapons: WeaponController, weapon: WeaponData) -> void:
	_inventory_ui = inventory_ui
	_weapons = weapons
	_weapon = weapon


func _find_target() -> void:
	_target = null
	if not is_instance_valid(_inventory_ui) or not _inventory_ui.is_open():
		return
	var page := _inventory_ui.get_weapons_tab()
	var hint := HINT_TAB
	if _weapons.equipped != null and _weapons.equipped.definition == _weapon:
		_target = _inventory_ui.get_back_button()
		hint = HINT_CLOSE
	elif _inventory_ui.get_current_tab() != InventoryUI.Tab.WEAPONS:
		_target = _inventory_ui.get_tab_button(InventoryUI.Tab.WEAPONS)
	elif page.is_showing_blueprints():
		_target = page.get_weapons_filter()
	elif page.get_selected_weapon() != _weapon:
		_target = page.get_weapon_slot(_weapon)
		hint = HINT_PICK
	else:
		_target = page.get_equip_button()
		hint = HINT_EQUIP
	_set_hint(hint, hint == HINT_EQUIP or hint == HINT_CLOSE)


func _set_hint(hint: String, beside: bool) -> void:
	_beside = beside
	# Only relayout when the step, language or key binding actually changes the text.
	var text: String = TEXT_FORMAT.format(tr(TOUCH_UI.key(hint)), KEY_HEIGHT_PIXELS)
	if text != _hint:
		_hint = text
		_caption_text.text = text
		_caption.reset_size()


## The ribbon sits left of the bottom buttons, which have free space there, and under
## everything else. The pointer between them nudges towards the target.
func _place(pulse: float) -> void:
	var rect := _target.get_global_transform() * Rect2(Vector2.ZERO, _target.size)
	var frame_rect := rect.grow(FRAME_PADDING_PIXELS + PULSE_GROW_PIXELS * pulse)
	_frame.position = frame_rect.position
	_frame.size = frame_rect.size / ART_SCALE
	var toward := Vector2.RIGHT if _beside else Vector2.UP
	# Measured from the resting frame, so only the pointer moves and the text stays still.
	var rest := rect.grow(FRAME_PADDING_PIXELS + PULSE_GROW_PIXELS)
	var edge := rest.get_center() - toward * (rest.size * 0.5)
	var reach := GAP_PIXELS + POINTER_SIZE_PIXELS.x * 0.5
	var centre := edge - toward * (reach + BOB_PIXELS * (1.0 - pulse))
	_pointer.rotation = toward.angle()
	_pointer.position = centre - POINTER_SIZE_PIXELS * 0.5
	var caption_size := _caption.size * ART_SCALE
	var offset := reach + BOB_PIXELS + POINTER_SIZE_PIXELS.x * 0.5 + GAP_PIXELS
	var caption_centre := edge - toward * (offset + (caption_size * 0.5 * toward.abs()).length())
	var screen := get_viewport().get_visible_rect().size
	var margin := Vector2.ONE * SCREEN_MARGIN_PIXELS
	_caption.position = (caption_centre - caption_size * 0.5).clamp(
		margin, screen - caption_size - margin
	)


func _build_frame() -> void:
	_frame = NinePatchRect.new()
	_frame.texture = FRAME_TEXTURE
	_frame.draw_center = false
	_frame.patch_margin_left = FRAME_MARGIN_PIXELS
	_frame.patch_margin_top = FRAME_MARGIN_PIXELS
	_frame.patch_margin_right = FRAME_MARGIN_PIXELS
	_frame.patch_margin_bottom = FRAME_MARGIN_PIXELS
	_frame.scale = Vector2.ONE * ART_SCALE
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)


func _build_pointer() -> void:
	_pointer = TextureRect.new()
	_pointer.texture = POINTER_TEXTURE
	_pointer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pointer.size = POINTER_SIZE_PIXELS
	_pointer.pivot_offset = POINTER_SIZE_PIXELS * 0.5
	_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pointer)


func _build_caption() -> void:
	# The red brush ribbon used by the dialogue nameplate, at full colour.
	var ribbon := UI_STYLES.DIALOGUE_NAMEPLATE.duplicate() as StyleBoxTexture
	ribbon.modulate_color = Color.WHITE
	ribbon.content_margin_right = CAPTION_MARGIN_RIGHT_PIXELS
	ribbon.content_margin_top = CAPTION_MARGIN_VERTICAL_PIXELS
	ribbon.content_margin_bottom = CAPTION_MARGIN_VERTICAL_PIXELS
	ribbon.texture_margin_left = ribbon.texture.get_width() * 0.2
	_caption = PanelContainer.new()
	_caption.add_theme_stylebox_override("panel", ribbon)
	_caption.scale = Vector2.ONE * ART_SCALE
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_caption)
	_caption_text = RichTextLabel.new()
	_caption_text.bbcode_enabled = true
	_caption_text.fit_content = true
	_caption_text.scroll_active = false
	_caption_text.autowrap_mode = TextServer.AUTOWRAP_OFF
	_caption_text.add_theme_font_override("normal_font", UI_FONTS.HANDWRITING)
	_caption_text.add_theme_font_size_override("normal_font_size", CAPTION_FONT_SIZE)
	_caption_text.add_theme_color_override("default_color", CAPTION_COLOR)
	_caption_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.add_child(_caption_text)
	_caption_text.minimum_size_changed.connect(_caption.reset_size)
