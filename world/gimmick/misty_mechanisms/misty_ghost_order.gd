class_name MistyGhostOrder
extends Node3D
## The faded quarter's silent hint (Misty room 37). A faceless figure of mist stands by the
## Burst pillar Foxy must charge next; the order is shuffled on every visit. Charging the
## pillar it stands by moves it to the next one. Charging any other pillar drains them all
## and the figure goes back to the first. When every pillar is charged the figure fades.

const FADE_SECONDS := 0.6
const BOB_METERS := 0.08
const BOB_SPEED := 1.6
const STAND_OFFSET := Vector3(-1.1, 0.0, 0.6)

@export var burst_pillars: Array[MistyBurstPillar] = []
@export var sync_pillar: MistySyncPillar
@export_range(0.0, 1.0, 0.05) var figure_alpha: float = 0.5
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
		for other: MistyBurstPillar in burst_pillars:
			other.reset_charge()
		_step = 0
	else:
		_step += 1
	if _step >= _order.size():
		_hide_figure()
	else:
		_move_figure()


func _move_figure() -> void:
	var target := next_pillar()
	if target == null:
		return
	global_position = target.global_position + STAND_OFFSET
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
