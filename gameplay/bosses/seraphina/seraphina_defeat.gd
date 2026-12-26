extends Node
## Seraphina's last moments. She sinks to the ground, reaches out once more and lets go.
## Then her color drains and her body falls apart from the neck to the tip of the tail.

signal finished

const LEAP := preload("res://gameplay/bosses/seraphina/seraphina_leap.gd")
const REAR := preload("res://gameplay/bosses/seraphina/seraphina_rear_combat.gd")
const FEEDBACK := preload("res://gameplay/bosses/seraphina/seraphina_feedback.gd")
const MIST := preload("res://gameplay/bosses/seraphina/seraphina_mist_vfx.gd")
const VISUAL_BRIDGE := preload("res://gameplay/bosses/seraphina/seraphina_visual_bridge.gd")

const SINK_SECONDS := 2.1
const PALE_SECONDS := 0.9
const CRUMBLE_SECONDS := 1.6
const FALL_ACCELERATION := 26.0
const DUST_RADIUS_METERS := 2.2

var _boss: SeraphinaBoss
var _bridge: SeraphinaVisualBridge
var _head_height := 0.0
var _fall_speed := 0.0
var _age := 0.0
var _flying := false
var _touched_down := false
var _crumbling := false


func begin(boss: SeraphinaBoss, head_height: float, in_the_air: bool) -> void:
	_boss = boss
	_bridge = boss.get_visual_bridge()
	_head_height = head_height
	_flying = in_the_air
	FEEDBACK.play_defeat(boss, boss.global_position)
	if not _flying:
		_let_go()


func _physics_process(delta: float) -> void:
	if _flying:
		# A coil in the air comes down where it was heading, but hurts nobody.
		_flying = LEAP.fly(_boss, delta) < 1.0
		_bridge.update_tail_path(_boss.global_position, Vector3.ZERO, 0.0, delta)
		if not _flying:
			FEEDBACK.play_leap(_boss, _boss.global_position, true)
			_let_go()
		return
	_age += delta
	if _age < SINK_SECONDS:
		_sink(delta)
		return
	var crumble := (_age - SINK_SECONDS - PALE_SECONDS) / CRUMBLE_SECONDS
	var pale := (_age - SINK_SECONDS) / PALE_SECONDS
	_bridge.body_attack_cmd(&"decay", [clampf(pale, 0.0, 1.0), clampf(crumble, 0.0, 1.0)])
	if crumble > 0.0 and not _crumbling:
		_crumbling = true
		var body := _bridge.body_attack_cmd(&"body")
		FEEDBACK.play_defeat_crumble(_boss, body[0])
		MIST.crumble_sparks(
			_boss.get_parent(), PackedVector3Array(body), MIST.IMPACT_COLOR, CRUMBLE_SECONDS
		)
	if crumble >= 1.0:
		set_physics_process(false)
		finished.emit()


func _let_go() -> void:
	# She falls away from her own body, which would hide her.
	var body := _bridge.body_attack_cmd(&"body")
	var center := Vector3.ZERO
	for joint: Vector3 in body:
		center += joint / float(body.size())
	_bridge.play_state(VISUAL_BRIDGE.VisualState.DEATH, body[0] - center)


func _sink(delta: float) -> void:
	# A head in the air falls. One below the ground stays there with the hole it went into.
	if _head_height > 0.0:
		_fall_speed += FALL_ACCELERATION * delta
		_head_height = maxf(0.0, _head_height - _fall_speed * delta)
	REAR.tick_interrupt(_boss, delta)
	_bridge.update_tail_path(_boss.global_position, Vector3.ZERO, _head_height, delta)
	if not _touched_down and _age >= SeraphinaUpperRig.LET_GO_SECONDS and _head_height >= 0.0:
		_touched_down = true
		FEEDBACK.play_defeat_thud(_boss, _bridge.get_tail_head_position())
		MIST.mist_burst(
			_boss.get_parent(), _bridge.get_tail_head_position(), DUST_RADIUS_METERS
		)
