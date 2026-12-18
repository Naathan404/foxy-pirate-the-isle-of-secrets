"""Composes the stacked crates and loaded shelves of Silas's hidden warehouse (room_37).

Usage (from the project root):
    python .claude/skills/coral-valley-room-art/scripts/make_warehouse_props.py <crab_mark.png>

Every piece is cut from art already in the game, so the result keeps its brushwork. <crab_mark.png>
is assets/ui/silas_shop/marks/crab.svg drawn at 256 px on a transparent background. Crates carry
Blubberbeard's octopus mark, struck out in red, with Silas's crab stamped over it.
"""

import sys

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance

SPRITES = "assets/sprites/"
PROPS = SPRITES + "biomes/coral_valley/props/"
OUT = SPRITES + "biomes/coral_valley/warehouse/"
PIXELS_PER_METER = 128
WORK_SCALE = 2
WORK = PIXELS_PER_METER * WORK_SCALE
INK = (44, 24, 26, 255)
STRIKE = (206, 46, 38, 235)
OCTOPUS_PAINT = (232, 214, 190)
CRAB_PAINT = (96, 232, 204)
# Front face of each crate (top left, top right, bottom right, bottom left) in source pixels.
CRATES = {
    "cargo_1": ((167, 160, 1086, 1109), ((520, 530), (950, 492), (950, 900), (520, 960))),
    "cargo_2": ((165, 140, 1095, 1135), ((300, 512), (715, 548), (715, 962), (300, 952))),
    "cargo_3": ((165, 125, 1095, 1140), ((275, 502), (690, 545), (690, 1008), (275, 970))),
}
# Front face height over full crate height: how far up the next layer sits.
STACK_RATIO = 0.7
BOARDS = [(176, 300, 465, 433), (474, 300, 1083, 433), (176, 443, 713, 560),
          (302, 570, 850, 693), (474, 703, 1083, 805), (176, 815, 688, 922)]


def load(path):
    image = Image.open(SPRITES + path).convert("RGBA")
    return image.crop(image.getbbox())


def fit(image, height):
    return image.resize((max(1, round(image.width * height / image.height)), round(height)),
                        Image.LANCZOS)


def octopus_mark():
    """The light emblem on the prison flag, lifted off the dark cloth."""
    flag = Image.open(SPRITES + "biomes/coral_valley/prison/pirate_flag.png").convert("RGBA")
    emblem = np.asarray(flag.crop((325, 215, 690, 520)), np.float32)
    light = np.clip((emblem[:, :, :3].mean(2) - 95.0) / 60.0, 0.0, 1.0) * emblem[:, :, 3]
    out = np.zeros(emblem.shape, np.uint8)
    out[:, :, :3] = OCTOPUS_PAINT
    out[:, :, 3] = light.astype(np.uint8)
    mark = Image.fromarray(out, "RGBA")
    return mark.crop(mark.getbbox())


def crab_mark(path):
    """Recolours only the white parts, so the dark lines stay readable on wood."""
    mark = np.asarray(Image.open(path).convert("RGBA"), np.float32).copy()
    light = mark[:, :, :3].mean(2, keepdims=True) / 255.0
    mark[:, :, :3] = np.array(CRAB_PAINT, np.float32) * light + np.array(INK[:3]) * (1 - light)
    return Image.fromarray(mark.astype(np.uint8), "RGBA")


def decal(kind, octopus, crab):
    """Square paint layer for a crate front: struck-out octopus, then the crab."""
    size = 400
    layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    if kind in ("seized", "struck"):
        mark = fit(octopus, 250)
        layer.alpha_composite(mark, ((size - mark.width) // 2, 60))
        draw = ImageDraw.Draw(layer)
        for a, b in (((50, 70), (352, 318)), ((346, 58), (58, 330))):
            draw.line([a, b], fill=STRIKE, width=26)
            for x, y in (a, b):
                draw.ellipse([x - 13, y - 13, x + 13, y + 13], fill=STRIKE)
    if kind == "seized":
        mark = fit(crab, 190)
        layer.alpha_composite(mark, (size - mark.width - 4, size - mark.height - 4))
    elif kind == "crab":
        mark = fit(crab, 290)
        layer.alpha_composite(mark, ((size - mark.width) // 2, 55))
    # Worn paint: the grain of the wood shows through.
    grain = np.random.default_rng(len(kind)).random((size // 4, size // 4)) * 255
    grain = np.asarray(Image.fromarray(grain.astype(np.uint8), "L").resize((size, size),
                       Image.BICUBIC), np.float32) / 255
    pixels = np.asarray(layer, np.float32).copy()
    pixels[:, :, 3] *= np.where(grain < 0.24, 0.45, 0.94)
    return Image.fromarray(pixels.astype(np.uint8), "RGBA")


def perspective(layer, quad, size):
    """Warps a square layer onto a four-sided crate front."""
    w, h = layer.size
    rows, values = [], []
    for (u, v), (x, y) in zip(((0, 0), (w, 0), (w, h), (0, h)), quad):
        rows += [[x, y, 1, 0, 0, 0, -u * x, -u * y], [0, 0, 0, x, y, 1, -v * x, -v * y]]
        values += [u, v]
    coeffs = np.linalg.solve(np.array(rows, float), np.array(values, float))
    return layer.transform(size, Image.PERSPECTIVE, coeffs, Image.BICUBIC)


def crate(name, height_meters, kind, marks, tint=1.0):
    box, quad = CRATES[name]
    art = Image.open(PROPS + name + ".png").convert("RGBA")
    if kind:
        art.alpha_composite(perspective(decal(kind, *marks), quad, art.size))
    art = fit(art.crop(box), height_meters * WORK)
    alpha = art.getchannel("A")
    art = ImageEnhance.Brightness(art.convert("RGB")).enhance(tint).convert("RGBA")
    art.putalpha(alpha)
    return art


def finish(canvas, name):
    image = canvas.crop(canvas.getbbox())
    image = image.resize((image.width // WORK_SCALE, image.height // WORK_SCALE), Image.LANCZOS)
    pixels = np.asarray(image).copy()
    pixels[pixels[:, :, 3] < 8] = 0
    Image.fromarray(pixels, "RGBA").save(OUT + name + ".png", optimize=True)
    print(name, image.size, [round(side / PIXELS_PER_METER, 2) for side in image.size], "m")


def stack(name, layers, toppers):
    """layers: rows from the floor up, each [(crate, x metres, height metres, mark, tint)]."""
    canvas = Image.new("RGBA", (8 * WORK, 8 * WORK), (0, 0, 0, 0))
    floor = 7.8 * WORK
    for row in layers:
        for art, x, _height in row:
            canvas.alpha_composite(art, (round(x * WORK), round(floor - art.height)))
        floor -= max(height for _art, _x, height in row) * STACK_RATIO * WORK
    for path, x, height, drop in toppers:
        item = fit(load(path), height * WORK)
        canvas.alpha_composite(item, (round(x * WORK), round(floor + drop * WORK - item.height)))
    finish(canvas, name)


def board(sheet, index, length, depth, tint, upright=False):
    art = sheet.crop(BOARDS[index % len(BOARDS)])
    art = art.resize((round(length * WORK), round(depth * WORK)), Image.LANCZOS)
    art = ImageEnhance.Brightness(art).enhance(tint)
    framed = Image.new("RGBA", (art.width + 14, art.height + 14), INK)
    framed.paste(art, (7, 7))
    return framed.rotate(90, expand=True) if upright else framed


def shelf(name, shelves):
    """A rack seen from the front. shelves: item lists from the top shelf down."""
    sheet = Image.open(SPRITES + "objects/moving_platform.png").convert("RGB")
    sheet = ImageEnhance.Color(sheet).enhance(0.85)
    width, gap, post = 5.2, 1.28, 0.24
    canvas = Image.new("RGBA", (8 * WORK, 8 * WORK), (0, 0, 0, 0))
    x0, y0 = round(1.0 * WORK), round(1.0 * WORK)
    height = gap * len(shelves) + 0.35
    for i in range(9):
        back = board(sheet, i, height - 0.25, width / 9 - 0.05, 0.36 + 0.05 * (i % 3), True)
        canvas.alpha_composite(back, (x0 + round(i * width / 9 * WORK), y0 + round(0.2 * WORK)))
    for row, items in enumerate(shelves):
        level = y0 + round(((row + 1) * gap) * WORK)
        for path, x, item_height in items:
            item = path if isinstance(path, Image.Image) else load(path)
            item = fit(item, item_height * WORK)
            left = x0 + round(x * WORK)
            shade = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
            ImageDraw.Draw(shade).ellipse([left, level - 14, left + item.width, level + 20],
                                          fill=(20, 10, 14, 150))
            canvas.alpha_composite(shade)
            canvas.alpha_composite(item, (left, level + 8 - item.height))
        canvas.alpha_composite(board(sheet, row * 2 + 1, width - 0.05, 0.26, 1.0), (x0, level))
    for i, x in enumerate((-0.1, width - post + 0.05)):
        canvas.alpha_composite(board(sheet, 2 + i, height + 0.3, post, 1.08, True),
                               (x0 + round(x * WORK), y0 - round(0.12 * WORK)))
    finish(canvas, name)


def main(crab_path):
    marks = (octopus_mark(), crab_mark(crab_path))

    def box(name, x, height, kind=None, tint=1.0):
        return (crate(name, height, kind, marks, tint), x, height)

    potions, loot, gear = "items/potions/", "items/materials/", "items/equipment/"
    stack("crate_wall_tall", [
        [box("cargo_1", 0.0, 2.1, "struck", 0.82), box("cargo_2", 1.8, 2.1, "seized"),
         box("cargo_3", 3.65, 2.1, "crab", 0.94)],
        [box("cargo_2", 0.55, 2.0, "seized", 0.95), box("cargo_3", 2.28, 2.0, "struck")],
        [box("cargo_1", 1.35, 1.9, "crab", 1.04)],
    ], [])
    stack("crate_wall_low", [
        [box("cargo_2", 0.0, 2.1, "crab", 0.95), box("cargo_3", 1.9, 2.2, "seized"),
         box("cargo_1", 3.8, 1.8, "struck", 0.88)],
        [box("cargo_3", 0.5, 1.8, "seized", 1.02)],
    ], [("items/death_gold_bag.png", 2.55, 0.95, 1.1)])
    stack("crate_marked", [[box("cargo_2", 0.0, 1.9, "crab")]], [])
    small = [crate(n, 0.9, k, marks) for n, k in
             (("cargo_2", "seized"), ("cargo_3", "crab"), ("cargo_1", None))]
    shelf("shelf_contraband", [
        [(potions + "Healing_Potion.png", 0.35, 0.72), (potions + "Stamina_Potion.png", 1.0, 0.72),
         (potions + "Healing_Potion.png", 1.68, 0.72), ("objects/chest_closed.png", 2.5, 0.9),
         (loot + "Curse_Stone.png", 3.85, 0.92)],
        [(loot + "Gunpowder_Bag.png", 0.35, 0.86), (loot + "Gunpowder_Bag.png", 1.3, 0.8),
         (small[0], 2.35, 0.98), (loot + "Hermit_Crab.png", 3.65, 0.85)],
        [(small[1], 0.3, 1.0), (small[2], 1.35, 0.95), ("items/death_gold_bag.png", 2.6, 0.88),
         (loot + "Cannonball.png", 3.6, 0.62), (loot + "Cannonball.png", 4.2, 0.62)],
    ])
    shelf("shelf_arms", [
        [(gear + "Shotgun.png", 0.35, 0.95), (gear + "bow.png", 1.65, 1.0),
         (gear + "dagger.png", 2.85, 0.9), ("items/Boss_Diary.png", 3.9, 0.9)],
        [(small[1], 0.35, 0.98), ("items/blueprints/shotgun_blueprint.png", 1.5, 0.8),
         ("items/blueprints/dagger_blueprint.png", 2.45, 0.8),
         ("items/blueprints/bow_blueprint.png", 3.4, 0.8)],
        [("objects/chest_closed.png", 0.35, 0.95), (loot + "Fireflies_Tail.png", 1.8, 0.8),
         (loot + "Coral.png", 2.7, 0.8), (small[0], 3.75, 0.98)],
    ])


if __name__ == "__main__":
    main(sys.argv[1])
