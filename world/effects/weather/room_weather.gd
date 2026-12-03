class_name RoomWeather
extends Node3D
## Weather of one Coral Valley room: a screen overlay under the HUD plus world-space particles
## (rain, splashes, embers, ash) kept centred on Foxy so they always fill the view while each
## drop still falls in world space. Linked to a `StormDirector`, every strike that lands flashes
## the overlay and the room's sun, so the whole island lights up with the bolt.

const PLAYER_GROUP := &"player"
const FLASH_DECAY_SECONDS := 0.5

@export var storm: StormDirector
## The room's sun; flashes with each strike when set.
@export var sun: DirectionalLight3D
@export_range(1.0, 8.0, 0.1) var sun_flash_multiplier: float = 1.9
@export var sun_flash_color := Color(0.78, 0.87, 1.0, 1.0)

var _flash := 0.0
var _sun_energy := 1.0
var _sun_color := Color.WHITE
var _player: Node3D

@onready var _follow: Node3D = $FollowFoxy
@onready var _screen: ColorRect = $Overlay/Screen


func _ready() -> void:
	if is_instance_valid(storm):
		storm.strike_landed.connect(_on_strike_landed)
	if is_instance_valid(sun):
		_sun_energy = sun.light_energy
		_sun_color = sun.light_color


func _process(delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(PLAYER_GROUP) as Node3D
	if is_instance_valid(_player):
		var anchor := _player.global_position
		_follow.global_position = Vector3(anchor.x, _follow.global_position.y, anchor.z)
	if _flash <= 0.0:
		return
	_flash = maxf(0.0, _flash - delta / FLASH_DECAY_SECONDS)
	_apply_flash(_flash * _flash)


func _on_strike_landed(_position: Vector3, _hit_player: bool, _hit_enemies: int) -> void:
	flash()


## Lights up the sky, for strikes that are not scheduled by `storm`.
func flash() -> void:
	# A room that changes its mood at runtime moves the sun; flash from where it is now.
	if _flash <= 0.0 and is_instance_valid(sun):
		_sun_energy = sun.light_energy
		_sun_color = sun.light_color
	_flash = 1.0
	_apply_flash(1.0)


func _apply_flash(amount: float) -> void:
	(_screen.material as ShaderMaterial).set_shader_parameter("strike_flash", amount)
	if is_instance_valid(sun):
		sun.light_energy = _sun_energy * lerpf(1.0, sun_flash_multiplier, amount)
		sun.light_color = _sun_color.lerp(sun_flash_color, amount)
