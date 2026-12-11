extends ItemPickup
## Uses the existing pickup presentation and attraction, but returns currency, never an item.

const UI_FONTS := preload("res://ui/shared/ui_fonts.gd")
const TEXTURE := preload("res://assets/sprites/items/death_gold_bag.png")

var recovery: Node
var gold_amount: int = 0


func _ready() -> void:
	item = BaseItem.new()
	item.icon = TEXTURE
	item.display_name = "Lost Gold"
	super()
	show_highlight()
	var value := Label3D.new()
	value.font = UI_FONTS.BODY
	value.text = tr("%d Gold") % gold_amount
	value.position.y = 1.7
	value.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	value.font_size = 48
	value.pixel_size = 0.008
	value.modulate = Color("ffe4ae")
	add_child(value)


func _uses_common_loot_radius() -> bool:
	# Recovering lost Gold remains a deliberate close-range pickup.
	return false


func _can_attract(target: Node3D) -> bool:
	if not is_instance_valid(recovery) or not target is Player or get_tree().paused:
		return false
	return (
		_can_be_picked_up
		and not _collecting
		and not is_queued_for_deletion()
		and not target.dead
		and not target.is_gameplay_input_blocked()
	)


func _collect(target: Node3D) -> void:
	if not _can_attract(target):
		_attraction.retry()
		return
	_collecting = true
	if not recovery.recover(self):
		_collecting = false
		_attraction.retry()
		return
	_can_be_picked_up = false
	var display := target.get_node_or_null("PlayerHUD/GoldDisplay")
	if display != null:
		display.play_pickup_fly(global_position)
	_attraction.complete()
