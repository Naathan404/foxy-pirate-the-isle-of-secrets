extends PlayerState

const GRAYSCALE_SCENE := preload("res://gameplay/player/effects/death_grayscale.tscn")
const DEATH_CLIPS: Array[StringName] = [&"G1_Death"]
const GRAYSCALE_AMOUNT := &"grayscale_amount"

## Minimum time to linger on Foxy's death before fading out to the campfire.
@export_range(0.0, 10.0, 0.1, "suffix:s") var reload_delay: float = 4.0
@export_range(0.0, 5.0, 0.1, "suffix:s") var grayscale_fade_seconds: float = 1.2

var _reload_requested: bool = false
var _death_elapsed_seconds: float = 0.0
var _grayscale_material: ShaderMaterial


# vào death thì terminal luôn
func _init() -> void:
	is_terminal = true


func _enter() -> void:
	player.dead = true
	player.dash_buffer_remaining = 0.0
	player.attack_requested = false
	player.cancel_attack()
	player.set_horizontal_velocity(Vector3.ZERO)
	_reload_requested = false
	_death_elapsed_seconds = 0.0
	timer = maxf(reload_delay, grayscale_fade_seconds)
	# The state owns the filter, so replacing the dead Player removes it under the fade.
	var grayscale := GRAYSCALE_SCENE.instantiate()
	add_child(grayscale)
	_grayscale_material = grayscale.get_node("Filter").material as ShaderMaterial
	_update_grayscale()
	if is_instance_valid(player.visual):
		var action := "death" if player.visual.has_directional_animation("death") else "hit"
		player.play_directional_animation(action, true)
		timer = maxf(timer, player.visual.get_current_animation_duration())
		player.visual.play_performance(DEATH_CLIPS, -1, true)


func _update(delta: float) -> void:
	player.set_horizontal_velocity(Vector3.ZERO)
	if _reload_requested:
		return
	_death_elapsed_seconds += delta
	_update_grayscale()
	timer = maxf(0.0, timer - delta)
	if timer <= 0.0:
		# Refused while another transition runs; ask again on the next frame.
		_reload_requested = get_node("/root/GameManager").respawn_at_last_rest()


func _update_grayscale() -> void:
	var amount := 1.0
	if grayscale_fade_seconds > 0.0:
		amount = clampf(_death_elapsed_seconds / grayscale_fade_seconds, 0.0, 1.0)
	_grayscale_material.set_shader_parameter(GRAYSCALE_AMOUNT, amount)
