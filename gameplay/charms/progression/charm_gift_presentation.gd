extends "res://gameplay/charms/progression/charm_unlock_presentation.gd"
## The Charm reveal for a gift: the Charm rises from the giver, shows its name and flies into
## Foxy by itself. There is no pickup behind it and nothing to read twice, so it does not wait.

signal finished

const GIFT_HEADING := "CHARM_GIFT_RECEIVED_TITLE"
const GIFT_EYEBROW := "CHARM_GIFT_RECEIVED_EYEBROW"

## How long the named Charm hangs in the air before it flies to Foxy.
@export_range(0.0, 3.0, 0.05, "suffix:s") var hold_seconds := 0.9


func _process(delta: float) -> void:
	super(delta)
	if not _restored and phase == Phase.WAITING and elapsed >= hold_seconds:
		phase = Phase.OUTRO
		elapsed = 0.0
		_confirm_sound.play()


func begin_gift(gift: CharmData, actor: Player, from_world: Vector3) -> void:
	charm = gift
	_open(actor, from_world)


func _source_valid() -> bool:
	return true


func _build_ui() -> void:
	super()
	_heading.setup(tr(GIFT_EYEBROW), tr(GIFT_HEADING))
	var tags := PackedStringArray([tr("Passive") if charm.is_passive() else tr("Active")])
	tags.append(tr("Charm"))
	_card.setup(tr(charm.display_name), "", "", tags, [] as Array[Dictionary])
	_card.set_prompt_visible(false)


func _finish(success: bool) -> void:
	if _restored:
		return
	super(success)
	finished.emit()
