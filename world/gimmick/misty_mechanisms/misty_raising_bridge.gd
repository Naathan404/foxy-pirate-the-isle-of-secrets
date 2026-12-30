class_name MistyRaisingBridge
extends Node3D
## A plank bridge sunk under a deep-water channel. It rises when its Sync pillar completes, when
## its raid is won, or when another gimmick calls `raise` (MistyBirdChorus), and stays up for
## the rest of the run (`open_flag`). While sunk, `Blocker` closes the gap the deep-water posts
## leave for it, so nobody walks across the water on the floor below.

const RISE_SECONDS := 1.2
const SUNK_DEPTH_METERS := 0.45
const SIGNAL_COLOR := Color(1.0, 0.78, 0.4)
const RAISED_TEXT := "MISTY_28_BRIDGE"

@export var sync_pillar: MistySyncPillar
## Set this instead of a pillar for a bridge that only comes up once the fight is over.
@export var raid: RaidLockdown
@export var open_flag: StringName

@onready var _cue := $Cue as GimmickCue
@onready var _visual: Node3D = $Visual
@onready var _blocker_shape: CollisionShape3D = $Blocker/CollisionShape3D
@onready var _game_manager := get_node("/root/GameManager")


func _ready() -> void:
	if open_flag.is_empty():
		push_error("MistyRaisingBridge needs an open flag.")
		return
	if is_open():
		_set_raised(true)
		return
	_set_raised(false)
	if sync_pillar != null:
		sync_pillar.completed.connect(raise, CONNECT_ONE_SHOT)
	if raid != null:
		if raid.is_cleared():
			raise.call_deferred()
		raid.raid_cleared.connect(raise, CONNECT_ONE_SHOT)


func is_open() -> bool:
	return _game_manager.has_story_flag(open_flag)


func raise() -> void:
	if is_open():
		return
	_game_manager.set_story_flag(open_flag)
	_visual.visible = true
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_visual, "position:y", 0.0, RISE_SECONDS)
	_blocker_shape.set_deferred("disabled", true)
	_send_open_signal()
	_cue.announce(RAISED_TEXT)


func _send_open_signal() -> void:
	if sync_pillar == null:
		return
	var from := sync_pillar.global_position + Vector3.UP
	var to := global_position + Vector3.UP * 0.5
	GimmickSignal.send(self, from, to, SIGNAL_COLOR, RISE_SECONDS * 0.65)


func _set_raised(raised: bool) -> void:
	_visual.position.y = 0.0 if raised else -SUNK_DEPTH_METERS
	_visual.visible = raised
	_blocker_shape.disabled = raised
