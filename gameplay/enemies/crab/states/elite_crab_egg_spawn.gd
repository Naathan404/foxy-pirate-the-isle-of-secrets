class_name EliteCrabEggSpawn
extends EnemyState

const WINDUP_RADIUS_METERS := 2.6
const RELEASE_RADIUS_METERS := 2.0
const RELEASE_SHAKE_PIXELS := 5.0
const RELEASE_SHAKE_SECONDS := 0.22

@export_range(0.1, 3.0, 0.05, "suffix:s") var windup_seconds: float = 0.9
@export_range(0.1, 3.0, 0.05, "suffix:s") var recovery_seconds: float = 0.7

var _released: bool = false
var _marker: MeshInstance3D
var _feedback: EliteFeedback


func _enter() -> void:
	enemy.stop_movement()
	enemy._stop_contact_damage()
	enemy.end_active_attack()
	_released = false
	timer = windup_seconds
	_marker = CrabBroodVfx.create_marker(
		enemy.get_parent(), enemy.global_position, WINDUP_RADIUS_METERS
	)
	_feedback = enemy.get_node_or_null("EliteFeedback") as EliteFeedback
	if _feedback != null:
		_feedback.begin_telegraph(CrabBroodVfx.BROOD_COLOR)
	LootTrailPool.for_scene(enemy)
	if not enemy.play_directional_animation(&"egg_spawn", true):
		enemy.play_directional_animation(&"idle", true)


func _exit() -> void:
	if is_instance_valid(_marker):
		_marker.queue_free()
	if is_instance_valid(_feedback):
		_feedback.end_telegraph()
	var crab := enemy as EliteCrab
	if crab != null and not _released and not crab.dead:
		crab.retry_egg_spawn()


func _update(delta: float) -> void:
	enemy.stop_movement(delta)
	if not _released and is_instance_valid(_marker):
		var progress := clampf(1.0 - timer / windup_seconds, 0.0, 1.0)
		(_marker.material_override as ShaderMaterial).set_shader_parameter("progress", progress)
	if update_timer(delta):
		if _released:
			request_state(&"patrol")
			return
		_released = true
		timer = recovery_seconds
		if is_instance_valid(_marker):
			_marker.hide()
		if _feedback != null:
			_feedback.end_telegraph()
		CrabBroodVfx.burst(enemy.get_parent(), enemy.global_position, RELEASE_RADIUS_METERS)
		enemy.get_node("/root/ScreenShakeController").request(
			RELEASE_SHAKE_PIXELS, RELEASE_SHAKE_SECONDS
		)
		(enemy as EliteCrab).launch_eggs()
