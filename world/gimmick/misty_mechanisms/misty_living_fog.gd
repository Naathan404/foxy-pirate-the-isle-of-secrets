class_name MistyLivingFog
extends Node3D
## A bank of fog that drifts after Foxy (Misty room 13) and hides the monsters around her. A lit
## pillar burns the fog away around itself, so she fights beside one. When `done_flag` is set the
## fog lets go and thins out for good.

const PLAYER_GROUP := &"player"
const LEAVE_SECONDS := 2.5

@export var zone: DenseFogZone
@export var pillars: Array[MistySustainPillar] = []
@export_range(0.5, 12.0, 0.1, "suffix:m/s") var follow_speed: float = 4.5
## It settles this close to Foxy instead of jittering on top of her.
@export_range(0.0, 5.0, 0.1, "suffix:m") var settle_meters: float = 0.6
## A lit pillar clears the fog this far around it.
@export_range(1.0, 20.0, 0.5, "suffix:m") var reveal_meters: float = 10.0
## The middle of the fog never leaves this box (X, Z), centred on this node.
@export var roam_half_extents := Vector2(12.0, 12.0)
@export var done_flag: StringName


func _ready() -> void:
	var manager := get_node("/root/GameManager")
	if manager.has_story_flag(done_flag):
		zone.queue_free()
		queue_free()
		return
	manager.story_flag_set.connect(_on_story_flag_set)
	for pillar in pillars:
		pillar.lit_changed.connect(_on_pillar_lit_changed.bind(pillar))


func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(PLAYER_GROUP) as Player
	if player != null and not player.dead:
		_drift_to(player.global_position, delta)
	# The zone only takes a light it is near, so ask again as it drifts.
	for pillar in pillars:
		if pillar.is_lit():
			zone.set_fixed_reveal(pillar, reveal_meters)


func _drift_to(point: Vector3, delta: float) -> void:
	var goal := to_local(point)
	goal.x = clampf(goal.x, -roam_half_extents.x, roam_half_extents.x)
	goal.z = clampf(goal.z, -roam_half_extents.y, roam_half_extents.y)
	goal = to_global(goal)
	goal.y = zone.global_position.y
	if zone.global_position.distance_to(goal) > settle_meters:
		zone.global_position = zone.global_position.move_toward(goal, follow_speed * delta)


func _on_pillar_lit_changed(lit: bool, pillar: MistySustainPillar) -> void:
	if not lit:
		zone.clear_fixed_reveal(pillar)


func _on_story_flag_set(flag: StringName) -> void:
	if flag != done_flag:
		return
	set_physics_process(false)
	var leave := create_tween()
	leave.tween_property(zone, "density", 0.2, LEAVE_SECONDS)
	leave.tween_callback(zone.queue_free)
	leave.tween_callback(queue_free)
