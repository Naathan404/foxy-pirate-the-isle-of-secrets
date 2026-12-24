class_name MistyFishingSpot
extends Node3D
## A fishing rod by the lake (Misty room 43). Interact to cast: the float lands on
## `float_point` and bobs. Small dips are only nibbles; when it goes right under, the ring on
## the water turns gold and Foxy has `bite_seconds` to press Interact and pull something up.
## Pulling early or late costs nothing but the cast. `catches` things can be pulled up between
## two rests. Moving puts the rod down.

signal caught(count: int)
signal missed

enum Phase { IDLE, CAST, WAIT, BITE, REEL, REST }

const FLOAT_TEXTURE := preload(
	"res://assets/sprites/biomes/misty_swamp/props/district/misty_fishing_float.png"
)
const PICKUP_SCENE := preload("res://gameplay/inventory/item_pickup.tscn")
const COIN_TEXTURE := preload("res://assets/sprites/items/Coin.png")
const SPLASH_SOUND := preload("res://assets/audio/world/water_geyser.wav")
const LINE_SOUND := preload("res://assets/audio/world/lever_pull.wav")
const LEAVE_ACTIONS: Array[StringName] = [&"up", &"down", &"left", &"right", &"dash"]
const PULL_ACTIONS: Array[StringName] = [&"interact", &"normal_attack"]
const WAIT_PROMPT := "MISTY_43_WAIT"
const BITE_PROMPT := "MISTY_43_BITE"
const CAUGHT_GOLD_TEXT := "MISTY_43_CAUGHT_GOLD"
const CAUGHT_ITEM_TEXT := "MISTY_43_CAUGHT_ITEM"
const EARLY_TEXT := "MISTY_43_EARLY"
const LATE_TEXT := "MISTY_43_LATE"
const EMPTY_TEXT := "MISTY_43_EMPTY"
const CATCH_KEY := "fishing_%d"
## The rod's tip above the foot of its art.
const ROD_TIP := Vector3(0.85, 3.05, 0.0)
const FLOAT_METERS := 1.05
const FLOAT_RING_METERS := 2.5
const RING_LIFT_METERS := 0.04
const CAST_SECONDS := 0.55
const CAST_ARC_METERS := 2.0
const REEL_SECONDS := 0.5
## The rod can be cast again once the message about the last cast has been read.
const READ_SECONDS := 1.4
const NIBBLE_SECONDS := 0.28
const NIBBLE_DEPTH_METERS := 0.16
const BITE_DEPTH_METERS := 0.42
const BOB_METERS := 0.05
const BOB_SPEED := 2.4
const LINE_WIDTH_METERS := 0.025
const LINE_COLOR := Color(0.92, 0.96, 0.9, 0.8)
const WATER_COLOR := Color(0.72, 0.95, 1.0, 0.55)
const SPLASH_DROPS := 14
const SPLASH_VOLUME_DB := -14.0

@export var float_point := Vector3.ZERO
@export var wait_seconds := Vector2(1.8, 3.8)
@export_range(0, 4) var most_nibbles: int = 2
@export_range(0.2, 3.0, 0.05, "suffix:s") var bite_seconds: float = 0.9
## One entry is pulled up after another; an empty slot is a purse of `gold_range` coins.
@export var catches: Array[BaseItem] = []
@export_range(1, 10) var item_quantity: int = 2
@export var gold_range := Vector2i(6, 10)

var phase := Phase.IDLE
var _player: Player
var _taken := 0
var _cycle := 0
var _left := 0.0
var _nibbles: Array[float] = []
var _nibble_left := 0.0
var _clock := 0.0
var _float: Sprite3D
var _ring: Sprite3D
var _line: MeshInstance3D
var _splash: CPUParticles3D

@onready var _area: NpcInteractionArea = $InteractionArea
@onready var _cue := $Cue as GimmickCue


func _ready() -> void:
	_build()
	_area.interaction_requested.connect(_cast)
	var states: RoomStateRegistry = get_node("/root/GameManager").room_states
	_cycle = states.cycle
	while _taken < catches.size() and states.is_cleared(_room_path(), CATCH_KEY % _taken):
		_taken += 1
	set_process(false)
	_offer()


func catches_left() -> int:
	return catches.size() - _taken


func _offer() -> void:
	phase = Phase.IDLE
	for part: Node3D in [_float, _ring, _line]:
		part.hide()
	if catches_left() > 0:
		_cue.reset()
	else:
		_cue.block(EMPTY_TEXT)
	_area.set_interaction_enabled(catches_left() > 0)


## One key for every fishing spot: they all throw the same line (`enemy_effect_warmup.gd`).
func get_warmup_key() -> String:
	return "misty_fishing_spot"


## Line, float and splash only show once Foxy casts, so the loading screen draws copies first.
func get_warmup_visuals() -> Array[Node]:
	var drops := _make_splash()
	drops.one_shot = false
	drops.emitting = true
	return [_line.duplicate(), _float.duplicate(), drops]


func _cast(player: Player) -> void:
	if phase != Phase.IDLE or player.dead or catches_left() <= 0:
		return
	phase = Phase.CAST
	_player = player
	_area.set_interaction_enabled(false)
	_area.hide_prompt_immediately()
	player.hold_for_dialogue()
	player.blocked = true
	_cue.finish()
	_cue.shows_while_busy = true
	_play(LINE_SOUND)
	_float.modulate.a = 1.0
	_float.show()
	_line.show()
	set_process(true)
	var flight := create_tween()
	flight.tween_method(_fly.bind(_tip(), float_point), 0.0, 1.0, CAST_SECONDS)
	flight.tween_callback(_start_waiting)


func _start_waiting() -> void:
	if phase != Phase.CAST:
		return
	phase = Phase.WAIT
	_splash_at_float()
	_ring.modulate = WATER_COLOR
	_ring.show()
	_cue.say(WAIT_PROMPT)
	_left = randf_range(wait_seconds.x, wait_seconds.y)
	_nibbles.clear()
	for index in randi_range(0, most_nibbles):
		# Spread over the wait, clear of its start and of the real bite.
		_nibbles.append(_left * (0.75 - 0.3 * index))


func _process(delta: float) -> void:
	_clock += delta
	if not is_instance_valid(_player) or _player.dead:
		_put_down()
		return
	if phase == Phase.WAIT or phase == Phase.BITE:
		_watch_input()
	if phase == Phase.WAIT:
		_wait(delta)
	elif phase == Phase.BITE:
		_left -= delta
		_float.global_position = float_point + Vector3.DOWN * BITE_DEPTH_METERS
		_ring.frame = ceili(GimmickCue.DIAL_STEPS * clampf(_left / bite_seconds, 0.0, 1.0))
		if _left <= 0.0:
			_lose(LATE_TEXT)
	_draw_line()


func _wait(delta: float) -> void:
	_left -= delta
	_nibble_left = maxf(_nibble_left - delta, 0.0)
	if not _nibbles.is_empty() and _left <= _nibbles[0]:
		_nibbles.pop_front()
		_nibble_left = NIBBLE_SECONDS
	var dip := NIBBLE_DEPTH_METERS * sin(PI * _nibble_left / NIBBLE_SECONDS)
	var bob := BOB_METERS * sin(_clock * BOB_SPEED)
	_float.global_position = float_point + Vector3.UP * (bob - dip)
	if _left <= 0.0:
		phase = Phase.BITE
		_left = bite_seconds
		_ring.modulate = GimmickCue.STRIKE_COLOR
		_splash_at_float()
		_cue.say(BITE_PROMPT, GimmickCue.Press.INTERACT)


func _watch_input() -> void:
	for action: StringName in PULL_ACTIONS:
		if Input.is_action_just_pressed(action):
			if phase == Phase.BITE:
				_reel_in()
			else:
				_lose(EARLY_TEXT)
			return
	for action: StringName in LEAVE_ACTIONS:
		if Input.is_action_just_pressed(action):
			_put_down(0.0)
			return


func _reel_in() -> void:
	phase = Phase.REEL
	_ring.hide()
	_cue.finish()
	_splash_at_float()
	var item := catches[_taken]
	get_node("/root/GameManager").room_states.mark_cleared(
		_room_path(), CATCH_KEY % _taken, _cycle
	)
	_taken += 1
	var prize := Sprite3D.new()
	prize.texture = item.icon if item != null else COIN_TEXTURE
	prize.pixel_size = FLOAT_METERS / prize.texture.get_height()
	prize.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	prize.shaded = false
	_float.add_child(prize)
	var pull := create_tween()
	pull.tween_method(_fly.bind(float_point, _landing()), 0.0, 1.0, REEL_SECONDS)
	pull.tween_callback(prize.queue_free)
	pull.tween_callback(_give.bind(item))
	pull.tween_callback(_put_down)


func _give(item: BaseItem) -> void:
	if item == null:
		var gold := randi_range(gold_range.x, gold_range.y)
		var pool := GoldPickupPool.for_scene(self)
		if pool != null:
			pool.spawn_gold(_landing(), gold, Vector3.LEFT)
		_cue.announce(CAUGHT_GOLD_TEXT, [gold])
	else:
		var pickup := PICKUP_SCENE.instantiate() as ItemPickup
		pickup.item = item
		pickup.quantity = item_quantity
		get_parent().add_child(pickup)
		pickup.global_position = _landing()
		pickup.play_drop_animation()
		_cue.announce(CAUGHT_ITEM_TEXT, [item_quantity, tr(item.display_name)])
	caught.emit(_taken)


func _lose(reason_key: String) -> void:
	_cue.announce(reason_key)
	missed.emit()
	_put_down()


func _put_down(rest_seconds: float = READ_SECONDS) -> void:
	set_process(false)
	if is_instance_valid(_player):
		_player.blocked = false
	_player = null
	_cue.shows_while_busy = false
	phase = Phase.REST
	for part: Node3D in [_float, _ring, _line]:
		part.hide()
	_cue.finish()
	get_tree().create_timer(rest_seconds, false).timeout.connect(_offer)


func _fly(progress: float, from: Vector3, to: Vector3) -> void:
	var lift := CAST_ARC_METERS * 4.0 * progress * (1.0 - progress)
	_float.global_position = from.lerp(to, progress) + Vector3.UP * lift


func _tip() -> Vector3:
	return global_position + ROD_TIP


## Beside the rod, on dry ground.
func _landing() -> Vector3:
	return _cue.global_position


func _draw_line() -> void:
	var from := _tip()
	var to := _float.global_position + Vector3.UP * FLOAT_METERS * 0.9
	var length := from.distance_to(to)
	if length < LINE_WIDTH_METERS:
		return
	_line.global_transform = Transform3D(Basis.looking_at(to - from), from.lerp(to, 0.5))
	_line.scale = Vector3(1.0, 1.0, length)


func _splash_at_float() -> void:
	_splash.global_position = float_point
	_splash.restart()
	_play(SPLASH_SOUND, SPLASH_VOLUME_DB)


func _play(sound: AudioStream, volume_db: float = -4.0) -> void:
	get_node("/root/AudioManager").play_sfx_3d(sound, global_position, volume_db, 1.3)


func _room_path() -> String:
	var room := BaseRoom.find_room(self)
	return room.scene_file_path if room != null else ""


func _build() -> void:
	_float = Sprite3D.new()
	_float.texture = FLOAT_TEXTURE
	_float.pixel_size = FLOAT_METERS / FLOAT_TEXTURE.get_height()
	_float.offset = Vector2(0.0, FLOAT_TEXTURE.get_height() * 0.3)
	_float.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_float.shaded = false
	_float.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_ring = GimmickCue.make_ring(FLOAT_RING_METERS)
	_line = MeshInstance3D.new()
	var thread := BoxMesh.new()
	thread.size = Vector3(LINE_WIDTH_METERS, LINE_WIDTH_METERS, 1.0)
	_line.mesh = thread
	_line.material_override = _flat_material(LINE_COLOR)
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_splash = _make_splash()
	for part: Node3D in [_float, _ring, _line, _splash]:
		add_child(part)
		part.top_level = true
	_ring.global_position = float_point + Vector3.UP * RING_LIFT_METERS


func _make_splash() -> CPUParticles3D:
	var drops := CPUParticles3D.new()
	var drop := QuadMesh.new()
	drop.size = Vector2.ONE * 0.12
	var material := _flat_material(WATER_COLOR)
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	drop.material = material
	drops.mesh = drop
	drops.emitting = false
	drops.one_shot = true
	drops.explosiveness = 1.0
	drops.amount = SPLASH_DROPS
	drops.lifetime = 0.6
	drops.direction = Vector3.UP
	drops.spread = 40.0
	drops.initial_velocity_min = 2.0
	drops.initial_velocity_max = 3.6
	return drops


func _flat_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	return material
