class_name StarLanternView
extends Node3D
## The star lantern itself: a brass frame on a post and one glass point per shard. The big one
## stands in room 03; the small one at the landing mirrors it, so the hunt shows from the start.

const POP_SCALE := 1.45
const POP_SECONDS := 0.45
const FLARE_ENERGY_RATIO := 3.0
const FLARE_SECONDS := 1.6
## A half-filled star glows less than a whole one.
const FIRST_POINT_LIGHT_SHARE := 0.3
const BREATH_SHARE := 0.12
const BREATH_RADIANS_PER_SECOND := 1.7
const HALO_METERS := 7.5
const HALO_COLOR := Color(1.0, 0.84, 0.55)
## Halo opacity of the whole star at rest.
const HALO_ALPHA := 0.34

## One sprite per shard, in `MistyStar.Shard` order.
@export var points: Array[Sprite3D] = []
@export var light: OmniLight3D
@export var star_center: Marker3D
@export var sparks: CPUParticles3D

var _halo: Sprite3D
var _full_energy := 0.0
var _energy := 0.0
var _clock := 0.0


func _ready() -> void:
	_full_energy = light.light_energy
	light.light_energy = 0.0
	for point in points:
		point.hide()
	_halo = _build_halo()
	set_process(false)


func _process(delta: float) -> void:
	_clock += delta
	var breath := 1.0 + sin(_clock * BREATH_RADIANS_PER_SECOND) * BREATH_SHARE
	light.light_energy = _energy * breath
	_halo.modulate.a = minf(_energy / _full_energy * HALO_ALPHA * breath, 1.0)


## Shows the points that are already in place, without any fanfare.
func show_set_points(session: Node) -> void:
	for shard in points.size():
		points[shard].visible = MistyStar.is_set(session, shard)
	_refresh_light()


func pop_point(shard: int) -> void:
	var point := points[shard]
	var rest_scale := point.scale
	point.scale = rest_scale * POP_SCALE
	point.show()
	var pop := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(point, "scale", rest_scale, POP_SECONDS)
	sparks.color = MistyStar.COLORS[shard]
	sparks.restart()
	_refresh_light()


## The whole star burns up for a moment, then settles.
func flare() -> void:
	sparks.color = Color.WHITE
	sparks.restart()
	var flare_tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	flare_tween.tween_property(self, "_energy", _full_energy, FLARE_SECONDS).from(
		_full_energy * FLARE_ENERGY_RATIO
	)


func get_star_position() -> Vector3:
	return star_center.global_position


func _refresh_light() -> void:
	var shown := points.filter(func(point: Sprite3D) -> bool: return point.visible).size()
	set_process(shown > 0)
	_halo.visible = shown > 0
	if shown == 0:
		_energy = 0.0
		light.light_energy = 0.0
		return
	_energy = _full_energy * lerpf(FIRST_POINT_LIGHT_SHARE, 1.0, float(shown) / points.size())


## Drawn behind the frame, so the brass stays dark against its own light.
func _build_halo() -> Sprite3D:
	var texture := SwampFloraFeedback.get_soft_orb_texture()
	var halo := Sprite3D.new()
	halo.texture = texture
	halo.pixel_size = HALO_METERS / texture.get_width()
	halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	halo.shaded = false
	halo.modulate = Color(HALO_COLOR, 0.0)
	halo.visible = false
	star_center.add_child(halo)
	return halo
