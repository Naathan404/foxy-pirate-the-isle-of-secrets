extends RefCounted
## Shared visual cue for objective arrivals, progress and completion.

const POP_SCALE := 1.035
const POP_SECONDS := 0.16
const SETTLE_SECONDS := 0.32
const ARRIVAL_TINT := Color(1.25, 1.12, 0.78)
const COMPLETION_TINT := Color(0.82, 1.3, 0.72)


static func play(panel: Control, previous: Tween, completed: bool = false) -> Tween:
	if previous != null and previous.is_valid():
		previous.kill()
	# A card that just changed is only resized later in the frame.
	panel.pivot_offset = Vector2(panel.get_combined_minimum_size().x, 0.0)
	panel.scale = Vector2.ONE
	panel.self_modulate = COMPLETION_TINT if completed else ARRIVAL_TINT
	var tween := panel.create_tween().set_parallel()
	tween.tween_property(panel, "scale", Vector2.ONE * POP_SCALE, POP_SECONDS)
	tween.tween_property(panel, "self_modulate", Color.WHITE, POP_SECONDS + SETTLE_SECONDS)
	tween.chain().tween_property(panel, "scale", Vector2.ONE, SETTLE_SECONDS)
	return tween
