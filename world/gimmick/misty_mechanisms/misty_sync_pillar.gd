class_name MistySyncPillar
extends MistyGimmickProp

signal completed

const COMPLETION_COLOR := Color(1.0, 1.0, 1.0)

@export_group("Requirements")
@export var sustain_pillars: Array[MistySustainPillar] = []
@export var burst_pillars: Array[MistyBurstPillar] = []
@export var guardian_pillars: Array[MistyGuardianPillar] = []
@export_range(0.0, 10.0, 0.05, "suffix:s") var sustain_overlap_seconds: float = 0.5

@export_group("Result")
@export var exit_seal: ExitSeal
@export var chest_scene: PackedScene
@export var chest_marker: Marker3D
@export var completion_flag: StringName

var _sustain_done: bool = false
var _overlap_seconds: float = 0.0
var _completed: bool = false

@onready var _status: Label3D = $Status
@onready var _game_manager := get_node("/root/GameManager")


func _ready() -> void:
	super()
	if not completion_flag.is_empty() and _game_manager.has_story_flag(completion_flag):
		_finish.call_deferred(false)
	else:
		_refresh_progress()


func _physics_process(delta: float) -> void:
	if _completed:
		return
	if not _sustain_done and not sustain_pillars.is_empty():
		var all_lit := true
		for pillar: MistySustainPillar in sustain_pillars:
			if not is_instance_valid(pillar) or not pillar.is_lit():
				all_lit = false
				break
		_overlap_seconds = _overlap_seconds + delta if all_lit else 0.0
		_sustain_done = all_lit and _overlap_seconds >= sustain_overlap_seconds
		if _sustain_done:
			for pillar: MistySustainPillar in sustain_pillars:
				pillar.confirm_activation()
	_refresh_progress()


func is_completed() -> bool:
	return _completed


func receive_damage(damage: DamageContext) -> float:
	if not _is_player_hit(damage):
		return 0.0
	_refresh_progress()
	return _confirm_gimmick_hit(damage)


func _refresh_progress() -> void:
	if _completed:
		return
	var total := burst_pillars.size() + guardian_pillars.size() + int(not sustain_pillars.is_empty())
	var done := int(_sustain_done)
	for pillar: MistyBurstPillar in burst_pillars:
		done += int(is_instance_valid(pillar) and pillar.is_charged())
	for pillar: MistyGuardianPillar in guardian_pillars:
		done += int(is_instance_valid(pillar) and pillar.has_completed_defense())
	_status.text = tr("Synced %d/%d") % [done, total]
	if total > 0 and done == total:
		_finish()


func _finish(flash: bool = true) -> void:
	if _completed:
		return
	_completed = true
	_show_completion(COMPLETION_COLOR, flash)
	_status.text = tr("Synced")
	if not flash:
		for pillar: MistySustainPillar in sustain_pillars:
			if is_instance_valid(pillar):
				pillar.confirm_activation(false)
	if is_instance_valid(exit_seal):
		exit_seal.open()
	if not completion_flag.is_empty():
		_game_manager.set_story_flag(completion_flag)
	_spawn_reward(chest_scene, chest_marker)
	completed.emit()
