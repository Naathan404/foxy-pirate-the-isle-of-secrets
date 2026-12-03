class_name SecretReefWall
extends DestructibleProp
## A rockfall wide enough to hide a whole pier. It is one breakable with one health pool:
## `visual_root` is the middle rock and `extra_rocks` are the rest, which flinch, cast ground
## shadows and shatter together with it.

@export var extra_rocks: Array[Sprite3D] = []

var _rock_scales: Dictionary[Sprite3D, Vector3] = {}
var _rock_flashes: Dictionary[Sprite3D, ShaderMaterial] = {}
var _rocks_tween: Tween


func _ready() -> void:
	super()
	for rock in extra_rocks:
		_rock_scales[rock] = rock.scale
	if ground_shadow:
		_for_each_extra_rock(func(_rock: Sprite3D) -> void: _configure_ground_shadow())


func _play_hit_feedback() -> void:
	super()
	if extra_rocks.is_empty():
		return
	if _rocks_tween != null and _rocks_tween.is_valid():
		_rocks_tween.kill()
	_rocks_tween = create_tween().set_parallel()
	for rock in extra_rocks:
		rock.scale = _rock_scales[rock] * hit_scale
		_rocks_tween.tween_property(rock, "scale", _rock_scales[rock], hit_recover_duration)
		var flash := _flash_for(rock)
		flash.set_shader_parameter("strength", 1.0)
		(
			_rocks_tween
			. tween_property(flash, "shader_parameter/strength", 0.0, hit_flash_duration)
			. set_delay(hit_flash_hold_duration)
		)


func _on_broken(_damage: DamageContext) -> void:
	var middle_smoke_offset := smoke_offset
	_for_each_extra_rock(
		func(rock: Sprite3D) -> void:
			smoke_offset = middle_smoke_offset + to_local(rock.global_position)
			_spawn_smoke(hit_smoke_amount)
			_spawn_fragments()
	)
	smoke_offset = middle_smoke_offset


# The base class shades and shatters only its own sprite, so lend it each extra rock in turn.
func _for_each_extra_rock(action: Callable) -> void:
	var middle_visual := visual_root
	var middle_source := fragment_source
	for rock in extra_rocks:
		visual_root = rock
		fragment_source = rock
		action.call(rock)
	visual_root = middle_visual
	fragment_source = middle_source


func _flash_for(rock: Sprite3D) -> ShaderMaterial:
	if not _rock_flashes.has(rock):
		var flash := ShaderMaterial.new()
		flash.shader = HIT_FLASH_SHADER
		flash.set_shader_parameter("sprite_texture", rock.texture)
		flash.set_shader_parameter("flash_color", hit_flash_color)
		rock.material_overlay = flash
		_rock_flashes[rock] = flash
	return _rock_flashes[rock]
