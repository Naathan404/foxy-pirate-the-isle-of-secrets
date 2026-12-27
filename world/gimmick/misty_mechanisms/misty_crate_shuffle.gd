class_name MistyCrateShuffle
extends Node3D
## The three-crate trick of the pier market (Misty room 38). Hit a crate to start: one crate
## jumps up to show the coins beneath it, then the crates trade places. Hit the crate that
## hides the coins to win them. Costs nothing to play; every win makes the next round longer
## and faster. `prizes` are paid once each for good (`prize_flag` + number); after the last one
## the game goes on for fun.

signal round_started
signal picked(won: bool)

enum Phase { IDLE, SHOWING, SHUFFLING, PICKING, REVEAL }

const CUE_SCENE := preload("res://world/gimmick/cue/gimmick_cue.tscn")
const CRATE_TEXTURE := preload(
	"res://assets/sprites/biomes/coral_valley/warehouse/crate_marked.png"
)
const COIN_TEXTURE := preload("res://assets/sprites/items/Coin.png")
const SHADOW_SCENE := preload("res://gameplay/buildings/building_ground_shadow.tscn")
const SLIDE_SOUND := preload("res://assets/audio/world/wood_hit.wav")
const LOSE_SOUND := preload("res://assets/audio/ui/menu_error.wav")
const PLAYER_GROUP := &"player"
const LEARN_KEY := &"crate_shuffle"
const PLAY_PROMPT := "MISTY_38_PLAY"
const WATCH_PROMPT := "MISTY_38_WATCH"
const PICK_PROMPT := "MISTY_38_PICK"
const WIN_TEXT := "MISTY_38_WIN"
const WIN_FUN_TEXT := "MISTY_38_WIN_FUN"
const MISS_TEXT := "MISTY_38_MISS"
const CRATE_COUNT := 3
const CRATE_PIXEL_SIZE := 0.0066
const CRATE_FOOT_PIXELS := 121.5
## Lighter than the stacked crates of the market, which are only scenery.
const CRATE_TINT := Color(1.45, 1.35, 1.25)
const CRATE_BOX := Vector3(1.3, 1.7, 1.0)
const CRATE_RING_METERS := 2.3
const CARD_HEIGHT_METERS := 2.4
const COIN_SPOTS: Array[Vector3] = [
	Vector3(-0.32, 0.22, 0.1), Vector3(0.32, 0.22, 0.1), Vector3(0.0, 0.26, 0.22),
]
const COIN_METERS := 0.5
const HOP_METERS := 1.25
const HOP_SECONDS := 0.22
const SHOW_SECONDS := 0.9
const SWAP_DEPTH_METERS := 1.1
const REST_BETWEEN_SWAPS := 0.06
const GOLD_FLIGHT := 1.6
## A crate turns solid only once Foxy is clear of it, so a trade of places never traps her.
const SOLID_CLEARANCE_METERS := 1.25

@export_range(1.5, 5.0, 0.1, "suffix:m") var spacing_meters: float = 2.5
@export var prizes := PackedInt32Array([5, 8, 12])
@export var prize_flag: StringName
@export_range(1, 20) var first_round_swaps: int = 4
@export_range(0, 10) var extra_swaps_per_win: int = 2
@export_range(0.1, 2.0, 0.01, "suffix:s") var first_swap_seconds: float = 0.6
@export_range(0.1, 2.0, 0.01, "suffix:s") var fastest_swap_seconds: float = 0.36

var phase := Phase.IDLE
var _wins := 0
var _crates: Array[Crate] = []
## Crates from left to right.
var _row: Array[Crate] = []
var _prize_crate: Crate
var _coins: Node3D


func _ready() -> void:
	var manager := get_node("/root/GameManager")
	while _wins < prizes.size() and manager.has_story_flag(_flag(_wins)):
		_wins += 1
	for index in CRATE_COUNT:
		var crate := Crate.new()
		add_child(crate)
		crate.build(CUE_SCENE.instantiate() as GimmickCue)
		crate.position = _slot(index)
		crate.struck.connect(_on_crate_struck.bind(crate))
		_crates.append(crate)
	_row = _crates.duplicate()
	_coins = _make_coins()
	add_child(_coins)
	_coins.hide()
	_wait_for_player()


## The crate that hides the coins (for tests and the bot).
func prize_crate() -> Node3D:
	return _prize_crate


func _physics_process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group(PLAYER_GROUP) as Node3D
	var still := phase == Phase.IDLE or phase == Phase.PICKING
	for crate: Crate in _crates:
		if not still:
			crate.set_solid(false)
		elif player != null and not crate.is_solid():
			var offset := player.global_position - crate.global_position
			if Vector2(offset.x, offset.z).length() > SOLID_CLEARANCE_METERS:
				crate.set_solid(true)


func _wait_for_player() -> void:
	phase = Phase.IDLE
	for crate: Crate in _crates:
		crate.cue.invite_strike(PLAY_PROMPT)


func _on_crate_struck(crate: Crate) -> void:
	if phase == Phase.IDLE:
		_play_round()
	elif phase == Phase.PICKING:
		_pick(crate)


func _play_round() -> void:
	phase = Phase.SHOWING
	round_started.emit()
	for crate: Crate in _crates:
		crate.cue.finish()
	_prize_crate = _crates.pick_random()
	_prize_crate.cue.say(WATCH_PROMPT)
	await _show_under(_prize_crate, true)
	if not is_inside_tree():
		return
	_prize_crate.cue.finish()
	phase = Phase.SHUFFLING
	var effort := _wins / float(maxi(prizes.size() - 1, 1))
	var seconds := lerpf(first_swap_seconds, fastest_swap_seconds, minf(effort, 1.0))
	var last := Vector2i(-1, -1)
	for _swap in first_round_swaps + extra_swaps_per_win * mini(_wins, prizes.size() - 1):
		var pair := _roll_pair(last)
		last = pair
		await _trade(pair.x, pair.y, seconds)
		if not is_inside_tree():
			return
	phase = Phase.PICKING
	for crate: Crate in _crates:
		crate.cue.invite_strike(PICK_PROMPT)


func _pick(crate: Crate) -> void:
	phase = Phase.REVEAL
	crate.cue.count_use()
	var won := crate == _prize_crate
	for other: Crate in _crates:
		other.cue.finish()
	if won:
		_pay()
	else:
		crate.cue.announce(MISS_TEXT)
		get_node("/root/AudioManager").play_sfx_3d(LOSE_SOUND, crate.global_position)
		await _show_under(crate, false)
	if is_inside_tree():
		await _show_under(_prize_crate, not won)
	picked.emit(won)
	if is_inside_tree():
		_wait_for_player()


func _pay() -> void:
	if _wins >= prizes.size():
		_prize_crate.cue.announce(WIN_FUN_TEXT)
		return
	var gold := prizes[_wins]
	get_node("/root/GameManager").set_story_flag(_flag(_wins))
	_wins += 1
	_prize_crate.cue.announce(WIN_TEXT, [gold])
	var pool := GoldPickupPool.for_scene(self)
	if pool != null:
		pool.spawn_gold(_prize_crate.global_position, gold, Vector3.BACK, GOLD_FLIGHT)


## The crate jumps up, showing the coins or bare ground, and drops back.
func _show_under(crate: Crate, with_coins: bool) -> void:
	_coins.visible = with_coins
	_coins.position = crate.position
	var hop := create_tween().set_trans(Tween.TRANS_QUAD)
	hop.tween_property(crate.art, "position:y", HOP_METERS, HOP_SECONDS).set_ease(Tween.EASE_OUT)
	hop.tween_interval(SHOW_SECONDS)
	hop.tween_property(crate.art, "position:y", 0.0, HOP_SECONDS).set_ease(Tween.EASE_IN)
	await hop.finished
	_coins.hide()
	_thud(crate)


## Two crates trade places, one passing in front of the other.
func _trade(left: int, right: int, seconds: float) -> void:
	var first := _row[left]
	var second := _row[right]
	var trade := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	trade.tween_method(_slide.bind(first, left, right, 1.0), 0.0, 1.0, seconds)
	trade.tween_method(_slide.bind(second, right, left, -1.0), 0.0, 1.0, seconds)
	trade.chain().tween_interval(REST_BETWEEN_SWAPS)
	_thud(first)
	await trade.finished
	_row[left] = second
	_row[right] = first


func _slide(progress: float, crate: Crate, from: int, to: int, side: float) -> void:
	var depth := Vector3.BACK * SWAP_DEPTH_METERS * side * sin(progress * PI)
	crate.position = _slot(from).lerp(_slot(to), progress) + depth


## Never undoes the trade just made: that would give the round away.
func _roll_pair(last: Vector2i) -> Vector2i:
	var pairs: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 2), Vector2i(0, 2)]
	pairs.erase(last)
	return pairs.pick_random()


func _slot(index: int) -> Vector3:
	return Vector3.RIGHT * spacing_meters * (index - (CRATE_COUNT - 1) * 0.5)


func _flag(index: int) -> StringName:
	return StringName("%s_%d" % [prize_flag, index + 1])


func _thud(crate: Crate) -> void:
	get_node("/root/AudioManager").play_sfx_3d(
		SLIDE_SOUND, crate.global_position, -8.0, randf_range(0.9, 1.1)
	)


func _make_coins() -> Node3D:
	var pile := Node3D.new()
	for spot: Vector3 in COIN_SPOTS:
		var coin := Sprite3D.new()
		coin.texture = COIN_TEXTURE
		coin.pixel_size = COIN_METERS / COIN_TEXTURE.get_width()
		coin.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		coin.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		coin.shaded = false
		coin.position = spot
		pile.add_child(coin)
	return pile


## One crate: any hit from Foxy is passed on to the game; it takes no damage itself.
class Crate:
	extends Node3D

	signal struck

	var art: Sprite3D
	var cue: GimmickCue
	var _shape: CollisionShape3D
	var _blow := GimmickBlow.new()

	func build(crate_cue: GimmickCue) -> void:
		art = Sprite3D.new()
		art.texture = CRATE_TEXTURE
		art.pixel_size = CRATE_PIXEL_SIZE
		art.offset = Vector2(0.0, CRATE_FOOT_PIXELS)
		art.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		art.shaded = true
		art.modulate = CRATE_TINT
		art.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		add_child(art)
		art.add_child(SHADOW_SCENE.instantiate())
		cue = crate_cue
		cue.learn_key = LEARN_KEY
		cue.ring_diameter_meters = CRATE_RING_METERS
		cue.card_height_meters = CARD_HEIGHT_METERS
		add_child(cue)
		var body := StaticBody3D.new()
		body.collision_mask = 0
		_shape = _make_shape()
		body.add_child(_shape)
		add_child(body)
		# Melee and arrows look for enemy hurt boxes.
		var hurt_box := HurtBox.new()
		hurt_box.actor = self
		hurt_box.team = CombatTeams.NONE
		hurt_box.collision_layer = CombatLayers.ENEMY_HURTBOX
		hurt_box.collision_mask = 0
		hurt_box.monitoring = false
		hurt_box.add_child(_make_shape())
		add_child(hurt_box)

	func receive_damage(damage: DamageContext) -> float:
		if damage == null or damage.source_team != CombatTeams.PLAYER:
			return 0.0
		# A swing begun while the crates still move must not pick one when they stop.
		if _blow.is_new(damage):
			struck.emit()
		return 0.0

	func is_solid() -> bool:
		return not _shape.disabled

	func set_solid(solid: bool) -> void:
		if _shape.disabled == solid:
			_shape.disabled = not solid

	func _make_shape() -> CollisionShape3D:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = CRATE_BOX
		shape.shape = box
		shape.position.y = CRATE_BOX.y * 0.5
		return shape
