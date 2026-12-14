class_name SeraphinaPhaseThreeTalk
extends RefCounted
## The exchange between Foxy and Seraphina when she enters her last phase. The fight stands
## still while it plays. With no timeline file yet, or no stage in the room, nothing is shown
## and the fight goes straight on, so the phase never waits on missing content.

const COMBAT_VFX := preload("res://gameplay/bosses/seraphina/seraphina_combat_vfx.gd")
const TIMELINE := "res://dialog/bosses/seraphina/phase_three.dtl"
const STAGE_NODE := ^"BossCutsceneStage"
const FRAME_FOV_SCALE := 0.86
const FRAME_SECONDS := 0.6
## Where the shot centres, from Foxy (0) to Seraphina (1).
const FRAME_BOSS_BIAS := 0.6
const RELEASE_CAMERA_SECONDS := 0.7


## Freezes `boss`, plays the exchange, then shows the phase banner and calls `resume`.
static func play(boss: BossBase, resume: Callable) -> void:
	var stage := boss.get_parent().get_node_or_null(STAGE_NODE) as BossCutsceneStage
	var player := boss.target as Player
	if (
		stage == null
		or stage.is_active()
		or player == null
		or player.dead
		or not ResourceLoader.exists(TIMELINE)
	):
		_finish(boss, null, resume)
		return
	_hold(boss, true)
	stage.begin(player)
	var shot := player.global_position.lerp(boss.global_position, FRAME_BOSS_BIAS)
	shot.y = player.global_position.y
	stage.frame_camera(shot, FRAME_FOV_SCALE, FRAME_SECONDS)
	var done := _finish.bind(boss, stage, resume)
	stage.dialogue_finished.connect(done, CONNECT_ONE_SHOT)
	if not stage.play_dialogue(TIMELINE):
		stage.dialogue_finished.disconnect(done)
		done.call()


static func _finish(boss: BossBase, stage: BossCutsceneStage, resume: Callable) -> void:
	if stage != null:
		stage.finish(RELEASE_CAMERA_SECONDS)
	if not is_instance_valid(boss) or boss.dead:
		return
	_hold(boss, false)
	COMBAT_VFX.show_phase3_banner(boss.get_parent())
	resume.call()


## Nothing moves and nothing can hurt either side while the two talk.
static func _hold(boss: BossBase, held: bool) -> void:
	boss.set_physics_process(not held)
	if is_instance_valid(boss.hurtbox):
		boss.hurtbox.enabled = not held
		boss.hurtbox.set_deferred(&"monitorable", not held)
