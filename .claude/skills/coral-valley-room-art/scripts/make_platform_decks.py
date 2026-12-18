"""Cuts the moving platform deck and the fixed piers that moving platforms dock against.

Usage (from the project root):
    python .claude/skills/coral-valley-room-art/scripts/make_platform_decks.py

Both pieces come from art already in the game. The red deck loses the iron rings that stuck out
of its sides, so its picture ends exactly where its collision ends and two docked decks never
overlap. The piers are a stretch of the bleached harbor walkway sawn straight at both ends, so a
square deck closes the gap corner to corner. Red wood moves, bleached wood never does.
"""

import numpy as np
from PIL import Image

OUT = "assets/sprites/objects/"
DECK_SOURCE = OUT + "moving_platform.png"
PIER_SOURCE = "assets/sprites/biomes/coral_valley/coral_valley_pier_straight_left.png"
DECK_PIXELS = (768, 552)
# Deck frame without the rings, in source pixels.
FRAME_LEFT, FRAME_RIGHT = 127, 1121
PIER_DEPTH_METERS = 3.45
PIER_PIXELS_PER_METER = 95
# File name: (length in meters, where the stretch starts in the source walkway, in pixels).
PIERS = {"platform_pier_long.png": (10.26, 420), "platform_pier_short.png": (4.8, 1440)}
INK = (40, 24, 28)
INK_PIXELS = 7


def trim(image):
    alpha = image.getchannel("A").point(lambda value: 255 if value > 127 else 0)
    return image.crop(alpha.getbbox())


def ink_ends(pixels, columns=INK_PIXELS):
    """Draws the outline back along the two sides that were cut."""
    for band in (pixels[:, :columns], pixels[:, -columns:]):
        band[band[..., 3] > 127, :3] = INK


def make_deck():
    pixels = np.array(Image.open(DECK_SOURCE).convert("RGBA"))[:, FRAME_LEFT:FRAME_RIGHT]
    ink_ends(pixels)
    deck = trim(Image.fromarray(pixels)).resize(DECK_PIXELS, Image.LANCZOS)
    deck.save(OUT + "moving_platform_deck.png", optimize=True)


def make_pier(name, length_meters, start):
    source = trim(Image.open(PIER_SOURCE).convert("RGBA"))
    size = (round(length_meters * PIER_PIXELS_PER_METER),
            round(PIER_DEPTH_METERS * PIER_PIXELS_PER_METER))
    width = round(size[0] * source.height / size[1])
    pier = trim(source.crop((start, 0, start + width, source.height)))
    pixels = np.array(pier.resize(size, Image.LANCZOS))
    ink_ends(pixels)
    Image.fromarray(pixels).save(OUT + name, optimize=True)


if __name__ == "__main__":
    make_deck()
    for pier_name, (meters, first_column) in PIERS.items():
        make_pier(pier_name, meters, first_column)
