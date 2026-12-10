"""Optimize approved generated foliage and preserve existing scene ground anchors."""

import json
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[3]
OUT = Path(__file__).resolve().parent
ASSETS = ROOT / "assets/sprites/biomes/misty_swamp/foliage"
SPECS = {
    "avicennia_tree": ((426, 607), (213, 605)),
    "lumnitzera_tree": ((541, 592), (240.5, 590)),
    "sonneratia_tree": ((532, 589), (244, 587)),
    "mangrove_tree_01": ((768, 1152), (384, 1132)),
    "swamp_fern": ((573, 327), (286.5, 325)),
}


def prepare(name, canvas_size, anchor):
    source = Image.open(OUT / "sources" / f"{name}.png").convert("RGBA")
    alpha = source.getchannel("A").point(lambda value: value if value >= 8 else 0)
    source.putalpha(alpha)
    bounds = alpha.point(lambda value: 255 if value >= 32 else 0).getbbox()
    source = source.crop(bounds)
    # Use the midpoint of the lowest root band, rather than the canopy center.
    band_y = int(source.height * 0.975)
    band = source.getchannel("A").crop((0, band_y, source.width, source.height))
    band_bounds = band.point(lambda value: 255 if value >= 32 else 0).getbbox()
    root_x = (band_bounds[0] + band_bounds[2]) / 2
    left_space, right_space = anchor[0] - 2, canvas_size[0] - anchor[0] - 2
    scale = min(left_space / root_x, right_space / (source.width - root_x))
    scale = min(scale, (anchor[1] - 2) / source.height)
    resized = source.resize(
        (round(source.width * scale), round(source.height * scale)), Image.Resampling.LANCZOS
    )
    paste_x = round(anchor[0] - root_x * resized.width / source.width)
    paste_y = round(anchor[1] - resized.height)
    canvas = Image.new("RGBA", canvas_size)
    canvas.paste(resized, (paste_x, paste_y))
    invisible = canvas.getchannel("A").point(lambda value: 255 if value == 0 else 0)
    canvas.paste((0, 0, 0, 0), mask=invisible)
    path = ASSETS / f"{name}.png"
    canvas.save(path, optimize=True, compress_level=9)
    return {
        "name": name,
        "size": canvas_size,
        "before_bytes": (OUT / "before_revision" / path.name).stat().st_size,
        "after_bytes": path.stat().st_size,
        "ground_anchor_pixels": anchor,
        "root_x_error_pixels": paste_x + root_x * resized.width / source.width - anchor[0],
        "alpha_bounds": canvas.getchannel("A").getbbox(),
    }


def review():
    names = ["melaleuca_tree_02", *SPECS]
    sheet = Image.new("RGB", (1800, 1040))
    draw = ImageDraw.Draw(sheet)
    for row, color in enumerate(("#d7d6bf", "#252d29")):
        draw.rectangle((0, row * 520, 1800, (row + 1) * 520), fill=color)
        for index, name in enumerate(names):
            sprite = Image.open(ASSETS / f"{name}.png").convert("RGBA")
            sprite.thumbnail((280, 460), Image.Resampling.LANCZOS)
            x, y = index * 300 + (300 - sprite.width) // 2, row * 520 + 490 - sprite.height
            sheet.paste(sprite, (x, y), sprite)
            draw.text((index * 300 + 8, row * 520 + 500), name, fill="#888870")
    sheet.save(OUT / "style_review.png", optimize=True)
    for name in SPECS:
        sprite = Image.open(ASSETS / f"{name}.png").convert("RGBA")
        native = Image.new("RGB", (sprite.width * 2, sprite.height))
        for index, color in enumerate(("#d7d6bf", "#252d29")):
            background = Image.new("RGB", sprite.size, color)
            background.paste(sprite, (0, 0), sprite)
            native.paste(background, (index * sprite.width, 0))
        native.save(OUT / f"native_{name}.png", optimize=True)


if __name__ == "__main__":
    report = [prepare(name, *spec) for name, spec in SPECS.items()]
    (OUT / "manifest.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    review()
    print(json.dumps(report, indent=2))
