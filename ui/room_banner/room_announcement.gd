extends Node
## Names a notable room with a title card each time Foxy arrives. Place it as a child of the
## room.

const ROOM_BANNER := preload("res://ui/room_banner/room_banner.gd")
const ARRIVAL_DELAY_SECONDS := 0.35

@export var title: String = ""
@export var subtitle: String = ""
@export var accent: Color = Color(1.0, 0.78, 0.32)
## Optional. A danger warning stays quiet once this raid has been cleared.
@export var quiet_after: RaidLockdown
## Optional. Same, for rooms that record completion as a story flag instead.
@export var quiet_flag: StringName
@export var announce_on_seal_open: ExitSeal


func _ready() -> void:
	if announce_on_seal_open != null:
		announce_on_seal_open.opened.connect(_announce)
	else:
		_announce.call_deferred()


func _announce() -> void:
	var manager := get_node("/root/GameManager")
	# The room is built behind the black fade; the card waits until Foxy can see it.
	if manager.state == manager.State.TRANSITION:
		await manager.scene_transition_finished
	if not is_inside_tree():
		return
	await create_tween().tween_interval(ARRIVAL_DELAY_SECONDS).finished
	if quiet_after != null and quiet_after.is_cleared():
		return
	if not quiet_flag.is_empty() and manager.has_story_flag(quiet_flag):
		return
	ROOM_BANNER.announce(get_parent(), title, subtitle, accent)
