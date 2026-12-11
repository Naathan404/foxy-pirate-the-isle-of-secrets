class_name SilasParcelOdds
extends VBoxContainer
## The published chances, shown where an item's description usually is.

const KIND_KEYS: Dictionary[SilasParcels.Kind, String] = {
	SilasParcels.Kind.SUPPLIES: "SILAS_ODDS_SUPPLIES",
	SilasParcels.Kind.MATERIALS: "SILAS_ODDS_MATERIALS",
	SilasParcels.Kind.CHARM: "SILAS_ODDS_CHARM",
}
const HEADING_COLOR := Color(0.95, 0.5, 0.46)
const CHARM_COLOR := Color(0.96, 0.76, 0.38)
const FONT_SIZE := 18


func present(context: SilasParcels.Context, state: SilasParcelState) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_add_row(tr("SILAS_ODDS_FIRST"), "", HEADING_COLOR)
	var first := "%d–%d" % [SilasParcels.MIN_MATERIALS, SilasParcels.MAX_MATERIALS]
	_add_row(tr("SILAS_ODDS_MATERIALS") % first, "100%")
	var second := tr("SILAS_ODDS_MATERIALS") % first
	if SilasParcels.has_supplies(context):
		var ammunition := "%d–%d" % [SilasParcels.MIN_AMMUNITION, SilasParcels.MAX_AMMUNITION]
		second = tr("SILAS_ODDS_SECOND") % ammunition
	_add_row(second, "100%")
	_add_row(tr("SILAS_ODDS_THIRD"), "", HEADING_COLOR)
	var odds := SilasParcels.third_card_odds(context, state)
	for kind: SilasParcels.Kind in odds:
		var title := tr(KIND_KEYS[kind])
		if kind == SilasParcels.Kind.MATERIALS:
			title = title % str(SilasParcels.BONUS_MATERIALS)
		var color := CHARM_COLOR if kind == SilasParcels.Kind.CHARM else Color.WHITE
		_add_row(title, "%d%%" % odds[kind], color)


func _add_row(title: String, chance: String, color: Color = Color.WHITE) -> void:
	var row := HBoxContainer.new()
	add_child(row)
	for content: String in [title, chance]:
		var label := Label.new()
		label.theme_type_variation = &"BodyLabel"
		label.add_theme_font_size_override("font_size", FONT_SIZE)
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.modulate = color
		label.text = content
		row.add_child(label)
	(row.get_child(0) as Label).size_flags_horizontal = Control.SIZE_EXPAND_FILL
