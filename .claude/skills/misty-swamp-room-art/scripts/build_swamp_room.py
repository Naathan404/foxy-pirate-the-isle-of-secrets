"""Build a Misty Swamp room from a layout JSON: ground art, surrounding swamp water, water mask,
and the scattered scenery (melaleuca forest, backdrop trees, water plants, reeds, stumps,
firefly swarms) written straight into the room scene.

Run from the project root:
  python .claude/skills/misty-swamp-room-art/scripts/build_swamp_room.py <layout.json> [--preview]

Outputs
  out_ground  RGB ground texture for misty_swamp_ground.gdshader (alpha comes from the footprint).
  out_shore   distance-to-island field for the swamp water (coral_lagoon.gdshader) on VoidSmoke.
  scene       ShallowWater runs, shore_rect, and the generated node groups are rewritten in place:
              Forest, Backdrop, WaterPlants, SwampProps, Fireflies. Everything else is kept.
Needs numpy and Pillow. --preview also saves output/misty_swamp_room_art/<ground>_preview.png
(trees as rings, water plants as dots; not for the game).
"""
import json
import math
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

# --- Room geometry (Misty large/medium ground: 1254 px texture, BaseGround scale 3.5) ---------
TEXTURE_PIXELS = 1254
SUPERSAMPLE = 2
# Measured from the live global transform of Environment/BaseGround/Sprite3D in the Large base
# (pixel_size 0.01, local scale 0.995455 x 1.265182 under BaseGround scale 3.5): the image spans
# x -21.72..21.97 and z -25.67..29.86. Re-measure for other bases (see SKILL.md, step 4).
METRES_PER_PIXEL_X = 0.03484093
METRES_PER_PIXEL_Z = 0.04428137
SPRITE_CENTER_X = 0.122024
SPRITE_CENTER_Z = 2.095382
FIELD_STEP = 3  # distance fields are computed on a 3x coarser grid, then upsampled
WATER_CELL_METERS = 0.25
SHORE_MARGIN_METERS = 16.0  # must equal shore_reach_meters on the swamp water material
SHORE_PIXELS = 512
SURFACE_Y = 0.294  # ground surface of the large base room
DECAL_Y = 0.31  # flat water plants float just above the surface
# Measured from the live global transform of Environment/BaseGround/Sprite3D in each base room
# (probe_misty_room.gd prints them). The same 1254 px footprint is stretched differently per base.
BASES = {
	"large": (0.03484093, 0.04428137, 0.122024, 2.095382, 0.294),
	"medium": (0.02986365, 0.03795546, 0.104592, 1.780884, 0.252),
	"horizontal": (0.04479547, 0.0284666, 0.149388, 2.445104, 0.252),
	"vertical": (0.02239774, 0.05693319, 0.149388, 2.445104, 0.252),
}
REF_MPP = 0.035  # painted widths (ink, banks) are tuned in "pixels" of the large base
BOARDWALK_BELOW_SURFACE = 0.024  # the boardwalk lies under the ground picture, not on it
# Pond rim: the painted water reaches POND_NOISE_REACH x its radii (edge noise), and the wet
# bank ring runs about POND_BANK_REACH_METERS past it. Ponds are shrunk until all of that
# fits, so a path, a clearing or the island edge never cuts a pond off in a straight line.
POND_NOISE = 0.45  # edge wobble of the pond field (field units)
FLOOD_SHORE_WOBBLE_METERS = 3.2
POND_NOISE_REACH = 1.0 + POND_NOISE / 2
POND_MAX_SHIFT_METERS = 4.0
POND_BANK_REACH_METERS = 0.6
# Flat plant decals: Sprite3D pixel size of each scene (keep in step with the .tscn files).
PLANT_PIXEL_SIZE = {"lily": 0.008, "duckweed": 0.011, "lotus": 0.006}
# Water contact written on DestructibleProp instances (enum WaterContact).
WATER_DRY, WATER_WET, WATER_MUD = 1, 2, 3
MUD_TREE_DEPTH_METERS = -0.5  # a tree in mud stands at least this far inside a mud circle
# Backdrop trees lose colour with distance from the island: they sink into the mist.
BACKDROP_MIST = (0.6, 0.76, 0.78)
BACKDROP_MIST_METERS = 9.0

# --- Look ----------------------------------------------------------------------------------
# One cool, muted family: values change softly, hues barely. Themes only nudge it.
PALETTE = {
	"moss": "#455A49", "moss_light": "#536A52", "moss_dark": "#364A41",
	"earth": "#4A5244", "mud": "#394238", "mud_dark": "#29332E",
	"packed": "#727A62", "packed_light": "#7E856C", "packed_edge": "#545C4B",
	# Water must stay bluer/greener than red (min(g, b) > r): the ground shader reads it so.
	"water": "#1F3D3F", "water_deep": "#142B30", "water_shallow": "#315856",
	"water_rim": "#86ACA0", "water_sheen": "#5C8884", "algae": "#47664A",
	"ink": "#1B221E", "tuft_dark": "#2D4036", "tuft_light": "#6E8666",
	"pebble": "#8A9488", "leaf": "#6C6A48", "twig": "#453E30",
	"paving": "#7A7B68", "paving_dark": "#5E6152",
}
# Pond outlines are lobed inside their fitted ellipse: radius varies between this and 1.0.
POND_LOBE_MIN = 0.66
POND_LOBE_GROWTH = 1.22
# Glowing mushroom clusters: atlas row and the light they cast on the ground.
ACCENT_COLOURS = {"cyan": (0, (90, 235, 214)), "amber": (1, (255, 190, 88))}
ACCENT_CELL = 256
ACCENT_GLOW_METERS = 1.8
INK_WIDTH_PIXELS = 4.2
POND_BANK_METERS = 0.55
SHORE_MUD_METERS = 2.4

# --- Scene resources -------------------------------------------------------------------------
OBJECTS = "res://world/biomes/misty_swamp/objects/"
RESOURCES = {
	"tree_01": OBJECTS + "melaleuca_tree.tscn",
	"tree_02": OBJECTS + "melaleuca_tree_02.tscn",
	"tree_03": OBJECTS + "melaleuca_tree_03.tscn",
	"tree_04": OBJECTS + "melaleuca_tree_04.tscn",
	"tree_05": OBJECTS + "melaleuca_tree_05.tscn",
	"backdrop_01": OBJECTS + "misty_backdrop_tree_01.tscn",
	"backdrop_02": OBJECTS + "misty_backdrop_tree_02.tscn",
	"backdrop_03": OBJECTS + "misty_backdrop_tree_03.tscn",
	"backdrop_04": OBJECTS + "misty_backdrop_tree_04.tscn",
	"backdrop_05": OBJECTS + "misty_backdrop_tree_05.tscn",
	"reeds": OBJECTS + "swamp_reeds.tscn",
	"stump": OBJECTS + "swamp_rotten_stump.tscn",
	"lily": OBJECTS + "swamp_lily_pad.tscn",
	"duckweed": OBJECTS + "swamp_duckweed.tscn",
	"lotus": OBJECTS + "swamp_lotus.tscn",
	"fireflies": "res://world/biomes/misty_swamp/effects/firefly_swarm.tscn",
	"glow_mushrooms": OBJECTS + "swamp_glow_mushrooms.tscn",
}
# Approved city art and authored scenes; measured geometry: docs/art/misty_city_prop_geometry.json.
# name: (footprint radius m (SIZE_BOOST included), tall (hides Foxy below the path), stone (paved floor under it)).
CITY_PROPS = {
	"wall_a": (2.29, True, True), "wall_b": (2.16, True, True), "wall_low": (1.76, False, True),
	"column": (1.08, True, True), "column_short": (1.08, False, True),
	"column_fallen": (2.70, False, True), "doorway": (1.89, True, True), "well": (1.76, False, True),
	"stele": (0.94, True, True), "stilt_house": (2.70, True, False), "fence": (2.16, False, False),
	"herb_bed": (1.89, False, False), "crates": (2.16, False, False), "tent": (2.29, False, False),
	"workbench": (2.03, False, False), "cradle": (1.49, False, False), "sickbed": (2.03, False, False),
	"lamp_post": (0.81, True, False), "temple_arch": (3.78, True, True), "rubble": (1.08, False, True),
	"bookshelf": (1.49, True, False), "cauldron": (1.62, False, True), "luggage": (1.76, False, False),
	"toys": (1.62, False, False), "cart": (2.16, False, False), "laundry": (2.03, True, False),
	"altar": (2.03, False, True), "root_wall": (2.03, True, True),
	# Placeholder district art (make_district_props.py), waiting for final images.
	"grave_cross": (0.8, True, False), "boat_wreck": (1.6, False, False),
	"scarecrow": (0.9, True, False), "haystack": (1.8, False, False),
	"sluice_gate": (1.4, True, False), "topiary": (1.0, True, True),
	"fountain": (1.3, False, True), "bench": (1.0, False, True),
}
# Grey copies for the faded hamlet (Xom Phai Mau): same footprint as the coloured piece.
CITY_FADED = ["stilt_house", "wall_a", "wall_b", "doorway", "cradle", "toys", "sickbed", "laundry",
	"bookshelf", "luggage", "lamp_post", "fence"]
for _name in CITY_FADED:
	CITY_PROPS["faded_" + _name] = CITY_PROPS[_name]
# Pieces with a second look (`_b`: another seed, mirrored); half of them use it.
CITY_VARIANTS = {"wall_a", "wall_low", "stilt_house", "fence", "herb_bed", "crates", "tent",
	"workbench", "column", "stele", "luggage", "root_wall",
	"faded_stilt_house", "faded_wall_a", "faded_luggage", "faded_fence"}
for _name in CITY_PROPS:
	RESOURCES["city_" + _name] = f"{OBJECTS}city/misty_city_{_name}.tscn"
	if _name in CITY_VARIANTS:
		RESOURCES[f"city_{_name}_b"] = f"{OBJECTS}city/misty_city_{_name}_b.tscn"
PREVIEW_DIR = Path("output/misty_swamp_room_art")
GENERATED_GROUPS = ["Forest", "Backdrop", "WaterPlants", "SwampProps", "Fireflies",
	"MistyRoomLook", "SwampFog", "Accents", "Ruins", "DeepWater"]
RESOURCES["look_script"] = "res://world/biomes/misty_swamp/effects/misty_room_look.gd"
RESOURCES["swamp_shore"] = ""  # set per room in main()
RESOURCES["ambient_fog"] = "res://world/gimmick/fog/ambient_fog_cloud.tscn"
RESOURCES["deep_water"] = f"{OBJECTS}deep_water_barrier.tscn"
RESOURCES["deep_water_post"] = f"{OBJECTS}deep_water_post_shape.tres"
RESOURCE_TYPES = {"look_script": "Script", "swamp_shore": "Texture2D", "deep_water_post": "Shape3D"}
# Deep-water barrier posts along cut banks: radius and how far into the water their centre sits.
DEEP_POST_RADIUS = 0.45
DEEP_POST_SPACING = 0.55
THEMES = json.loads((Path(__file__).parent / "themes.json").read_text(encoding="utf-8"))
GROUND_TEMPLATE = Path("world/biomes/misty_swamp/ground/misty_swamp_room_00_ground.tres")
# Leaf/mat/flower rectangles in the 512 px water-plant atlases.
LILY_RECTS = [(32, 82, 142, 150), (344, 94, 140, 134), (210, 116, 96, 94),
	(334, 280, 152, 148), (38, 294, 122, 126), (208, 320, 80, 74)]
DUCKWEED_RECTS = [(14, 20, 214, 176), (252, 40, 244, 164), (14, 218, 354, 272), (380, 348, 114, 98)]
LOTUS_RECTS = [(26, 36, 222, 206), (268, 72, 220, 202), (106, 280, 222, 204)]
# Variant: (weight, scale range). Scales give ~5-6.5 m tall trees (Foxy is ~1.3 m);
# 04 is the short bushy one.
TREE_VARIANTS = {
	"01": (0.16, (1.35, 1.65)), "02": (0.24, (1.8, 2.2)), "03": (0.2, (1.8, 2.2)),
	"04": (0.16, (1.7, 2.0)), "05": (0.24, (1.8, 2.2)),
}


def configure(base):
	"""Point the module-level mapping at one base room (large, medium, horizontal)."""
	global METRES_PER_PIXEL_X, METRES_PER_PIXEL_Z, SPRITE_CENTER_X, SPRITE_CENTER_Z
	global SURFACE_Y, DECAL_Y
	(METRES_PER_PIXEL_X, METRES_PER_PIXEL_Z, SPRITE_CENTER_X, SPRITE_CENTER_Z,
		SURFACE_Y) = BASES[base]
	DECAL_Y = SURFACE_Y + 0.016


def prepare(layout):
	"""Merge theme, base mapping and the probe of the room's existing content into the layout."""
	configure(layout.get("base", "large"))
	theme = THEMES[layout.get("theme", "dao_dam")]
	PALETTE.update(theme["palette"])
	# `tree_scale` enlarges every melaleuca of the theme (giant forest); collision scales too.
	tree_scale = theme.get("tree_scale", 1.0)
	for key, weight in theme["tree_weights"].items():
		low, high = TREE_VARIANTS[key][1]
		TREE_VARIANTS[key] = (weight, (low * tree_scale, high * tree_scale))
	for section in ("forest", "backdrop", "plants"):
		merged = dict(THEMES["dao_dam"][section])
		merged.update(theme[section])
		merged.update(layout.get(section, {}))
		layout[section] = merged
	layout["plants"].setdefault("lotus", [])
	layout["accents"] = {**theme["accents"], **layout.get("accents", {})}
	half_x = TEXTURE_PIXELS / 2 * METRES_PER_PIXEL_X
	half_z = TEXTURE_PIXELS / 2 * METRES_PER_PIXEL_Z
	layout.setdefault("scatter_bounds", [SPRITE_CENTER_X - half_x - 11, SPRITE_CENTER_Z - half_z - 11,
		SPRITE_CENTER_X + half_x + 11, SPRITE_CENTER_Z + half_z + 11])
	layout.setdefault("path_half_width", 1.4)
	layout.setdefault("footprint", "assets/sprites/biomes/coral_valley/coral_valley_ground.png")
	if layout.get("cuts"):
		layout.setdefault("out_footprint", layout["out_ground"].replace("_ground.png", "_footprint.png"))
	# Islets hold puzzle content (mushroom, pillar, chest): no tree, pond or ruin on them.
	for ix, iz, irx, irz in layout.get("islets", []):
		layout.setdefault("keep_clear", []).append([ix, iz, max(irx, irz) + 0.5])
	for bx, bz, yaw, length, width in layout.get("bridges", []):
		a = math.radians(yaw)
		for t in np.linspace(-length / 2 - 1.5, length / 2 + 1.5, 6):
			layout.setdefault("keep_clear", []).append([bx + math.sin(a) * t, bz + math.cos(a) * t, width / 2 + 0.6])
	if "probe" in layout:
		probe = json.loads(Path(layout["probe"]).read_text(encoding="utf-8"))
		measured = probe["mapping"]
		if abs(measured["metres_per_pixel_x"] - METRES_PER_PIXEL_X) > 1e-4:
			sys.exit(f"probe mapping {measured} does not match base {layout.get('base', 'large')}")
		layout["probe_data"] = probe
		keep = layout.setdefault("keep_clear", [])
		for item in probe["keep"]:
			where = item["path"]
			if "@" in where or where.startswith(("LootTrailPool", "GoldPickupPool", "Ruins", "DeepWater")):
				continue
			# `pond_items`: content the layout wants standing in a pond (a gale bulb in
			# shallow water), so ponds may cover it; trees still avoid it via `keep_clear`.
			if where in layout.get("pond_items", []):
				layout.setdefault("pond_item_points", []).append(item["xz"])
				continue
			# Raid gates rise across the boardwalk end: no tree, stump or reed on the rocks.
			radius = 2.2 if where.startswith("Harvestables") else 2.0 if where.startswith(
				"RoomEnemies") else 2.8 if where.startswith("RaidGate") else 2.5 if (
				"Pillar" in where) else 1.8
			keep.append([item["xz"][0], item["xz"][1], radius])
			if where.startswith("RoomEnemies"):
				layout.setdefault("enemy_points", []).append(item["xz"])
		layout["mud"] = [[x, z, r] for x, z, r, _ in probe["mud_circles_x_z_r"]]
		layout["open_exits"] = [e["position"] for e in probe["exits"]
			if e["visible"] and e["destination"]]
	return theme


def color(name):
	value = PALETTE[name].lstrip("#")
	return np.array([int(value[i:i + 2], 16) for i in (0, 2, 4)], dtype=np.float32) / 255.0


def rgba(name, alpha=255):
	return tuple(int(c * 255) for c in color(name)) + (alpha,)


def smoothstep(edge0, edge1, x):
	t = np.clip((x - edge0) / (edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


def value_noise(width, height, cells_x, cells_y, rng):
	grid = rng.random((cells_y + 2, cells_x + 2)).astype(np.float32)
	return np.asarray(Image.fromarray(grid, mode="F").resize((width, height), Image.BICUBIC))


def fbm(size, base_cells, octaves, rng, aspect=1.0):
	total = np.zeros((size, size), dtype=np.float32)
	amplitude = 1.0
	for octave in range(octaves):
		cells = base_cells * (2 ** octave)
		total += amplitude * value_noise(size, size, max(2, int(cells * aspect)), cells, rng)
		amplitude *= 0.5
	z_score = (total - total.mean()) / (total.std() + 1e-6)
	return np.clip(0.5 + z_score * 0.22, 0.0, 1.0)


def upsample(array, size):
	return np.asarray(Image.fromarray(array.astype(np.float32), mode="F").resize(
		(size, size), Image.BICUBIC), dtype=np.float32)


def world_grid(size):
	step = TEXTURE_PIXELS / size
	xs = ((np.arange(size, dtype=np.float32) + 0.5) * step - TEXTURE_PIXELS / 2) * METRES_PER_PIXEL_X
	zs = ((np.arange(size, dtype=np.float32) + 0.5) * step - TEXTURE_PIXELS / 2) * METRES_PER_PIXEL_Z
	return np.meshgrid(xs + SPRITE_CENTER_X, zs + SPRITE_CENTER_Z)


def to_pixel(x, z, size=TEXTURE_PIXELS):
	scale = size / TEXTURE_PIXELS
	return (((x - SPRITE_CENTER_X) / METRES_PER_PIXEL_X + TEXTURE_PIXELS / 2) * scale,
		((z - SPRITE_CENTER_Z) / METRES_PER_PIXEL_Z + TEXTURE_PIXELS / 2) * scale)


def bezier(control, count=200):
	points = np.array(control, dtype=np.float32)
	t = np.linspace(0.0, 1.0, count)[:, None]
	return ((1 - t) ** 3 * points[0] + 3 * (1 - t) ** 2 * t * points[1]
		+ 3 * (1 - t) * t ** 2 * points[2] + t ** 3 * points[3])


def distance_to_points(world_x, world_z, points, chunk=24):
	flat_x, flat_z = world_x.ravel(), world_z.ravel()
	best = np.full(flat_x.shape, np.inf, dtype=np.float32)
	points = np.asarray(points, dtype=np.float32)
	for start in range(0, len(points), chunk):
		block = points[start:start + chunk]
		dx = flat_x[:, None] - block[None, :, 0]
		dz = flat_z[:, None] - block[None, :, 1]
		np.minimum(best, (dx * dx + dz * dz).min(1), out=best)
	return np.sqrt(best).reshape(world_x.shape)


def _segment_distance(gx, gz, a, b):
	(ax, az), (bx, bz) = a, b
	dx, dz = bx - ax, bz - az
	t = np.clip(((gx - ax) * dx + (gz - az) * dz) / max(dx * dx + dz * dz, 1e-6), 0.0, 1.0)
	return np.sqrt((gx - ax - t * dx) ** 2 + (gz - az - t * dz) ** 2)


def cut_mask(layout):
	"""Deep swamp water cut out of the island: `cuts` are channels (`line` + `width`) and bays
	(`ellipse` [x, z, rx, rz]); `islets` [x, z, rx, rz] give land back inside a cut. Banks wobble.
	The base floor collision stays, so build_deep_water() walls the banks."""
	cuts = layout.get("cuts", [])
	if not cuts:
		return None
	rng = np.random.default_rng(layout["seed"] + 303)
	gx, gz = world_grid(TEXTURE_PIXELS)
	wobble = (fbm(TEXTURE_PIXELS, 6, 3, rng) - 0.5) * 2.0
	cut = np.zeros(gx.shape, dtype=bool)
	for item in cuts:
		amount = item.get("wobble", 0.7)
		if "line" in item:
			pts = item["line"]
			dist = np.full(gx.shape, np.inf, dtype=np.float32)
			for a, b in zip(pts, pts[1:]):
				np.minimum(dist, _segment_distance(gx, gz, a, b), out=dist)
			cut |= dist < item["width"] / 2 + wobble * amount
		elif "polygon" in item:
			# Free-form bite (concave is fine) for room silhouettes: L shapes, bays, peninsulas.
			pts = item["polygon"]
			inside = np.zeros(gx.shape, dtype=bool)
			dist = np.full(gx.shape, np.inf, dtype=np.float32)
			for a, b in zip(pts, pts[1:] + pts[:1]):
				(ax, az), (bx, bz) = a, b
				crosses = (az > gz) != (bz > gz)
				x_at = ax + (gz - az) * (bx - ax) / ((bz - az) or 1e-6)
				inside ^= crosses & (gx < x_at)
				np.minimum(dist, _segment_distance(gx, gz, a, b), out=dist)
			signed = np.where(inside, dist, -dist)
			cut |= signed > -wobble * amount
		elif "ellipse" in item:
			cx, cz, rx, rz = item["ellipse"]
			r = np.sqrt(((gx - cx) / rx) ** 2 + ((gz - cz) / rz) ** 2)
			cut |= r < 1.0 + wobble * amount / max(rx, rz)
	for cx, cz, rx, rz in layout.get("islets", []):
		r = np.sqrt(((gx - cx) / rx) ** 2 + ((gz - cz) / rz) ** 2)
		cut &= ~(r < 1.0 + wobble * 0.4 / max(rx, rz))
	return cut


def in_bridge(layout, x, z, grow=0.0):
	for bx, bz, yaw, length, width in layout.get("bridges", []):
		a = math.radians(yaw)
		ux, uz = math.sin(a), math.cos(a)
		dx, dz = x - bx, z - bz
		if abs(dx * ux + dz * uz) <= length / 2 + grow and abs(dx * uz - dz * ux) <= width / 2 + grow:
			return True
	return False


def deep_water_posts(room):
	"""Barrier posts just inside the water along every cut bank, spaced so Foxy and enemies
	cannot slip between them. Bridges leave a gap; their own blocker closes it until raised."""
	if room.cut is None:
		return []
	water = room.base_island & ~room.island
	land = room.island
	near_land = (np.roll(land, 1, 0) | np.roll(land, -1, 0) | np.roll(land, 1, 1) | np.roll(land, -1, 1))
	py, px = np.nonzero(water & near_land)
	xs = (px + 0.5 - TEXTURE_PIXELS / 2) * METRES_PER_PIXEL_X + SPRITE_CENTER_X
	zs = (py + 0.5 - TEXTURE_PIXELS / 2) * METRES_PER_PIXEL_Z + SPRITE_CENTER_Z
	taken, posts = set(), []
	for x, z in zip(xs, zs):
		cell = (int(math.floor(x / DEEP_POST_SPACING)), int(math.floor(z / DEEP_POST_SPACING)))
		if cell in taken:
			continue
		taken.add(cell)
		gx = room.sample(room.inside_m, x + 0.3, z) - room.sample(room.inside_m, x - 0.3, z)
		gz = room.sample(room.inside_m, x, z + 0.3) - room.sample(room.inside_m, x, z - 0.3)
		norm = math.hypot(gx, gz) or 1.0
		px_, pz_ = x - gx / norm * DEEP_POST_RADIUS * 0.9, z - gz / norm * DEEP_POST_RADIUS * 0.9
		if in_bridge(room.layout, px_, pz_, 0.2):
			continue
		posts.append((float(px_), float(pz_)))
	return posts


class Room:
	"""Distance fields and masks of one room, in world metres."""

	def __init__(self, layout, rng):
		self.layout = layout
		self.rng = rng
		alpha = np.asarray(Image.open(layout["footprint"]).split()[-1], dtype=np.float32) / 255.0
		self.island = alpha > 0.5
		self.base_island = self.island.copy()
		self.cut = cut_mask(layout)
		if self.cut is not None:
			self.island &= ~self.cut
		edge = self.island & ~(
			np.roll(self.island, 1, 0) & np.roll(self.island, -1, 0)
			& np.roll(self.island, 1, 1) & np.roll(self.island, -1, 1))
		ey, ex = np.nonzero(edge)
		keep = slice(None, None, 3)
		self.edge_points = np.stack([
			(ex[keep] + 0.5 - TEXTURE_PIXELS / 2) * METRES_PER_PIXEL_X + SPRITE_CENTER_X,
			(ey[keep] + 0.5 - TEXTURE_PIXELS / 2) * METRES_PER_PIXEL_Z + SPRITE_CENTER_Z], 1)
		coarse = TEXTURE_PIXELS // FIELD_STEP
		cx, cz = world_grid(coarse)
		island_coarse = np.asarray(Image.fromarray(self.island.astype(np.uint8) * 255).resize(
			(coarse, coarse), Image.BILINEAR)) > 127
		shore = distance_to_points(cx, cz, self.edge_points)
		self.inside_m = upsample(np.where(island_coarse, shore, -shore), TEXTURE_PIXELS)
		if "paths" not in layout:
			self._auto_paths()
		path_points = np.concatenate([bezier(c) for c in layout["paths"]])
		self.path_m = upsample(distance_to_points(cx, cz, path_points), TEXTURE_PIXELS)
		self.path_points = path_points
		clear = np.full(cx.shape, np.inf, dtype=np.float32)
		for x, z, radius in layout["clearings"]:
			np.minimum(clear, np.sqrt((cx - x) ** 2 + (cz - z) ** 2) - radius, out=clear)
		self.clearing_m = upsample(clear, TEXTURE_PIXELS)
		self.ponds = [p for p in (self._fit_pond(pond) for pond in layout["ponds"]) if p]
		self.pond_field = self._pond_field()
		self.pond_sd_m = self._signed_distance(self.pond_field)

	def _auto_paths(self):
		"""One trail from every open exit to the room centre (where Foxy starts and the pillars
		stand), bent a little so the trails do not read as ruler lines."""
		layout, rng = self.layout, self.rng
		hub = np.array(layout.get("hub", [0.0, 0.0]), dtype=np.float32)
		layout["paths"], layout["exits"] = [], []
		for exit_x, exit_z in layout["open_exits"]:
			start = np.array([exit_x, exit_z], dtype=np.float32)
			direction = (hub - start) / np.linalg.norm(hub - start)
			point = start.copy()
			while self.sample(self.inside_m, point[0], point[1]) < -1.0:
				point = point + direction * 0.25
			entry = point.copy()
			while self.sample(self.inside_m, entry[0], entry[1]) < 2.0:
				entry = entry + direction * 0.25
			via = layout.get("trail_via", {}).get(str(len(layout["exits"])))
			if via:
				# Winding trail round cut water: Catmull-Rom through the waypoints, as Béziers.
				chain = [point] + [np.array(v, dtype=np.float32) for v in via] + [hub]
				for i in range(len(chain) - 1):
					p0, p1, p2 = chain[max(i - 1, 0)], chain[i], chain[i + 1]
					p3 = chain[min(i + 2, len(chain) - 1)]
					layout["paths"].append([p1.tolist(), (p1 + (p2 - p0) / 6).tolist(),
						(p2 - (p3 - p1) / 6).tolist(), p2.tolist()])
				layout["exits"].append(entry.tolist())
				continue
			normal = np.array([-direction[1], direction[0]], dtype=np.float32)
			length = float(np.linalg.norm(hub - point))
			bend = float(rng.uniform(-0.07, 0.07)) * length
			layout["paths"].append([point.tolist(),
				(point + (hub - point) * 0.33 + normal * bend).tolist(),
				(point + (hub - point) * 0.66 - normal * bend * 0.6).tolist(), hub.tolist()])
			layout["exits"].append(entry.tolist())
		layout.setdefault("clearings", [[hub[0], hub[1], layout.get("hub_radius", 4.4)]])

	def _pond_clear(self, x, z, touch_mud=False):
		"""True when a pond pixel at (x, z) would not be cut by the island edge, a path, a
		clearing or a keep-clear spot (same limits as the clipping in _pond_field). A pond
		holding a `pond_items` point may touch mud: the MudZone decal draws over its edge."""
		if self.sample(self.inside_m, x, z) < 1.6 + POND_BANK_REACH_METERS:
			return False
		if self.sample(self.path_m, x, z) < self.layout["path_half_width"] + 1.6:
			return False
		if self.sample(self.clearing_m, x, z) < 1.4:
			return False
		if near_keep_clear(self.layout, x, z, 0.8, views=False):
			return False
		return touch_mud or not near_mud(self.layout, x, z, 0.8)

	def _pond_fits(self, cx, cz, rx, rz, theta):
		touch_mud = any(
			((px - cx) * math.cos(theta) + (pz - cz) * math.sin(theta)) ** 2 / rx ** 2
			+ (-(px - cx) * math.sin(theta) + (pz - cz) * math.cos(theta)) ** 2 / rz ** 2 < 0.5
			for px, pz in self.layout.get("pond_item_points", []))
		for ring in (0.0, 0.5, 1.0, POND_NOISE_REACH):
			for t in np.linspace(0.0, 2 * math.pi, 48 if ring else 1, endpoint=False):
				u, v = math.cos(t) * rx * ring, math.sin(t) * rz * ring
				if ring == POND_NOISE_REACH:
					u += math.cos(t) * POND_BANK_REACH_METERS
					v += math.sin(t) * POND_BANK_REACH_METERS
				x = cx + u * math.cos(theta) - v * math.sin(theta)
				z = cz + u * math.sin(theta) + v * math.cos(theta)
				if not self._pond_clear(x, z, touch_mud):
					return False
		return True

	def _fit_pond(self, pond):
		"""Largest, then nearest, version of the layout pond that nothing cuts: shrink to half
		size and shift the centre up to POND_MAX_SHIFT_METERS."""
		cx, cz = pond[:2]
		# Lobes eat into the ellipse; ask for a bit more so the water area stays the same.
		rx, rz = pond[2] * POND_LOBE_GROWTH, pond[3] * POND_LOBE_GROWTH
		angle = pond[4] if len(pond) > 4 else 0.0
		theta = math.radians(angle)
		shifts = sorted(
			((dx, dz) for dx in np.arange(-POND_MAX_SHIFT_METERS, POND_MAX_SHIFT_METERS + 0.1, 0.5)
				for dz in np.arange(-POND_MAX_SHIFT_METERS, POND_MAX_SHIFT_METERS + 0.1, 0.5)
				if dx * dx + dz * dz <= POND_MAX_SHIFT_METERS ** 2),
			key=lambda d: d[0] * d[0] + d[1] * d[1])
		for shrink in np.linspace(1.0, 0.5, 11):
			for dx, dz in shifts:
				x, z = cx + dx, cz + dz
				if self._pond_fits(x, z, rx * shrink, rz * shrink, theta):
					if shrink < 1.0 or dx or dz:
						print(f"pond ({cx}, {cz}) -> ({x:.1f}, {z:.1f}) at {shrink:.0%} size")
					return [x, z, rx * shrink, rz * shrink, angle]
		print(f"pond ({cx}, {cz}) dropped: no size fits between paths, clearings and shore")
		return None

	def _pond_field(self):
		world_x, world_z = world_grid(TEXTURE_PIXELS)
		# `flood`: the whole island starts under water and only the clipping below leaves land.
		flood = self.layout.get("flood", False)
		field = np.full(world_x.shape, 1.0 if flood else -1.0, dtype=np.float32)
		for cx, cz, rx, rz, angle in self.ponds:
			theta = math.radians(angle)
			dx, dz = world_x - cx, world_z - cz
			u = (dx * math.cos(theta) + dz * math.sin(theta)) / rx
			v = (-dx * math.sin(theta) + dz * math.cos(theta)) / rz
			# Seeded by the pond itself, so the scenery random stream is untouched.
			phase = np.random.default_rng(int(abs(cx * 977 + cz * 131)) + 7).uniform(0, 2 * math.pi, 2)
			around = np.arctan2(v, u)
			wave = 0.62 * np.sin(3 * around + phase[0]) + 0.38 * np.sin(5 * around + phase[1])
			lobe = POND_LOBE_MIN + (1.0 - POND_LOBE_MIN) * (wave + 1.0) / 2.0
			np.maximum(field, 1.0 - np.sqrt(u * u + v * v) / lobe, out=field)
		field += (fbm(TEXTURE_PIXELS, 5, 3, self.rng) - 0.5) * POND_NOISE
		# A flood's shoreline is all clipping, so wobble the distances or it reads as ruled lines
		# and circles. Own random stream: other rooms keep their scenery.
		wobble = 0.0
		if flood:
			noise = fbm(TEXTURE_PIXELS, 14, 3, np.random.default_rng(self.layout["seed"] + 31))
			wobble = (noise - 0.5) * FLOOD_SHORE_WOBBLE_METERS
		half = self.layout["path_half_width"]
		field -= 5.0 * np.clip((half + 1.6 - self.path_m - wobble) / 1.2, 0, 1)
		field -= 5.0 * np.clip((1.4 - self.clearing_m - wobble) / 1.2, 0, 1)
		field -= 5.0 * np.clip((1.6 - self.inside_m) / 1.0, 0, 1)
		for x, z, radius in self.layout.get("keep_clear", []):
			distance = np.sqrt((world_x - x) ** 2 + (world_z - z) ** 2)
			field -= 5.0 * np.clip((radius + 0.8 - distance - wobble) / 1.0, 0, 1)
		if flood:
			# Fitted ponds already stay off the mud; a flood has to be cut back from it.
			for x, z, radius in self.layout.get("mud", []):
				distance = np.sqrt((world_x - x) ** 2 + (world_z - z) ** 2)
				field -= 5.0 * np.clip((radius + 0.8 - distance - wobble) / 1.0, 0, 1)
		return field

	@staticmethod
	def _signed_distance(field):
		# Clip first: far from the shoreline the field is flat, so no false rims appear there.
		# Metres, not pixels: the footprint is stretched differently on every base room.
		clipped = np.clip(field, -0.35, 1.0)
		gy, gx = np.gradient(clipped, METRES_PER_PIXEL_Z, METRES_PER_PIXEL_X)
		return np.clip(clipped / (np.hypot(gx, gy) + 1e-5), -90.0 * REF_MPP, 90.0 * REF_MPP)

	def sample(self, array, x, z):
		px, py = to_pixel(x, z)
		ix = int(np.clip(round(px - 0.5), 0, TEXTURE_PIXELS - 1))
		iy = int(np.clip(round(py - 0.5), 0, TEXTURE_PIXELS - 1))
		return float(array[iy, ix])

	def pond_m(self, x, z):
		"""Metres into a pond (positive) or away from it (negative), near the bank only."""
		return self.sample(self.pond_sd_m, x, z)

	def in_pond(self, x, z):
		return self.sample(self.pond_field, x, z) > 0.0

	def south_of_path(self, x, z):
		nearest = self.path_points[np.argmin(
			(self.path_points[:, 0] - x) ** 2 + (self.path_points[:, 1] - z) ** 2)]
		return z > nearest[1]


def scatter(room, count, accept, spacing, attempts=40000, existing=()):
	rng = room.rng
	placed = []
	others = list(existing)
	bounds = room.layout["scatter_bounds"]
	for _ in range(attempts):
		if len(placed) >= count:
			break
		x = float(rng.uniform(bounds[0], bounds[2]))
		z = float(rng.uniform(bounds[1], bounds[3]))
		if not accept(x, z):
			continue
		gap = spacing(x, z) if callable(spacing) else spacing
		if any((x - ox) ** 2 + (z - oz) ** 2 < (gap * og) ** 2 for ox, oz, og in others):
			continue
		placed.append((x, z))
		others.append((x, z, 1.0))
	return placed


def hides_an_exit(layout, x, z):
	"""A tall tree on the camera side of a door covers Foxy as she walks in."""
	return any(abs(x - ex) < 4.0 and 0.0 < z - ez < 12.0 for ex, ez in layout["exits"])


def near_exit(layout, x, z, radius):
	return any((x - ex) ** 2 + (z - ez) ** 2 < radius ** 2 for ex, ez in layout["exits"])


def near_keep_clear(layout, x, z, extra, views=True):
	"""`view_spots` [[x, z, r]] keep trees, reeds and ruins away like `keep_clear` but may
	hold a pond: an open view over the water (the clear pool of room 03)."""
	spots = layout.get("keep_clear", []) + (layout.get("view_spots", []) if views else [])
	return any((x - kx) ** 2 + (z - kz) ** 2 < (kr + extra) ** 2 for kx, kz, kr in spots)


def near_mud(layout, x, z, extra):
	return any((x - mx) ** 2 + (z - mz) ** 2 < (mr + extra) ** 2
		for mx, mz, mr in layout.get("mud", []))


def mud_depth(layout, x, z):
	"""Metres from (x, z) to the nearest mud circle edge; negative inside."""
	return min((math.hypot(x - mx, z - mz) - mr for mx, mz, mr in layout.get("mud", [])),
		default=99.0)


def near_ruin(layout, x, z, extra):
	return any((x - rx) ** 2 + (z - rz) ** 2 < (CITY_PROPS[kind][0] * scale + extra) ** 2
		for kind, rx, rz, scale, _ in layout.get("ruins", []))


def place_ruins(room):
	"""Scatter breakable forgotten-city props over dry land: `city.fixed` first (the room's
	landmark), then `city.count` picks from the weighted `city.kinds`. Each one stands whole on
	land, clear of trails, exits, content, ponds and mud; tall ones keep off the strip just south
	of a trail, where they would hide Foxy from the camera."""
	layout = room.layout
	config = layout.get("city")
	layout["ruins"] = []
	if not config:
		return
	rng = np.random.default_rng(layout["seed"] + 101)
	bounds = layout["scatter_bounds"]
	half = layout["path_half_width"]

	def blocked(kind, x, z, scale):
		"""Why (kind, x, z) cannot take this prop, or "" when it can."""
		radius, tall, _ = CITY_PROPS[kind]
		radius *= scale
		# `water_kinds` (stilt houses, fences in flooded rooms) may stand deep in a pond.
		wet = kind in config.get("water_kinds", []) and room.in_pond(x, z)
		if wet and room.pond_m(x, z) < 1.0:
			return "on a pond bank"
		if room.sample(room.inside_m, x, z) < radius + 1.6:
			return "too close to the island edge"
		if room.sample(room.path_m, x, z) < half + radius + 0.9:
			return "on a trail"
		if tall and room.south_of_path(x, z) and room.sample(room.path_m, x, z) < 7.0:
			return "tall, just south of a trail"
		if room.sample(room.clearing_m, x, z) < radius * 0.6 + 0.8:
			return "in a clearing"
		if near_exit(layout, x, z, 7.0) or near_keep_clear(layout, x, z, radius + 0.8):
			return "near an exit or room content"
		# pond_m saturates about 3 m from a bank, so cap the margin there.
		if mud_depth(layout, x, z) < radius + 0.8 or (
				not wet and room.pond_m(x, z) > -min(radius * 0.7 + 0.8, 3.0)):
			return "near mud or a pond"
		if near_ruin(layout, x, z, radius + config.get("spacing", 1.4)):
			return "near another prop"
		# Fight space: Foxy needs room to dodge around every enemy's starting spot.
		if any(math.hypot(x - ex, z - ez) < radius + config.get("fight_clearance", 4.5)
				for ex, ez in layout.get("enemy_points", [])):
			return "in an enemy's fight space"
		return ""

	def ok(kind, x, z, scale):
		return not blocked(kind, x, z, scale)

	def look(kind):
		return kind + "_b" if kind in CITY_VARIANTS and rng.random() < 0.5 else kind

	for kind, x, z, *rest in config.get("fixed", []):
		scale = rest[0] if rest else 1.0
		if ok(kind, x, z, scale):
			layout["ruins"].append((kind, float(x), float(z), scale, look(kind)))
			continue
		# A landmark the room needs: take the nearest free spot within 5 m instead of dropping it.
		reason = blocked(kind, x, z, scale)
		spot = next(((x + r * math.cos(a), z + r * math.sin(a)) for r in np.arange(0.5, 5.01, 0.5)
			for a in np.linspace(0, 2 * math.pi, 16, endpoint=False)
			if ok(kind, x + r * math.cos(a), z + r * math.sin(a), scale)), None)
		if spot is None:
			print(f"city {kind} at ({x}, {z}) skipped: {reason}")
			continue
		print(f"city {kind} at ({x}, {z}) moved to ({spot[0]:.1f}, {spot[1]:.1f}): {reason}")
		layout["ruins"].append((kind, float(spot[0]), float(spot[1]), scale, look(kind)))
	kinds, weights = zip(*config.get("kinds", {}).items()) if config.get("kinds") else ((), ())
	picks = [str(k) for k in rng.choice(kinds, size=config.get("count", 0),
		p=np.array(weights) / sum(weights))] if kinds else []
	# Biggest first, each with its own attempts, so houses and walls still find a spot.
	for kind in sorted(picks, key=lambda k: -CITY_PROPS[k][0]):
		for _ in range(3000):
			scale = float(rng.uniform(0.9, 1.1))
			x = float(rng.uniform(bounds[0], bounds[2]))
			z = float(rng.uniform(bounds[1], bounds[3]))
			if ok(kind, x, z, scale):
				layout["ruins"].append((kind, x, z, scale, look(kind)))
				break
		else:
			print(f"city {kind}: no room left")


def place_scenery(room):
	layout, rng = room.layout, room.rng
	forest_cfg = layout["forest"]
	place_ruins(room)

	def forest_ok(x, z):
		# The whole root spread must stand on land, away from the island edge.
		inside = room.sample(room.inside_m, x, z)
		if inside < forest_cfg.get("edge_clearance", 2.2):
			return False
		clearance = forest_cfg["path_clearance"]
		if room.south_of_path(x, z):
			clearance = forest_cfg["south_path_clearance"]
		if room.sample(room.path_m, x, z) < clearance:
			return False
		if room.sample(room.clearing_m, x, z) < forest_cfg["clearing_clearance"]:
			return False
		if near_exit(layout, x, z, 6.5) or near_keep_clear(layout, x, z, forest_cfg.get("keep_clear_clearance", 3.5)):
			return False
		if near_ruin(layout, x, z, forest_cfg.get("ruin_clearance", 1.4)):
			return False
		# A few trees stand deep in mud (their base blends into it); none on the mud's edge.
		depth = mud_depth(layout, x, z)
		if depth < 1.2 and (depth > MUD_TREE_DEPTH_METERS
				or rng.random() > forest_cfg.get("mud_share", 0.15)):
			return False
		if room.in_pond(x, z):
			# A few melaleuca stand in the water: roots fully under water, never on the bank.
			return room.pond_m(x, z) >= 1.0 and rng.random() < forest_cfg.get("in_water_share", 0.4)
		return room.pond_m(x, z) <= -1.2

	def forest_spacing(x, z):
		# Dense at the island edge and far from the path, airy next to the path.
		inner = np.clip((room.sample(room.path_m, x, z) - 3.0) / 9.0, 0.0, 1.0)
		edge = np.clip(1.0 - room.sample(room.inside_m, x, z) / 6.0, 0.0, 1.0)
		density = max(inner, edge)
		return forest_cfg["spacing_open"] + (forest_cfg["spacing_dense"] - forest_cfg["spacing_open"]) * density

	trees = scatter(room, forest_cfg["count"], forest_ok, forest_spacing)
	names, weights = zip(*[(k, v[0]) for k, v in TREE_VARIANTS.items()])
	forest = []
	for x, z in trees:
		variant = str(rng.choice(names, p=np.array(weights) / sum(weights)))
		if room.south_of_path(x, z) and room.sample(room.path_m, x, z) < 8.0:
			variant = "04"  # short crown just below the path keeps Foxy visible
		low, high = TREE_VARIANTS[variant][1]
		contact = WATER_WET if room.in_pond(x, z) else (
			WATER_MUD if mud_depth(layout, x, z) <= MUD_TREE_DEPTH_METERS else WATER_DRY)
		forest.append((x, z, variant, float(rng.uniform(low, high)), contact))

	backdrop_cfg = layout["backdrop"]

	def backdrop_ok(x, z):
		outside = -room.sample(room.inside_m, x, z)
		if not backdrop_cfg["min_out"] <= outside <= backdrop_cfg["max_out"]:
			return False
		if z > backdrop_cfg.get("skip_south_z", 20.0) or near_exit(layout, x, z, 7.0):
			return False
		if hides_an_exit(layout, x, z) or near_keep_clear(layout, x, z, 0.0):
			return False
		return True

	backdrop = []
	for x, z in scatter(room, backdrop_cfg["count"], backdrop_ok, backdrop_cfg["spacing"]):
		variant = str(rng.choice(["01", "02", "03", "04", "05"]))
		outside = -room.sample(room.inside_m, x, z)
		backdrop.append((x, z, variant, float(rng.uniform(1.0, 1.45)), outside))

	plants = layout["plants"]
	occupied = [(x, z, 1.0) for x, z, *_ in forest]
	bounds = layout["scatter_bounds"]

	def plant_radius(kind, rect, scale):
		return max(rect[2], rect[3]) * PLANT_PIXEL_SIZE[kind] * scale / 2

	def plant_ok(where, x, z, radius):
		# The whole leaf or mat must lie on water: never on the bank or the island.
		if where == "lagoon":
			outside = -room.sample(room.inside_m, x, z)
			return (radius + 0.6 <= outside <= radius + 4.5
				and not near_exit(layout, x, z, 5.0 + radius))
		return room.in_pond(x, z) and room.pond_m(x, z) >= radius + 0.3

	water = []
	for kind, rects, where, count, gap, size in [
		("lily", LILY_RECTS, "lagoon", plants["lily_lagoon"], 1.0, (0.85, 1.35)),
		("lily", LILY_RECTS, "pond", plants["lily_pond"], 1.0, (0.7, 1.1)),
		("duckweed", DUCKWEED_RECTS, "lagoon", plants["duckweed_lagoon"], 2.8, (0.8, 1.2)),
		("duckweed", DUCKWEED_RECTS, "pond", plants["duckweed_pond"], 2.2, (0.45, 0.8)),
	]:
		placed = 0
		for _ in range(40000):
			if placed >= count:
				break
			rect = rects[int(rng.integers(len(rects)))]
			scale = float(rng.uniform(*size))
			radius = plant_radius(kind, rect, scale)
			x = float(rng.uniform(bounds[0], bounds[2]))
			z = float(rng.uniform(bounds[1], bounds[3]))
			if not plant_ok(where, x, z, radius):
				continue
			if any((x - ox) ** 2 + (z - oz) ** 2 < (gap * og) ** 2 for ox, oz, og in occupied):
				continue
			water.append((kind, x, z, rect, float(rng.uniform(0, 360)), scale))
			occupied.append((x, z, 0.6))
			placed += 1
	for x, z in plants["lotus"]:
		rect = LOTUS_RECTS[int(rng.integers(len(LOTUS_RECTS)))]
		radius = plant_radius("lotus", rect, 1.0)
		if plant_ok("pond", x, z, radius) or plant_ok("lagoon", x, z, radius):
			water.append(("lotus", x, z, rect, float(rng.uniform(0, 360)), 1.0))
		else:
			print(f"lotus at ({x}, {z}) skipped: not fully on water")

	def reeds_ok(x, z):
		if room.sample(room.path_m, x, z) < 3.0 or near_exit(layout, x, z, 6.0):
			return False
		if near_keep_clear(layout, x, z, 1.5) or near_mud(layout, x, z, 0.5) or near_ruin(layout, x, z, 0.6):
			return False
		# Either standing in shallow pond water, or on land at a bank or the island shore,
		# never straddling the waterline. All of them stay reachable: Foxy can cut them.
		inside = room.sample(room.inside_m, x, z)
		if inside < 1.2:
			return False
		if room.in_pond(x, z):
			return 0.4 <= room.pond_m(x, z) <= plants.get("reed_water_depth", 1.3)
		bank = -1.1 <= room.pond_m(x, z) <= -0.5
		shore = inside <= 2.2
		return bank or shore

	reeds = [(x, z, float(rng.uniform(0.85, 1.2)), room.in_pond(x, z)) for x, z in scatter(
		room, plants["reeds"], reeds_ok, plants.get("reed_spacing", 2.4), existing=occupied)]
	occupied += [(x, z, 0.8) for x, z, *_ in reeds]

	def stump_ok(x, z):
		return (forest_ok(x, z) and not room.in_pond(x, z) and mud_depth(layout, x, z) > 1.2
			and room.sample(room.path_m, x, z) > 4.0)

	stumps = [(x, z, float(rng.uniform(0.9, 1.15))) for x, z in scatter(
		room, plants["stumps"], stump_ok, 2.0, existing=occupied)]
	occupied += [(x, z, 0.8) for x, z, *_ in stumps]
	extra = np.random.default_rng(layout["seed"] + 17)
	accents = place_accents(room, extra, occupied)
	place_lotus(room, extra, water, plant_ok, plant_radius)
	return {"forest": forest, "backdrop": backdrop, "water": water, "reeds": reeds,
		"stumps": stumps, "accents": accents, "ruins": layout["ruins"],
		"wet_ruins": {index for index, (_, x, z, *_) in enumerate(layout["ruins"]) if room.in_pond(x, z)}}


def place_accents(room, rng, occupied):
	"""Glowing mushroom clusters on dry land beside pond banks, forest edges and the shore."""
	layout, config = room.layout, room.layout["accents"]
	placed = []
	bounds = layout["scatter_bounds"]
	for _ in range(40000):
		if len(placed) >= config["count"]:
			break
		x = float(rng.uniform(bounds[0], bounds[2]))
		z = float(rng.uniform(bounds[1], bounds[3]))
		inside, path = room.sample(room.inside_m, x, z), room.sample(room.path_m, x, z)
		if inside < 1.4 or not 2.4 <= path <= 11.0 or room.in_pond(x, z):
			continue
		if room.sample(room.clearing_m, x, z) < 1.6 or room.pond_m(x, z) > -0.7:
			continue
		if near_exit(layout, x, z, 4.5) or near_keep_clear(layout, x, z, 1.2) or near_mud(layout, x, z, 0.8):
			continue
		if near_ruin(layout, x, z, 0.8):
			continue
		if any(math.hypot(x - ox, z - oz) < 1.3 for ox, oz, _ in occupied):
			continue
		if any(math.hypot(x - ox, z - oz) < 6.0 for ox, oz, *_ in placed):
			continue
		placed.append((x, z, int(rng.integers(3)), float(rng.uniform(1.35, 1.85))))
	return placed


def place_lotus(room, rng, water, plant_ok, plant_radius):
	bounds = room.layout["scatter_bounds"]
	placed = []
	for _ in range(40000):
		if len(placed) >= room.layout["accents"].get("lotus", 0):
			break
		x = float(rng.uniform(bounds[0], bounds[2]))
		z = float(rng.uniform(bounds[1], bounds[3]))
		rect = LOTUS_RECTS[int(rng.integers(len(LOTUS_RECTS)))]
		if not plant_ok("pond", x, z, plant_radius("lotus", rect, 1.1)):
			continue
		if any(math.hypot(x - ox, z - oz) < 2.5 for ox, oz in placed):
			continue
		water.append(("lotus", x, z, rect, float(rng.uniform(0, 360)), 1.1))
		placed.append((x, z))


def brush_grain(size, rng):
	"""Multiplier map of short painted strokes around 1.0."""
	layer = Image.new("L", (size, size), 128)
	draw = ImageDraw.Draw(layer)
	for _ in range(9000):
		x, y = rng.integers(0, size, 2)
		angle = float(rng.normal(-1.45, 0.45))
		length = float(rng.uniform(5, 15)) * SUPERSAMPLE
		shade = int(128 + rng.choice([-1, 1]) * rng.uniform(9, 20))
		draw.line([(x, y), (x + math.cos(angle) * length, y + math.sin(angle) * length)],
			fill=shade, width=int(rng.integers(2, 4)) * SUPERSAMPLE)
	layer = layer.filter(ImageFilter.GaussianBlur(0.8 * SUPERSAMPLE))
	return 1.0 + (np.asarray(layer, dtype=np.float32) - 128.0) / 190.0


def paint_ground(room, scenery):
	rng = room.rng
	size = TEXTURE_PIXELS * SUPERSAMPLE
	sd = upsample(room.pond_sd_m, size) / REF_MPP * SUPERSAMPLE
	water = np.clip(sd * 0.5 + 0.5, 0.0, 1.0)[..., None]
	inside = upsample(room.inside_m, size)
	path = upsample(room.path_m, size) - room.layout["path_half_width"]
	clearing = upsample(room.clearing_m, size)

	# Ground: one tone drifting softly into its neighbours. No thresholds, so no patches.
	drift = smoothstep(0.25, 0.85, fbm(size, 3, 3, rng))[..., None] * 0.7
	image = color("moss") * (1 - drift) + color("moss_light") * drift
	damp = smoothstep(0.35, 0.9, fbm(size, 4, 3, rng))[..., None] * 0.65
	image = image * (1 - damp) + color("moss_dark") * damp

	# Soft shade under every tree so trunks sit in the ground.
	world_x, world_z = world_grid(size // 4)
	under = np.zeros(world_x.shape, dtype=np.float32)
	for x, z, _, scale, _ in scenery["forest"]:
		reach = 1.6 + 0.7 * scale
		np.maximum(under, np.clip(1.0 - np.sqrt((world_x - x) ** 2 + (world_z - z) ** 2) / reach,
			0, 1), out=under)
	for kind, x, z, scale, _ in scenery.get("ruins", []):
		reach = CITY_PROPS[kind][0] * scale + 1.0
		np.maximum(under, np.clip(1.0 - np.sqrt((world_x - x) ** 2 + (world_z - z) ** 2) / reach,
			0, 1) * 0.6, out=under)
	under = (np.clip(upsample(under, size), 0, 1) * 0.55)[..., None]
	image = image * (1 - under) + color("moss_dark") * under

	# The land darkens and turns wet towards the island edge.
	edge_noise = (fbm(size, 12, 2, rng) - 0.5) * 1.2
	shore_mud = smoothstep(4.5, 0.2, inside + edge_noise)[..., None]
	image = image * (1 - shore_mud * 0.8) + color("mud") * shore_mud * 0.8
	shore_wet = smoothstep(1.2, 0.0, inside + edge_noise * 0.3)[..., None]
	image = image * (1 - shore_wet * 0.75) + color("mud_dark") * shore_wet * 0.75

	# Damp ground around mud: the mud edge fades into wet earth instead of sitting on top.
	mud = room.layout.get("mud", [])
	if mud:
		mx, mz = world_grid(size // 4)
		gap = np.full(mx.shape, np.inf, dtype=np.float32)
		for x, z, radius in mud:
			np.minimum(gap, np.hypot(mx - x, mz - z) - radius, out=gap)
		gap = upsample(gap, size) + (fbm(size, 14, 2, rng) - 0.5) * 1.4
		damp = smoothstep(2.6, -0.4, gap)[..., None] * 0.7
		image = image * (1 - damp) + color("mud") * damp
		soak = smoothstep(0.9, -0.6, gap)[..., None] * 0.6
		image = image * (1 - soak) + color("mud_dark") * soak

	# Trails and clearings: a worn, slightly paler ground that fades into the moss.
	trod = np.minimum(path, clearing) + (fbm(size, 14, 3, rng) - 0.5) * 1.1
	packed = smoothstep(0.35, -0.45, trod)[..., None]
	worn = smoothstep(0.9, 0.2, np.abs(trod - 0.35))[..., None] * 0.35
	image = image * (1 - worn) + color("packed_edge") * worn
	tone = fbm(size, 9, 2, rng)[..., None]
	packed_color = color("packed") * (1 - tone * 0.6) + color("packed_light") * tone * 0.6
	# Moss creeps back into the trail in patches, so it reads as worn ground, not paving.
	creep = smoothstep(0.45, 0.8, fbm(size, 10, 2, rng))[..., None] * 0.3
	packed_color = packed_color * (1 - creep) + color("moss_light") * creep
	image = image * (1 - packed) + packed_color * packed

	# Brush grain: short strokes that lighten or darken whatever lies underneath.
	image = image * brush_grain(size, rng)[..., None]

	# Pond banks: wet mud ring, then the water itself.
	bank_px = POND_BANK_METERS / REF_MPP * SUPERSAMPLE
	bank = (smoothstep(-bank_px * 2.2, -bank_px * 0.4, sd))[..., None] * (1 - water)
	image = image * (1 - bank * 0.55) + color("mud") * bank * 0.55
	bank_dark = smoothstep(-bank_px, -1.0, sd)[..., None] * (1 - water)
	image = image * (1 - bank_dark * 0.8) + color("mud_dark") * bank_dark * 0.8
	depth = smoothstep(4.0 * SUPERSAMPLE, 28.0 * SUPERSAMPLE, sd)[..., None]
	water_color = color("water") * (1 - depth) + color("water_deep") * depth
	algae = (smoothstep(0.58, 0.63, fbm(size, 9, 2, rng))
		* smoothstep(40.0 * SUPERSAMPLE, 6.0 * SUPERSAMPLE, sd))[..., None] * 0.8
	water_color = water_color * (1 - algae) + color("algae") * algae
	shallows = smoothstep(17.0 * SUPERSAMPLE, 9.0 * SUPERSAMPLE, sd)[..., None]
	water_color = water_color * (1 - shallows) + color("water_shallow") * shallows
	rim = (smoothstep(4.0 * SUPERSAMPLE, 5.5 * SUPERSAMPLE, sd)
		* smoothstep(10.0 * SUPERSAMPLE, 8.5 * SUPERSAMPLE, sd)
		* smoothstep(0.38, 0.55, fbm(size, 24, 2, rng)))[..., None] * 0.55
	water_color = water_color * (1 - rim) + color("water_rim") * rim
	streak = value_noise(size, size, 22, 80, rng) * 0.55 + fbm(size, 4, 2, rng) * 0.45
	sheen = (smoothstep(0.8, 0.84, streak) * smoothstep(8.0 * SUPERSAMPLE, 22.0 * SUPERSAMPLE, sd))
	sheen = sheen[..., None] * 0.6
	water_color = water_color * (1 - sheen) + color("water_sheen") * sheen
	image = image * (1 - water) + water_color * water

	half = INK_WIDTH_PIXELS * SUPERSAMPLE * (0.55 + 0.9 * fbm(size, 30, 2, rng)) / 2
	ink = np.clip(half - np.abs(sd - 1.0) + 0.5, 0.0, 1.0)[..., None]
	image = image * (1 - ink) + color("ink") * ink

	glow_color = np.array(ACCENT_COLOURS[room.layout["accents"]["colour"]][1], np.float32) / 255.0
	world_x, world_z = world_grid(size // 4)
	light = np.zeros(world_x.shape, dtype=np.float32)
	for x, z, _, scale in scenery["accents"]:
		reach = ACCENT_GLOW_METERS * scale
		np.maximum(light, np.clip(1.0 - np.hypot(world_x - x, world_z - z) / reach, 0, 1), out=light)
	light = (np.clip(upsample(light, size), 0, 1) ** 1.8)[..., None] * 0.34
	image = image * (1 - light) + glow_color * light

	base = Image.fromarray((np.clip(image, 0, 1) * 255).astype(np.uint8), mode="RGB")
	land = (sd < -6 * SUPERSAMPLE) & (inside > 0.8)
	return draw_details(base, land, path, rng, room)


def draw_paving(room, land, rng, layer):
	"""Flat traces of the forgotten city painted into the ground: worn flagstone floors under
	stone ruins and broken paving along the trails. Stones thin out and go missing towards the
	edges, with moss in the joints, so it reads as old street, not a fresh floor."""
	config = room.layout.get("city")
	if not config:
		return
	size = land.shape[0]
	draw = ImageDraw.Draw(layer)
	ink = rgba("ink", 200)
	stone = [rgba("paving", 235), rgba("paving_dark", 235), rgba("pebble", 225)]
	cell_x = 0.5 / METRES_PER_PIXEL_X * SUPERSAMPLE
	cell_z = 0.4 / METRES_PER_PIXEL_Z * SUPERSAMPLE

	def to_px(x, z):
		return ((x - SPRITE_CENTER_X) / METRES_PER_PIXEL_X + TEXTURE_PIXELS / 2) * SUPERSAMPLE, (
			(z - SPRITE_CENTER_Z) / METRES_PER_PIXEL_Z + TEXTURE_PIXELS / 2) * SUPERSAMPLE

	def flagstone(cx, cy, fill_chance):
		ix, iy = int(cx), int(cy)
		if not (0 <= ix < size and 0 <= iy < size) or not land[iy, ix] or rng.random() > fill_chance:
			return
		w, h = cell_x * rng.uniform(0.38, 0.47), cell_z * rng.uniform(0.36, 0.46)
		points = [(cx - w + rng.normal(0, w * 0.08), cy - h + rng.normal(0, h * 0.1)),
			(cx + w + rng.normal(0, w * 0.08), cy - h + rng.normal(0, h * 0.1)),
			(cx + w + rng.normal(0, w * 0.08), cy + h + rng.normal(0, h * 0.1)),
			(cx - w + rng.normal(0, w * 0.08), cy + h + rng.normal(0, h * 0.1))]
		draw.polygon(points, fill=stone[int(rng.integers(len(stone)))], outline=ink, width=SUPERSAMPLE)
		if rng.random() < 0.18:
			draw.line([points[0], points[2]], fill=ink, width=SUPERSAMPLE)

	floors = [(x, z, CITY_PROPS[kind][0] * scale) for kind, x, z, scale, _ in room.layout["ruins"]
		if CITY_PROPS[kind][2]]
	floors += [tuple(p) for p in config.get("plazas", [])]
	for x, z, radius in floors:
		reach = radius + config.get("floor_margin", 1.4)
		px, py = to_px(x, z)
		rows = int(reach / 0.4) + 1
		cols = int(reach / 0.5) + 1
		for row in range(-rows, rows + 1):
			shift = 0.5 * (row % 2)
			for col in range(-cols, cols + 1):
				dx, dz = (col + shift) * 0.5, row * 0.4
				t = math.hypot(dx, dz) / reach
				if t > 1.0:
					continue
				flagstone(px + (col + shift) * cell_x, py + row * cell_z, 0.85 - 0.75 * t ** 2)
	share = config.get("street", 0.35)
	if share > 0:
		points = room.path_points[::3]
		half = room.layout["path_half_width"]
		for x, z in points:
			if rng.random() > share or room.in_pond(x, z):
				continue
			for _ in range(int(rng.integers(4, 11))):
				ox, oz = rng.uniform(-half, half, 2)
				col, row = round((x + ox) / 0.5), round((z + oz) / 0.4)
				gx, gz = col * 0.5 + 0.25 * (row % 2), row * 0.4
				if math.hypot(gx - x, gz - z) <= half:
					px, py = to_px(gx, gz)
					flagstone(px, py, 0.8)


def draw_details(base, land, path, rng, room):
	size = base.size[0]
	scale = SUPERSAMPLE
	layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
	draw_paving(room, land, rng, layer)
	draw = ImageDraw.Draw(layer)
	ink = rgba("ink")

	def free_spot(margin=40):
		for _ in range(60):
			x, y = rng.integers(margin, size - margin, 2)
			if land[y, x]:
				return int(x), int(y)
		return None

	# Grass tufts in clusters, kept off the middle of the trail.
	for _ in range(34):
		spot = free_spot()
		if spot is None or path[spot[1], spot[0]] < 0.4:
			continue
		for _ in range(int(rng.integers(2, 6))):
			x = spot[0] + rng.normal(0, 14 * scale)
			y = spot[1] + rng.normal(0, 9 * scale)
			fill = rgba("tuft_light") if rng.random() < 0.35 else rgba("tuft_dark")
			for blade in range(int(rng.integers(3, 5))):
				bx = x + (blade - 1.5) * 3.2 * scale
				lean = float(rng.uniform(-5, 5)) * scale
				height = float(rng.uniform(8, 15)) * scale
				draw.polygon([(bx - 1.8 * scale, y), (bx + 1.8 * scale, y),
					(bx + lean, y - height)], fill=fill, outline=ink)
	# Pebbles along the trail edges.
	for _ in range(30):
		spot = free_spot()
		if spot is None or not 0.0 < path[spot[1], spot[0]] < 1.2:
			continue
		for _ in range(int(rng.integers(2, 4))):
			ox, oy = rng.normal(0, 7 * scale, 2)
			r = float(rng.uniform(2.2, 4.2)) * scale
			box = [spot[0] + ox - r, spot[1] + oy - r * 0.7, spot[0] + ox + r, spot[1] + oy + r * 0.7]
			draw.ellipse(box, fill=rgba("pebble"), outline=ink, width=scale)
	# Fallen leaves and twigs, sparse.
	for _ in range(45):
		spot = free_spot()
		if spot is None:
			continue
		x, y = spot
		angle = float(rng.uniform(0, math.pi))
		if rng.random() < 0.7:
			length = float(rng.uniform(5, 9)) * scale
			dx, dy = math.cos(angle) * length, math.sin(angle) * length * 0.55
			draw.polygon([(x - dx, y - dy), (x + dy * 0.6, y - dx * 0.35), (x + dx, y + dy),
				(x - dy * 0.6, y + dx * 0.35)], fill=rgba("leaf"), outline=ink)
		else:
			length = float(rng.uniform(14, 26)) * scale
			dx, dy = math.cos(angle) * length, math.sin(angle) * length * 0.6
			draw.line([(x - dx, y - dy), (x + dx, y + dy)], fill=ink, width=int(3 * scale))
			draw.line([(x - dx, y - dy), (x + dx, y + dy)], fill=rgba("twig"), width=int(1.4 * scale))
	result = Image.alpha_composite(base.convert("RGBA"), layer).convert("RGB")
	grain = rng.normal(0, 2.0, (size, size, 1)).astype(np.float32)
	array = np.clip(np.asarray(result, dtype=np.float32) + grain, 0, 255).astype(np.uint8)
	return Image.fromarray(array, "RGB").resize((TEXTURE_PIXELS, TEXTURE_PIXELS), Image.LANCZOS)


def bake_shore(room):
	x0 = -TEXTURE_PIXELS / 2 * METRES_PER_PIXEL_X + SPRITE_CENTER_X - SHORE_MARGIN_METERS
	z0 = -TEXTURE_PIXELS / 2 * METRES_PER_PIXEL_Z + SPRITE_CENTER_Z - SHORE_MARGIN_METERS
	width = TEXTURE_PIXELS * METRES_PER_PIXEL_X + SHORE_MARGIN_METERS * 2
	depth = TEXTURE_PIXELS * METRES_PER_PIXEL_Z + SHORE_MARGIN_METERS * 2
	u = (np.arange(SHORE_PIXELS, dtype=np.float32) + 0.5) / SHORE_PIXELS
	grid_x, grid_z = np.meshgrid(x0 + u * width, z0 + u * depth)
	field = distance_to_points(grid_x, grid_z, room.edge_points)
	px = (((grid_x - SPRITE_CENTER_X) / METRES_PER_PIXEL_X) + TEXTURE_PIXELS / 2).astype(int)
	py = (((grid_z - SPRITE_CENTER_Z) / METRES_PER_PIXEL_Z) + TEXTURE_PIXELS / 2).astype(int)
	valid = (px >= 0) & (px < TEXTURE_PIXELS) & (py >= 0) & (py < TEXTURE_PIXELS)
	inside = np.zeros_like(valid)
	inside[valid] = room.island[py[valid], px[valid]]
	field = np.clip(np.where(inside, 0.0, field) / SHORE_MARGIN_METERS, 0.0, 1.0)
	return Image.fromarray((field * 255).astype(np.uint8), "L"), (x0, z0, width, depth)


def water_runs(room):
	runs = []
	half_x = int(math.ceil(TEXTURE_PIXELS * METRES_PER_PIXEL_X / 2 / WATER_CELL_METERS))
	z_min = int(math.floor((SPRITE_CENTER_Z - TEXTURE_PIXELS / 2 * METRES_PER_PIXEL_Z) / WATER_CELL_METERS))
	z_max = int(math.ceil((SPRITE_CENTER_Z + TEXTURE_PIXELS / 2 * METRES_PER_PIXEL_Z) / WATER_CELL_METERS))
	for cell_z in range(z_min, z_max + 1):
		first = None
		for cell_x in range(-half_x, half_x + 2):
			x, z = (cell_x + 0.5) * WATER_CELL_METERS, (cell_z + 0.5) * WATER_CELL_METERS
			wet = (abs(x - SPRITE_CENTER_X) < TEXTURE_PIXELS / 2 * METRES_PER_PIXEL_X and room.in_pond(x, z)
				and room.sample(room.inside_m, x, z) > 0.0)
			if wet and first is None:
				first = cell_x
			elif not wet and first is not None:
				runs += [cell_z, first, cell_x - 1]
				first = None
	return runs


# --- Scene writing ---------------------------------------------------------------------------
def transform(x, y, z, scale=1.0, yaw_degrees=0.0):
	c, s = math.cos(math.radians(yaw_degrees)) * scale, math.sin(math.radians(yaw_degrees)) * scale
	values = [c, 0, s, 0, scale, 0, -s, 0, c, x, y, z]
	return "Transform3D(%s)" % ", ".join(f"{v:.5g}" for v in values)


def scene_nodes(layout, scenery):
	lines = []

	def node(name, parent, resource, *props):
		lines.append(f'[node name="{name}" parent="{parent}" instance=ExtResource("{resource}")]')
		lines.extend(props)
		lines.append("")

	for group, note in [
		("Forest", "Generated by build_swamp_room.py: blocking melaleuca forest."),
		("Backdrop", "Generated: scenery trees standing in the swamp water, outside the island."),
		("WaterPlants", "Generated: flat lily pads, duckweed and lotus on ponds and swamp water."),
		("SwampProps", "Generated: reeds (walk-through, cut for Misty Swamp Weed) and rotten stumps (blocking)."),
		("Fireflies", "Firefly swarms from the layout JSON; they scatter when Foxy comes close."),
		("Accents", "Generated: glowing mushroom clusters (no collision)."),
		("Ruins", "Generated: breakable forgotten-city props (stone and wood, scattered over dry land)."),
	]:
		lines += [f'[node name="{group}" type="Node3D" parent="."]', f'editor_description = "{note}"', ""]
	for index, (x, z, variant, scale, contact) in enumerate(scenery["forest"], 1):
		node(f"Tree{index:02d}", "Forest", f"tree_{variant}",
			f"transform = {transform(x, SURFACE_Y, z, scale)}", f"water_contact = {contact}")
	for index, (x, z, variant, scale, outside) in enumerate(scenery["backdrop"], 1):
		far = min(max(outside - 1.0, 0.0) / BACKDROP_MIST_METERS, 1.0)
		tint = tuple(1.0 - (1.0 - channel) * far for channel in BACKDROP_MIST)
		node(f"Backdrop{index:02d}", "Backdrop", f"backdrop_{variant}",
			f"transform = {transform(x, SURFACE_Y, z, scale)}",
			"modulate = Color(%.3f, %.3f, %.3f, 1)" % tint)
	for index, (kind, x, z, rect, yaw, scale) in enumerate(scenery["water"], 1):
		node(f"{kind.capitalize()}{index:02d}", "WaterPlants", kind,
			f"transform = {transform(x, DECAL_Y + index * 0.0005, z, scale, yaw)}",
			"region_rect = Rect2(%d, %d, %d, %d)" % rect)
	for index, (x, z, scale, wet) in enumerate(scenery["reeds"], 1):
		node(f"Reeds{index:02d}", "SwampProps", "reeds", f"transform = {transform(x, SURFACE_Y, z, scale)}",
			f"water_contact = {WATER_WET if wet else WATER_DRY}")
	for index, (x, z, scale) in enumerate(scenery["stumps"], 1):
		node(f"Stump{index:02d}", "SwampProps", "stump", f"transform = {transform(x, SURFACE_Y, z, scale)}",
			f"water_contact = {WATER_DRY}")
	for index, (kind, x, z, scale, scene) in enumerate(scenery["ruins"], 1):
		node(f"{kind.title().replace('_', '')}{index:02d}", "Ruins", f"city_{scene}",
			f"transform = {transform(x, SURFACE_Y, z, scale)}",
			f"water_contact = {WATER_WET if index - 1 in scenery['wet_ruins'] else WATER_DRY}")
	row = ACCENT_COLOURS[layout["accents"]["colour"]][0]
	for index, (x, z, shape, scale) in enumerate(scenery["accents"], 1):
		node(f"Glow{index:02d}", "Accents", "glow_mushrooms",
			f"transform = {transform(x, SURFACE_Y, z, scale)}",
			"region_rect = Rect2(%d, %d, %d, %d)" % (shape * ACCENT_CELL, row * ACCENT_CELL,
				ACCENT_CELL, ACCENT_CELL))
	if scenery.get("deep_posts"):
		lines += ['[node name="DeepWater" parent="." instance=ExtResource("deep_water")]',
			'editor_description = "Generated: invisible posts along deep-water banks cut out of the island."', ""]
		for index, (x, z) in enumerate(scenery["deep_posts"], 1):
			lines += [f'[node name="Post{index:03d}" type="CollisionShape3D" parent="DeepWater"]',
				f"transform = {transform(x, 1.5, z)}", 'shape = ExtResource("deep_water_post")', ""]
	theme = THEMES[layout.get("theme", "dao_dam")]
	for index, (x, z, *kind) in enumerate(layout["fireflies"], 1):
		glow = theme.get("spore_glow", theme["glow"]) if kind else theme["glow"]
		props = [f"transform = {transform(x, SURFACE_Y, z)}", f"random_seed = {index * 7919}"]
		if glow != [1.5, 1.85, 0.7]:
			props.append("glow_color = Color(%s, 1)" % ", ".join(str(v) for v in glow))
		if "firefly_count" in layout:
			props.append(f"firefly_count = {layout['firefly_count']}")
		node(f"Fireflies{index:02d}", "Fireflies", "fireflies", *props)
	return lines


def gd_value(key, value):
	if isinstance(value, list):
		if len(value) == 2:
			return "Vector2(%s, %s)" % tuple(value)
		parts = list(value) + ([1.0] if len(value) == 3 else [])
		return "Color(%s)" % ", ".join(str(v) for v in parts)
	return str(value)


def look_nodes(layout, theme, shore_rect, has_fog):
	look = dict(theme["look"])
	look.update(layout.get("look", {}))
	lines = ['[node name="MistyRoomLook" type="Node" parent="."]',
		'editor_description = "Generated look of this environment type: environment, sun, swamp water, grade, leaves."',
		'script = ExtResource("look_script")', 'shore_texture = ExtResource("swamp_shore")',
		"shore_rect = Vector4(%.5f, %.5f, %.5f, %.5f)" % shore_rect,
		f"shore_reach_meters = {SHORE_MARGIN_METERS}", f"surface_height_meters = {SURFACE_Y}"]
	lines += [f"{key} = {gd_value(key, value)}" for key, value in look.items()]
	lines.append("")
	if not has_fog and layout.get("fog", theme["fog"]) > 0:
		lines += ['[node name="SwampFog" parent="." instance=ExtResource("ambient_fog")]',
			"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 8)",
			f"fog_density = {layout.get('fog', theme['fog'])}"]
		lines += [
			f"{key} = {gd_value(key, value)}"
			for key, value in theme.get("fog_appearance", {}).items()
		]
		lines.append("")
	return lines


def boardwalk_nodes(layout):
	"""Lower the boardwalks of open exits so they lie under the ground picture."""
	probe = layout["probe_data"]
	target = probe["mapping"]["surface_y"] - BOARDWALK_BELOW_SURFACE
	lines = []
	for entry in probe["exits"]:
		if "boardwalk_world_y" not in entry or not entry["visible"]:
			continue
		local_y = entry["boardwalk_local_y"] + (target - entry["boardwalk_world_y"]) / entry["scale"]
		x, z = entry["boardwalk_local_xz"]
		s = entry["boardwalk_local_scale"]
		lines += [f'[node name="Boardwalk" parent="Exits/{entry["name"]}" index="3"]',
			f"transform = Transform3D({s}, 0, 0, 0, {s}, 0, 0, 0, {s}, {x}, {local_y:.6f}, {z})", ""]
	return lines


def write_material(layout):
	template = GROUND_TEMPLATE.read_text(encoding="utf-8")
	template = re.sub(r'(\[ext_resource type="Texture2D" )path="[^"]*"( id="surface"\])',
		lambda m: f'{m.group(1)}path="res://{layout["out_ground"]}"{m.group(2)}', template)
	if layout.get("out_footprint"):
		template = re.sub(r'(\[ext_resource type="Texture2D" )(?:uid="[^"]*" )?path="[^"]*"( id="footprint"\])',
			lambda m: f'{m.group(1)}path="res://{layout["out_footprint"]}"{m.group(2)}', template)
	theme = THEMES.get(layout.get("theme"), {})
	ground = dict(theme.get("ground", {}))
	if "dry_ground_tint" in theme:
		ground.setdefault("dry_ground_tint", theme["dry_ground_tint"])
	for key, value in ground.items():
		line = f"shader_parameter/{key} = {gd_value(key, value)}"
		template, found = re.subn(rf"(?m)^shader_parameter/{key} = .*$", line, template)
		if not found:
			template = template.rstrip() + f"\n{line}\n"
	for slot, plot in zip(("a", "b"), layout.get("furrow_plots", [])):
		center_x, center_z, half_width, half_depth = plot
		rect = f"Vector4({center_x}, {center_z}, {half_width}, {half_depth})"
		template = template.rstrip() + f"\nshader_parameter/furrow_plot_{slot} = {rect}\n"
	Path(layout["material"]).write_text(template, encoding="utf-8", newline="\n")


def write_scene(layout, scenery, runs, shore_rect, theme):
	path = Path(layout["scene"])
	text = path.read_text(encoding="utf-8")
	sections = re.split(r"\n(?=\[)", text)
	kept = []
	for section in sections:
		header = section.split("\n", 1)[0]
		name = re.search(r'name="([^"]+)"', header)
		parent = re.search(r'parent="([^"]+)"', header)
		if header.startswith("[node") and name and parent:
			if parent.group(1) == "." and name.group(1) in GENERATED_GROUPS:
				continue
			if "probe_data" in layout and name.group(1) == "Boardwalk" and parent.group(
					1).startswith("Exits/"):
				continue
			if parent.group(1).split("/")[0] in GENERATED_GROUPS:
				continue
		kept.append(section.rstrip("\n"))
	runs_text = "water_cell_runs = PackedInt32Array(%s)" % ", ".join(map(str, runs))
	for index, section in enumerate(kept):
		if section.startswith('[node name="ShallowWater"'):
			section = re.sub(r"\nwater_cells = PackedVector2Array\([^)]*\)", "", section)
			section = re.sub(r"\nwater_cell_runs = PackedInt32Array\([^)]*\)", "", section)
			kept[index] = section + "\n" + runs_text
		kept[index] = re.sub(r"shader_parameter/shore_rect = Vector4\([^)]*\)",
			"shader_parameter/shore_rect = Vector4(%.5f, %.5f, %.5f, %.5f)" % shore_rect, kept[index])
		kept[index] = re.sub(r"shader_parameter/shore_reach_meters = [\d.]+",
			"shader_parameter/shore_reach_meters = %.1f" % SHORE_MARGIN_METERS, kept[index])
	lines = scene_nodes(layout, scenery)
	if "probe_data" in layout:
		has_fog = any(s.startswith('[node name="AmbientFog"') for s in kept)
		lines += look_nodes(layout, theme, shore_rect, has_fog) + boardwalk_nodes(layout)
	generated = "\n".join(lines).rstrip("\n")
	editable = next((i for i, s in enumerate(kept) if s.startswith("[editable")), len(kept))
	kept.insert(editable, generated)
	body = "\n\n".join(kept)
	ext_ids = set(re.findall(r'\[ext_resource [^\]]*id="([^"]+)"\]', body))
	missing = [key for key in RESOURCES if key not in ext_ids]
	additions = [f'[ext_resource type="{RESOURCE_TYPES.get(key, "PackedScene")}" path="{RESOURCES[key]}" id="{key}"]'
		for key in missing if RESOURCES[key]]
	if layout.get("material"):
		body = re.sub(r'\[ext_resource type="Material"[^\]]*id="ground_variant"\]',
			f'[ext_resource type="Material" path="res://{layout["material"]}" id="ground_variant"]', body)
	if additions:
		last = [m.end() for m in re.finditer(r'\[ext_resource [^\]]*\]', body)][-1]
		body = body[:last] + "\n" + "\n".join(additions) + body[last:]
	# Drop ext_resources nothing references any more (old tree scenes, old ground material).
	for match in list(re.finditer(r'\[ext_resource [^\]]*id="([^"]+)"\]\n', body)):
		if f'ExtResource("{match.group(1)}")' not in body:
			body = body.replace(match.group(0), "")
	path.write_text(re.sub(r"\n{3,}", "\n\n", body) + "\n", encoding="utf-8", newline="\n")


def main(layout_path, preview):
	layout = json.loads(Path(layout_path).read_text(encoding="utf-8"))
	theme = prepare(layout)
	RESOURCES["swamp_shore"] = "res://" + layout["out_shore"]
	rng = np.random.default_rng(layout["seed"])
	room = Room(layout, rng)
	scenery = place_scenery(room)
	scenery["deep_posts"] = deep_water_posts(room)
	if layout.get("out_footprint"):
		mask = (room.island * 255).astype(np.uint8)
		foot = Image.merge("RGBA", [Image.new("L", (TEXTURE_PIXELS, TEXTURE_PIXELS), 255)] * 3 + [Image.fromarray(mask)])
		foot.save(layout["out_footprint"], optimize=True)
		print(f"footprint {layout['out_footprint']} {Path(layout['out_footprint']).stat().st_size // 1024} KB, "
			f"deep-water posts {len(scenery['deep_posts'])}")
	ground = paint_ground(room, scenery)
	out_ground = Path(layout["out_ground"])
	out_ground.parent.mkdir(parents=True, exist_ok=True)
	ground.save(out_ground, optimize=True)
	shore, shore_rect = bake_shore(room)
	shore.save(layout["out_shore"], optimize=True)
	runs = water_runs(room)
	if layout.get("material"):
		write_material(layout)
	write_scene(layout, scenery, runs, shore_rect, theme)
	land = room.island.sum()
	ponds = ((room.pond_field > 0) & room.island).sum()
	print(f"ground {out_ground} {out_ground.stat().st_size // 1024} KB; ponds {ponds / land:.1%} of land")
	print("trees %d, backdrop %d, water plants %d, reeds %d, stumps %d, fireflies %d" % (
		len(scenery["forest"]), len(scenery["backdrop"]), len(scenery["water"]),
		len(scenery["reeds"]), len(scenery["stumps"]), len(layout["fireflies"])))
	print("shore_rect Vector4(%.5f, %.5f, %.5f, %.5f)" % shore_rect)
	print(f"glow mushrooms {len(scenery['accents'])}")
	if scenery["ruins"]:
		print("city props %d: %s" % (len(scenery["ruins"]), ", ".join(k for k, *_ in scenery["ruins"])))
	if preview:
		overlay = ground.convert("RGB")
		draw = ImageDraw.Draw(overlay)
		for x, z, *_ in scenery["forest"]:
			px, py = to_pixel(x, z)
			draw.ellipse([px - 6, py - 6, px + 6, py + 6], outline=(240, 220, 120), width=2)
		for _, x, z, *_ in scenery["water"]:
			px, py = to_pixel(x, z)
			draw.ellipse([px - 3, py - 3, px + 3, py + 3], fill=(120, 200, 120))
		# Previews stay out of the runtime asset folders.
		preview_path = PREVIEW_DIR / (out_ground.stem + "_preview.png")
		preview_path.parent.mkdir(parents=True, exist_ok=True)
		overlay.save(preview_path)
		print(f"preview {preview_path}")


if __name__ == "__main__":
	main(sys.argv[1], "--preview" in sys.argv)
