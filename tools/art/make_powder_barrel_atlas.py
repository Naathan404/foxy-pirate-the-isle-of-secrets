"""Repaints the Barrel atlas into the Volatile Barrel one.

The regions keep their places, so the Barrel rig and its clips work unchanged: red wood,
dark iron, a bomb sign instead of the anchor, a fuse rope round the body. Also draws the
spark that burns at the end of the fuse.

    python tools/art/make_powder_barrel_atlas.py
"""

import colorsys
from pathlib import Path

from PIL import Image, ImageDraw

SOURCE_DIR = Path("assets/spine/enemies/Enemy_Barrel")
TARGET_DIR = SOURCE_DIR / "powder"
SOURCE_PAGE = "barrel_mimic.png"
TARGET_PAGE = "barrel_powder.png"

# Page rectangles (left, top, right, bottom) of the wooden parts, from barrel_mimic.atlas.
BODY = (2, 148, 346, 534)
LID = (404, 2, 733, 159)
LID_OPEN = (735, 225, 973, 534)
# The anchor painted on the body, in page coordinates.
ANCHOR = (108, 298, 232, 432)

INK = (30, 14, 14, 255)
ROPE = (214, 178, 118, 255)
ROPE_SHADE = (150, 112, 70, 255)
SIGN = (250, 199, 62, 255)
SIGN_SHADE = (222, 146, 40, 255)
SUPERSAMPLE = 3


def recolor(pixel: tuple) -> tuple:
    """Brown wood turns red and grey iron turns near black; ink and tentacles stay."""
    r, g, b, a = pixel
    hue, sat, val = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    degrees = hue * 360
    if 6 <= degrees <= 45 and sat > 0.25 and val > 0.2:
        rgb = colorsys.hsv_to_rgb(2 / 360, min(1.0, sat * 1.35), val * 0.98)
    elif sat < 0.28 and 0.2 < val < 0.68:
        rgb = colorsys.hsv_to_rgb(250 / 360, 0.14, val * 0.55)
    else:
        return pixel
    return tuple(round(c * 255) for c in rgb) + (a,)


def erase_anchor(page: Image.Image) -> None:
    """Fills the cream anchor with the wood colour found on the same row."""
    pixels = page.load()
    left, top, right, bottom = ANCHOR
    for y in range(top, bottom):
        wood = pixels[left - 6, y]
        for x in range(left, right):
            r, g, b, a = pixels[x, y]
            if a and g > 105 and b > 80:
                pixels[x, y] = wood


def paint_over(page: Image.Image, box: tuple, draw_on) -> None:
    """Draws supersampled details inside `box`, clipped to the part's own silhouette."""
    part = page.crop(box)
    size = (part.width * SUPERSAMPLE, part.height * SUPERSAMPLE)
    layer = Image.new("RGBA", size, (0, 0, 0, 0))
    origin = (box[0], box[1])

    def to_layer(x: float, y: float) -> tuple:
        return ((x - origin[0]) * SUPERSAMPLE, (y - origin[1]) * SUPERSAMPLE)

    draw_on(ImageDraw.Draw(layer), to_layer)
    layer = layer.resize(part.size, Image.LANCZOS)
    alpha = part.getchannel("A")
    part.alpha_composite(layer)
    part.putalpha(alpha)
    page.paste(part, box)


def stroke(draw: ImageDraw.ImageDraw, points: list, color: tuple, width: float) -> None:
    draw.line(points, fill=color, width=round(width * SUPERSAMPLE), joint="curve")
    radius = width * SUPERSAMPLE / 2
    for x, y in (points[0], points[-1]):
        draw.ellipse((x - radius, y - radius, x + radius, y + radius), fill=color)


def rope(draw: ImageDraw.ImageDraw, points: list) -> None:
    stroke(draw, points, INK, 21)
    stroke(draw, points, ROPE, 12)
    # Short slanted ticks read as a twisted cord.
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        for step in (0.25, 0.75):
            x, y = x0 + (x1 - x0) * step, y0 + (y1 - y0) * step
            tick = 5 * SUPERSAMPLE
            stroke(draw, [(x - tick, y + tick), (x + tick, y - tick)], ROPE_SHADE, 3)


def body_details(draw: ImageDraw.ImageDraw, at) -> None:
    rope(draw, [at(12, 436), at(62, 458), at(118, 470), at(178, 474), at(240, 466),
                at(296, 450), at(338, 428)])
    # The loose end climbs from the sign to the top rim, where the spark burns.
    rope(draw, [at(171, 318), at(188, 296), at(168, 276), at(174, 250), at(174, 236)])
    center_x, center_y = 170, 370
    for radius, color in ((62, INK), (54, SIGN)):
        draw.ellipse([at(center_x - radius, center_y - radius),
                      at(center_x + radius, center_y + radius)], fill=color)
    draw.chord([at(center_x - 54, center_y - 54), at(center_x + 54, center_y + 54)],
               20, 160, fill=SIGN_SHADE)
    # Bomb: round shot, cap and a curled wick.
    draw.ellipse([at(132, 352), at(204, 424)], fill=INK)
    draw.polygon([at(172, 346), at(196, 362), at(208, 344), at(186, 330)], fill=INK)
    stroke(draw, [at(196, 340), at(200, 326), at(212, 322)], INK, 7)
    draw.ellipse([at(145, 364), at(162, 381)], fill=(255, 240, 220, 255))


def lid_details(draw: ImageDraw.ImageDraw, at) -> None:
    rope(draw, [at(424, 96), at(472, 76), at(520, 92), at(566, 118), at(628, 104),
                at(690, 80), at(716, 84)])


def spark() -> Image.Image:
    size = 96 * SUPERSAMPLE
    image = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    center = size / 2

    def star(long: float, short: float, color: tuple) -> None:
        import math

        points = []
        for index in range(16):
            radius = (long if index % 2 == 0 else short) * SUPERSAMPLE
            angle = math.tau * index / 16
            points.append((center + math.cos(angle) * radius,
                           center + math.sin(angle) * radius))
        draw.polygon(points, fill=color)

    star(46, 20, INK)
    star(39, 16, (255, 120, 30, 255))
    star(27, 12, (255, 205, 60, 255))
    star(13, 8, (255, 250, 220, 255))
    return image.resize((96, 96), Image.LANCZOS)


def red_shot(pixel: tuple) -> tuple:
    """Turns the pink ink blob hot red; its dark outline stays."""
    r, g, b, a = pixel
    _, sat, val = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    if val <= 0.2 or sat <= 0.15:
        return pixel
    rgb = colorsys.hsv_to_rgb(6 / 360, min(1.0, sat * 1.8), min(1.0, val * 1.15))
    return tuple(round(c * 255) for c in rgb) + (a,)


def main() -> None:
    TARGET_DIR.mkdir(exist_ok=True)
    page = Image.open(SOURCE_DIR / SOURCE_PAGE).convert("RGBA")
    erase_anchor(page)
    for box in (BODY, LID, LID_OPEN):
        part = page.crop(box)
        part.putdata([recolor(pixel) for pixel in part.get_flattened_data()])
        page.paste(part, box)
    paint_over(page, BODY, body_details)
    paint_over(page, LID, lid_details)
    page.save(TARGET_DIR / TARGET_PAGE, optimize=True)
    atlas = (SOURCE_DIR / "barrel_mimic.atlas").read_text(encoding="utf-8")
    (TARGET_DIR / "barrel_powder.atlas").write_text(
        atlas.replace(SOURCE_PAGE, TARGET_PAGE), encoding="utf-8", newline="\n"
    )
    spark().save(TARGET_DIR / "fuse_spark.png", optimize=True)
    shot = Image.open(SOURCE_DIR / "barrel_Projectiles.png").convert("RGBA")
    shot.putdata([red_shot(pixel) for pixel in shot.get_flattened_data()])
    shot.save(TARGET_DIR / "powder_shot.png", optimize=True)


if __name__ == "__main__":
    main()
