"""Repaints the Hermit Crab atlas into the Stormshell Hermit one.

The regions keep their places, so the Hermit Crab rig and its clips work unchanged: slate
blue shell and legs, and a broken lightning rod where the coral grew. Also draws the crackle
that gathers on the rod.

    python tools/art/make_stormshell_atlas.py
"""

import colorsys
import math
from pathlib import Path

from PIL import Image, ImageDraw

SOURCE_DIR = Path("assets/spine/enemies/Enemy_HermitCarb")
TARGET_DIR = SOURCE_DIR / "stormshell"
SOURCE_NAME = "crab_charge_side_adjusted"
TARGET_NAME = "hermit_stormshell"

# Page rectangles (left, top, right, bottom) of the shell and limbs, from the source atlas.
RECOLORED = (
    (2, 508, 374, 1044),  # shell
    (541, 212, 760, 529),  # body
    (762, 26, 950, 330),  # flap_L
    (952, 26, 1140, 330),  # flap_R
    (1142, 114, 1278, 221),  # horn_R
    (1142, 223, 1278, 330),  # horn_L
    (526, 531, 662, 688),  # leg_back_L
    (664, 533, 800, 688),  # leg_back_R
    (573, 4, 760, 210),  # leg_front_L
    (1051, 624, 1251, 811),  # leg_front_R
    (802, 546, 994, 727),  # leg_mid_L
    (802, 363, 994, 544),  # leg_mid_R
)
CORAL = (742, 729, 1049, 1044)

INK = (28, 24, 40, 255)
IRON = (104, 112, 132, 255)
IRON_LIGHT = (166, 178, 198, 255)
COPPER = (220, 138, 66, 255)
COPPER_LIGHT = (250, 192, 110, 255)
ORB = (96, 206, 255, 255)
ORB_CORE = (232, 252, 255, 255)
SUPERSAMPLE = 3


def recolor(pixel: tuple) -> tuple:
    """Pink and purple turn slate blue, the pale stripes turn icy; the ink outline stays."""
    r, g, b, a = pixel
    hue, sat, val = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    degrees = hue * 360
    if val <= 0.22 or sat <= 0.12:
        return pixel
    if 8 <= degrees <= 50 and val > 0.82:
        rgb = colorsys.hsv_to_rgb(188 / 360, sat * 0.75, val)
    elif degrees >= 260 or degrees <= 35:
        rgb = colorsys.hsv_to_rgb(218 / 360, min(1.0, sat * 1.05), val * 0.82)
    else:
        return pixel
    return tuple(round(c * 255) for c in rgb) + (a,)


def scaled(*values: float) -> list:
    return [value * SUPERSAMPLE for value in values]


def bar(draw: ImageDraw.ImageDraw, points: list, color: tuple, width: float) -> None:
    """A thick ink-outlined stroke."""
    path = [tuple(scaled(*point)) for point in points]
    for tone, size in ((INK, width + 16), (color, width)):
        draw.line(path, fill=tone, width=round(size * SUPERSAMPLE), joint="curve")
        radius = size * SUPERSAMPLE / 2
        for x, y in (path[0], path[-1]):
            draw.ellipse((x - radius, y - radius, x + radius, y + radius), fill=tone)


def disc(draw: ImageDraw.ImageDraw, x: float, y: float, radius: float, color: tuple) -> None:
    draw.ellipse(scaled(x - radius, y - radius, x + radius, y + radius), fill=color)


def rod(size: tuple) -> Image.Image:
    """The broken mast, drawn upright in the coral's own region."""
    image = Image.new("RGBA", (size[0] * SUPERSAMPLE, size[1] * SUPERSAMPLE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    bar(draw, [(150, 296), (158, 120)], IRON, 38)
    bar(draw, [(146, 280), (152, 140)], IRON_LIGHT, 8)
    # Snapped side arm.
    bar(draw, [(154, 204), (222, 168), (232, 140)], IRON, 22)
    for y, half in ((250, 46), (214, 42), (178, 38)):
        bar(draw, [(153 - half, y + 8), (153 + half, y - 8)], COPPER, 17)
        bar(draw, [(153 - half + 6, y + 4), (148, y - 2)], COPPER_LIGHT, 5)
    disc(draw, 159, 86, 62, INK)
    disc(draw, 159, 86, 52, ORB)
    disc(draw, 146, 72, 22, ORB_CORE)
    # The prongs that once held the orb.
    bar(draw, [(114, 128), (92, 82), (104, 44)], IRON, 17)
    bar(draw, [(206, 126), (230, 92)], IRON, 17)
    return image.resize(size, Image.LANCZOS)


def crackle() -> Image.Image:
    size = 128
    image = Image.new("RGBA", (size * SUPERSAMPLE, size * SUPERSAMPLE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    for index in range(5):
        angle = math.tau * index / 5 + 0.3
        side = angle + math.pi / 2
        points = []
        for step, offset in ((14, 0), (30, 9), (42, -7), (60, 0)):
            points.append(tuple(scaled(
                size / 2 + math.cos(angle) * step + math.cos(side) * offset,
                size / 2 + math.sin(angle) * step + math.sin(side) * offset,
            )))
        draw.line(points, fill=(40, 90, 220, 255), width=9 * SUPERSAMPLE, joint="curve")
        draw.line(points, fill=ORB_CORE, width=4 * SUPERSAMPLE, joint="curve")
    return image.resize((size, size), Image.LANCZOS)


def main() -> None:
    TARGET_DIR.mkdir(exist_ok=True)
    page = Image.open(SOURCE_DIR / f"{SOURCE_NAME}.png").convert("RGBA")
    for box in RECOLORED:
        part = page.crop(box)
        part.putdata([recolor(pixel) for pixel in part.get_flattened_data()])
        page.paste(part, box)
    page.paste(rod((CORAL[2] - CORAL[0], CORAL[3] - CORAL[1])), CORAL)
    page.save(TARGET_DIR / f"{TARGET_NAME}.png", optimize=True)
    atlas = (SOURCE_DIR / f"{SOURCE_NAME}.atlas").read_text(encoding="utf-8")
    (TARGET_DIR / f"{TARGET_NAME}.atlas").write_text(
        atlas.replace(f"{SOURCE_NAME}.png", f"{TARGET_NAME}.png"),
        encoding="utf-8",
        newline="\n",
    )
    crackle().save(TARGET_DIR / "rod_crackle.png", optimize=True)


if __name__ == "__main__":
    main()
