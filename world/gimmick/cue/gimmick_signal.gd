class_name GimmickSignal
extends Node3D
## A string of glowing drops flying in an arc from one point to another: water from a fountain,
## power running to a bridge, spores drifting to the next sac. Shows the player what a gimmick
## just did somewhere else. Frees itself.

const DROP_COUNT := 9
const DROP_SPACING_SECONDS := 0.05
const DROP_SIZE_METERS := 0.42
## The last drop of the string is this much smaller than the first.
const TAIL_SCALE := 0.4

var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _travel_seconds := 0.5
var _stream_seconds := 0.0
var _arc_meters := 1.2
var _elapsed := 0.0
var _drops: Array[Sprite3D] = []


## Sends one string of drops. With `stream_seconds` they keep flowing for that long.
static func send(
	parent: Node,
	from: Vector3,
	to: Vector3,
	color: Color,
	travel_seconds: float,
	stream_seconds: float = 0.0,
	arc_meters: float = 1.2
) -> GimmickSignal:
	var flight := GimmickSignal.new()
	flight._from = from
	flight._to = to
	flight._travel_seconds = maxf(travel_seconds, 0.05)
	flight._stream_seconds = stream_seconds
	flight._arc_meters = arc_meters
	parent.add_child(flight)
	flight.top_level = true
	flight._build(color)
	return flight


func _process(delta: float) -> void:
	_elapsed += delta
	var alive := false
	var cycle := maxf(_travel_seconds, DROP_COUNT * DROP_SPACING_SECONDS)
	for index in _drops.size():
		var age := _elapsed - index * DROP_SPACING_SECONDS
		if age > 0.0 and _stream_seconds > 0.0:
			var lap := floorf(age / cycle)
			if lap * cycle + index * DROP_SPACING_SECONDS < _stream_seconds:
				age -= lap * cycle
		var progress := age / _travel_seconds
		alive = alive or progress < 1.0 or _elapsed < _stream_seconds
		var drop := _drops[index]
		drop.visible = progress > 0.0 and progress < 1.0
		if drop.visible:
			var lift := _arc_meters * 4.0 * progress * (1.0 - progress)
			drop.global_position = _from.lerp(_to, progress) + Vector3.UP * lift
	if not alive:
		queue_free()


func _build(color: Color) -> void:
	var texture := SwampFloraFeedback.get_soft_orb_texture()
	for index in DROP_COUNT:
		var drop := Sprite3D.new()
		drop.texture = texture
		drop.pixel_size = DROP_SIZE_METERS / texture.get_width()
		drop.scale = Vector3.ONE * lerpf(1.0, TAIL_SCALE, index / float(DROP_COUNT - 1))
		drop.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		drop.shaded = false
		drop.modulate = color
		drop.visible = false
		add_child(drop)
		_drops.append(drop)
