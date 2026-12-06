extends SceneTree
## Bakes one transparent surface highlight per element from the approved table art.

const ART_DIR := "res://assets/sprites/biomes/hub/stone_table/"
const EMBLEM_GLOW := 0.82
const ELEMENTS := [
	{
		"name": "tide",
		"center": Vector2(1010, 585),
		"radius": Vector2(170, 185),
		"tint": Color(0.45, 0.95, 1.0),
	},
	{
		"name": "ember",
		"center": Vector2(625, 250),
		"radius": Vector2(155, 150),
		"tint": Color(1.0, 0.68, 0.25),
	},
	{
		"name": "flora",
		"center": Vector2(245, 585),
		"radius": Vector2(180, 190),
		"tint": Color(0.7, 1.0, 0.3),
	},
	{
		"name": "gale",
		"center": Vector2(625, 970),
		"radius": Vector2(190, 180),
		"tint": Color(0.8, 0.95, 1.0),
	},
]


func _initialize() -> void:
	call_deferred("_bake")


func _bake() -> void:
	var tabletop := Image.new()
	if tabletop.load(ART_DIR + "stone_table_top.png") != OK:
		push_error("Could not load the stone table art")
		quit(1)
		return

	for element_index: int in ELEMENTS.size():
		var frame := Image.create(
			tabletop.get_width(), tabletop.get_height(), false, Image.FORMAT_RGBA8
		)
		frame.fill(Color.TRANSPARENT)
		_light_region(frame, tabletop, ELEMENTS[element_index], element_index)
		var output_path: String = ART_DIR + "surface_glow_" + ELEMENTS[element_index].name + ".png"
		if frame.save_png(output_path) != OK:
			push_error("Could not save " + output_path)
			quit(1)
			return
		print("Baked ", output_path)
	quit()


func _light_region(frame: Image, tabletop: Image, element: Dictionary, element_index: int) -> void:
	var center: Vector2 = element.center
	var radius: Vector2 = element.radius
	var tint: Color = element.tint
	var left := maxi(0, floori(center.x - radius.x))
	var right := mini(frame.get_width(), ceili(center.x + radius.x))
	var top := maxi(0, floori(center.y - radius.y))
	var bottom := mini(frame.get_height(), ceili(center.y + radius.y))
	for y: int in range(top, bottom):
		for x: int in range(left, right):
			var offset := (Vector2(x, y) - center) / radius
			var distance_squared := offset.length_squared()
			if distance_squared >= 1.0:
				continue
			var stone := tabletop.get_pixel(x, y)
			if stone.a <= 0.01:
				continue
			var brightness := (stone.r + stone.g + stone.b) / 3.0
			var bright_detail := clampf((brightness - 0.48) / 0.3, 0.0, 1.0) * 0.55
			var detail := maxf(_emblem_score(stone, element_index), bright_detail)
			var edge := clampf((1.0 - sqrt(distance_squared)) / 0.08, 0.0, 1.0)
			var intensity := edge * detail * EMBLEM_GLOW
			frame.set_pixel(x, y, Color(tint.r, tint.g, tint.b, intensity))


func _emblem_score(color: Color, element_index: int) -> float:
	match element_index:
		0:  # Sea: blue and turquoise carving.
			return clampf((minf(color.g, color.b) - color.r - 0.02) / 0.12, 0.0, 1.0)
		1:  # Lava: orange flame.
			var warm := minf(color.r - color.g, color.g - color.b)
			return clampf((warm - 0.02) / 0.12, 0.0, 1.0)
		2:  # Swamp: olive and green leaves.
			var leaf := minf(color.r, color.g) - color.b
			return clampf((leaf - 0.04) / 0.12, 0.0, 1.0)
		3:  # Ice: pale snowflake against warm stone.
			var cool := minf(color.g, color.b) - color.r
			var brightness := (color.r + color.g + color.b) / 3.0
			return (
				clampf((cool + 0.04) / 0.1, 0.0, 1.0) * clampf((brightness - 0.3) / 0.25, 0.0, 1.0)
			)
	return 0.0
