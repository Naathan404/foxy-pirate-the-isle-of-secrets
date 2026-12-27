class_name MistyGhostOrder
extends Node3D
## The faded quarter's silent hint (Misty room 37). A faceless figure of mist stands by the
## Burst pillar Foxy must charge next; the order is shuffled on every visit. Charging the
## pillar it stands by moves it to the next one. Charging any other pillar drains only that
## pillar: a slip costs a moment, never the pillars already done. When every pillar is
## charged the figure fades.

const FADE_SECONDS := 0.6
const BOB_METERS := 0.08
const BOB_SPEED := 1.6
## Clear of the pillar and its ring, on the side nearer the camera.
const STAND_OFFSET := Vector3(-2.1, 0.0, 0.7)
const MIST_COLOR := Color(0.78, 0.97, 1.0)
const TRAIL_SECONDS := 1.0
const TRAIL_LIFT_METERS := 0.9
const STRIKE_PROMPT := "MISTY_37_PILLAR"
const WRONG_PILLAR_PROMPT := "MISTY_37_WRONG"

@export var burst_pillars: Array[MistyBurstPillar] = []
@export var sync_pillar: MistySyncPillar
@export_range(0.0, 1.0, 0.05) var figure_alpha: float = 0.92
## One look per pillar in the order (a villager hanging laundry, drawing water, a child
## running). Bottom-centred art at the same pixel size as `Figure`.
@export var figure_textures: Array[Texture2D] = []

var _order: Array[MistyBurstPillar] = []
var _step := 0
var _figure: Sprite3D
var _time := 0.0


func _ready() -> void:
	_figure = get_node_or_null("Figure") as Sprite3D
	var manager := get_node_or_null("/root/GameManager")
	var flag := sync_pillar.completion_flag if sync_pillar != null else &""
	if not flag.is_empty() and manager != null and manager.call("has_story_flag", flag):
		_hide_figure()
		return
	_order = burst_pillars.duplicate()
	_order.shuffle()
	for pillar: MistyBurstPillar in burst_pillars:
		pillar.charged.connect(_on_charged.bind(pillar))
		pillar.set_prompt(STRIKE_PROMPT)
	_move_figure()


func next_pillar() -> MistyBurstPillar:
	return _order[_step] if _step < _order.size() else null


func _process(delta: float) -> void:
	if _figure == null or not _figure.visible:
		return
	_time += delta
	_figure.position.y = sin(_time * BOB_SPEED) * BOB_METERS


func _on_charged(pillar: MistyBurstPillar) -> void:
	if _step >= _order.size():
		return
	if pillar != _order[_step]:
		pillar.reject_charge(WRONG_PILLAR_PROMPT)
		return
	_step += 1
	if _step >= _order.size():
		_hide_figure()
	else:
		_move_figure()


func _move_figure() -> void:
	var target := next_pillar()
	if target == null:
		return
	var left := global_position
	global_position = target.global_position + STAND_OFFSET
	if _step > 0:
		# A string of mist shows where it went.
		var lift := Vector3.UP * TRAIL_LIFT_METERS
		GimmickSignal.send(
			get_parent(), left + lift, global_position + lift, MIST_COLOR, TRAIL_SECONDS
		)
	if _figure != null and not figure_textures.is_empty():
		_figure.texture = figure_textures[_step % figure_textures.size()]
		_figure.offset.y = _figure.texture.get_height() * 0.5
	if _figure != null:
		_figure.visible = true
		_figure.modulate.a = 0.0
		create_tween().tween_property(_figure, "modulate:a", figure_alpha, FADE_SECONDS)


func _hide_figure() -> void:
	if _figure == null:
		return
	var tween := create_tween()
	tween.tween_property(_figure, "modulate:a", 0.0, FADE_SECONDS)
	tween.tween_callback(_figure.hide)
