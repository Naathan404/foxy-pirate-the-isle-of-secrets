class_name BlubberbeardStormCrown
extends Node3D
## Final phase set piece: pillars of standing lightning rise around the island and stray bolts
## keep hitting the sea beyond them. Purely visual; it never touches either fighter.

const BOLT_SHADER := preload("res://world/gimmick/storm/storm_bolt.gdshader")
const THUNDER_SOUND := preload("res://assets/audio/world/thunder_crack.wav")
const CORE_COLOR := Color(1.0, 0.88, 0.98)
const GLOW_COLOR := Color(0.78, 0.22, 1.0)
const PILLAR_WIDTH_METERS := 3.2
const PILLAR_HEIGHT_METERS := 16.0
const STRAY_WIDTH_METERS := 5.0
const STRAY_HEIGHT_METERS := 24.0
const STRAY_SECONDS := 0.45
const RISE_SECONDS := 0.5
const RISE_STAGGER_SECONDS := 0.14
const CRACKLE_SECONDS := 0.09
const LIGHT_ENERGY := 3.6
const LIGHT_RANGE_METERS := 14.0
## Only every n-th pillar carries a light: each dynamic light is another full pass on weak GPUs.
const PILLARS_PER_LIGHT := 2
const CALM_SECONDS := 1.2
const THUNDER_VOLUME_DB := -8.0

@export_range(3, 16) var pillar_count: int = 8
@export_range(10.0, 30.0, 0.5, "suffix:m") var pillar_radius_meters: float = 20.5
@export_range(20.0, 60.0, 0.5, "suffix:m") var stray_radius_meters: float = 31.0
@export var stray_interval_seconds := Vector2(0.9, 2.0)

var _pillars: Array[ShaderMaterial] = []
## Null for pillars without a light.
var _lights: Array[OmniLight3D] = []
var _strength: Array[float] = []
var _weather: RoomWeather
var _crackle_left := 0.0
var _stray_left := 0.0
var _active := false


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	_crackle_left -= delta
	if _crackle_left <= 0.0:
		_crackle_left = CRACKLE_SECONDS
		for index: int in _pillars.size():
			var flicker := _strength[index] * randf_range(0.6, 1.0)
			_pillars[index].set_shader_parameter("seed", randf() * 100.0)
			_pillars[index].set_shader_parameter("fade", flicker)
			if _lights[index] != null:
				_lights[index].light_energy = LIGHT_ENERGY * flicker
	if not _active:
		return
	_stray_left -= delta
	if _stray_left <= 0.0:
		_stray_left = randf_range(stray_interval_seconds.x, stray_interval_seconds.y)
		_stray_bolt()


func is_active() -> bool:
	return _active


## `weather`, when given, flashes the sky with every stray bolt.
func erupt(weather: RoomWeather = null) -> void:
	if _active:
		return
	_active = true
	_weather = weather
	_stray_left = stray_interval_seconds.y
	for index: int in pillar_count:
		var angle := TAU * (float(index) + 0.5) / float(pillar_count)
		_add_pillar(index, Vector3(cos(angle), 0.0, sin(angle)) * pillar_radius_meters)
	set_process(true)


func calm() -> void:
	if not _active:
		return
	_active = false
	var tween := create_tween().set_parallel(true)
	for index: int in _strength.size():
		tween.tween_method(_set_strength.bind(index), _strength[index], 0.0, CALM_SECONDS)
	tween.chain().tween_callback(_clear)


func _add_pillar(index: int, at: Vector3) -> void:
	var material := _bolt_material()
	material.set_shader_parameter("fade", 0.0)
	var bolt := _bolt_mesh(material, PILLAR_WIDTH_METERS, PILLAR_HEIGHT_METERS)
	bolt.position = at
	add_child(bolt)
	var light: OmniLight3D = null
	if index % PILLARS_PER_LIGHT == 0:
		light = OmniLight3D.new()
		light.light_color = GLOW_COLOR
		light.light_energy = 0.0
		light.omni_range = LIGHT_RANGE_METERS
		light.position = at + Vector3.UP * 2.0
		add_child(light)
	_pillars.append(material)
	_lights.append(light)
	_strength.append(0.0)
	var tween := create_tween()
	tween.tween_interval(RISE_STAGGER_SECONDS * index)
	tween.tween_callback(_play_thunder.bind(bolt, 1.2))
	tween.tween_method(_set_strength.bind(index), 0.0, 1.0, RISE_SECONDS)


func _set_strength(value: float, index: int) -> void:
	if index < _strength.size():
		_strength[index] = value


func _stray_bolt() -> void:
	var angle := randf() * TAU
	var material := _bolt_material()
	var bolt := _bolt_mesh(material, STRAY_WIDTH_METERS, STRAY_HEIGHT_METERS)
	bolt.position = Vector3(cos(angle), 0.0, sin(angle)) * stray_radius_meters
	add_child(bolt)
	var tween := bolt.create_tween()
	tween.tween_property(material, "shader_parameter/fade", 0.0, STRAY_SECONDS)
	tween.tween_callback(bolt.queue_free)
	if is_instance_valid(_weather):
		_weather.flash()
	_play_thunder(bolt, randf_range(0.55, 0.8))


func _play_thunder(source: Node3D, pitch: float) -> void:
	CharmFeel.sound(self, THUNDER_SOUND, source.global_position, THUNDER_VOLUME_DB, pitch)


func _bolt_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = BOLT_SHADER
	material.set_shader_parameter("core_color", CORE_COLOR)
	material.set_shader_parameter("glow_color", GLOW_COLOR)
	material.set_shader_parameter("seed", randf() * 100.0)
	material.set_shader_parameter("fade", 1.0)
	return material


func _bolt_mesh(material: ShaderMaterial, width: float, height: float) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(width, height)
	quad.center_offset = Vector3(0.0, height * 0.5, 0.0)
	var bolt := MeshInstance3D.new()
	bolt.mesh = quad
	bolt.material_override = material
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return bolt


func _clear() -> void:
	set_process(false)
	for child: Node in get_children():
		child.queue_free()
	_pillars.clear()
	_lights.clear()
	_strength.clear()
