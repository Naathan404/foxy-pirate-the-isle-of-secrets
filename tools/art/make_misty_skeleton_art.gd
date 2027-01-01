extends SceneTree
## Repaints the Coral Skeleton atlas into the Misty Skeleton one and draws its giant finger
## and the bones it stabs with.
##
## Every region keeps its place, so the Coral Skeleton rig and its clips work unchanged: mossy
## bones and hat, fern plumes, glowing mushrooms where the coral grew and a lantern on a
## gnarled stick instead of the gun. The lantern is painted dark; the game lights its flame.
##
##     godot --headless --path . --script res://tools/art/make_misty_skeleton_art.gd

const SOURCE_DIR := "res://assets/spine/enemies/Enemy_CoralSkeleton/"
const TARGET_DIR := "res://assets/spine/enemies/Enemy_CoralSkeleton/misty/"
const FINGER_PATH := "res://assets/sprites/enemies/misty_skeleton/bone_finger.png"
const SPIKES_PATH := "res://assets/sprites/enemies/misty_skeleton/bone_spikes.png"
const PUFFS_PATH := "res://assets/sprites/enemies/misty_skeleton/mist_puffs.png"
const SMOKE_PATH := "res://assets/sprites/effects/smoke/smoke_%s.png"
const SMOKE_NAMES: Array[String] = ["01", "02", "04", "01"]
const PUFF_PIXELS := 160
const PUFF_MARGIN := 4
const MIST_DARK := Color("4f8f86")
const MIST_LIGHT := Color("e2fff4")
const MIST_ALPHA := 0.9
const SOURCE_NAME := "coral_skeleton"
const TARGET_NAME := "misty_skeleton"
const PROPS_FOLDER := "res://assets/sprites/biomes/misty_swamp/props/"
const LANTERN_SHEET := PROPS_FOLDER + "fog_lantern_states.png"
const MUSHROOM_SHEET := PROPS_FOLDER + "misty_swamp_glow/misty_swamp_glow_mushrooms.png"
## The unlit lantern, with its ring and without its post.
const LANTERN_BOX := Rect2i(460, 268, 186, 258)
const MUSHROOM_BOX := Rect2i(40, 40, 182, 204)
const MUSHROOM_CAP_BOX := Rect2i(110, 152, 48, 36)

const HAT_LAYER := "Layer 52"
const CORAL_LAYER := "Layer 51"
const GUN_LAYER := "Layer 26"
const BANDANA_LAYER := "Layer 56"
const FEATHER_LAYER := "Layer 57"
const CAPE_LAYER := "Layer 19"
const BRIGHT_PAINT_VALUE := 0.55
const PAINT_SATURATION := 0.16

const INK := Color("17130f")
const WOOD := Color("5b4630")
const WOOD_LIGHT := Color("866a47")
const BONE := Color("d9cfa6")
const BONE_SHADE := Color("a79b74")
const MOSS := Color("6f8c4b")
const MUD := Color("3b3323")
const GHOST := Color("7dffd0")

const SUPERSAMPLE := 3
const FINGER_SHEET := Vector2i(256, 256)
const FINGER_INK_PIXELS := 6.0
const STICK_INK_PIXELS := 3.0
const SHELL_BADGE_FRONT := Vector2(0.708, 0.45)
const SHELL_BADGE_SIDE := Vector2(0.94, 0.49)


func _initialize() -> void:
	_paint_atlas()
	_paint_finger()
	_paint_spikes()
	_paint_puffs()
	quit()


func _paint_atlas() -> void:
	var page := _load_image(SOURCE_DIR + SOURCE_NAME + ".png")
	_unpremultiply(page)
	var atlas := FileAccess.get_file_as_string(SOURCE_DIR + SOURCE_NAME + ".atlas")
	var regions := _read_regions(atlas)
	for region_name: String in regions:
		_repaint(page, region_name, regions[region_name])
	page.premultiply_alpha()
	page.save_png(TARGET_DIR + TARGET_NAME + ".png")
	var file := FileAccess.open(TARGET_DIR + TARGET_NAME + ".atlas", FileAccess.WRITE)
	file.store_string(atlas.replace(SOURCE_NAME + ".png", TARGET_NAME + ".png"))


func _load_image(path: String) -> Image:
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	image.convert(Image.FORMAT_RGBA8)
	return image


func _unpremultiply(image: Image) -> void:
	for y in image.get_height():
		for x in image.get_width():
			var color := image.get_pixel(x, y)
			if color.a > 0.0:
				image.set_pixel(
					x, y, Color(color.r / color.a, color.g / color.a, color.b / color.a, color.a)
				)


func _read_regions(atlas: String) -> Dictionary[String, Rect2i]:
	var regions: Dictionary[String, Rect2i] = {}
	var current := ""
	for line: String in atlas.split("\n"):
		if not line.begins_with(" "):
			current = line.strip_edges()
			continue
		var pair := line.split(":")
		var numbers := pair[1].split_floats(",")
		match pair[0].strip_edges():
			"xy":
				regions[current] = Rect2i(int(numbers[0]), int(numbers[1]), 0, 0)
			"size":
				regions[current].size = Vector2i(int(numbers[0]), int(numbers[1]))
	return regions


func _repaint(page: Image, region_name: String, box: Rect2i) -> void:
	if GUN_LAYER in region_name:
		page.fill_rect(box, Color.TRANSPARENT)
		page.blit_rect(
			_make_lantern_stick(box.size, region_name.begins_with("Up")),
			Rect2i(Vector2i.ZERO, box.size),
			box.position
		)
		return
	if CORAL_LAYER in region_name:
		page.fill_rect(box, Color.TRANSPARENT)
		var mushrooms := _take(MUSHROOM_SHEET, MUSHROOM_BOX, box.size)
		# Down in the corner that touches the hat, so they do not hover beside it.
		page.blit_rect(
			mushrooms, Rect2i(Vector2i.ZERO, mushrooms.get_size()), box.end - mushrooms.get_size()
		)
		return
	if region_name.begins_with("FX/"):
		# No gun, so neither muzzle flash nor powder smoke.
		page.fill_rect(box, Color.TRANSPARENT)
		return
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var color := page.get_pixel(x, y)
			if color.a > 0.0:
				page.set_pixel(x, y, _recolor(color, region_name))
	if HAT_LAYER in region_name and not region_name.begins_with("Up"):
		var spot := SHELL_BADGE_FRONT if region_name.begins_with("Front") else SHELL_BADGE_SIDE
		_paint_badge(page, box, spot)
	elif region_name.ends_with("Open_Eyes"):
		_paint_eyes(page, box, region_name.begins_with("Front"))


func _recolor(color: Color, region_name: String) -> Color:
	var painted := color.s > PAINT_SATURATION
	if HAT_LAYER in region_name or CAPE_LAYER in region_name:
		if painted and color.v < BRIGHT_PAINT_VALUE:
			return Color.from_hsv(0.27, color.s * 1.15, color.v * 0.95, color.a)
		return color
	if BANDANA_LAYER in region_name:
		if color.s > 0.35:
			return Color.from_hsv(0.5, color.s * 0.8, color.v * 0.8, color.a)
		return color
	if FEATHER_LAYER in region_name:
		if color.s > PAINT_SATURATION:
			return Color.from_hsv(0.33, color.s * 0.75, color.v * 0.78, color.a)
		return Color(color.r * 0.74, color.g * 0.9, color.b * 0.66, color.a)
	# Bones: damp and greenish, with the moss patches turned up.
	if color.h > 0.17 and color.h < 0.45 and painted:
		return Color.from_hsv(0.27, minf(1.0, color.s * 1.35), color.v * 0.86, color.a)
	return Color(color.r * 0.86, color.g * 0.95, color.b * 0.9, color.a)


func _take(path: String, box: Rect2i, fit: Vector2i) -> Image:
	var cut := _load_image(path).get_region(box)
	cut = cut.get_region(cut.get_used_rect())
	var share := minf(float(fit.x) / cut.get_width(), float(fit.y) / cut.get_height())
	cut.resize(
		maxi(1, int(cut.get_width() * share)),
		maxi(1, int(cut.get_height() * share)),
		Image.INTERPOLATE_LANCZOS
	)
	return cut


## The seashell on the hat becomes a glowing mushroom cap.
func _paint_badge(page: Image, box: Rect2i, spot: Vector2) -> void:
	var cap := _take(MUSHROOM_SHEET, MUSHROOM_CAP_BOX, Vector2i(44, 44))
	var at := Vector2(box.position) + Vector2(box.size) * spot - Vector2(cap.get_size()) * 0.5
	page.blend_rect(cap, Rect2i(Vector2i.ZERO, cap.get_size()), Vector2i(at))


func _paint_eyes(page: Image, box: Rect2i, both: bool) -> void:
	var centers: Array[Vector2] = [Vector2(0.5, 0.52)]
	if both:
		centers = [Vector2(0.21, 0.54), Vector2(0.78, 0.54)]
	for center: Vector2 in centers:
		var at := Vector2(box.position) + Vector2(box.size) * center
		for y in range(box.position.y, box.end.y):
			for x in range(box.position.x, box.end.x):
				var color := page.get_pixel(x, y)
				var away := Vector2(x, y).distance_to(at)
				var glow := clampf(1.0 - away / 15.0, 0.0, 1.0) * 0.55
				if away < 6.0:
					glow = 1.0
				if color.a > 0.0 and glow > 0.0:
					var lit := color.lerp(GHOST, glow)
					page.set_pixel(x, y, Color(lit, color.a))


func _make_lantern_stick(size: Vector2i, faces_left: bool) -> Image:
	var canvas := size * SUPERSAMPLE
	var image := Image.create_empty(canvas.x, canvas.y, false, Image.FORMAT_RGBA8)
	# From the grip at the lower left to the crook the lantern hangs from.
	var stick: Array[Vector2] = [
		Vector2(0.05, 0.94),
		Vector2(0.28, 0.6),
		Vector2(0.46, 0.34),
		Vector2(0.64, 0.13),
		Vector2(0.84, 0.09),
	]
	var twig: Array[Vector2] = [Vector2(0.46, 0.34), Vector2(0.4, 0.12)]
	for y in canvas.y:
		for x in canvas.x:
			var at := Vector2(x, y) / SUPERSAMPLE
			var away := minf(
				_path_distance(at, stick, size) - 4.6, _path_distance(at, twig, size) - 2.6
			)
			if away < -1.4 and _path_distance(at + Vector2(1.6, 1.6), stick, size) < 2.2:
				image.set_pixel(x, y, WOOD_LIGHT)
			elif away < 0.0:
				image.set_pixel(x, y, WOOD)
			elif away < STICK_INK_PIXELS:
				image.set_pixel(x, y, INK)
	image.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	var lantern := _take(LANTERN_SHEET, LANTERN_BOX, Vector2i(64, 90))
	_tint_lantern(lantern)
	var hang := Vector2(size) * Vector2(0.74, 0.5) - Vector2(lantern.get_size()) * 0.5
	image.blend_rect(lantern, Rect2i(Vector2i.ZERO, lantern.get_size()), Vector2i(hang))
	if faces_left:
		image.flip_x()
	return image


func _tint_lantern(lantern: Image) -> void:
	for y in lantern.get_height():
		for x in lantern.get_width():
			var color := lantern.get_pixel(x, y)
			if color.s > 0.5 and color.h < 0.14 and color.v > 0.45:
				lantern.set_pixel(x, y, Color.from_hsv(0.44, color.s * 0.6, color.v, color.a))


func _path_distance(at: Vector2, path: Array[Vector2], size: Vector2i) -> float:
	var best := INF
	for index in path.size() - 1:
		var near := Geometry2D.get_closest_point_to_segment(
			at, path[index] * Vector2(size), path[index + 1] * Vector2(size)
		)
		best = minf(best, at.distance_to(near))
	return best


## Left half: one huge curled finger, tip to the right. Right half: the mud it breaks through.
func _paint_finger() -> void:
	var canvas := FINGER_SHEET * SUPERSAMPLE
	var image := Image.create_empty(canvas.x, canvas.y, false, Image.FORMAT_RGBA8)
	# Each bone: start, end, radius at the start, radius at the end. Later bones draw on top.
	var bones: Array[Array] = [
		[Vector2(46, 262), Vector2(34, 182), 17.0, 18.0],
		[Vector2(34, 176), Vector2(44, 102), 16.0, 15.0],
		[Vector2(46, 96), Vector2(84, 48), 14.0, 11.0],
		[Vector2(86, 46), Vector2(119, 42), 10.0, 1.5],
	]
	for y in canvas.y:
		for x in canvas.x:
			var at := (Vector2(x, y) + Vector2.ONE * 0.5) / SUPERSAMPLE
			image.set_pixel(x, y, _bone_color(at, bones) if at.x < 128.0 else _mound_color(at))
	image.resize(FINGER_SHEET.x, FINGER_SHEET.y, Image.INTERPOLATE_LANCZOS)
	image.save_png(FINGER_PATH)


## Left: a long bone broken to a point, to be thrown. Right: a rib that grows out of the ground.
func _paint_spikes() -> void:
	var canvas := FINGER_SHEET * SUPERSAMPLE
	var image := Image.create_empty(canvas.x, canvas.y, false, Image.FORMAT_RGBA8)
	var spike: Array[Array] = [
		[Vector2(56, 52), Vector2(58, 246), 19.0, 1.0],
		[Vector2(40, 25), Vector2(46, 42), 15.0, 13.0],
		[Vector2(72, 25), Vector2(67, 42), 15.0, 13.0],
	]
	var rib: Array[Array] = [
		[Vector2(156, 264), Vector2(146, 196), 21.0, 20.0],
		[Vector2(146, 190), Vector2(158, 122), 18.0, 16.0],
		[Vector2(160, 116), Vector2(240, 16), 15.0, 1.0],
	]
	for y in canvas.y:
		for x in canvas.x:
			var at := (Vector2(x, y) + Vector2.ONE * 0.5) / SUPERSAMPLE
			image.set_pixel(x, y, _bone_color(at, spike if at.x < 112.0 else rib))
	image.resize(FINGER_SHEET.x, FINGER_SHEET.y, Image.INTERPOLATE_LANCZOS)
	image.save_png(SPIKES_PATH)


func _bone_color(at: Vector2, bones: Array[Array]) -> Color:
	var result := Color.TRANSPARENT
	for bone: Array in bones:
		var from: Vector2 = bone[0]
		var to: Vector2 = bone[1]
		var near := Geometry2D.get_closest_point_to_segment(at, from, to)
		var along := near.distance_to(from) / maxf(0.01, from.distance_to(to))
		# Thinner in the middle, so each piece reads as a bone with two knobs.
		var radius := lerpf(bone[2], bone[3], along) * (1.0 - 0.3 * sin(along * PI))
		var away := at.distance_to(near) - radius
		if away < 0.0:
			var side := (at - near).dot(Vector2(0.7, 0.7)) / radius
			result = BONE_SHADE if side > 0.3 else BONE
			if side < -0.62:
				result = BONE.lightened(0.35)
			if sin(at.x * 0.13 + 1.3) * sin(at.y * 0.09 + at.x * 0.05) > 0.66:
				result = MOSS
		elif away < FINGER_INK_PIXELS and (result.a == 0.0 or away < FINGER_INK_PIXELS * 0.45):
			result = INK
	return result


func _mound_color(at: Vector2) -> Color:
	var from_center := at - Vector2(184.0, 256.0)
	var lumps := 5.0 * sin(at.x * 0.21) + 4.0 * sin(at.x * 0.47 + 1.0)
	var edge := 1.0 - Vector2(from_center.x / 52.0, from_center.y / (44.0 + lumps)).length()
	if edge < 0.0:
		return Color.TRANSPARENT
	if edge < 0.12:
		return INK
	return MUD.lightened(0.16) if edge < 0.34 and from_center.x < 8.0 else MUD


## The hand-drawn smoke of the game, turned into pale swamp mist: four puffs in a row.
func _paint_puffs() -> void:
	var sheet := Image.create_empty(
		PUFF_PIXELS * SMOKE_NAMES.size(), PUFF_PIXELS, false, Image.FORMAT_RGBA8
	)
	var room := Vector2i.ONE * (PUFF_PIXELS - PUFF_MARGIN * 2)
	for index in SMOKE_NAMES.size():
		var path := SMOKE_PATH % SMOKE_NAMES[index]
		var puff := _take(path, Rect2i(Vector2i.ZERO, _load_image(path).get_size()), room)
		if index == SMOKE_NAMES.size() - 1:
			puff.flip_x()
		for y in puff.get_height():
			for x in puff.get_width():
				var color := puff.get_pixel(x, y)
				var light := clampf((color.get_luminance() - 0.02) * 4.5, 0.0, 1.0)
				puff.set_pixel(x, y, Color(MIST_DARK.lerp(MIST_LIGHT, light), color.a * MIST_ALPHA))
		var corner := (
			Vector2i(PUFF_PIXELS * index, 0) + ((Vector2i.ONE * PUFF_PIXELS - puff.get_size()) / 2)
		)
		sheet.blit_rect(puff, Rect2i(Vector2i.ZERO, puff.get_size()), corner)
	sheet.save_png(PUFFS_PATH)
