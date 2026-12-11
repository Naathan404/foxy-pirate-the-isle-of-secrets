class_name SilasPurseLabel
extends Label
## The gold counter in Silas's purse: counts towards a new balance and shrinks large numbers.

## The purse row fits the coin plus about seven digits at full size; larger balances shrink.
const TEXT_WIDTH_PIXELS := 164.0
const FONT_SIZE := 32
const MIN_FONT_SIZE := 16

@export_range(0.05, 1.0, 0.01, "suffix:s") var count_seconds: float = 0.35

var _shown_gold: int = 0
var _tween: Tween


func show_balance(balance: int, animate: bool) -> void:
	stop()
	tooltip_text = tr("%s gold") % InventoryMenuFormat.grouped(balance)
	if not animate or not is_visible_in_tree():
		_set_shown_gold(balance)
		return
	# Keeps counting while the tree is paused and ignores hit-stop time scale.
	_tween = create_tween()
	_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.set_ignore_time_scale(true)
	_tween.tween_method(_set_shown_gold, _shown_gold, balance, count_seconds)


func stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()


func _set_shown_gold(value: int) -> void:
	_shown_gold = value
	text = InventoryMenuFormat.grouped(value)
	InventoryMenuFormat.fit_font_size(self, TEXT_WIDTH_PIXELS, FONT_SIZE, MIN_FONT_SIZE)
