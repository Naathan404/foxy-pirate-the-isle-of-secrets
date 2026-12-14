class_name BlubberbeardEffectPrewarm
extends Node3D
## Draws every effect of the fight's later phases once, invisibly, while the arena loads, so
## their shaders, pipelines and glyphs are not built in the middle of the fight. World effects
## sit shrunken under the ground at Foxy's feet (inside the camera view, hidden by the floor);
## screen effects are drawn at an alpha too low to see. It starts a frame late, after the room
## has placed Foxy, and frees itself shortly after.

const BOSS_EFFECTS := preload("res://gameplay/bosses/boss_effects.gd")
const BANNER_SCENE := preload("res://gameplay/bosses/boss_phase_banner.tscn")
const WARM_FRAMES := 10
const HIDDEN_DEPTH_METERS := 2.5
const WORLD_SCALE := 0.02
const SCREEN_ALPHA := 0.004
const FLASH_SECONDS := 0.1
const SHOCKWAVE_PIXELS := 40.0
const SHOCKWAVE_STRENGTH := 0.0001
const WARM_PARTICLES := 4
const RING_OUTER_METERS := 5.0
const BANNER_LAYER := 12
const PLAYER_GROUP := &"player"

var _weather_scene: PackedScene
var _banner_text: String
var _boss: BlubberbeardBoss
var _frames_left := WARM_FRAMES
var _world: Node3D


## `weather_scene` is the storm the fight summons; `banner_text` rasterises the glyphs.
func setup(boss: BlubberbeardBoss, weather_scene: PackedScene, banner_text: String) -> void:
	_boss = boss
	_weather_scene = weather_scene
	_banner_text = banner_text


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_world = Node3D.new()
	_world.scale = Vector3.ONE * WORLD_SCALE
	add_child(_world)


func _process(_delta: float) -> void:
	_follow_player()
	if _frames_left == WARM_FRAMES:
		_warm_all()
	_frames_left -= 1
	if _frames_left <= 0:
		queue_free()


func _warm_all() -> void:
	_warm_weather()
	_warm_lightning()
	_warm_bursts()
	_warm_boss_skills()
	_warm_patterns()
	_warm_banner()
	_warm_screen_effects()


func _warm_boss_skills() -> void:
	if is_instance_valid(_boss) and _boss.feedback != null:
		_boss.feedback.emit_skill_cue(&"prewarm", _world.global_position, WORLD_SCALE)
	_world.add_child(BlubberbeardWhirlwindRig.create_chain())


## Geysers and the lightning wheel, built harmless so they can sit under Foxy.
func _warm_patterns() -> void:
	var profile := BlubberbeardPatterns.QUAKE_PROFILE.duplicate() as StormStrikeProfile
	profile.player_damage_hp = 0.0
	StormStrike.spawn(_world, _world.global_position, profile)
	var wheel := BlubberbeardLightningWheel.new()
	wheel.harmless = true
	_world.add_child(wheel)


func _follow_player() -> void:
	var player := get_tree().get_first_node_in_group(PLAYER_GROUP) as Node3D
	if player != null:
		_world.global_position = player.global_position + Vector3.DOWN * HIDDEN_DEPTH_METERS


func _warm_weather() -> void:
	if _weather_scene == null:
		return
	var weather := _weather_scene.instantiate() as RoomWeather
	var screen := weather.get_node_or_null("Overlay/Screen") as CanvasItem
	if screen != null:
		screen.modulate.a = SCREEN_ALPHA
	_world.add_child(weather)
	for node: Node in weather.find_children("*", "GPUParticles3D", true, false):
		(node as GPUParticles3D).amount = WARM_PARTICLES


## A struck thunder ring carries the ring warning, the bolt shader and a dynamic light.
func _warm_lightning() -> void:
	var ring := BlubberbeardThunderRing.new()
	ring.outer_radius_meters = RING_OUTER_METERS
	_world.add_child(ring)
	ring.show_warning(1.0)
	ring.strike()


func _warm_bursts() -> void:
	var at := _world.global_position
	BOSS_EFFECTS.shockwave(_world, at, WORLD_SCALE, Color.WHITE)
	BOSS_EFFECTS.burst(_world, at, Color.WHITE, WARM_PARTICLES, WORLD_SCALE, WORLD_SCALE)


func _warm_banner() -> void:
	var layer := CanvasLayer.new()
	layer.layer = BANNER_LAYER
	add_child(layer)
	var banner := BANNER_SCENE.instantiate()
	layer.add_child(banner)
	banner.prewarm(_banner_text, SCREEN_ALPHA)


func _warm_screen_effects() -> void:
	CharmFeel.flash(self, Color.WHITE, SCREEN_ALPHA, FLASH_SECONDS)
	var center := get_viewport().get_visible_rect().size * 0.5
	var shockwave := get_node_or_null("/root/ShockwaveController")
	if shockwave != null:
		shockwave.request_screen(
			center, FLASH_SECONDS, SHOCKWAVE_STRENGTH, Color.TRANSPARENT, SHOCKWAVE_PIXELS
		)
