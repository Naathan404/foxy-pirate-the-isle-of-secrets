extends Node
## A rest point earned by a raid: the campfire stays hidden until every stage of the room is
## cleared, then flares up and the room becomes a safe room. The campfire must be a fixed node
## of the scene, so a save made beside it can be loaded again. With `kindle_after_flag` the fire
## also waits for that story flag (a tutorial that must finish first), so the flare never talks
## over it. A `waystone` standing in the camp counts as repaired from the moment the fire is
## lit, so it is never a destination while the raid is still waiting.

const ROOM_BANNER := preload("res://ui/room_banner/room_banner.gd")
const KINDLE_DELAY_SECONDS := 1.6
const FLARE_SECONDS := 0.7
const FLARE_START_SCALE := 0.1
const FLARE_SHAKE_PIXELS := 4.0
const BANNER_ACCENT := Color(1.0, 0.6, 0.24)

@export var room: BaseRoom
@export var lockdown: RaidLockdown
@export var campfire: Node3D
## The waystone under `campfire` that the won raid hands over already repaired; may be empty.
@export var waystone: BuildingDefinition
@export var title: String = "A CAMPFIRE IS LIT"
@export var subtitle: String = "Rest here to recover your health and stamina."
## Story flag that must be set before the fire is lit; empty lights it as soon as the raid ends.
@export var kindle_after_flag: StringName = &""

var _kindled := false


func _ready() -> void:
	if room == null or lockdown == null or campfire == null:
		push_error("RaidCampfire: assign the room, its lockdown and the campfire.")
		return
	if _is_earned():
		# Set before the room is ready, so it grants the safe-room permission itself.
		_kindled = true
		room.safe_room = true
		_set_lit(true)
		_restore_waystone()
		return
	_set_lit(false)
	if not lockdown.is_cleared():
		lockdown.raid_cleared.connect(_try_kindle, CONNECT_ONE_SHOT)
	if not kindle_after_flag.is_empty():
		get_node("/root/GameManager").story_flag_set.connect(_on_story_flag_set)


func _is_earned() -> bool:
	if not lockdown.is_cleared():
		return false
	return (
		kindle_after_flag.is_empty()
		or get_node("/root/GameManager").has_story_flag(kindle_after_flag)
	)


func _on_story_flag_set(flag: StringName) -> void:
	if flag == kindle_after_flag:
		_try_kindle()


func _try_kindle() -> void:
	if _kindled or not _is_earned():
		return
	_kindled = true
	_kindle()


func _kindle() -> void:
	await create_tween().tween_interval(KINDLE_DELAY_SECONDS).finished
	room.become_safe()
	_set_lit(true)
	_restore_waystone()
	var rest_scale := campfire.scale
	campfire.scale = rest_scale * FLARE_START_SCALE
	var flare := create_tween().tween_property(campfire, "scale", rest_scale, FLARE_SECONDS)
	flare.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	get_node("/root/ScreenShakeController").request(FLARE_SHAKE_PIXELS, FLARE_SECONDS)
	ROOM_BANNER.announce(room, title, subtitle, BANNER_ACCENT)


func _restore_waystone() -> void:
	if waystone == null:
		return
	var session := get_node("/root/GameManager")
	if not waystone.is_restored(session):
		session.set_story_flag(waystone.flag)


func _set_lit(lit: bool) -> void:
	campfire.visible = lit
	# Disabled nodes leave the physics space, so the hidden fire blocks and offers nothing.
	campfire.process_mode = Node.PROCESS_MODE_INHERIT if lit else Node.PROCESS_MODE_DISABLED
