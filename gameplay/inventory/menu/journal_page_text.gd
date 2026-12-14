class_name JournalPageText
extends RefCounted
## Builds the text blocks of a Journal page (headings, paragraphs, tip card, spoils) at one set
## of font sizes, so the small page and the full-page reader show the same content the same way.

const TEXT := preload("res://ui/localization/game_text.gd")
const UI_ICONS := preload("res://ui/shared/ui_icons.gd")
const CREATURE_TINT := Color(0.77, 0.61, 0.53)
const ELITE_TINT := Color(0.96, 0.76, 0.36)
const BOSS_TINT := Color(0.93, 0.36, 0.38)
const PERCENT := 100.0
const CERTAIN := 1.0
const LOOT_GAP_PIXELS := 10
## The date under a story heading reads as a caption, quieter than the story.
const DATE_ALPHA := 0.7

var heading_size: int
var body_size: int
var loot_icon_pixels: float


## Text still waiting to be written comes back from the translation as empty or as its key.
static func written(key: String) -> String:
	var value := TEXT.text(key)
	return "" if value == key else value


## "Memory: <title>", or only "Memory" while the title is not written.
static func charm_memory_heading(note: MonsterNote) -> String:
	var heading := TEXT.text("JOURNAL_CHARM_MEMORY")
	var title := written(note.memory_title)
	return heading if title.is_empty() else heading + ": " + title


## The kind tag of an unlocked page: Boss, Companion, Charm, Elite creature or Creature.
static func kind_label(note: MonsterNote) -> String:
	match note.layout:
		MonsterNote.Layout.BOSS:
			return TEXT.text("GAME_TEXT_0168")
		MonsterNote.Layout.COMPANION:
			return TEXT.text("JOURNAL_KIND_COMPANION")
		MonsterNote.Layout.CHARM:
			return TEXT.text("JOURNAL_KIND_CHARM")
	return TEXT.text("GAME_TEXT_0326") if note.is_elite else TEXT.text("GAME_TEXT_0260")


static func kind_tint(note: MonsterNote) -> Color:
	match note.layout:
		MonsterNote.Layout.BOSS:
			return BOSS_TINT
		MonsterNote.Layout.MONSTER:
			return ELITE_TINT if note.is_elite else CREATURE_TINT
	return CREATURE_TINT


func _init(heading_font_size: int, body_font_size: int, loot_icon_size_pixels: float) -> void:
	heading_size = heading_font_size
	body_size = body_font_size
	loot_icon_pixels = loot_icon_size_pixels


func add_heading(parent: Control, text: String) -> Label:
	var heading := Label.new()
	heading.text = text
	heading.theme_type_variation = &"HeadingLabel"
	heading.add_theme_font_size_override("font_size", heading_size)
	# Long charm memory titles wrap instead of running off the page.
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(heading)
	return heading


## Returns null and adds nothing when there is no text.
func add_body(parent: Control, text: String) -> Label:
	if text.strip_edges().is_empty():
		return null
	var label := Label.new()
	label.text = text.strip_edges()
	label.theme_type_variation = &"BodyLabel"
	label.add_theme_font_size_override("font_size", body_size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


func add_section(parent: Control, title: String, body: String) -> void:
	if body.strip_edges().is_empty():
		return
	add_heading(parent, title)
	add_body(parent, body)


## A charm memory: its title, the year and place it happened, then the story.
func add_charm_memory(parent: Control, note: MonsterNote) -> void:
	add_dated_section(
		parent, charm_memory_heading(note), written(note.memory_date), written(note.story)
	)


## A heading, a quiet line saying when and where, then the text. No date, no caption line.
func add_dated_section(parent: Control, title: String, date: String, body: String) -> void:
	if body.strip_edges().is_empty():
		return
	add_heading(parent, title)
	var caption := add_body(parent, date)
	if caption != null:
		caption.modulate.a = DATE_ALPHA
	add_body(parent, body)


## The advice the player can act on sits in its own card so it can be found at a glance.
func add_tip(parent: Control, title: String, body: String) -> void:
	if body.strip_edges().is_empty():
		return
	var card := PanelContainer.new()
	card.theme_type_variation = &"JournalTip"
	# Lets the mouse wheel reach the page's ScrollContainer.
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var content := VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_PASS
	content.add_theme_constant_override("separation", 0)
	card.add_child(content)
	add_heading(content, title)
	add_body(content, body)
	parent.add_child(card)


## What a defeat can leave behind, read from the same data the enemy drops from. Charm and
## multiplier bonuses are not included.
func add_spoils(parent: Control, data: EnemyData) -> void:
	var drops_item := data.drop_item != null and data.drop_chance > 0.0
	var drops_gold := data.max_gold_amount > 0 and data.gold_drop_chance > 0.0
	var drops_bonus := data.bonus_drop_item != null and data.bonus_drop_chance > 0.0
	if not drops_item and not drops_bonus and not drops_gold:
		return
	add_heading(parent, TEXT.text("GAME_TEXT_0765"))
	if drops_item:
		_add_loot(
			parent,
			data.drop_item.icon,
			"%s ×%d" % [TEXT.text(data.drop_item.display_name), data.drop_quantity],
			data.drop_chance
		)
	if drops_bonus:
		var count := str(data.bonus_drop_min)
		if data.bonus_drop_max > data.bonus_drop_min:
			count = "%d–%d" % [data.bonus_drop_min, data.bonus_drop_max]
		_add_loot(
			parent,
			data.bonus_drop_item.icon,
			"%s ×%s" % [TEXT.text(data.bonus_drop_item.display_name), count],
			data.bonus_drop_chance
		)
	if drops_gold:
		var amount := str(data.min_gold_amount)
		if data.max_gold_amount > data.min_gold_amount:
			amount = "%d–%d" % [data.min_gold_amount, data.max_gold_amount]
		_add_loot(parent, null, TEXT.text("GAME_TEXT_0030") % amount, data.gold_drop_chance)


func _add_loot(parent: Control, icon: Texture2D, text: String, chance: float) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", LOOT_GAP_PIXELS)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var picture := TextureRect.new()
	picture.custom_minimum_size = Vector2.ONE * loot_icon_pixels
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.texture = icon if icon != null else UI_ICONS.SHOP_BUY
	row.add_child(picture)
	var label := add_body(row, text)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var odds := Label.new()
	odds.theme_type_variation = &"MutedLabel"
	odds.text = (
		TEXT.text("GAME_TEXT_0121") if chance >= CERTAIN else "%d%%" % roundi(chance * PERCENT)
	)
	row.add_child(odds)
	parent.add_child(row)
