extends RefCounted
## Draws the available destinations and their grouped world-map counts.

const PIN_RADIUS_PIXELS := 14.0
const PIN_COLOR := Color(1.0, 0.77, 0.28)
const BORDER_COLOR := Color(0.04, 0.06, 0.08, 0.95)


static func draw(canvas: Control, waystones: Array[BuildingDefinition]) -> void:
	var drawn_biomes: Array[int] = []
	for i: int in range(waystones.size()):
		if not canvas.is_waystone_visible(i):
			continue
		var biome_index: int = canvas.get_waystone_biome_index(i)
		if canvas.zoom_progress <= 0.0 and biome_index in drawn_biomes:
			continue
		drawn_biomes.append(biome_index)
		var center: Vector2 = canvas.get_waystone_position(i)
		canvas.draw_circle(center, PIN_RADIUS_PIXELS + 3.0, BORDER_COLOR)
		canvas.draw_circle(center, PIN_RADIUS_PIXELS, PIN_COLOR)
		canvas.draw_arc(center, PIN_RADIUS_PIXELS, 0.0, TAU, 32, Color.WHITE, 2.0)
		if canvas.zoom_progress <= 0.0:
			var count := 0
			for j: int in range(waystones.size()):
				if canvas.get_waystone_biome_index(j) == biome_index:
					count += 1
			canvas._draw_centered_text(
				str(count), center.x - PIN_RADIUS_PIXELS, center.y,
				PIN_RADIUS_PIXELS * 2.0, &"BodyLabel", canvas.detail_font_size, Color.BLACK
			)
		if i == canvas.waystone_focus or (
			canvas.zoom_progress <= 0.0
			and biome_index == canvas.get_waystone_biome_index(canvas.waystone_focus)
		):
			canvas.draw_arc(center, PIN_RADIUS_PIXELS + 6.0, 0.0, TAU, 32, PIN_COLOR, 2.0)
