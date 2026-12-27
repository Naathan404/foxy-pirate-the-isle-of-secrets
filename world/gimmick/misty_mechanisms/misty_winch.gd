class_name MistyWinch
extends Node3D
## A rope winch on the lagoon bank (Misty room 12). A hit from Foxy turns it: its raft in the
## MistyRaftLine flips (floats or sinks) and so do the rafts on each side of it. Blows that
## follow the last one within `HIT_PAUSE_SECONDS` (the rest of a combo) do not turn it again.

## A dagger combo lands a blow about every 0.34 s: a longer pause marks a new, deliberate hit.
const HIT_PAUSE_SECONDS := 0.45
const BODY_RADIUS_METERS := 0.6
const BODY_HEIGHT_METERS := 1.4
const TURN_SECONDS := 0.3
const SIGN_POSITION := Vector3(1.15, 0.8, 0.1)
const PREVIEW_METERS := 3.4

@export var line: MistyRaftLine
@export_range(0, 9) var raft_index: int = 0

var _visual: Sprite3D
var _last_blow_msec := -1000000
var _previewing := false

@onready var _cue := $Cue as GimmickCue


func _ready() -> void:
	_visual = get_node_or_null("Visual") as Sprite3D
	_build()
	var board := MistyRaftLine.make_sign(raft_index)
	board.position = SIGN_POSITION
	add_child(board)


func _physics_process(_delta: float) -> void:
	if line == null:
		return
	if line.all_floating():
		line.preview(-1)
		_cue.finish()
		set_physics_process(false)
		return
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var near := (
		player != null and global_position.distance_to(player.global_position) <= PREVIEW_METERS
	)
	if near != _previewing:
		_previewing = near
		line.preview(raft_index if near else -1)


func receive_damage(damage: DamageContext) -> float:
	if damage == null or damage.source_team != CombatTeams.PLAYER or line == null:
		return 0.0
	if not _is_fresh_blow():
		return 0.0
	var turned := line.turn(raft_index)
	if turned:
		_cue.count_use()
	if _visual != null:
		# A full turn flips the art twice; a refused turn only jerks it.
		var spin := create_tween()
		var flips := 2 if turned else 0
		for _flip in flips:
			spin.tween_property(_visual, "scale:x", -1.0, TURN_SECONDS * 0.25)
			spin.tween_property(_visual, "scale:x", 1.0, TURN_SECONDS * 0.25)
		if not turned:
			spin.tween_property(_visual, "position:x", 0.06, 0.05)
			spin.tween_property(_visual, "position:x", 0.0, 0.05)
	return 0.0


func _build() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = CombatLayers.WORLD
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = BODY_RADIUS_METERS
	cylinder.height = BODY_HEIGHT_METERS
	shape.shape = cylinder
	shape.position.y = BODY_HEIGHT_METERS * 0.5
	body.add_child(shape)
	add_child(body)
	# Melee and arrows look for enemy hurt boxes.
	var hurt_box := HurtBox.new()
	hurt_box.actor = self
	hurt_box.team = CombatTeams.NONE
	hurt_box.collision_layer = CombatLayers.ENEMY_HURTBOX
	hurt_box.collision_mask = 0
	hurt_box.monitoring = false
	var hurt_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.6, BODY_HEIGHT_METERS, 1.6)
	hurt_shape.shape = box
	hurt_shape.position.y = BODY_HEIGHT_METERS * 0.5
	hurt_box.add_child(hurt_shape)
	add_child(hurt_box)


## True when this blow comes after a pause, not as the rest of a combo.
func _is_fresh_blow() -> bool:
	var now := Time.get_ticks_msec()
	var fresh := now - _last_blow_msec >= int(HIT_PAUSE_SECONDS * 1000.0)
	_last_blow_msec = now
	return fresh
