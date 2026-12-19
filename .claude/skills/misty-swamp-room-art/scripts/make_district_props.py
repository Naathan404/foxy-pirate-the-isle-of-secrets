"""Turn generated district prop art into breakable Misty city props, and make grey copies of
existing city props for the faded hamlet (Xom Phai Mau).

Each new prop: white background removed (flood fill from the border), trimmed, scaled so it
stands `height_m` tall at the city pixel size, saved as an optimized PNG, then written as a
`DestructibleProp` scene shaped like world/biomes/misty_swamp/objects/city/misty_city_stele.tscn
(hurt box = whole art, one movement box at the feet). Grey props copy an existing city scene and
point it at a desaturated copy of its PNG.

Run from the repo root:
    uv run --with numpy --with pillow python .claude/skills/misty-swamp-room-art/scripts/make_district_props.py
Then add the new kinds to CITY_PROPS in build_swamp_room.py and import in Godot.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

SOURCE_DIR = Path("output/imagegen/misty_2026-12-19")
ART_DIR = Path("assets/sprites/biomes/misty_swamp/props/city")
SCENE_DIR = Path("world/biomes/misty_swamp/objects/city")
PIXEL_SIZE_METERS = 0.010701
MOVEMENT_HEIGHT_METERS = 1.2
FOOT_BAND_SHARE = 0.08
ALPHA_THRESHOLD = 128
BACKGROUND_TOLERANCE = 46
MARGIN_PIXELS = 4
ENCLOSED_WHITE_LEVEL = 236
ENCLOSED_MIN_SHARE = 0.0015
ENCLOSED_SEED_STEP = 6
STONE, WOOD = 3, 2
LOOT = {STONE: "res://data/items/materials/pebble.tres", WOOD: "res://data/items/materials/wood_log.tres"}
HP = {STONE: 4.0, WOOD: 2.0}

# name: (source file, standing height in metres, sound material, movement depth in metres)
# Art from the 19/12/2026 Codex pack (transparent PNG, 1024 px). Heights follow
# docs/art/misty_district_prop_requests.md, lowered for wide art so the length stays as asked
# (boat wreck ~3 m long, fountain ~2.6 m wide).
NEW_PROPS = {
	"grave_cross": ("C/misty_city_grave_cross.png", 2.5, WOOD, 0.3),
	"boat_wreck": ("C/misty_city_boat_wreck.png", 1.2, WOOD, 1.4),
	"scarecrow": ("B/misty_scarecrow.png", 2.7, WOOD, 0.3),
	"haystack": ("B/misty_haystack.png", 1.5, WOOD, 1.0),
	"sluice_gate": ("B/misty_sluice_gate.png", 2.8, WOOD, 0.5),
	"topiary": ("B/misty_regrow_hedge.png", 2.4, STONE, 0.9),
	"fountain": ("C/misty_city_fountain.png", 1.8, STONE, 1.6),
	"bench": ("B/misty_park_bench.png", 1.2, STONE, 0.7),
}
# Existing city props redrawn in grey for the faded hamlet: everything but Foxy, enemies, items
# and fire loses its colour there.
FADED = ["stilt_house", "wall_a", "wall_b", "doorway", "cradle", "toys", "sickbed", "laundry",
	"bookshelf", "luggage", "lamp_post", "fence"]
FADED_TINT = np.array([0.96, 0.98, 1.0])

IMPORT_TEMPLATE = """[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode=2
compress/high_quality=false
compress/lossy_quality=0.7
compress/hdr_compression=1
mipmaps/generate=true
mipmaps/limit=-1
process/fix_alpha_border=true
process/premult_alpha=false
process/size_limit=0
detect_3d/compress_to=0
"""

SCENE_TEMPLATE = """[gd_scene format=3]

[ext_resource type="PackedScene" path="res://world/objects/destructible_prop.tscn" id="1_base"]
[ext_resource type="Texture2D" path="res://{art}" id="2_art"]
[ext_resource type="Resource" path="{loot}" id="3_loot"]

[sub_resource type="BoxShape3D" id="HitShape0"]
size = Vector3({hit_w:.6f}, {hit_h:.6f}, {depth:.6f})

[sub_resource type="BoxShape3D" id="MoveShape0"]
size = Vector3({foot_w:.6f}, {move_h:.6f}, {depth:.6f})

[node name="{node}" node_paths=PackedStringArray("visual_root", "fragment_source") instance=ExtResource("1_base")]
editor_description = "Placeholder district art (generated, not yet approved); collision measured from PNG alpha by make_district_props.py."
max_hp = {hp}
sound_material = {sound}
visual_root = NodePath("Visual/Sprite3D")
swingable = true
upright_depth = false
wind_amplitude = 0.0
wind_gust_strength = 0.0
ground_shadow = true
fragment_source = NodePath("Visual/Sprite3D")
fragment_count = 10
fragment_min_size = 0.12
fragment_max_size = 0.3
drop_item = ExtResource("3_loot")
drop_chance = 0.25

[node name="Sprite3D" type="Sprite3D" parent="Visual" index="0"]
offset = Vector2(0, {offset:.6f})
pixel_size = {pixel:.6f}
billboard = 1
shaded = true
alpha_cut = 1
texture = ExtResource("2_art")

[node name="CollisionShape3D" parent="HurtBox" index="0"]
position = Vector3({hit_x:.6f}, {hit_y:.6f}, 0.000000)
shape = SubResource("HitShape0")
disabled = false

[node name="CollisionShape3D" parent="MovementBody" index="0"]
position = Vector3({foot_x:.6f}, {move_y:.6f}, 0.000000)
shape = SubResource("MoveShape0")
disabled = false
"""


def cut_background(image):
	"""Flood the white background from the border and return RGBA with it transparent. Art that
	already has a transparent background is returned as it is."""
	if image.mode == "RGBA" and np.asarray(image)[..., 3].min() == 0:
		return image
	rgb = image.convert("RGB")
	marker = (255, 0, 255)
	width, height = rgb.size
	step = 32
	seeds = [(x, 0) for x in range(0, width, step)] + [(x, height - 1) for x in range(0, width, step)]
	seeds += [(0, y) for y in range(0, height, step)] + [(width - 1, y) for y in range(0, height, step)]
	for seed in seeds:
		if rgb.getpixel(seed) != marker and min(rgb.getpixel(seed)) > 200:
			ImageDraw.floodfill(rgb, seed, marker, thresh=BACKGROUND_TOLERANCE)
	pixels = np.asarray(rgb).astype(np.int16)
	background = (pixels[..., 0] == 255) & (pixels[..., 1] == 0) & (pixels[..., 2] == 255)
	background |= enclosed_white(image.convert("RGB"), width * height)
	source = np.asarray(image.convert("RGB")).astype(np.float32)
	alpha = np.where(background, 0, 255).astype(np.float32)
	# Soften the light fringe the flood leaves next to the ink line.
	edge = np.zeros_like(background)
	edge[1:, :] |= background[:-1, :]
	edge[:-1, :] |= background[1:, :]
	edge[:, 1:] |= background[:, :-1]
	edge[:, :-1] |= background[:, 1:]
	fringe = edge & ~background & (source.min(axis=2) > 170)
	alpha[fringe] = 0
	rgba = np.dstack([source, alpha]).clip(0, 255).astype(np.uint8)
	return Image.fromarray(rgba, "RGBA")


def enclosed_white(rgb, total_pixels):
	"""Background showing through holes the ink line closes (inside a gate, under a bench): every
	near-white region bigger than ENCLOSED_MIN_SHARE of the image. Small white highlights stay."""
	near_white = np.asarray(rgb).min(axis=2) > ENCLOSED_WHITE_LEVEL
	labels = np.zeros(near_white.shape, dtype=np.int32)
	painter = rgb.copy()
	result = np.zeros_like(near_white)
	region = 0
	for y in range(0, near_white.shape[0], ENCLOSED_SEED_STEP):
		for x in range(0, near_white.shape[1], ENCLOSED_SEED_STEP):
			if not near_white[y, x] or labels[y, x]:
				continue
			region += 1
			# A colour no inked art uses, unique per region.
			marker = (1, (region >> 8) & 255, region & 255)
			ImageDraw.floodfill(painter, (x, y), marker, thresh=BACKGROUND_TOLERANCE)
			filled = np.all(np.asarray(painter) == marker, axis=2)
			labels[filled] = region
			if filled.sum() > total_pixels * ENCLOSED_MIN_SHARE:
				result |= filled
	return result


def trim(image):
	alpha = np.asarray(image)[..., 3]
	ys, xs = np.nonzero(alpha >= ALPHA_THRESHOLD)
	box = (max(xs.min() - MARGIN_PIXELS, 0), max(ys.min() - MARGIN_PIXELS, 0),
		min(xs.max() + MARGIN_PIXELS + 1, image.width), min(ys.max() + MARGIN_PIXELS + 1, image.height))
	return image.crop(box)


def scale_premultiplied(image, size):
	"""Resize without dark or light halos: work on premultiplied colour."""
	data = np.asarray(image).astype(np.float32) / 255.0
	premultiplied = np.dstack([data[..., :3] * data[..., 3:4], data[..., 3]])
	channels = [Image.fromarray((premultiplied[..., i] * 255).astype(np.uint8)).resize(size, Image.LANCZOS)
		for i in range(4)]
	out = np.dstack([np.asarray(c).astype(np.float32) / 255.0 for c in channels])
	alpha = out[..., 3:4]
	colour = np.where(alpha > 0.004, out[..., :3] / np.maximum(alpha, 0.004), 0.0)
	return Image.fromarray((np.dstack([colour, alpha]) * 255).clip(0, 255).astype(np.uint8), "RGBA")


def measure(image):
	"""Ground row, whole-art box and foot box in pixels (x0, y0, x1, y1)."""
	alpha = np.asarray(image)[..., 3] >= ALPHA_THRESHOLD
	ys, xs = np.nonzero(alpha)
	ground = ys.max() + 0.5
	band_top = ys.max() - max(int(image.height * FOOT_BAND_SHARE), 2)
	foot_x = xs[ys >= band_top]
	return ground, (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1), (foot_x.min(), foot_x.max() + 1)


def write_scene(name, art_path, sound, depth):
	image = Image.open(art_path)
	ground, hurt, foot = measure(image)
	half_w, half_h = image.width / 2, image.height / 2
	pixel = PIXEL_SIZE_METERS
	offset = ground - half_h
	hit_w = (hurt[2] - hurt[0]) * pixel
	hit_h = (ground - hurt[1]) * pixel
	foot_w = max((foot[1] - foot[0]) * pixel * 0.9, 0.2)
	text = SCENE_TEMPLATE.format(
		art=art_path.as_posix(), loot=LOOT[sound],
		hit_w=hit_w, hit_h=hit_h, depth=depth, foot_w=foot_w, move_h=MOVEMENT_HEIGHT_METERS,
		node="MistyCity" + name.title().replace("_", ""), hp=HP[sound], sound=sound,
		offset=offset, pixel=pixel,
		hit_x=((hurt[0] + hurt[2]) / 2 - half_w) * pixel, hit_y=hit_h / 2,
		foot_x=((foot[0] + foot[1]) / 2 - half_w) * pixel, move_y=MOVEMENT_HEIGHT_METERS / 2)
	(SCENE_DIR / f"misty_city_{name}.tscn").write_text(text, encoding="utf-8", newline="\n")
	return image.size


def save_png(image, path):
	image.save(path, optimize=True)
	import_path = path.with_name(path.name + ".import")
	if not import_path.exists():
		import_path.write_text(IMPORT_TEMPLATE, encoding="utf-8", newline="\n")


def make_new_props():
	for name, (source, height_m, sound, depth) in NEW_PROPS.items():
		art = trim(cut_background(Image.open(SOURCE_DIR / source)))
		target_h = round(height_m / PIXEL_SIZE_METERS)
		target_w = max(round(art.width * target_h / art.height), 1)
		art = trim(scale_premultiplied(art, (target_w, target_h)))
		path = ART_DIR / f"misty_city_{name}.png"
		save_png(art, path)
		size = write_scene(name, path, sound, depth)
		print(f"{name}: {size[0]}x{size[1]} px, {path.stat().st_size // 1024} KB")


def make_faded_props():
	for kind in FADED:
		for suffix in ("", "_b"):
			scene = SCENE_DIR / f"misty_city_{kind}{suffix}.tscn"
			art = ART_DIR / f"misty_city_{kind}{suffix}.png"
			if not scene.exists() or not art.exists():
				continue
			data = np.asarray(Image.open(art).convert("RGBA")).astype(np.float32)
			grey = data[..., :3] @ np.array([0.299, 0.587, 0.114])
			grey = (grey - 128.0) * 1.08 + 128.0
			colour = grey[..., None] * FADED_TINT
			out = Image.fromarray(np.dstack([colour, data[..., 3]]).clip(0, 255).astype(np.uint8), "RGBA")
			faded_art = ART_DIR / f"misty_city_faded_{kind}{suffix}.png"
			save_png(out, faded_art)
			text = scene.read_text(encoding="utf-8")
			text = text.replace(art.as_posix(), faded_art.as_posix())
			text = text.replace('[node name="MistyCity', '[node name="MistyCityFaded', 1)
			(SCENE_DIR / f"misty_city_faded_{kind}{suffix}.tscn").write_text(
				text, encoding="utf-8", newline="\n")
			print(f"faded_{kind}{suffix}: {out.width}x{out.height} px, {faded_art.stat().st_size // 1024} KB")


if __name__ == "__main__":
	make_new_props()
	make_faded_props()
