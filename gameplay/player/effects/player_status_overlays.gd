class_name PlayerStatusOverlays
extends RefCounted
## Helper functions to manage full-screen venom ink and spore wave overlays on the player.

const DIZZY_OVERLAY_SCRIPT: Script = preload("res://gameplay/player/effects/dizzy_swirl_overlay.gd")
const SPORE_WAVE_OVERLAY_SCRIPT: Script = preload(
	"res://gameplay/player/effects/spore_wave_overlay.gd"
)
const VENOM_INK_OVERLAY_NAME := &"BlubberbeardVenomOverlay"
const SPORE_WAVE_OVERLAY_NAME := &"SwampSporeWaveOverlay"


static func is_venom_ink_active(owner: Node) -> bool:
	var overlay := owner.get_node_or_null(NodePath(VENOM_INK_OVERLAY_NAME))
	return overlay != null and overlay.has_method("is_active") and bool(overlay.call("is_active"))


static func trigger_venom_ink(
	owner: Node,
	color: Color,
	spread_seconds: float,
	hold_seconds: float,
	fade_seconds: float,
	opacity: float,
) -> void:
	var overlay := owner.get_node_or_null(NodePath(VENOM_INK_OVERLAY_NAME))
	if overlay == null:
		overlay = DIZZY_OVERLAY_SCRIPT.new()
		overlay.name = VENOM_INK_OVERLAY_NAME
		owner.add_child(overlay)
	overlay.splash(false, color, spread_seconds, hold_seconds, fade_seconds, opacity)


static func trigger_spore_wave(
	owner: Node,
	duration_seconds: float,
	strength: float,
	wave_color: Color,
	glow_color: Color,
) -> void:
	var overlay := owner.get_node_or_null(NodePath(SPORE_WAVE_OVERLAY_NAME)) as SporeWaveOverlay
	if overlay == null:
		overlay = SPORE_WAVE_OVERLAY_SCRIPT.new()
		overlay.name = SPORE_WAVE_OVERLAY_NAME
		owner.add_child(overlay)
	overlay.trigger(duration_seconds, strength, wave_color, glow_color)


static func clear_spore_wave(owner: Node) -> void:
	var overlay := owner.get_node_or_null(NodePath(SPORE_WAVE_OVERLAY_NAME)) as SporeWaveOverlay
	if is_instance_valid(overlay):
		overlay.clear()
