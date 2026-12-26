class_name BlubberbeardEffectPrewarm
extends Node
## Offers what only the fight's later moments show to the loading screen, which draws it once
## behind its cover, so that no shader or glyph is built in the middle of the fight.

const BOSS_EFFECTS := preload("res://gameplay/bosses/boss_effects.gd")
const BANNER_SCENE := preload("res://gameplay/bosses/boss_phase_banner.tscn")
const WARMUP_KEY := "blubberbeard_fight"
const RADIUS_METERS := 1.0
const PARTICLE_COUNT := 4

var _boss: BlubberbeardBoss
var _weather_scene: PackedScene
var _banner_texts: PackedStringArray


## `weather_scene` is the storm the fight summons; `banner_texts` holds the glyphs to rasterise.
func setup(
	boss: BlubberbeardBoss, weather_scene: PackedScene, banner_texts: PackedStringArray
) -> void:
	_boss = boss
	_weather_scene = weather_scene
	_banner_texts = banner_texts


## Read by the loading screen's effect warmup.
func get_warmup_key() -> String:
	return WARMUP_KEY


func get_warmup_visuals() -> Array[Node]:
	var visuals: Array[Node] = [
		StormStrike.build_warmup_visuals(BlubberbeardPatterns.QUAKE_PROFILE),
		BlubberbeardWhirlwindVisual.create_chain(),
		BlubberbeardWhirlwindVisual.create_anchor(),
		BlubberbeardWhirlwindVisual.create_trail(RADIUS_METERS),
		_build_banner(),
	]
	visuals.append_array(_build_weather())
	visuals.append_array(_boss.feedback.build_warmup_visuals())
	return visuals


## Effects that only take shape in the tree. None of them hurts, sounds or shakes the screen.
func spawn_warmup_effects(holder: Node3D) -> void:
	var at := holder.global_position
	BOSS_EFFECTS.shockwave(holder, at, RADIUS_METERS, Color.WHITE)
	for texture: Texture2D in [null, BlubberbeardFeedback.EMBER_TEXTURE]:
		BOSS_EFFECTS.burst(
			holder, at, Color.WHITE, PARTICLE_COUNT, RADIUS_METERS, RADIUS_METERS, texture
		)
	# A struck ring shows its warning, its bolts and their light.
	var ring := BlubberbeardThunderRing.new()
	ring.outer_radius_meters = RADIUS_METERS
	holder.add_child(ring)
	ring.strike()
	var wheel := BlubberbeardLightningWheel.new()
	wheel.harmless = true
	holder.add_child(wheel)


func _build_banner() -> CanvasLayer:
	var layer := CanvasLayer.new()
	var banner := BANNER_SCENE.instantiate()
	banner.prewarm(_banner_texts)
	layer.add_child(banner)
	return layer


## The rain and its screen overlay, apart from each other: only a layer by itself is drawn as a
## screen effect.
func _build_weather() -> Array[Node]:
	var weather := _weather_scene.instantiate()
	for particles: GPUParticles3D in weather.find_children("*", "GPUParticles3D", true, false):
		particles.amount = PARTICLE_COUNT
	var overlay := weather.get_node("Overlay")
	overlay.owner = null
	weather.remove_child(overlay)
	return [weather, overlay]
