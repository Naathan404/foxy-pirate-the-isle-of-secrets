class_name HarpoonTimeVeil
extends CanvasLayer
## The look and sound of slowed time: the world drains of colour around Foxy and the music
## goes muffled. Presentation only; `TimeDilation` does the slowing. Freeing it restores all.

const SHADER: Shader = preload("res://gameplay/weapons/harpoon_time_veil.gdshader")
const MUSIC_BUS := &"Music"
const OPEN_CUTOFF_HZ := 18000.0
const MUFFLED_CUTOFF_HZ := 650.0
## Foxy's middle above their body origin.
const FOCUS_HEIGHT_METERS := 0.55
const RELEASE_SECONDS := 0.16

var _player: Node3D
var _material := ShaderMaterial.new()
var _filter: AudioEffectLowPassFilter
var _amount: float = 0.0
var _releasing := false


static func attach(parent: Node, player: Node3D) -> HarpoonTimeVeil:
	var veil := HarpoonTimeVeil.new()
	veil._player = player
	parent.add_child(veil)
	return veil


func _init() -> void:
	# Above the world and below the HUD; made before the speed lines, so they stay bright.
	layer = 0


func _ready() -> void:
	var screen := ColorRect.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_material.shader = SHADER
	_material.set_shader_parameter("amount", 0.0)
	screen.material = _material
	add_child(screen)


func _process(_delta: float) -> void:
	if not is_instance_valid(_player):
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var size := get_viewport().get_visible_rect().size
	var at := camera.unproject_position(
		_player.get_global_transform_interpolated().origin + Vector3.UP * FOCUS_HEIGHT_METERS
	)
	_material.set_shader_parameter("focus", at / size)


## 0 is the normal world, 1 is fully slowed.
func set_amount(amount: float) -> void:
	if _releasing:
		return
	_apply(clampf(amount, 0.0, 1.0))


## Time snaps back: colour and sound return quickly and the veil frees itself.
func release() -> void:
	if _releasing:
		return
	_releasing = true
	var tween := create_tween().set_ignore_time_scale(true)
	tween.tween_method(_apply, _amount, 0.0, RELEASE_SECONDS)
	tween.tween_callback(queue_free)


func _exit_tree() -> void:
	_remove_filter()


func _apply(amount: float) -> void:
	_amount = amount
	_material.set_shader_parameter("amount", amount)
	var bus := AudioServer.get_bus_index(MUSIC_BUS)
	if bus < 0:
		return
	if amount <= 0.0:
		_remove_filter()
		return
	if _filter == null:
		_filter = AudioEffectLowPassFilter.new()
		AudioServer.add_bus_effect(bus, _filter)
	# Cutoff moves on a logarithmic scale, which is how pitch is heard.
	_filter.cutoff_hz = OPEN_CUTOFF_HZ * pow(MUFFLED_CUTOFF_HZ / OPEN_CUTOFF_HZ, amount)


func _remove_filter() -> void:
	if _filter == null:
		return
	var bus := AudioServer.get_bus_index(MUSIC_BUS)
	if bus >= 0:
		for index in range(AudioServer.get_bus_effect_count(bus) - 1, -1, -1):
			if AudioServer.get_bus_effect(bus, index) == _filter:
				AudioServer.remove_bus_effect(bus, index)
	_filter = null
