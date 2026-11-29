class_name PlayerStatusOverlays
extends RefCounted
## Manages the single full-screen dizzy/astigmatism poison overlay for all poison sources.

const DIZZY_OVERLAY_SCRIPT: Script = preload("res://gameplay/player/effects/dizzy_swirl_overlay.gd")
const DIZZY_OVERLAY_NAME := &"DizzyWaveOverlay"


static func is_dizzy_wave_active(owner: Node, min_intensity: float = 0.02) -> bool:
	var overlay := owner.get_node_or_null(NodePath(DIZZY_OVERLAY_NAME)) as DizzyWaveOverlay
	return overlay != null and overlay.is_active(min_intensity)


static func trigger_dizzy_wave(
	owner: Node,
	duration_seconds: float,
	strength: float,
	wave_color: Color,
	glow_color: Color,
) -> void:
	var overlay := owner.get_node_or_null(NodePath(DIZZY_OVERLAY_NAME)) as DizzyWaveOverlay
	if overlay == null:
		overlay = DIZZY_OVERLAY_SCRIPT.new()
		overlay.name = DIZZY_OVERLAY_NAME
		owner.add_child(overlay)
	overlay.trigger(duration_seconds, strength, wave_color, glow_color)


static func clear_dizzy_wave(owner: Node) -> void:
	var overlay := owner.get_node_or_null(NodePath(DIZZY_OVERLAY_NAME)) as DizzyWaveOverlay
	if is_instance_valid(overlay):
		overlay.clear()


## Picks wave and glow colors matching the attacking poison source (mushroom, vine, firefly, etc.).
static func resolve_poison_colors(damage: DamageContext, default_color: Color) -> Array[Color]:
	var src_name := &""
	if damage != null and is_instance_valid(damage.source):
		var script_res := damage.source.get_script() as Script
		if script_res != null:
			src_name = script_res.get_global_name()

	if (
		src_name
		in [
			&"MushroomEnemy",
			&"EliteMushroom",
			&"MushroomSporeCloud",
			&"MushroomSporeStream",
			&"MireSporePod",
		]
	):
		return [Color(0.68, 0.24, 0.96, 1.0), Color(0.95, 0.58, 1.0, 1.0)]
	if (
		src_name == &"EliteVenomVine"
		or (src_name == &"VenomAcidPool" and float(damage.source.get("_snare_slow_ratio")) > 0.0)
	):
		return [Color(0.62, 0.22, 0.96, 1.0), Color(0.92, 0.48, 1.0, 1.0)]
	if src_name in [&"VenomVine", &"VenomAcidPool"]:
		return [Color(0.24, 0.78, 0.24, 1.0), Color(0.65, 1.0, 0.40, 1.0)]
	if src_name in [&"FireflyEnemy", &"FireflyPollenField"]:
		return [Color(0.76, 0.90, 0.18, 1.0), Color(0.98, 1.0, 0.48, 1.0)]
	return [default_color, default_color.lerp(Color(0.78, 1.0, 0.44, 1.0), 0.62)]
