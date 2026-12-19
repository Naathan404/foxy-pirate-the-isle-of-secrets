"""Optimize the generated art of Misty gimmicks (A and B lists of
docs/art/misty_district_prop_requests.md) and copy it into the game.

Each group is a set of state images that must swap without a jump: all are cropped to the
union of their content boxes (feet stay on the same row) and scaled by the same factor, so the
real height (or length, for flat art) matches the request at about the city pixel size
(0.0107 m/px), never above MAX_PIXELS. Prints the size and the Sprite3D pixel_size to use.

Run from the repo root:
    uv run --with numpy --with pillow python .claude/skills/misty-swamp-room-art/scripts/import_gimmick_art.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

SOURCE_DIR = Path("output/imagegen/misty_2026-12-19")
ART_DIR = Path("assets/sprites/biomes/misty_swamp/props/district")
PIXEL_SIZE_METERS = 0.010701
MAX_PIXELS = 512
MARGIN_PIXELS = 4
ALPHA_THRESHOLD = 8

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

# group: (files, metres, measured along "h" height or "w" width). Only art a built gimmick uses.
GROUPS = {
	"coffin": (["A/misty_shove_coffin", "A/misty_shove_coffin_cracked"], 2.0, "w"),
	"firework_crate": (["A/misty_firework_crate"], 1.1, "h"),
	"blood_rock": (["A/misty_blood_rock"], 1.0, "h"),
	"blood_vent": (["A/misty_blood_vent", "A/misty_blood_vent_plugged"], 1.6, "w"),
	"spear_cluster": (["A/misty_spear_cluster", "A/misty_spear_cluster_empty"], 2.2, "h"),
	"spear_flying": (["A/misty_spear_flying"], 1.6, "w"),
	"root_wall": (["A/misty_root_wall_segment"], 2.4, "w"),
	"anchor_bell": (["B/misty_anchor_bell", "B/misty_anchor_bell_ringing"], 3.5, "h"),
	"scarecrow": ([
		"B/misty_scarecrow", "B/misty_scarecrow_spin_01", "B/misty_scarecrow_spin_02",
		"B/misty_scarecrow_spin_03", "B/misty_scarecrow_broken"], 2.7, "h"),
	"dye_vat_amber": (["B/misty_dye_vat_amber"], 1.3, "h"),
	"dye_vat_green": (["B/misty_dye_vat_green"], 1.3, "h"),
	"dye_vat_red": (["B/misty_dye_vat_red"], 1.3, "h"),
	"dye_vat_teal": (["B/misty_dye_vat_teal"], 1.3, "h"),
	"spore_sac": (["B/misty_spore_sac", "B/misty_spore_sac_burst"], 2.4, "h"),
	"bounce_mushroom": (["B/misty_bounce_mushroom", "B/misty_bounce_mushroom_compressed"], 1.3, "h"),
	"regrow_hedge": ([
		"B/misty_regrow_hedge", "B/misty_regrow_hedge_cut", "B/misty_regrow_hedge_growing"],
		2.4, "h"),
	"dead_tree": (["B/misty_dead_giant_tree", "B/misty_dead_giant_tree_cracked"], 7.0, "h"),
	"fallen_tree": (["B/misty_fallen_tree_bridge"], 7.0, "w"),
	"bird_statue": (["B/misty_bird_statue", "B/misty_bird_statue_lit"], 2.2, "h"),
	"sluice": (["B/misty_sluice_gate", "B/misty_sluice_gate_open"], 2.8, "h"),
	"winch": (["B/misty_winch"], 1.6, "h"),
	"raft": (["B/misty_raft", "B/misty_raft_sunken"], 3.0, "h"),
	"sunbeam": (["D/misty_sunbeam"], 5.0, "h"),
	"paper_lantern": (["B/misty_paper_lantern", "B/misty_paper_lantern_lit"], 2.4, "h"),
	"lantern_flying": (["B/misty_lantern_flying"], 0.6, "h"),
	"dugout": (["B/misty_dugout"], 3.0, "w"),
	"mirror": ([
		"B/misty_mirror_pedestal", "B/misty_mirror_pedestal_045", "B/misty_mirror_pedestal_090",
		"B/misty_mirror_pedestal_135", "B/misty_mirror_pedestal_180", "B/misty_mirror_pedestal_225",
		"B/misty_mirror_pedestal_270", "B/misty_mirror_pedestal_315"], 1.8, "h"),
	"cloaked_statue": (["B/misty_cloaked_statue", "B/misty_cloaked_statue_lit"], 3.2, "h"),
	"mirror_beam": (["D/misty_mirror_beam"], 4.0, "w"),
	"ghost_child": (["B/misty_ghost_villagers_child"], 1.2, "h"),
	"ghost_laundry": (["B/misty_ghost_villagers_laundry"], 1.7, "h"),
	"ghost_water": (["B/misty_ghost_villagers_water"], 1.6, "h"),
	"ghost_haulers": (["B/misty_ghost_haulers"], 8.0, "w"),
}


def scale_premultiplied(image, size):
	"""Resize without dark or light halos: work on premultiplied colour."""
	data = np.asarray(image).astype(np.float32) / 255.0
	premultiplied = np.dstack([data[..., :3] * data[..., 3:4], data[..., 3]])
	channels = [
		Image.fromarray((premultiplied[..., i] * 255).astype(np.uint8)).resize(size, Image.LANCZOS)
		for i in range(4)]
	out = np.dstack([np.asarray(c).astype(np.float32) / 255.0 for c in channels])
	alpha = out[..., 3:4]
	colour = np.where(alpha > 0.004, out[..., :3] / np.maximum(alpha, 0.004), 0.0)
	return Image.fromarray((np.dstack([colour, alpha]) * 255).clip(0, 255).astype(np.uint8), "RGBA")


def main():
	ART_DIR.mkdir(parents=True, exist_ok=True)
	total_before = total_after = 0
	for group, (files, metres, axis) in GROUPS.items():
		images = [Image.open(SOURCE_DIR / f"{name}.png").convert("RGBA") for name in files]
		boxes = [image.getchannel("A").point(lambda a: 255 if a >= ALPHA_THRESHOLD else 0).getbbox()
			for image in images]
		box = (min(b[0] for b in boxes) - MARGIN_PIXELS, min(b[1] for b in boxes) - MARGIN_PIXELS,
			max(b[2] for b in boxes) + MARGIN_PIXELS, max(b[3] for b in boxes) + MARGIN_PIXELS)
		box = (max(box[0], 0), max(box[1], 0), min(box[2], 1024), min(box[3], 1024))
		width, height = box[2] - box[0], box[3] - box[1]
		along = height if axis == "h" else width
		scale = min(metres / PIXEL_SIZE_METERS / along, MAX_PIXELS / max(width, height))
		size = (max(round(width * scale), 1), max(round(height * scale), 1))
		pixel = metres / (along * scale)
		for name, image in zip(files, images):
			out = scale_premultiplied(image.crop(box), size)
			path = ART_DIR / f"{Path(name).name}.png"
			out.save(path, optimize=True)
			import_path = path.with_name(path.name + ".import")
			if not import_path.exists():
				import_path.write_text(IMPORT_TEMPLATE, encoding="utf-8", newline="\n")
			before = (SOURCE_DIR / f"{name}.png").stat().st_size
			total_before += before
			total_after += path.stat().st_size
			print(f"{path.name}: {size[0]}x{size[1]} px, {before // 1024} -> "
				f"{path.stat().st_size // 1024} KB, pixel_size {pixel:.6f}")
	print(f"TOTAL {total_before // 1024} -> {total_after // 1024} KB")


if __name__ == "__main__":
	main()
