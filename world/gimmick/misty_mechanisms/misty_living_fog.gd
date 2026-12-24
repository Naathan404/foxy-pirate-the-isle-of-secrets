class_name MistyLivingFog
extends Node3D
## A bank of fog that drifts after Foxy (Misty room 13). The pillars here sleep in clear air and
## only take a hit while the fog lies over them, so she leads it to each one in turn. When
## `done_flag` is set the fog lets go and thins out for good.

const PLAYER_GROUP := &"player"
const ASLEEP_PROMPT := "MISTY_13_PILLAR_ASLEEP"
const WAKE_COLOR := Color(0.72, 1.0, 0.94)
const WAKE_HEIGHT_METERS := 1.4
const WAKE_SECONDS := 0.5
const LEAVE_SECONDS := 2.5

@export var zone: DenseFogZone
@export var pillars: Array[MistySustainPillar] = []
@export_range(0.5, 12.0, 0.1, "suffix:m/s") var follow_speed: float = 4.5
## It settles this close to Foxy instead of jittering on top of her.
@export_range(0.0, 5.0, 0.1, "suffix:m") var settle_meters: float = 0.6
## A pillar wakes when the middle of the fog is this close.
@export_range(0.5, 10.0, 0.1, "suffix:m") var cover_meters: float = 3.2
## The middle of the fog never leaves this box (X, Z), centred on this node.
@export var roam_half_extents := Vector2(12.0, 12.0)
@export var done_flag: StringName

var _awake: Dictionary[MistySustainPillar, bool] = {}


func _ready() -> void:
	var manager := get_node("/root/GameManager")
	if manager.has_story_flag(done_flag):
		zone.queue_free()
		queue_free()
		return
	manager.story_flag_set.connect(_on_story_flag_set)
	for pillar in pillars:
		_awake[pillar] = false
		pillar.set_doused(true, false, ASLEEP_PROMPT)


func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(PLAYER_GROUP) as Player
	if player != null and not player.dead:
		_drift_to(player.global_position, delta)
	for pillar in pillars:
		_refresh(pillar)


func covers(point: Vector3) -> bool:
	var offset := point - zone.global_position
	return Vector2(offset.x, offset.z).length() <= cover_meters


func _drift_to(point: Vector3, delta: float) -> void:
	var goal := to_local(point)
	goal.x = clampf(goal.x, -roam_half_extents.x, roam_half_extents.x)
	goal.z = clampf(goal.z, -roam_half_extents.y, roam_half_extents.y)
	goal = to_global(goal)
	goal.y = zone.global_position.y
	if zone.global_position.distance_to(goal) > settle_meters:
		zone.global_position = zone.global_position.move_toward(goal, follow_speed * delta)


func _refresh(pillar: MistySustainPillar) -> void:
	var awake := covers(pillar.global_position)
	if awake == _awake[pillar] or pillar.is_lit():
		return
	_awake[pillar] = awake
	pillar.set_doused(not awake, false, ASLEEP_PROMPT)
	if awake:
		# The fog visibly soaks into the pillar.
		var top := pillar.global_position + Vector3.UP * WAKE_HEIGHT_METERS
		var from := zone.global_position + Vector3.UP * WAKE_HEIGHT_METERS
		GimmickSignal.send(get_parent(), from, top, WAKE_COLOR, WAKE_SECONDS)


func _on_story_flag_set(flag: StringName) -> void:
	if flag != done_flag:
		return
	set_physics_process(false)
	var leave := create_tween()
	leave.tween_property(zone, "density", 0.2, LEAVE_SECONDS)
	leave.tween_callback(zone.queue_free)
	leave.tween_callback(queue_free)
