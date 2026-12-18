"""Flat black-market details for bake_ground.py: plank floors, crate drag marks and chalk marks.

Everything here lies on the ground (AD rule 5) and is drawn on the 2x detail layer, above the sand
and the path but below pools, footprints and speckles. Layout keys, all in world metres:
"plank_floors": [{"rect": [x0, z0, x1, z1], "seed": int, "missing": 0..1}],
"drag_marks": cubic Bezier segments (4 points each, like "paths"),
"chalk": {"bays": [[x0, z0, x1, z1]], "tallies": [[x, z, count]], "ghosts": [[x, z, size]]}.
"""

import math

import numpy as np
from PIL import Image, ImageEnhance

BOARD_SHEET = "assets/sprites/objects/moving_platform.png"
# Painted boards inside the sheet: left, top, right, bottom in source pixels.
BOARDS = [(176, 300, 465, 433), (474, 300, 1083, 433), (176, 443, 713, 560),
          (724, 443, 1083, 560), (302, 570, 850, 693), (176, 703, 465, 805),
          (474, 703, 1083, 805), (176, 815, 688, 922), (698, 815, 1085, 922)]
BOARD_DEPTH_METERS = 0.78
BOARD_GAP_METERS = 0.05
BOARD_SATURATION = 0.62
BOARD_FADED = (176, 150, 132)
FLOOR_INK = (44, 28, 32, 255)
DRAG_DARK = (128, 92, 90, 190)
DRAG_LIGHT = (246, 222, 198, 130)
DRAG_HALF_GAUGE_METERS = 0.42
CHALK = (238, 232, 212, 215)


def _load_boards():
    sheet = Image.open(BOARD_SHEET).convert("RGB")
    sheet = ImageEnhance.Color(sheet).enhance(BOARD_SATURATION)
    sheet = Image.blend(sheet, Image.new("RGB", sheet.size, BOARD_FADED), 0.22)
    return [sheet.crop(box) for box in BOARDS]


def _draw_plank_floor(floor, layer, draw, P, scale_x, scale_z, on_land):
    """Rows of real boards with ragged ends; a few are gone and the sand shows through."""
    rng = np.random.default_rng(floor.get("seed", 1))
    boards = _load_boards()
    x0, z0, x1, z1 = floor["rect"]
    for row in range(int((z1 - z0) / BOARD_DEPTH_METERS)):
        top = z0 + row * BOARD_DEPTH_METERS
        x = x0 + rng.uniform(-0.7, 0.5)
        end = x1 + rng.uniform(-0.5, 0.7)
        while x < end - 0.8:
            art = boards[rng.integers(0, len(boards))]
            length = min(art.width / art.height * BOARD_DEPTH_METERS, end - x)
            at_edge = x < x0 + 1.0 or x + length > x1 - 1.0
            if rng.random() < floor.get("missing", 0.05) * (3.0 if at_edge else 1.0):
                x += length
                continue
            corners = [(x, top), (x + length, top), (x, top + BOARD_DEPTH_METERS),
                       (x + length, top + BOARD_DEPTH_METERS)]
            if not all(on_land(*corner) for corner in corners):
                x += 0.4
                continue
            skew = rng.normal(0, 0.03)
            left, upper = P(x, top + skew)
            right, lower = P(x + length, top + BOARD_DEPTH_METERS + skew)
            draw.rectangle([left - 3, upper - 2, right + 3, lower + 6], fill=FLOOR_INK)
            gap = BOARD_GAP_METERS * scale_z * 0.5
            size = (max(1, round(right - left - 4)), max(1, round(lower - upper - gap * 2)))
            board = art.crop((0, 0, round(length / BOARD_DEPTH_METERS * art.height), art.height))
            board = board.resize(size, Image.LANCZOS)
            if rng.random() < 0.5:
                board = board.transpose(Image.FLIP_LEFT_RIGHT)
            board = ImageEnhance.Brightness(board).enhance(rng.uniform(0.84, 1.08))
            layer.paste(board, (round(left + 2), round(upper + gap)))
            x += length


def _draw_drag_mark(points, draw, P, scale_x, seed):
    """Two grooves left by a heavy crate on skids, broken where it was lifted."""
    rng = np.random.default_rng(seed)
    for side in (-1, 1):
        for i in range(len(points) - 1):
            if rng.random() < 0.1:
                continue
            p, q = points[i], points[i + 1]
            along = (q - p) / (np.linalg.norm(q - p) + 1e-6)
            off = np.array([-along[1], along[0]]) * side * DRAG_HALF_GAUGE_METERS
            a, b = p + off, q + off + along * 0.04
            rim = np.array([0.05, 0.09])
            draw.line([P(*(a + rim)), P(*(b + rim))], fill=DRAG_LIGHT, width=int(scale_x * 0.1))
            draw.line([P(*a), P(*b)], fill=DRAG_DARK, width=int(scale_x * rng.uniform(0.11, 0.17)))


def _chalk_line(draw, P, scale_x, a, b, rng):
    """One hand-drawn chalk stroke: short segments that wander and skip."""
    a, b = np.array(a, np.float32), np.array(b, np.float32)
    steps = max(2, int(np.linalg.norm(b - a) / 0.22))
    pts = [a + (b - a) * i / steps + rng.normal(0, 0.018, 2) for i in range(steps + 1)]
    for p, q in zip(pts, pts[1:]):
        if rng.random() > 0.07:
            draw.line([P(*p), P(*q)], fill=CHALK, width=max(3, int(scale_x * 0.065)))


def _draw_chalk(chalk, draw, P, scale_x):
    rng = np.random.default_rng(88)

    def stroke(a, b):
        _chalk_line(draw, P, scale_x, a, b, rng)

    def box(x0, z0, x1, z1):
        corners = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
        for a, b in zip(corners, corners[1:] + corners[:1]):
            stroke(a, b)

    for bay in chalk.get("bays", []):
        box(*bay)
    for x, z, count in chalk.get("tallies", []):
        for i in range(count):
            group, mark = divmod(i, 5)
            gx = x + group * 1.15
            if mark == 4:
                stroke((gx - 0.12, z + 0.5), (gx + 0.75, z + 0.08))
            else:
                stroke((gx + mark * 0.2, z), (gx + mark * 0.2, z + 0.6))
    # A missing crate, outlined where it stood like the scene of a crime.
    for x, z, size in chalk.get("ghosts", []):
        half = size * 0.5
        box(x - half, z - half * 0.8, x + half, z + half * 0.8)
        box(x - half * 0.72, z - half * 0.54, x + half * 0.72, z + half * 0.54)
        stroke((x - half * 0.7, z - half * 0.5), (x + half * 0.7, z + half * 0.5))
        stroke((x + half * 0.7, z - half * 0.5), (x - half * 0.7, z + half * 0.5))


def draw_market_details(cfg, layer, draw, P, scale_x, scale_z, bezier, on_land):
    for floor in cfg.get("plank_floors", []):
        _draw_plank_floor(floor, layer, draw, P, scale_x, scale_z, on_land)
    for i, segment in enumerate(cfg.get("drag_marks", [])):
        length = sum(math.dist(a, b) for a, b in zip(segment, segment[1:]))
        _draw_drag_mark(bezier(segment, max(8, int(length / 0.3))), draw, P, scale_x, 140 + i)
    _draw_chalk(cfg.get("chalk", {}), draw, P, scale_x)
